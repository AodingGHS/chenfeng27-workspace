#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/preflight-record.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

# ---- fix the rollback path in README-firstboot.md ----
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/firstboot/README-firstboot.md')
t = p.read_text(encoding='utf-8')
t = t.replace('fastboot flash vendor_boot_a out/vendor_boot-stock.img   # 原厂 96 MiB 镜像',
              'fastboot flash vendor_boot_a C:\\cf\\restore\\vendor_boot-stock.img   # 原厂 96 MiB 镜像')
t = t.replace('`vendor_boot_a-stock.img` 必须来自本机同版本 ROM（`OS3.0.310.0.WNJCNXM`），不要用其它机型/版本。',
              '回退镜像实测位置：`C:\\cf\\restore\\vendor_boot-stock.img`（100,663,296 字节，sha256 `0bf4a80a…`，\n`VNDRBOOT` + 原厂 DTB `d00dfeed` + `AVBf` 完好）。完整恢复用\n`powershell -File C:\\cf\\restore\\restore-android.ps1`（vendor_boot_a/b + misc + userdata）。')
# add the preflight section
marker = '## 3. 打包命令'
pre = '''## 2.5 上机前预飞检查（2026-12-14 07:20 确认）

1. **槽位**：先 `fastboot getvar current-slot`，返回值 a 就刷 `vendor_boot_a`，b 就刷 `vendor_boot_b`；
   上次实测（2026-12-13 handoff）为 `a`。回退时刷回**同一槽位**。
2. **回退镜像在位**：`C:\\cf\\restore\\vendor_boot-stock.img` 已核验存在且结构正确
   （96 MiB、`VNDRBOOT`、原厂 DTB `d00dfeed`、`AVBf` footer、sha256 `0bf4a80a…`）；
   `C:\\cf\\restore\\misc-fixed.img`（A/B 元数据，sha256 `ff2d688b…`）同样在位。
3. **UEFI 镜像**：`out/Mu-chenfeng-firstboot.img`（1,155,072 字节，sha256 `8660508a…`，无诊断暂存）。

'''
t = t.replace(marker, pre + marker, 1)
p.write_text(t, encoding='utf-8')
print('README-firstboot.md updated')
PY

# ---- STATUS section 197 ----
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 197. 上机前预飞确认：槽位规则 + 回退镜像在位（2026-12-14 07:20）

用户要求上机前只核对两点，均已确认。

### 1. 槽位一致（需在设备上执行）

- 步骤：`fastboot getvar current-slot` → 若 `a` 刷 `vendor_boot_a`，若 `b` 刷 `vendor_boot_b`；
  回退时刷回**同一槽位**；
- 上次设备实测（`build-logs/chenfeng-handoff/fastboot-20261213-083826.log`）：`current-slot: a`；
- 本轮**不执行**（不操作手机），由用户现场按返回值决定。

### 2. 回退镜像在位（已核验）

之前 README/STATUS 引用的 `out/vendor_boot-stock.img` **并不存在**——真实位置是
`C:\\cf\\restore\\vendor_boot-stock.img`（既有 `restore-android.ps1` 使用的 kit 目录），已核验：

| 项 | 值 |
|---|---|
| 路径 | `C:\\cf\\restore\\vendor_boot-stock.img` |
| 大小 | 100,663,296 字节（96 MiB）|
| 魔数 | `VNDRBOOT`，header v4/page 4096 |
| 原厂 DTB | `d00dfeed` @ 37,789,696 |
| AVB footer | `AVBf` |
| SHA-256 | `0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab` |
| A/B 元数据 | `C:\\cf\\restore\\misc-fixed.img`（4,194,304 字节，sha256 `ff2d688b…`）|
| 完整恢复 | `powershell -NoProfile -ExecutionPolicy Bypass -File C:\\cf\\restore\\restore-android.ps1`（刷 vendor_boot_a/b + misc + userdata）|

文档已修正：`build-logs/firstboot/README-firstboot.md` 的回退命令改为上述真实路径。

### 结论

两点均已就绪，可以上机；等待用户单独授权。
'''
if '## 197.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 197 appended')
else:
    print('STATUS 197 already present')
PY

cd /mnt/e/新建文件夹\ \(2\)
git add STATUS.md build-logs/firstboot/README-firstboot.md
git -c user.name=chenfeng27 -c user.email=chenfeng27@localhost commit -q -m \
  "phase3: pre-flight confirmation (slot rule, verified rollback image path)"
GW=$(ip route | awk '/^default/ {print $3; exit}')
GIT_TERMINAL_PROMPT=0 HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890" \
  git push origin main 2>&1 | tail -1
echo "workspace: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "PREFLIGHT_RECORD_DONE"
