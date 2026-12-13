#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/mobile-display-archive.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

python3 - <<'EOF'
import hashlib, json, pathlib, subprocess, os

tree = pathlib.Path.home() / "UniXNU/out/chenfeng/tree"
cpo = tree / "build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/iokit/DEVELOPMENT/IOPlatformExpert.cpo.json"
record = json.loads(cpo.read_text().strip().rstrip(","))
args = record["arguments"]
cwd = cpo.parent
src = tree / "drivers/GopFramebuffer/NativeMobileDisplay.cpp"
out_dir = tree / "build/gop-framebuffer"
out_dir.mkdir(parents=True, exist_ok=True)
obj = out_dir / "NativeMobileDisplay.o"

print("source exists:", src.is_file())
cmd, skip = [], False
for a in args:
    if skip:
        skip = False; continue
    if a == record["file"]:
        cmd.append(str(src))
    elif a == "-o":
        cmd.extend(["-o", str(obj)]); skip = True
    elif a.startswith("-fsanitize"):
        if a == "-fsanitize-ignorelist":
            skip = True
        continue
    else:
        cmd.append(a)
cmd = ["/usr/bin/clang-21"] + cmd[1:]

print("compiling ...", flush=True)
p = subprocess.run(cmd, capture_output=True, text=True, cwd=str(cwd))
if p.returncode != 0:
    print("rc", p.returncode)
    for line in (p.stderr or "").strip().splitlines()[-20:]:
        print("   ", line[:180])
    raise SystemExit(1)
print("object", obj.stat().st_size, "bytes")

arch = out_dir / "libGopFramebuffer.late.a"
if arch.exists():
    arch.unlink()
r = subprocess.run(["llvm-ar", "rcs", str(arch), str(obj)], capture_output=True, text=True)
print("ar rc", r.returncode, r.stderr[:200])
if r.returncode != 0:
    raise SystemExit(1)

report = {
    "archive": str(arch),
    "archive_sha256": hashlib.sha256(arch.read_bytes()).hexdigest(),
    "source_sha256": {
        "drivers/GopFramebuffer/NativeMobileDisplay.cpp":
            hashlib.sha256(src.read_bytes()).hexdigest(),
    },
    "compiler": "/usr/bin/clang-21",
    "note": "hand-built: the shipped recipes are stale for this revision and clang-24 crashes on the sources",
}
(out_dir / "build-report.json").write_text(json.dumps(report, indent=2) + "\n")
print("archive", arch, arch.stat().st_size, "bytes")
print("report  ", (out_dir / 'build-report.json'))
EOF

echo "== switch the defconfig to the mobile display, drop the crashing archive =="
DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV" <<'PYEOF'
import pathlib, sys
dev = pathlib.Path(sys.argv[1])
f = dev / "configs/chenfeng_defconfig"
s = f.read_text(encoding="utf-8")
s = s.replace("# CONFIG_XNU_NATIVE_MOBILE_DISPLAY is not set", "CONFIG_XNU_NATIVE_MOBILE_DISPLAY=y")
s = s.replace("CONFIG_XNU_NATIVE_LEGACY_DISPLAY=y", "# CONFIG_XNU_NATIVE_LEGACY_DISPLAY is not set")
if "CONFIG_XNU_NATIVE_MOBILE_DISPLAY" not in s:
    s += "CONFIG_XNU_NATIVE_MOBILE_DISPLAY=y\n"
f.write_text(s, encoding="utf-8")
print("defconfig updated")
b = dev / "board.toml"
t = b.read_text(encoding="utf-8")
t = t.replace('  "build-arm-driver.py NativeLegacyDisplay",\n', '')
b.write_text(t, encoding="utf-8", newline="\n")
print("archive entry removed")
PYEOF
grep -n "DISPLAY" "$DEV/configs/chenfeng_defconfig"; grep -n "NativeLegacyDisplay" "$DEV/board.toml" || echo "no legacy archive entry"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
./unixnu defconfig chenfeng_defconfig -D "$DEV" 2>&1 | tail -2
echo "== kernel $(date) =="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -20
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "MOBILE_DISPLAY_ARCHIVE_DONE $(date)"
