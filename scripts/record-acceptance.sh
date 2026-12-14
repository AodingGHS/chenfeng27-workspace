#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/record-acceptance.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0

# ---- 1) porting.toml (device repo) ----
python3 - "$W/device-repos/UniXNU-chenfeng27/porting.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
t = t.replace('''[kernel]
state = "config only"
evidence = ["device-repos/UniXNU-chenfeng27", "ios27/REPORT-20261213.md", "ios27/check_iphone.py", "build-logs/sm8635/ios-27.0.1-24A446/report.json"]''',
'''[kernel]
state = "kernel built and loader verified in CI"
evidence = ["device-repos/UniXNU-chenfeng27", "ios27/check_iphone.py", "build-logs/sm8635/ios-27.0.1-24A446/report.json", "build-logs/sm8635/ios-27.0.1-24A446/loader-header.md", "build-logs/sm8635/ios-27.0.1-24A446/loader-layout.json"]

[loader]
state = "verified"
run_id = "49167114658"
fork_commit = "89ce9fe063edcebdc27676ca47d7c7a86fb9e0cc"
device_commit = "6b289b787a9db31131425695aad19c7f2c6defc4"
kernel_bytes = 93634560
kernel_sha256 = "0839e9a06ec38f723cee6670bfcf0f68faff754284af3d75d8d9ac13b6010d95"
entry = "0xfffffff00ad82488"
span = "0x594c000"
physical_base = "0x8c0004000"
place_image = "PASS"''')
p.write_text(t)
print('porting.toml updated')
PY

# ---- 2) loader-header.md (workspace) ----
python3 - "$W/build-logs/sm8635/ios-27.0.1-24A446/loader-header.md" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
add = '''
## 2026-12-14 就地 PlaceImage 全路径校验（CI，无二进制上传）

run `49167114658`（`steps=kernel`、`xcode=26.6`）在「Remove proprietary inputs」之前，用设备仓的
`scripts/verify-loader/run.sh` 把 DarwinBoot 的 ParseKernel/ParseKernelHeader/PlaceImage 编成 harness
（`xcrun clang++`），对真实 `kernel.macho` 就地执行并写入 `loader-header-verify.log`。

结果：

```
size:  93634560 bytes
sha256: 0839e9a06ec38f723cee6670bfcf0f68faff754284af3d75d8d9ac13b6010d95
va=0xfffffff007004000  end=0xfffffff00c950000  entry=0xfffffff00ad82488
pa=0x8c0004000  span=0x594c000
===== loader verify result: PASS =====
```

- PlaceImage 返回 0，无成员头解析失败、对齐错误或截断；
- 跨度 `0x594c000`（93,634,560 字节）完全落入 MR3 type-7 描述符 `[0x8c0000000, 0xb00000000)`，
  `pa=0x8c0004000`，与 MR2 249.5 MiB 保留区零重叠（首个保留区 `0xaeef00000` 在窗口之后）；
- artifact 仅含 `*.log` 文本，无 `kernel.macho` 或其它闭源二进制。

与旧对照一致：预链接 fileset 的 `com.apple.kernel` 成员入口 == 根入口，DarwinBoot 现有解析逻辑
无需改动。至此「加载器头校验」阻塞彻底闭环。
'''
p.write_text(t.rstrip('\n') + '\n' + add)
print('loader-header.md appended')
PY

# ---- 3) commit + push ----
cd "$W/device-repos/UniXNU-chenfeng27"
git add porting.toml
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: record the in-CI PlaceImage loader verification (run 49167114658)"
git push origin main 2>&1 | tail -1
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"

cd "$W"
git add build-logs/sm8635/ios-27.0.1-24A446/loader-header.md \
        build-logs/ci-macos/artifacts/unixnu-chenfeng27-logs-1/loader-header-verify.log
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "phase2: record the in-CI PlaceImage verification result"
git push origin main 2>&1 | tail -1
echo "workspace main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "RECORD_ACCEPTANCE_DONE"
