#!/usr/bin/env python3
"""Single-slot rollback for vendor_boot_a only. Offline preview by default.

Targets (each bound to its complete SHA-256 and size):
  pre-experiment  last recorded content of vendor_boot_a before the P0-9C candidate:
                  out/vendor_boot-chenfeng-p07-fat96.img (P0-7 flash, build-logs/p0-7/device-*.log)
                  sha256 2cb62ec6708dbcdafeb48e287eff9cd077ee3ed8e7db27d4427f82eee983db11
  stock           factory vendor_boot from the restore kit:
                  C:\\cf\\restore\\vendor_boot-stock.img
                  sha256 0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab

Safety contract:
  * Without --commit nothing is sent to fastboot; only local arguments/image are checked and the
    plan is printed.
  * Only vendor_boot_a (slot a) is ever written. Slot b, misc, metadata, userdata, boot, erase,
    -w, reboot and temporary boot are never invoked; the script has no code path for them.
  * Before the single write it requires exactly one fastboot device whose serial equals --serial,
    product == chenfeng, current-slot == a, is-userspace == no, and partition-size:vendor_boot_a
    == 0x6000000. Any failure stops immediately before the next command.
  * The flash output must report OKAY for Writing 'vendor_boot_a'. No reboot is performed.

Exit codes: 0 ok/preview, 2 usage, 3 local image mismatch, 4 device selection,
5 device identity/state mismatch, 6 slot mismatch, 7 fastboot command failure, 8 timeout.
"""
import argparse
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

REPO = Path(__file__).resolve().parents[1]
SLOT = "a"
PARTITION = "vendor_boot_a"
PRODUCT = "chenfeng"
PARTITION_SIZE = 0x6000000  # 96 MiB, as recorded in build-logs/p0-7/device-*.log
TARGETS = {
    "pre-experiment": {
        "label": "回到实验前状态（P0-7 A 槽测试镜像）",
        "image": REPO / "out/vendor_boot-chenfeng-p07-fat96.img",
        "sha256": "2cb62ec6708dbcdafeb48e287eff9cd077ee3ed8e7db27d4427f82eee983db11",
        "size": 100663296,
        "source": "build-logs/p0-7/device-20261214-091642.log:17 last flash vendor_boot_a; "
                  "manifest build-logs/p0-7/manifest.json",
    },
    "stock": {
        "label": "恢复原厂 vendor_boot",
        "image": Path(r"C:\cf\restore\vendor_boot-stock.img") if os.name == "nt"
                 else Path("/mnt/c/cf/restore/vendor_boot-stock.img"),
        "sha256": "0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab",
        "size": 100663296,
        "source": "C:\\cf\\restore\\vendor_boot-stock.img (out/restore/vendor_boot-stock.img "
                  "is the same image in the workspace)",
    },
}
EXIT = {"ok": 0, "usage": 2, "image": 3, "device": 4, "identity": 5, "slot": 6,
        "command": 7, "timeout": 8}


class Stop(Exception):
    def __init__(self, code, message, detail=None):
        super().__init__(message)
        self.code = code
        self.message = message
        self.detail = detail or {}


def sha256_file(path):
    digest = hashlib.sha256()
    with Path(path).open("rb") as handle:
        while True:
            chunk = handle.read(4 << 20)
            if not chunk:
                break
            digest.update(chunk)
    return digest.hexdigest()


def check_local(target):
    spec = TARGETS[target]
    path = Path(spec["image"])
    if not path.is_file():
        raise Stop(EXIT["image"], f"回退目标镜像不存在：{path}")
    size = path.stat().st_size
    if size != spec["size"]:
        raise Stop(EXIT["image"], f"镜像大小不符：{path} 为 {size}，期望 {spec['size']}")
    with path.open("rb") as handle:
        header = handle.read(16)
    if header[:8] != b"VNDRBOOT" or int.from_bytes(header[8:12], "little") != 4:
        raise Stop(EXIT["image"], f"不是 vendor_boot v4 镜像：{path}")
    actual = sha256_file(path)
    if actual != spec["sha256"]:
        raise Stop(EXIT["image"],
                   f"镜像 SHA-256 不符：{path} 为 {actual}，期望 {spec['sha256']}")
    return path, size, actual


class Session:
    def __init__(self, fastboot, serial, timeout, log_path=None):
        self.exe = str(fastboot)
        self.serial = serial
        self.timeout = timeout
        self.lines = []
        self.log_path = log_path

    def log(self, text):
        self.lines.append(text)
        print(text, flush=True)

    def _run(self, argv):
        self.log("$ " + " ".join(str(a) for a in argv))
        try:
            done = subprocess.run([str(a) for a in argv], stdout=subprocess.PIPE,
                                  stderr=subprocess.PIPE, text=True, timeout=self.timeout)
            output = (done.stdout or "") + (done.stderr or "")
        except subprocess.TimeoutExpired as error:
            partial = (error.stdout or "") + (error.stderr or "")
            if isinstance(partial, bytes):
                partial = partial.decode("utf-8", "replace")
            self.log(partial.rstrip())
            self.log(f"[timeout after {self.timeout}s]")
            raise Stop(EXIT["timeout"], f"fastboot 命令超时（{self.timeout}s）：{' '.join(argv)}")
        except OSError as error:
            raise Stop(EXIT["command"], f"无法执行 fastboot：{error}")
        if output.strip():
            self.log(output.rstrip())
        self.log(f"[exit={done.returncode}]")
        return done.returncode, output

    def tool(self, *args):
        return self._run([self.exe, *args])

    def fb(self, *args):
        return self._run([self.exe, "-s", self.serial, *args])

    def finish(self, code, message):
        if self.log_path:
            self.log_path.parent.mkdir(parents=True, exist_ok=True)
            self.log_path.write_text("\n".join(self.lines) + "\n" + message + "\n", encoding="utf-8")
        print(message, flush=True)
        return code


def parse_value(output, name):
    match = re.search(rf"(?m)^{re.escape(name)}:\s*(\S+)\s*$", output.replace("\r", ""))
    return match.group(1) if match else None


def discover(session):
    code, output = session.tool("devices")
    if code != 0:
        raise Stop(EXIT["command"], f"fastboot devices 失败（exit {code}）")
    lines = [line.strip() for line in output.replace("\r", "").splitlines() if line.strip()]
    devices = [line.split() for line in lines if len(line.split()) >= 2 and line.split()[1] == "fastboot"]
    if len(devices) == 0:
        raise Stop(EXIT["device"], "未发现 fastboot 设备；请先手动进入 bootloader，脚本不会重启或探测 Android")
    if len(devices) != 1:
        raise Stop(EXIT["device"], f"发现 {len(devices)} 个 fastboot 设备；只允许唯一设备，拒绝继续")
    actual_serial = devices[0][0]
    if actual_serial != session.serial:
        raise Stop(EXIT["device"], f"设备序列号不符：检测到 {actual_serial}，期望 {session.serial}")
    session.log(f"[device] serial={actual_serial} mode=fastboot")


def preflight(session):
    code, output = session.fb("getvar", "product")
    if code != 0:
        raise Stop(EXIT["command"], f"读取 product 失败（exit {code}）")
    product = parse_value(output, "product")
    if product != PRODUCT:
        raise Stop(EXIT["identity"], f"机型不符：product={product!r}，期望 {PRODUCT!r}；拒绝写入")

    code, output = session.fb("getvar", "current-slot")
    if code != 0:
        raise Stop(EXIT["command"], f"读取 current-slot 失败（exit {code}）")
    slot = parse_value(output, "current-slot")
    if slot != SLOT:
        raise Stop(EXIT["slot"], f"槽位不符：current-slot={slot!r}，本工具只允许回退到 slot a；拒绝写入")

    code, output = session.fb("getvar", "is-userspace")
    if code != 0:
        raise Stop(EXIT["command"], f"读取 is-userspace 失败（exit {code}）")
    userspace = parse_value(output, "is-userspace")
    if userspace != "no":
        raise Stop(EXIT["identity"], f"设备不在 bootloader fastboot：is-userspace={userspace!r}")

    code, output = session.fb("getvar", f"partition-size:{PARTITION}")
    if code != 0:
        raise Stop(EXIT["command"], f"读取 {PARTITION} 分区大小失败（exit {code}）")
    raw = parse_value(output, f"partition-size:{PARTITION}")
    try:
        part_size = int(raw, 16) if raw and raw.lower().startswith("0x") else int(raw or "", 0)
    except ValueError:
        part_size = None
    if part_size != PARTITION_SIZE:
        raise Stop(EXIT["identity"],
                   f"{PARTITION} 分区大小异常：{raw!r}，期望 {hex(PARTITION_SIZE)}；拒绝写入")


def rollback(args):
    spec = TARGETS[args.target]
    if args.slot != SLOT:
        raise Stop(EXIT["usage"], f"只允许 --slot a（vendor_boot_a）；拒绝 --slot {args.slot}")
    if not args.serial or args.serial.strip() != args.serial or any(c.isspace() for c in args.serial):
        raise Stop(EXIT["usage"], "--serial 必须是非空且不含空白的显式序列号")
    image, size, sha = check_local(args.target)
    print(f"目标：{spec['label']}", flush=True)
    print(f"来源：{spec['source']}", flush=True)
    print(f"镜像：{image}  bytes={size}  sha256={sha}", flush=True)
    print(f"唯一写入：{PARTITION}（slot {SLOT}）；不写 B 槽、misc、metadata、userdata，不重启，不临时引导",
          flush=True)
    if not args.commit:
        print("预览模式：未向 fastboot 发送任何命令。确认以上内容后加 --commit 才会执行唯一写入。",
              flush=True)
        return EXIT["ok"]

    fastboot = args.fastboot or (shutil.which("fastboot") or r"C:\cf\platform-tools\fastboot.exe")
    session = Session(fastboot, args.serial, args.timeout, args.log)
    try:
        discover(session)
        preflight(session)
        session.log(f"[plan] flash {PARTITION} <- {image} sha256={sha}")
        code, output = session.fb("flash", PARTITION, str(image))
        if code != 0:
            raise Stop(EXIT["command"], f"写入 {PARTITION} 失败（exit {code}）；已停止")
        if not re.search(r"Writing 'vendor_boot_a'\s+OKAY", output):
            raise Stop(EXIT["command"], "fastboot 未确认 Writing 'vendor_boot_a' OKAY；按失败处理")
        return session.finish(EXIT["ok"],
                              f"完成：{PARTITION} 已写入 {sha}；未重启设备，请手动重启或继续停留在 bootloader。")
    except Stop as stop:
        if session.log_path:
            session.log_path.parent.mkdir(parents=True, exist_ok=True)
            session.log_path.write_text("\n".join(session.lines) + "\n" + stop.message + "\n",
                                        encoding="utf-8")
        print(f"停止：{stop.message}", file=sys.stderr, flush=True)
        return stop.code


def main(argv=None):
    parser = argparse.ArgumentParser(
        description="仅 vendor_boot_a 的离线预览/显式单槽回退；默认不发任何设备命令。")
    parser.add_argument("--target", required=True, choices=sorted(TARGETS))
    parser.add_argument("--serial", required=True, help="显式 fastboot 序列号")
    parser.add_argument("--slot", default=SLOT, help="只接受 a；其他值直接拒绝")
    parser.add_argument("--image", type=Path, default=None,
                        help="可选路径；内容仍必须匹配所选目标的完整 SHA-256")
    parser.add_argument("--fastboot", default=None, help="fastboot 可执行文件路径")
    parser.add_argument("--commit", action="store_true", help="真正执行唯一一次写入；缺省仅预览")
    parser.add_argument("--timeout", type=float, default=120.0, help="每条 fastboot 命令超时秒数")
    parser.add_argument("--log", type=Path, default=None, help="保存完整输出与退出码")
    args = parser.parse_args(argv)
    if args.image is not None:
        TARGETS[args.target] = dict(TARGETS[args.target], image=args.image)
    if not args.timeout > 0:
        print("停止：--timeout 必须为正数", file=sys.stderr)
        return EXIT["usage"]
    try:
        return rollback(args)
    except Stop as stop:
        print(f"停止：{stop.message}", file=sys.stderr)
        return stop.code


if __name__ == "__main__":
    sys.exit(main())
