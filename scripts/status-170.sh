#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-170.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 170. 设备已用 SukiSU（LKM）root，重启后保持（2026-12-14 00:50）

设备：Xiaomi Civi 4 Pro（chenfeng / SM8635），**OS3.0.310.0.WNJCNXM / Android 16 / 内核 6.1.157-android14-11**，
Bootloader 已解锁（`verifiedbootstate=orange`），当前槽位 **a**。

### 结论

**root 成功**，方式是 **SukiSU Nova v3.0.0 的 LKM 模式**：只替换 `init_boot_a` 的 ramdisk
（注入 ksuinit + `kernelsu.ko`），内核、boot、vendor_boot、vbmeta 均未改动。

验证：`adb shell su -c id` → `uid=0(root) ... context=u:r:ksu:s0`；
`/proc/modules` → `kernelsu 569344 ... Live (O)`；管理器主页 **工作中 / LKM / 30000-6**，
钩子 `Tracepoint Syscall Redirect`，内核版本与本机一致。**重启后复测仍为 uid=0。**

### 过程要点

1. stock `init_boot` 取自本地 OTA（`chenfeng-ota_full-OS3.0.310.0.WNJCNXM-...zip`，7.3 GB）；
2. SukiSU 资产按 KMI 选型：`lkm-aarch64-android14-6.1_kernelsu.ko`（与 `6.1.157-android14` 匹配）；
3. 设备端 `ksud boot-patch --partition init_boot --kmi android14-6.1` 打补丁；
4. `fastboot flash init_boot_a` 后重启；
5. 安装管理器 `com.sukisu.nova`，启用「ADB Root」后 shell 直接拿到 root；
6. 重启复测通过。

### 产物与恢复

完整记录见 **[ROOT-SUKISU.md](ROOT-SUKISU.md)**；镜像与工具在 `C:\\cf\\sukisu\\`：

| 文件 | sha256 |
|---|---|
| `init_boot_stock.img`（原厂，恢复用）| `04b06733122ffe78c7d23b519b876e5bf9576f7f78d718e5b1fd4728b1d31be3` |
| `init_boot_patched.img`（已刷入 A 槽）| `f06752723aca89a177315101bcd644d4364302b4dc9bd3e654072c014788d727` |

恢复：`fastboot flash init_boot_a C:\\cf\\sukisu\\init_boot_stock.img`。
B 槽 `init_boot_b` 从未改动。

### 风险提示

- 系统 OTA 会覆盖 `init_boot_a`，升级后 root 失效，需用新 ROM 的 init_boot 重新打补丁；
- `kernelsu.ko` 与 KMI 强绑定，不能跨机型/跨 ROM 复用；
- 本次未改 `boot`/`vendor_boot`/`vbmeta`。
'''
if '## 170.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 170 appended')
else:
    print('STATUS 170 already present')
PY
grep -c '^## 170' "$W/STATUS.md"
echo "STATUS_170_DONE"
