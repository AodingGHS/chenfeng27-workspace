"""Offline simulation for the single-slot vendor_boot_a rollback tool (no real device).

A fake fastboot executable records every invocation and returns scripted results, so every
success and failure path of scripts/rollback-vendor-boot.py is exercised without adb/fastboot
touching a phone. Run from the workspace root under WSL:

    python3 -B diagnostics/p09b/rollback_sim.py
"""
import hashlib
import json
import os
from pathlib import Path
import stat
import struct
import subprocess
import sys
import tempfile

D = Path(__file__).resolve().parent
W = D.parents[1]
ROLLBACK = W / "scripts/rollback-vendor-boot.py"
PREEXPERIMENT = W / "out/vendor_boot-chenfeng-p07-fat96.img"
STOCK_CANDIDATES = [Path("/mnt/c/cf/restore/vendor_boot-stock.img"),
                    W / "out/restore/vendor_boot-stock.img"]
PREEXPERIMENT_SHA = "2cb62ec6708dbcdafeb48e287eff9cd077ee3ed8e7db27d4427f82eee983db11"
STOCK_SHA = "0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab"
SIZE = 100663296
SERIAL = "SERIAL123"
FORBIDDEN_TOKENS = {"vendor_boot_b", "misc", "metadata", "userdata", "erase", "-w", "reboot",
                    "boot", "set-active", "--set-active", "format", "flashall", "update"}

FAKE_FASTBOOT = r'''#!/usr/bin/env python3
import json, os, sys, time
scenario = json.loads(open(os.environ["FAKE_FASTBOOT_SCENARIO"], encoding="utf-8").read())
args = sys.argv[1:]
with open(os.environ["FAKE_FASTBOOT_LOG"], "a", encoding="utf-8") as log:
    log.write(json.dumps(args) + "\n")
key = " ".join(args)
if len(args) >= 3 and args[0] == "-s":
    key = " ".join(args[2:])
if key == "devices":
    entry = scenario.get("devices", {})
else:
    commands = scenario.get("commands", {})
    entry = commands.get(key) or commands.get(" ".join(args[2:4])) or {}
delay = float(entry.get("delay", 0))
if delay:
    time.sleep(delay)
sys.stdout.write(entry.get("stdout", ""))
sys.stdout.flush()
sys.stderr.write(entry.get("stderr", ""))
sys.stderr.flush()
sys.exit(int(entry.get("rc", 0)))
'''


def require(ok, label):
    if not ok:
        raise ValueError(label)


def digest(path):
    h = hashlib.sha256()
    with Path(path).open("rb") as f:
        for chunk in iter(lambda: f.read(4 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def getvar(name, value):
    return {"rc": 0, "stdout": "", "stderr": f"{name}: {value}\nFinished. Total time: 0.004s\n"}


def base_scenario():
    return {
        "devices": {"rc": 0, "stdout": f"{SERIAL}\tfastboot\n", "stderr": ""},
        "commands": {
            "getvar product": getvar("product", "chenfeng"),
            "getvar current-slot": getvar("current-slot", "a"),
            "getvar is-userspace": getvar("is-userspace", "no"),
            "getvar partition-size:vendor_boot_a": getvar(
                "partition-size:vendor_boot_a", " 0x6000000"),
            "flash vendor_boot_a": {
                "rc": 0,
                "stdout": "Sending 'vendor_boot_a' (98304 KB) OKAY [  2.344s]\n"
                          "Writing 'vendor_boot_a' OKAY [  0.029s]\n"
                          "Finished. Total time: 2.403s\n",
                "stderr": "",
            },
        },
    }


def scenario_with(mutator):
    s = base_scenario()
    mutator(s)
    return s


def parse_log(path):
    if not path.is_file():
        return []
    return [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line]


def check_commands(name, args_list, allowed_flash_image=None):
    """Every invocation must be read-only getvar/devices or the single allowed flash."""
    keys = []
    for args in args_list:
        require(args and args[0] == "-s" and len(args) >= 4 or args == ["devices"],
                f"{name}: unexpected fastboot arguments {args}")
        for token in args:
            require(token not in FORBIDDEN_TOKENS, f"{name}: forbidden token {token!r} in {args}")
        if args[0] == "-s":
            require(args[1] == SERIAL, f"{name}: wrong serial in {args}")
            key = " ".join(args[2:])
        else:
            key = "devices"
        if key.startswith("flash "):
            require(key == f"flash vendor_boot_a {allowed_flash_image}",
                    f"{name}: unexpected flash command {args}")
        elif key.startswith("getvar "):
            require(key in {"getvar product", "getvar current-slot", "getvar is-userspace",
                            "getvar partition-size:vendor_boot_a"},
                    f"{name}: unexpected getvar {args}")
        else:
            require(key == "devices", f"{name}: unexpected command {args}")
        keys.append(key)
    return keys


def main():
    require(len(sys.argv) == 1, "no arguments expected")
    require(ROLLBACK.is_file(), "rollback script missing")
    require(PREEXPERIMENT.is_file() and digest(PREEXPERIMENT) == PREEXPERIMENT_SHA,
            "pre-experiment target image missing or changed")
    stock = next((p for p in STOCK_CANDIDATES if p.is_file() and digest(p) == STOCK_SHA), None)
    require(stock is not None, "stock target image missing or changed")

    out = Path(tempfile.mkdtemp(prefix="p09b-rollback-", dir=W / "out"))
    results = []
    with tempfile.TemporaryDirectory() as temp:
        tmp = Path(temp)
        fake = tmp / "fake-fastboot.py"
        fake.write_text(FAKE_FASTBOOT, encoding="utf-8")
        fake.chmod(fake.stat().st_mode | stat.S_IEXEC)
        scenario_file = tmp / "scenario.json"
        log_file = tmp / "fastboot.log"

        # Synthetic bad images (only local validation, never sent anywhere).
        missing = tmp / "missing.img"
        tiny = tmp / "tiny.img"
        tiny.write_bytes(b"VNDRBOOT" + bytes(8))
        bad_magic = tmp / "bad-magic.img"
        with bad_magic.open("wb") as f:
            f.truncate(SIZE)
            f.seek(0)
            f.write(b"NOTVNDR" + struct.pack("<II", 4, 4096) + bytes(8))
        wrong_hash = tmp / "wrong-hash.img"
        with wrong_hash.open("wb") as f:
            f.truncate(SIZE)
            f.seek(0)
            f.write(b"VNDRBOOT" + struct.pack("<II", 4, 4096) + bytes(8))

        def run(name, *, target, image, expected_rc, scenario=None, commit=False,
                slot="a", timeout="30", extra=(), expect_commands=None,
                expect_flash=False, log_to_file=False):
            scenario_file.write_text(json.dumps(scenario or base_scenario()), encoding="utf-8")
            if log_file.exists():
                log_file.unlink()
            args = [sys.executable, "-B", str(ROLLBACK), "--target", target, "--serial", SERIAL,
                    "--slot", slot, "--fastboot", str(fake), "--image", str(image),
                    "--timeout", timeout]
            if commit:
                args.append("--commit")
            device_log = tmp / f"{name}.device.log"
            if log_to_file:
                args += ["--log", str(device_log)]
            args += list(extra)
            env = dict(os.environ, FAKE_FASTBOOT_SCENARIO=str(scenario_file),
                       FAKE_FASTBOOT_LOG=str(log_file))
            done = subprocess.run(args, env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                  text=True, timeout=90)
            output = done.stdout + done.stderr
            invocations = parse_log(log_file)
            flash_image = str(image) if expect_flash else None
            keys = check_commands(name, invocations, flash_image)
            require(done.returncode == expected_rc,
                    f"{name}: expected rc {expected_rc}, got {done.returncode}: {output[-400:]}")
            if expect_commands is not None:
                require(keys == expect_commands,
                        f"{name}: expected commands {expect_commands}, got {keys}")
            if not expect_flash:
                require(not any(k.startswith("flash ") for k in keys),
                        f"{name}: flash happened on a rejected path")
            else:
                require(sum(k.startswith("flash ") for k in keys) == 1,
                        f"{name}: expected exactly one flash, got {keys}")
            if not commit:
                require(invocations == [], f"{name}: preview touched fastboot: {keys}")
            if log_to_file:
                require(device_log.is_file() and "exit=" in device_log.read_text(encoding="utf-8"),
                        f"{name}: complete device log not saved")
            results.append({
                "name": name, "expected_rc": expected_rc, "rc": done.returncode,
                "target": target, "image": str(image), "commands": keys,
                "fastboot_invocations": len(invocations),
                "flash_performed": any(k.startswith("flash ") for k in keys),
                "device_log_saved": bool(log_to_file),
                "summary": (" | ".join(line for line in output.splitlines()
                                       if line.startswith(("目标：", "来源：", "镜像：", "预览模式",
                                                           "完成：", "停止："))))[:400],
            })
            print(f"PASS {name}: rc={done.returncode} commands={keys}", flush=True)

        # Preview / local image checks: zero fastboot invocations, zero writes.
        run("preview_pre_experiment", target="pre-experiment", image=PREEXPERIMENT,
            expected_rc=0, expect_commands=[])
        run("preview_stock", target="stock", image=stock, expected_rc=0, expect_commands=[])
        run("slot_b_rejected", target="pre-experiment", image=PREEXPERIMENT, expected_rc=2,
            commit=True, slot="b", expect_commands=[])
        run("image_missing", target="pre-experiment", image=missing, expected_rc=3,
            commit=True, expect_commands=[])
        run("image_wrong_size", target="pre-experiment", image=tiny, expected_rc=3,
            commit=True, expect_commands=[])
        run("image_bad_magic", target="pre-experiment", image=bad_magic, expected_rc=3,
            commit=True, expect_commands=[])
        run("image_wrong_hash", target="pre-experiment", image=wrong_hash, expected_rc=3,
            commit=True, expect_commands=[])
        run("image_wrong_target", target="stock", image=PREEXPERIMENT, expected_rc=3,
            commit=True, expect_commands=[])

        # Device selection failures: stop after devices, never write.
        run("zero_devices", target="pre-experiment", image=PREEXPERIMENT, expected_rc=4,
            commit=True, scenario=scenario_with(
                lambda s: s.__setitem__("devices", {"rc": 0, "stdout": "", "stderr": ""})),
            expect_commands=["devices"])
        run("multiple_devices", target="pre-experiment", image=PREEXPERIMENT, expected_rc=4,
            commit=True, scenario=scenario_with(
                lambda s: s.__setitem__("devices", {
                    "rc": 0, "stdout": f"{SERIAL}\tfastboot\nOTHER\tfastboot\n", "stderr": ""})),
            expect_commands=["devices"])
        run("wrong_serial", target="pre-experiment", image=PREEXPERIMENT, expected_rc=4,
            commit=True, scenario=scenario_with(
                lambda s: s.__setitem__("devices", {
                    "rc": 0, "stdout": "OTHER\tfastboot\n", "stderr": ""})),
            expect_commands=["devices"])
        run("devices_timeout", target="pre-experiment", image=PREEXPERIMENT, expected_rc=8,
            commit=True, timeout="0.5", scenario=scenario_with(
                lambda s: s.__setitem__("devices", {
                    "rc": 0, "stdout": f"{SERIAL}\tfastboot\n", "delay": 3})),
            expect_commands=["devices"])

        # Preflight identity/state failures: stop before flash.
        def mutate_cmd(key, **values):
            def apply(s):
                s["commands"][key] = dict(s["commands"][key], **values)
            return scenario_with(apply)

        run("product_mismatch", target="pre-experiment", image=PREEXPERIMENT, expected_rc=5,
            commit=True, scenario=mutate_cmd("getvar product", stderr="product: other\n"),
            expect_commands=["devices", "getvar product"])
        run("slot_mismatch", target="pre-experiment", image=PREEXPERIMENT, expected_rc=6,
            commit=True, scenario=mutate_cmd("getvar current-slot", stderr="current-slot: b\n"),
            expect_commands=["devices", "getvar product", "getvar current-slot"])
        run("userspace_fastbootd", target="pre-experiment", image=PREEXPERIMENT, expected_rc=5,
            commit=True, scenario=mutate_cmd("getvar is-userspace", stderr="is-userspace: yes\n"),
            expect_commands=["devices", "getvar product", "getvar current-slot",
                             "getvar is-userspace"])
        run("partition_size_mismatch", target="pre-experiment", image=PREEXPERIMENT,
            expected_rc=5, commit=True,
            scenario=mutate_cmd("getvar partition-size:vendor_boot_a",
                                stderr="partition-size:vendor_boot_a:  0x4000000\n"),
            expect_commands=["devices", "getvar product", "getvar current-slot",
                             "getvar is-userspace", "getvar partition-size:vendor_boot_a"])
        run("getvar_command_failure", target="pre-experiment", image=PREEXPERIMENT,
            expected_rc=7, commit=True,
            scenario=mutate_cmd("getvar product", rc=1, stderr="FAILED (remote: 'unknown')"),
            expect_commands=["devices", "getvar product"])
        run("getvar_timeout", target="pre-experiment", image=PREEXPERIMENT, expected_rc=8,
            commit=True, timeout="0.5",
            scenario=mutate_cmd("getvar current-slot", delay=3),
            expect_commands=["devices", "getvar product", "getvar current-slot"])

        # Flash failure paths: exactly one attempted write, no other/after commands.
        run("flash_failure", target="pre-experiment", image=PREEXPERIMENT, expected_rc=7,
            commit=True,
            scenario=mutate_cmd("flash vendor_boot_a", rc=1,
                                stdout="Sending 'vendor_boot_a' (98304 KB) OKAY\n"
                                       "Writing 'vendor_boot_a' FAILED (remote: 'error')\n"),
            expect_commands=["devices", "getvar product", "getvar current-slot",
                             "getvar is-userspace", "getvar partition-size:vendor_boot_a",
                             f"flash vendor_boot_a {PREEXPERIMENT}"],
            expect_flash=True)
        run("flash_missing_okay", target="pre-experiment", image=PREEXPERIMENT, expected_rc=7,
            commit=True,
            scenario=mutate_cmd("flash vendor_boot_a", rc=0,
                                stdout="Sending 'vendor_boot_a' (98304 KB) OKAY\nFinished.\n"),
            expect_commands=["devices", "getvar product", "getvar current-slot",
                             "getvar is-userspace", "getvar partition-size:vendor_boot_a",
                             f"flash vendor_boot_a {PREEXPERIMENT}"],
            expect_flash=True)

        # Success paths: exactly one flash to vendor_boot_a, no reboot, full log saved.
        success_commands = lambda image: ["devices", "getvar product", "getvar current-slot",
                                          "getvar is-userspace",
                                          "getvar partition-size:vendor_boot_a",
                                          f"flash vendor_boot_a {image}"]
        run("success_pre_experiment", target="pre-experiment", image=PREEXPERIMENT,
            expected_rc=0, commit=True, expect_commands=success_commands(PREEXPERIMENT),
            expect_flash=True, log_to_file=True)
        run("success_stock", target="stock", image=stock, expected_rc=0, commit=True,
            expect_commands=success_commands(stock), expect_flash=True, log_to_file=True)

    summary = {
        "all_cases_passed": True,
        "cases": len(results),
        "success_cases": sum(1 for r in results if r["expected_rc"] == 0 and r["flash_performed"]),
        "rejected_cases": sum(1 for r in results if r["expected_rc"] != 0),
        "preview_cases_without_fastboot": sum(1 for r in results if r["expected_rc"] == 0
                                              and not r["flash_performed"]),
        "forbidden_commands_observed": 0,
        "device_tested": False,
        "note": "全部用例使用假 fastboot 模拟；未连接真实手机、未执行任何真实 fastboot/adb 命令。",
    }
    report = {
        "schema": "p09b-rollback-sim-v1",
        "script": "diagnostics/p09b/rollback_sim.py",
        "script_sha256": digest(Path(__file__)),
        "rollback_script": "scripts/rollback-vendor-boot.py",
        "rollback_script_sha256": digest(ROLLBACK),
        "targets": {
            "pre-experiment": {"image": str(PREEXPERIMENT), "sha256": PREEXPERIMENT_SHA,
                               "size": SIZE},
            "stock": {"image": str(stock), "sha256": STOCK_SHA, "size": SIZE},
        },
        "assumptions": {
            "slot": "a", "partition": "vendor_boot_a", "product": "chenfeng",
            "partition_size": "0x6000000", "serial": SERIAL,
            "note": "pre-experiment 目标按 build-logs/p0-7/device-20261214-091642.log 的最后一次 "
                    "vendor_boot_a 写入确定；上机前仍须核对设备当前槽位与实际分区内容，"
                    "stock 目标来自 C:\\cf\\restore\\vendor_boot-stock.img。",
        },
        "cases": results,
        "summary": summary,
        "limits": "仅验证脚本逻辑、本地镜像校验、命令顺序与失败即停；未测试真实 fastboot 输出格式差异、"
                  "USB 断连、写入中断或设备端 AVB/槽位状态。P0-9C 仍需用户重新明确授权。",
    }
    (out / "report.json").write_text(json.dumps(report, indent=2) + "\n")
    print("PASS", out)
    print(f"cases={len(results)} success={summary['success_cases']} "
          f"rejected={summary['rejected_cases']} preview={summary['preview_cases_without_fastboot']}")


if __name__ == "__main__":
    main()
