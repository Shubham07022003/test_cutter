#!/usr/bin/env python3
"""Regression test for the V7C port-connection remover.

The fixture in tests/rtk_gpu is a GPU-like ("RTK") SystemVerilog design that
exercises interfaces, modports, generate loops, positional instances, instance
arrays, multi-instance statements, macros, attributes, ref ports, binds,
standard-cell instances and preprocessor conditionals.

For every requested N the remover is run on a throw-away copy of the fixture
with --remove_port_connection N, and the mutated RTL must still compile cleanly
with slang.  Interface-only removal, the combined mode, and a single-file run
that needs cross-file `ref` knowledge are checked too.

Usage:
    python tests/run_port_connection_test.py --slang /path/to/slang
    python tests/run_port_connection_test.py --slang ... --keep
"""

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
SCRIPT = REPO / "V7C_test_cutter_remove_assign_always_initial_portConnection_task_function_virtualClass.py"
DESIGN = Path(__file__).resolve().parent / "rtk_gpu"

# Package / interface files first; slang resolves the rest across the file set.
SOURCES = [
    "rtk_pkg.sv",
    "rtk_if.sv",
    "rtk_scene.sv",
    "rtk_lane.sv",
    "rtk_mac.sv",
    "rtk_ref_table.sv",
    "rtk_scheduler.sv",
    "rtk_sm.sv",
    "rtk_tensor.sv",
    "rtk_rt.sv",
    "rtk_l2.sv",
    "rtk_noc.sv",
    "rtk_monitor.sv",
    "rtk_cluster.sv",
    "rtk_top.sv",
]

PRESERVE_MARKERS = {
    "interface array instances": "rtk_axi_if    #(.ADDR_W(32), .DATA_W(64)) axi_bus",
    "unmarked interface type connection": ".scene(scene_hub)",
    "cross-file ref port": ".head(sb_head)",
    "standard-cell instance": ".D(upstream.en)",
    "bind statement": "bind rtk_lane rtk_lane_monitor",
    "wildcard connection": "u_pwr (.*)",
    "wildcard plus explicit overrides": "u_pwr2 (.*, .gated_clk(gated_clk2), .test_mode(1'b0))",
    "macro-supplied wildcard bundle": "u_ref_wc (\n    .clk(clk),\n    .rst_n(rst_n),\n    `RTK_REF_WC\n  );",
    "macro-supplied ref bundle": "rtk_ref_table u_ref_macro (`RTK_REF_BUNDLE);",
    "lone macro wildcard": "rtk_ref_table u_ref_wc_only (\n    .clk(clk),\n    .rst_n(rst_n),\n    .count(sb_count_only),\n    `RTK_REF_WC_ONLY\n  );",
    "conditional port list": "`ifdef RTK_EXTRA_PORTS",
    "conditional port body": ".a(a[0][2])",
}


def resolve_slang(explicit):
    candidates = []
    if explicit:
        candidates.append(Path(explicit))
    env = os.environ.get("SLANG")
    if env:
        candidates.append(Path(env))
    found = shutil.which("slang")
    if found:
        candidates.append(Path(found))
    for c in candidates:
        if c.is_file():
            return c
    sys.exit(
        "slang was not found. Pass --slang /path/to/slang (or set SLANG).\n"
        "The fixture uses interface ports, so Icarus Verilog 12 is not sufficient."
    )


def compile_design(slang, workdir):
    cmd = [str(slang), "--lint-only", "--top", "rtk_gpu_top", "-I", str(workdir)]
    cmd.extend(str(workdir / name) for name in SOURCES)
    proc = subprocess.run(cmd, capture_output=True, text=True)
    return proc.returncode, (proc.stdout or "") + (proc.stderr or "")


def run_remover(target, extra_args):
    cmd = [
        sys.executable,
        str(SCRIPT),
        str(target),
        "--workers",
        "1",
        "--yes",
    ]
    cmd.extend(extra_args)
    proc = subprocess.run(cmd, cwd=str(REPO), capture_output=True, text=True)
    return proc.returncode, (proc.stdout or "") + (proc.stderr or "")


def check_preserved(workdir):
    problems = []
    text = ""
    for name in SOURCES:
        text += "\n" + (workdir / name).read_text(errors="replace")
    for label, marker in PRESERVE_MARKERS.items():
        if marker not in text:
            problems.append(f"missing/removed {label}: {marker!r}")
    return problems


def one_case(slang, label, extra_args, keep, target=None):
    workdir = Path(tempfile.mkdtemp(prefix="rtk_port_"))
    try:
        design_copy = workdir / "design"
        shutil.copytree(DESIGN, design_copy)
        original = {name: (DESIGN / name).read_bytes() for name in SOURCES}
        remover_target = design_copy if target is None else design_copy / target

        remover_rc, remover_out = run_remover(remover_target, extra_args)
        if remover_rc != 0:
            return False, f"{label}: remover exited {remover_rc}\n{remover_out[-4000:]}"

        changed = [
            name for name in SOURCES
            if (design_copy / name).read_bytes() != original[name]
        ]
        if not changed:
            return False, f"{label}: remover changed no files (test would be vacuous)"

        compile_rc, compile_out = compile_design(slang, design_copy)
        if compile_rc != 0:
            return False, f"{label}: compilation failed after removal\n{compile_out[-6000:]}"

        problems = check_preserved(design_copy)
        if problems:
            return False, f"{label}: safety checks failed\n  " + "\n  ".join(problems)

        return True, f"{label}: OK"
    finally:
        if keep:
            print(f"  [kept] {workdir}")
        else:
            shutil.rmtree(workdir, ignore_errors=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--slang", help="Path to the slang executable")
    ap.add_argument("--keep", action="store_true", help="Keep temporary work directories")
    ap.add_argument(
        "--counts",
        default="1,2,3,5,8,13,1000",
        help="Comma-separated N values for --remove_port_connection",
    )
    args = ap.parse_args()

    slang = resolve_slang(args.slang)
    if not SCRIPT.is_file():
        sys.exit(f"remover script not found: {SCRIPT}")

    # Baseline: the fixture itself must be legal before mutation.
    base_dir = Path(tempfile.mkdtemp(prefix="rtk_base_"))
    try:
        shutil.copytree(DESIGN, base_dir / "design")
        rc, out = compile_design(slang, base_dir / "design")
        if rc != 0:
            print(out)
            sys.exit("FAIL: baseline fixture does not compile")
    finally:
        shutil.rmtree(base_dir, ignore_errors=True)
    print(f"Baseline fixture: OK ({slang})")

    # (label, remover arguments, optional single-file target)
    cases = []
    for raw in args.counts.split(","):
        n = int(raw.strip())
        cases.append((f"port-removal N={n}", ["--remove_port_connection", str(n)], None))
    cases.append(("interface-port-removal only", ["--remove_interface_port_connection"], None))
    cases.append(
        (
            "port-removal N=1000 + interface-port-removal",
            ["--remove_port_connection", "1000", "--remove_interface_port_connection"],
            None,
        )
    )
    cases.append(
        (
            "single-file run needs cross-file ref knowledge",
            ["--remove_port_connection", "1000"],
            "rtk_scheduler.sv",
        )
    )

    failures = 0
    for label, extra, target in cases:
        ok, message = one_case(slang, label, extra, args.keep, target)
        print(("PASS: " if ok else "FAIL: ") + message)
        if not ok:
            failures += 1

    if failures:
        sys.exit(f"{failures} case(s) failed")
    print(f"All {len(cases)} mutation cases compiled cleanly.")


if __name__ == "__main__":
    main()