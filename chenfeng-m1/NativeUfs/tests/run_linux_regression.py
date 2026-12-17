#!/usr/bin/env python3
"""Linux regression entry for the NativeUfs host and QEMU fixtures (offline, no device).

Runs the same production-code fixtures as the macOS workflow:
  * host C++ harnesses (10 tests, including VerifiedTableCache when VerifiedRoot is available)
  * legacy descriptor comparison (check_legacy_descriptors.py)
  * EL1 TCG command/cache fixture (check_arm64_root_commands.py)
  * Qtest UFS root-window fixture (check_qemu_root_commands.py)

Missing external dependencies (VerifiedRoot, OpenSSL, QEMU, clang/ld.lld) are reported as SKIP
with the reason; real test failures still fail the run.

    python3 -B tests/run_linux_regression.py [--output DIR] [--verified-root DIR]
"""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
NATIVE = HERE.parent
HOST_TESTS = [
    "ChenfengM1", "CompletionWait", "RootCommands", "RootDiagnostics", "RootPublication",
    "RootWindowRead", "SmmuTakeover", "TransferPoll", "RootLayout",
]


def find_verified_root(explicit):
    if explicit:
        p = explicit.resolve()
        return p if (p / "include/verified_root.h").is_file() else None
    for candidate in (Path.home() / "UniXNU-fork/kits/VerifiedRoot",
                      Path.home() / "UniXNU/kits/VerifiedRoot",
                      HERE.parents[1] / "kits/VerifiedRoot"):
        if (candidate / "include/verified_root.h").is_file():
            return candidate.resolve()
    return None


def find_openssl(explicit):
    if explicit:
        return explicit.resolve()
    if Path("/usr/include/openssl/sha.h").is_file():
        return Path("/usr")
    if shutil.which("brew"):
        try:
            return Path(subprocess.check_output(["brew", "--prefix", "openssl@3"],
                                                text=True).strip())
        except subprocess.CalledProcessError:
            pass
    return None


def run(cmd, *, cwd=None, timeout=180):
    return subprocess.run([str(c) for c in cmd], cwd=cwd, timeout=timeout,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--output", type=Path, default=None)
    ap.add_argument("--verified-root", type=Path, default=None)
    ap.add_argument("--openssl-prefix", type=Path, default=None)
    ap.add_argument("--compiler", default="g++")
    ap.add_argument("--qemu", default="qemu-system-aarch64")
    args = ap.parse_args()
    out = args.output.resolve() if args.output else Path(tempfile.mkdtemp(prefix="ufs-linux-"))
    out.mkdir(parents=True, exist_ok=True)
    compiler = shutil.which(args.compiler)
    if not compiler:
        raise SystemExit(f"compiler not found: {args.compiler}")
    verified = find_verified_root(args.verified_root)
    openssl = find_openssl(args.openssl_prefix)
    results = {"passed": [], "failed": [], "skipped": []}

    def record(category, name, detail=""):
        results[category].append({"name": name, "detail": detail})

    def run_host():
        flags = ["-std=c++17", "-O1", "-g", "-fsanitize=address,undefined",
                 "-fno-sanitize-recover=all", "-I", str(NATIVE), "-I", str(HERE)]
        for name in HOST_TESTS:
            extra = []
            if name == "RootLayout":
                if not openssl:
                    record("skipped", name, "OpenSSL 3 prefix not found")
                    continue
                extra = ["-I", str(openssl / "include"), "-L", str(openssl / "lib"), "-lcrypto"]
            binary = out / name
            done = run([compiler, *flags, str(HERE / f"{name}.cpp"), *extra, "-o", binary])
            if done.returncode:
                record("failed", name, "compile: " + (done.stderr or done.stdout)[-500:])
                continue
            done = run([binary], cwd=HERE, timeout=60)
            if done.returncode:
                record("failed", name, "run: " + (done.stdout + done.stderr)[-500:])
            else:
                record("passed", name, (done.stdout or done.stderr).strip().splitlines()[-1][:120]
                       if (done.stdout or done.stderr).strip() else "ok")
        bridge = out / "RootCommandsBridge.o"
        done = run([compiler, *flags, "-c", str(HERE / "RootCommandsBridge.cpp"),
                    "-o", str(bridge)])
        if done.returncode:
            record("failed", "RootCommandsBridge", (done.stderr or done.stdout)[-500:])
        else:
            record("passed", "RootCommandsBridge", "object compile")
        if not verified:
            record("skipped", "VerifiedTableCache", "VerifiedRoot checkout not found")
            return
        if not openssl:
            record("skipped", "VerifiedTableCache", "OpenSSL 3 prefix not found")
            return
        vr_obj = out / "verified_root.o"
        done = run(["gcc", "-c", "-std=c11", "-Wall", "-Wextra", "-Werror", "-O1", "-g",
                    "-fsanitize=address,undefined", "-fno-sanitize-recover=all",
                    "-I", str(verified / "include"), str(verified / "src/verified_root.c"),
                    "-o", str(vr_obj)])
        if done.returncode:
            record("failed", "VerifiedTableCache", "verified_root.c: " + done.stderr[-500:])
            return
        binary = out / "VerifiedTableCache"
        done = run([compiler, *flags, "-I", str(verified / "include"),
                    "-I", str(openssl / "include"), str(HERE / "VerifiedTableCache.cpp"),
                    str(vr_obj), "-L", str(openssl / "lib"), "-lcrypto", "-o", str(binary)])
        if done.returncode:
            record("failed", "VerifiedTableCache", "compile: " + done.stderr[-500:])
            return
        done = run([binary], cwd=HERE, timeout=60)
        if done.returncode:
            record("failed", "VerifiedTableCache", (done.stdout + done.stderr)[-500:])
        else:
            record("passed", "VerifiedTableCache", "ok")

    run_host()

    # Legacy descriptor comparison.
    done = run([sys.executable, "-B", str(HERE / "check_legacy_descriptors.py"),
                "--output", str(out / "legacy"), "--compiler", args.compiler], timeout=120)
    if done.returncode:
        record("failed", "legacy_descriptors", (done.stderr or done.stdout)[-500:])
    else:
        record("passed", "legacy_descriptors",
               (done.stdout.strip().splitlines() or ["ok"])[-1][:120])

    qemu = shutil.which(args.qemu)
    if not qemu:
        record("skipped", "arm64_root_commands", "qemu-system-aarch64 not found")
        record("skipped", "qemu_root_commands", "qemu-system-aarch64 not found")
    else:
        clang = shutil.which("clang++")
        lld = shutil.which("ld.lld")
        if not (clang and lld):
            record("skipped", "arm64_root_commands",
                   f"missing clang++={bool(clang)} ld.lld={bool(lld)}")
        else:
            done = run([sys.executable, "-B", str(HERE / "check_arm64_root_commands.py"),
                        "--output", str(out / "arm"), "--qemu", args.qemu,
                        "--clang", clang, "--linker", lld], timeout=180)
            if done.returncode:
                record("failed", "arm64_root_commands", (done.stderr or done.stdout)[-500:])
            else:
                report = json.loads((out / "arm/report.json").read_text())
                record("passed", "arm64_root_commands",
                       f"{len(report['results'])} EL1 TCG cases passed")
        if not verified:
            record("skipped", "qemu_root_commands", "VerifiedRoot checkout not found")
        elif not openssl:
            record("skipped", "qemu_root_commands", "OpenSSL 3 prefix not found")
        else:
            done = run([sys.executable, "-B", str(HERE / "check_qemu_root_commands.py"),
                        "--output", str(out / "root"), "--qemu", args.qemu,
                        "--verified-root", str(verified), "--openssl-prefix", str(openssl)],
                       timeout=180)
            if done.returncode:
                record("failed", "qemu_root_commands", (done.stderr or done.stdout)[-500:])
            else:
                report = json.loads((out / "root/report.json").read_text())
                record("passed", "qemu_root_commands",
                       f"{len(report['results'])} Qtest UFS cases passed")

    summary = {"passed": len(results["passed"]), "failed": len(results["failed"]),
               "skipped": len(results["skipped"]), "all_passed": not results["failed"],
               "verified_root": str(verified) if verified else None,
               "openssl": str(openssl) if openssl else None,
               "device_tested": False}
    report = {"schema": "nativeufs-linux-regression-v1",
              "script": "tests/run_linux_regression.py",
              "script_sha256": __import__("hashlib").sha256(Path(__file__).read_bytes()).hexdigest(),
              "summary": summary, "results": results,
              "scope": "Linux host harnesses + EL1 TCG + Qtest UFS fixture; not XNU, SM8550, "
                       "real SMMU/cache coherency, USB or device acceptance"}
    (out / "report.json").write_text(json.dumps(report, indent=2) + "\n")
    for item in results["passed"]:
        print("PASS", item["name"], "-", item["detail"])
    for item in results["skipped"]:
        print("SKIP", item["name"], "-", item["detail"])
    for item in results["failed"]:
        print("FAIL", item["name"], "-", item["detail"])
    print(f"summary: passed={summary['passed']} skipped={summary['skipped']} "
          f"failed={summary['failed']} report={out / 'report.json'}")
    return 0 if summary["all_passed"] else 1


if __name__ == "__main__":
    sys.exit(main())
