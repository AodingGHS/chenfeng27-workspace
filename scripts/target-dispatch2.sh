#!/usr/bin/env bash
# Add the iPhone-derived roots and the fileset-pairing mechanism to the iPhone OS profile in both
# repositories, then re-dispatch the target build. No iPad addresses are carried over.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/target-dispatch2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export http_proxy="$HTTP_PROXY" https_proxy="$HTTPS_PROXY"
export GIT_TERMINAL_PROMPT=0
GH="$HOME/.local/bin/gh"
DEVICE="$W/device-repos/UniXNU-chenfeng27"
FORK="$HOME/UniXNU-fork"

ROOTS='    "com.apple.AppleFSCompression.AppleFSCompressionTypeZlib",
    "com.apple.driver.AppleARMPlatform",
    "com.apple.driver.AppleARMWatchdogTimer",
    "com.apple.driver.AppleAudioClockLibs",
    "com.apple.driver.AppleEffaceableStorage",
    "com.apple.driver.AppleIISController",
    "com.apple.driver.AppleM2ScalerCSCDriver",
    "com.apple.driver.AppleMobileFileIntegrity",
    "com.apple.driver.ApplePMGR",
    "com.apple.driver.IODARTFamily",
    "com.apple.filesystems.apfs",
    "com.apple.iokit.CoreAnalyticsFamily",
    "com.apple.iokit.IOAVFamily",
    "com.apple.iokit.IOAudio2Family",
    "com.apple.iokit.IOCECFamily",
    "com.apple.iokit.IOCryptoAcceleratorFamily",
    "com.apple.iokit.IOGPUFamily",
    "com.apple.iokit.IOHDCPFamily",
    "com.apple.iokit.IOMobileGraphicsFamily",
    "com.apple.iokit.IOReportFamily",
    "com.apple.iokit.IOSlowAdaptiveClockingFamily",
    "com.apple.iokit.IOStorageFamily",
    "com.apple.iokit.IOSurface",
    "com.apple.kec.Libm",
    "com.apple.kec.corecrypto",
    "com.apple.kext.AppleMatch",
    "com.apple.kext.CoreTrust",
    "com.apple.security.AppleImage4",
    "com.apple.security.sandbox",
    "com.apple.iokit.IOHIDFamily",
    "com.apple.iokit.IOHIDEventDriver",'

BLOCK=$(printf '%s\n%s\n%s\n%s\n' \
  '# Roots verified present in the 24A446 iPhone kernelcache PrelinkInfo (323 entries). The id' \
  '# list matches the iPadOS reference profile; no iPad addresses are carried over.' \
  'roots = [' \
  "$ROOTS")

python3 - "$DEVICE/profiles/os/ios-27.0.1-24A446/profile.toml" "$BLOCK" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
block = sys.argv[2]
t = p.read_text()
if 'roots = [' in t:
    print('roots already present'); raise SystemExit(0)
anchor = 'kernelcache_sha256 = "fa07057bf34f33af1ec26681ad0c87c13e5aaa548a300740eddb0e92876e5f95"\n'
assert anchor in t
extra = ('\n# Same pairing mechanism as the reference: match against the symbol-bearing RELEASE build\n'
         '# of the same XNU source and let unmatched calls hit the reporting stub.\n'
         '"extra_args" = ["--fileset-reference", "build/xnu/fileset-reference/mach.release.bcm2837.unstripped.noctf", "--allow-missing"]\n')
t = t.replace(anchor, anchor + '\n' + block + '\n]\n' + extra, 1)
p.write_text(t)
print('profile updated:', p)
PY

echo "=== fork copy ==="
cp -f "$DEVICE/profiles/os/ios-27.0.1-24A446/profile.toml" \
  "$FORK/profiles/os/ios-27.0.1-24A446/profile.toml"

echo
echo "=== push fork ==="
cd "$FORK"
git add profiles/os/ios-27.0.1-24A446/profile.toml
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "profiles: give the iPhone 27.0.1 profile roots verified in its own kernelcache and the fileset pairing arguments"
git push origin main 2>&1 | tail -1
echo "fork main: $(git ls-remote origin refs/heads/main | cut -f1)"

echo
echo "=== push device repo ==="
cd "$DEVICE"
git add profiles/os/ios-27.0.1-24A446/profile.toml
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: iPhone prelink roots verified against the 24A446 cache plus fileset pairing arguments"
git push origin main 2>&1 | tail -1
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"

echo
echo "=== re-dispatch ==="
"$GH" workflow run "macOS build" -R AodingGHS/UniXNU \
  -f device_repository=AodingGHS/UniXNU-chenfeng27 \
  -f device_ref=main \
  -f defconfig=chenfeng27_defconfig \
  -f steps=kernel \
  -f xcode=26.6 2>&1 | tail -1
sleep 12
"$GH" run list -R AodingGHS/UniXNU --limit 2 --json databaseId,status,displayTitle \
  --jq '.[] | "\(.databaseId)  \(.status)  \(.displayTitle)"'
echo "TARGET_DISPATCH2_DONE"
