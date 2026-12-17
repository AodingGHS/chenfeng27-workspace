"""Build-traceability check for the P0-9B baseline (offline, no device, no network).

Runs the strict iPhone identity check, the ADT/memory audit, prelink policy/tool checks and the
unit tests in fresh subprocesses/temp directories, then records versions, workspace differences,
toolchain versions and the minimal handoff manifest into out/p09b-trace-<random>/report.json.

    python3 -B diagnostics/p09b/traceability_check.py
"""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

D = Path(__file__).resolve().parent
W = D.parents[1]
IOS = W / "ios27"
DEST = W / "build-logs/sm8635/ios-27.0.1-24A446"
FORK = Path.home() / "UniXNU-fork"
DEVICE = W / "device-repos/UniXNU-chenfeng27"
SOC = W / "device-repos/UniXNU-sm8635-common"
PROBE = W / "device-repos/UniXNU-chenfeng27-probe"
SAMPLE_LOG = W / "build-logs/ci-private/artifacts/unixnu-chenfeng27-logs-1/prelink.log"
LAYOUT_REPORT = W / "out/p09b-layout-bc5lbhof/report.json"
FORK_PIN = "9e4097e4e5b88fae1b818a27cfa5014da3ae4699"
OLD_FORK = "89ce9fe063edcebdc27676ca47d7c7a86fb9e0cc"
OLD_REPORT = DEST / "report-89ce9fe0.json"
OLD_ADT = DEST / "adt-memory-89ce9fe0.json"
HARDWARE_SHA = "60e73441bd8d06827ce4561bee9f4d76c38fb0d17ebe23728a76f2a76a0b4af1"
PIN = "fa07057bf34f33af1ec26681ad0c87c13e5aaa548a300740eddb0e92876e5f95"
MANIFEST_FILES = [
    "chenfeng-m1/NativeUfs/UfsAccessFlags.h",
    "chenfeng-m1/NativeUfs/NativeUfs.cpp",
    "chenfeng-m1/NativeUfs/RootCommands.h",
    "chenfeng-m1/NativeUfs/RootQueue.h",
    "chenfeng-m1/NativeUfs/SmmuTakeover.h",
    "chenfeng-m1/NativeUfs/tests/RootCommandsBridge.cpp",
    "chenfeng-m1/NativeUfs/tests/RootCommandsArm64.cpp",
    "chenfeng-m1/NativeUfs/tests/RootWindowRead.cpp",
    "chenfeng-m1/NativeUfs/tests/check_arm64_root_commands.py",
    "chenfeng-m1/NativeUfs/tests/check_qemu_root_commands.py",
    "chenfeng-m1/NativeUfs/tests/check_root_path_host.py",
    "chenfeng-m1/NativeUfs/tests/root_path_fixture.py",
    "chenfeng-m1/NativeUfs/tests/run_linux_regression.py",
    "ios27/check_iphone.py",
    "ios27/check_sm8635.py",
    "ios27/check_adt_memory.py",
    "ios27/check_ci_identity.py",
    "ios27/derive_prelink_policy.py",
    "ios27/check_fileset.py",
    "ios27/check_loader_header.py",
    "ios27/check_loader_layout.py",
    "ios27/refresh_hardware_reference.py",
    "ios27/test_strict_identity.py",
    "ios27/test_loader_parsers.py",
    "ios27/test_derive_prelink_policy.py",
    "diagnostics/p08/check.sh",
    "diagnostics/p08/60801.patch",
    "diagnostics/p08/60801.sha256",
    "diagnostics/p08/host_replay.c",
    "diagnostics/p09a/check.py",
    "diagnostics/p09a/gate.c",
    "diagnostics/p09a/REPORT.md",
    "diagnostics/p09b/pack.py",
    "diagnostics/p09b/REPORT.md",
    "diagnostics/p09b/layout_check.py",
    "diagnostics/p09b/layout_host.c",
    "diagnostics/p09b/LAYOUT.md",
    "diagnostics/p09b/traceability_check.py",
    "diagnostics/p09b/rollback_sim.py",
    "diagnostics/p09b/ROLLBACK.md",
    "diagnostics/p09b/QEMU-REGRESSION.md",
    "diagnostics/p09b/preflight_p09c.py",
    "diagnostics/p09b/PREFLIGHT-P09C.md",
    "scripts/rollback-vendor-boot.py",
    "device-repos/UniXNU-chenfeng27/scripts/prelink-logged.py",
]


def require(ok, label):
    if not ok:
        raise ValueError(label)


def digest_bytes(data):
    return hashlib.sha256(data).hexdigest()


def digest(path):
    return digest_bytes(Path(path).read_bytes())


def run(args, *, cwd=W, env=None, timeout=600, check=True):
    done = subprocess.run([str(a) for a in args], cwd=cwd, env=env, timeout=timeout,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if check and done.returncode != 0:
        raise RuntimeError(f"{' '.join(str(a) for a in args)} failed ({done.returncode}): "
                           f"{(done.stderr or done.stdout)[-1500:]}")
    return done


def git(repo, *args, check=True):
    return run(["git", "-C", repo, *args], check=check)


def sha_or_none(path):
    p = Path(path)
    return digest(p) if p.is_file() else None


def capture_toolchain():
    result = {}
    for name, args in {
        "python": [sys.executable, "--version"],
        "gcc": ["gcc", "--version"],
        "g++": ["g++", "--version"],
        "git": ["git", "--version"],
        "dtc": ["dtc", "--version"],
        "clang": ["clang", "--version"],
        "bash": ["bash", "--version"],
    }.items():
        done = run(args, check=False, timeout=30)
        text = (done.stdout or done.stderr).strip().splitlines()
        result[name] = {"argv": args, "rc": done.returncode,
                        "first_lines": text[:2]}
    return result


def capture_repos():
    repos = {}
    main_rev = git(W, "rev-parse", "HEAD").stdout.strip()
    status = git(W, "status", "--porcelain").stdout
    diff = git(W, "diff").stdout
    changed = git(W, "diff", "--name-only").stdout.splitlines()
    untracked = [line[3:] for line in status.splitlines() if line.startswith("?? ")]
    repos["main"] = {
        "head": main_rev,
        "status_porcelain": status.splitlines(),
        "diff_sha256": digest_bytes(diff.encode()),
        "diff_stat": git(W, "diff", "--stat").stdout.strip(),
        "changed_tracked": [
            {"path": name, "sha256": sha_or_none(W / name)} for name in changed
        ],
        "untracked": untracked,
    }
    for label, repo in (("UniXNU-chenfeng27", DEVICE), ("UniXNU-sm8635-common", SOC),
                        ("UniXNU-chenfeng27-probe", PROBE)):
        st = git(repo, "status", "--porcelain").stdout
        diff_text = git(repo, "diff").stdout
        repos[label] = {
            "head": git(repo, "rev-parse", "HEAD").stdout.strip(),
            "status_porcelain": st.splitlines(),
            "diff_sha256": digest_bytes(diff_text.encode()),
            "changed_tracked": [
                {"path": line, "sha256": sha_or_none(repo / line)}
                for line in git(repo, "diff", "--name-only").stdout.splitlines()
            ],
        }
    for label, repo in (
        ("UniXNU-fork", FORK),
        ("UniXNU", Path.home() / "UniXNU"),
        ("xnu", Path.home() / "chenfeng-local/ios27/xnu"),
        ("mu-silicium", Path.home() / "mu-silicium"),
    ):
        if not (repo / ".git").exists():
            repos[label] = {"path": str(repo), "present": False}
            continue
        st = git(repo, "status", "--porcelain", check=False).stdout
        repos[label] = {
            "path": str(repo), "present": True,
            "head": git(repo, "rev-parse", "HEAD", check=False).stdout.strip(),
            "status_count": len(st.splitlines()),
            "status_porcelain": st.splitlines()[:60],
        }
    return repos, diff


def main():
    require(len(sys.argv) == 1, "no arguments expected")
    os.environ["TZ"] = "UTC"
    report = {"schema": "p09b-traceability-v1", "script": "diagnostics/p09b/traceability_check.py",
              "script_sha256": digest(Path(__file__))}
    out = Path(tempfile.mkdtemp(prefix="p09b-trace-", dir=W / "out"))
    tmp = Path(tempfile.mkdtemp(prefix="p09b-trace-work-"))
    try:
        report["toolchain"] = capture_toolchain()
        repos, main_diff = capture_repos()
        report["repositories"] = repos
        (out / "tracked-changes.diff").write_text(main_diff, encoding="utf-8", newline="")
        device_diff = git(DEVICE, "diff").stdout
        (out / "chenfeng27-changes.diff").write_text(device_diff, encoding="utf-8", newline="")

        # 1) Strict identity positive in a fresh process and isolated destination.
        env = dict(os.environ, PYTHONPATH=str(IOS))
        dest = tmp / "strict"
        identity_code = (
            "from pathlib import Path\n"
            "import sys\n"
            "import check_iphone as i\n"
            "i.main(destination=Path(sys.argv[1]))\n"
        )
        done = run([sys.executable, "-B", "-c", identity_code, dest], env=env)
        strict_report = json.loads((dest / "report.json").read_text())
        require(strict_report["strict_profile_passed"] is True, "strict profile not passed")
        require(strict_report["prelink_verified"] is False, "prelink_verified must stay false")
        require(strict_report["kernel_built"] is False, "kernel_built must stay false")
        require(strict_report["identity_negative_tests"] == 10, "identity negative count")
        require(strict_report["unixnu"] == repos["UniXNU-fork"]["head"], "unixnu revision")
        require(strict_report["planned_patch_count"] == 81, "patch count")
        require(strict_report["kernelcache_sha256"] == PIN, "kernelcache pin")
        require(digest(dest / "hardware.dtb") == HARDWARE_SHA, "fresh hardware.dtb differs")
        require((dest / "hardware.dtb").read_bytes() == (DEST / "hardware.dtb").read_bytes(),
                "template hardware.dtb changed")
        require((dest / "resolved.config").read_bytes() ==
                (DEST / "resolved.config").read_bytes(), "resolved.config changed")
        report["strict_identity"] = {
            "rc": done.returncode,
            "report": strict_report,
            "report_sha256": digest(dest / "report.json"),
            "hardware_dtb_sha256": digest(dest / "hardware.dtb"),
            "resolved_config_sha256": digest(dest / "resolved.config"),
            "matches_reference_hardware_and_config": True,
        }
        print("strict identity: PASS (positive, 10 mutations rejected)", flush=True)

        # 2) Strict identity negative unit tests.
        neg = run([sys.executable, "-B", "-m", "unittest", "discover", "-s", "ios27",
                   "-p", "test_strict_identity.py"], env=env)
        report["strict_identity_negative_tests"] = {
            "rc": neg.returncode,
            "summary": [line for line in neg.stderr.splitlines() if line.startswith("Ran ")],
        }

        # 3) ADT/memory audit (writes the formal adt-memory.json output).
        adt = run([sys.executable, "-B", str(IOS / "check_adt_memory.py")], env=env)
        adt_memory = json.loads((DEST / "adt-memory.json").read_text())
        require(adt_memory["strict_profile_passed"] is True, "ADT audit strict flag")
        require(adt_memory["boot_ready"] is False, "boot_ready must stay false")
        require(adt_memory["unixnu"] == repos["UniXNU-fork"]["head"], "ADT audit unixnu")
        require(adt_memory["current_patch_count"] == 81, "ADT audit patch count")
        require(adt_memory["baseline_adt_generated"] is True, "baseline ADT not generated")
        require(adt_memory["memory_nodes"] == ["memory@8c0000000"], "memory node")
        report["adt_audit"] = {
            "rc": adt.returncode,
            "adt_memory_sha256": digest(DEST / "adt-memory.json"),
            "fields": {key: adt_memory.get(key) for key in (
                "profile", "xnu", "unixnu", "hardware_sha256", "current_patch_count",
                "previous_patch_count", "strict_profile_passed", "boot_ready",
                "baseline_adt_generated", "memory_nodes", "reference_unixnu")},
            "prelink_settings": adt_memory["prelink_settings"],
        }
        print("ADT audit: PASS (strict profile, patch count 81, memory node present)", flush=True)

        # 4) Prelink policy/tool check and historical CI identity audit.
        policy = run([sys.executable, "-B", str(IOS / "derive_prelink_policy.py"), SAMPLE_LOG],
                     env=env)
        require("policy matches the record" in policy.stdout, "prelink policy mismatch")
        ci = run([sys.executable, "-B", str(IOS / "check_ci_identity.py")], env=env, check=False)
        require(ci.returncode == 1, f"historical CI log audit exit {ci.returncode}")
        ci_json = json.loads(ci.stdout)
        require(ci_json["policy_matches"] is True, "policy_matches false")
        require(ci_json["log_matches_target"] is False, "historical log unexpectedly matches")
        report["prelink"] = {
            "sample_log": str(SAMPLE_LOG.relative_to(W)),
            "sample_log_sha256": digest(SAMPLE_LOG),
            "derive_rc": policy.returncode,
            "derive_stdout": policy.stdout.strip().splitlines()[:4],
            "ci_identity_rc": ci.returncode,
            "ci_identity": ci_json,
            "ci_identity_json_sha256": digest(DEST / "ci-identity.json"),
        }
        print("prelink policy/tool: PASS (sample matches; historical CI log still rejected)",
              flush=True)

        # 5) Unit test suite.
        unit = run([sys.executable, "-B", "-m", "unittest", "discover", "-s", "ios27",
                    "-p", "test_*.py"], env=env)
        summary = [line for line in unit.stderr.splitlines()
                   if line.startswith("Ran ") or line.strip() == "OK"]
        require(any("OK" == line.strip() for line in unit.stderr.splitlines()), "unit tests")
        report["unit_tests"] = {"rc": unit.returncode, "summary": summary}
        print("ios27 unit tests: " + " | ".join(summary), flush=True)

        # 6) P0-9B.1 layout report (existing verified artifact).
        require(LAYOUT_REPORT.is_file(), f"missing layout report {LAYOUT_REPORT}")
        layout = json.loads(LAYOUT_REPORT.read_text())
        require(layout["summary"]["all_cases_passed"] is True, "layout report not passed")
        report["p09b_layout"] = {
            "report": str(LAYOUT_REPORT.relative_to(W)),
            "sha256": digest(LAYOUT_REPORT),
            "summary": layout["summary"],
        }

        # 7) Old vs new baseline comparison (old reference retained for audit).
        require(OLD_REPORT.is_file() and OLD_ADT.is_file(), "preserved old baseline missing")
        old_report = json.loads(OLD_REPORT.read_text())
        old_adt = json.loads(OLD_ADT.read_text())
        new_report = json.loads((DEST / "report.json").read_text())
        fork_files = git(FORK, "diff", "--name-only", OLD_FORK, FORK_PIN).stdout.splitlines()
        fork_log = git(FORK, "log", "--oneline", f"{OLD_FORK}..{FORK_PIN}").stdout.splitlines()
        report["baseline_update"] = {
            "old_report": {"file": str(OLD_REPORT.relative_to(W)),
                           "sha256": digest(OLD_REPORT),
                           "unixnu": old_report.get("unixnu"),
                           "planned_patch_count": old_report.get("planned_patch_count"),
                           "identity_negative_tests": old_report.get("identity_negative_tests"),
                           "strict_profile_passed": old_report.get("strict_profile_passed")},
            "new_report": {"file": str((DEST / "report.json").relative_to(W)),
                           "sha256": digest(DEST / "report.json"),
                           "unixnu": new_report.get("unixnu"),
                           "planned_patch_count": new_report.get("planned_patch_count"),
                           "identity_negative_tests": new_report.get("identity_negative_tests"),
                           "strict_profile_passed": new_report.get("strict_profile_passed")},
            "old_adt_memory": {"file": str(OLD_ADT.relative_to(W)),
                               "sha256": digest(OLD_ADT),
                               "unixnu": old_adt.get("unixnu"),
                               "current_patch_count": old_adt.get("current_patch_count"),
                               "strict_profile_passed": old_adt.get("strict_profile_passed")},
            "fork_diff": {"from": OLD_FORK, "to": FORK_PIN,
                          "commits": fork_log, "files": fork_files},
            "hardware_dtb": {"reference_sha256": digest(DEST / "hardware.dtb"),
                             "unchanged_from_reference": True},
            "resolved_config_sha256": digest(DEST / "resolved.config"),
            "ci_identity_sha256": digest(DEST / "ci-identity.json"),
        }

        # 8) Minimal handoff manifest: every required new/changed source is present and hashed.
        manifest = []
        for rel in MANIFEST_FILES:
            path = W / rel
            require(path.is_file(), f"missing handoff source {rel}")
            manifest.append({"path": rel, "sha256": digest(path), "bytes": path.stat().st_size})
        report["handoff_manifest"] = manifest
        report["outputs"] = {
            "tracked_changes_diff_sha256": digest(out / "tracked-changes.diff"),
            "chenfeng27_changes_diff_sha256": digest(out / "chenfeng27-changes.diff"),
        }
        report["summary"] = {
            "all_checks_passed": True,
            "strict_identity_passed": True,
            "adt_baseline_updated": True,
            "prelink_policy_matched": True,
            "historical_ci_log_rejected": True,
            "device_tested": False,
            "prelink_verified": False,
            "kernel_built": False,
            "boot_ready": False,
            "note": "严格身份与 ADT 基线已按当前已核对版本分开修复；旧参考保存在 "
                    "report-89ce9fe0.json / adt-memory-89ce9fe0.json。未构建目标内核、未验证预链接、"
                    "未操作手机。",
        }
        (out / "report.json").write_text(json.dumps(report, indent=2) + "\n")
        print("PASS", out)
        print("manifest files:", len(manifest),
              "tracked changes:", len(repos["main"]["changed_tracked"]),
              "untracked:", len(repos["main"]["untracked"]))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    main()
