#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-100-addendum.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
### 100.1 三级镜像自检（离线）

| 镜像 | sha256（前 24 位）| 参数 |
|---|---|---|
| `vendor_boot-chenfeng-ipad-ufsprobe10.img` | `cd09928e8b6fd5c340c24c0e` | `native-ufs-probe=10` |
| `vendor_boot-chenfeng-ipad-ufsprobe11.img` | `219bdda86164b7e04ec7567a` | `native-ufs-probe=11` |
| `vendor_boot-chenfeng-ipad-ufsroot1.img` | `51ff3b62e57af08614647017` | `pmgr=2 native-ufs-root=1` |
| `vendor_boot-chenfeng-ipad-ufs4.img` | `de89b35dcc0e77e6977b131e` | 无（仅匹配）|

内核 `a8922c71d95875f1…`，`NativeUfs` 字符串 189 处。

### 100.2 驱动访问控制器的前提（供解读 probe=10 用）

`NativeUfs::inspect()` / `hostBringUp()` 使用**硬编码常量**（来自 sheng 板 DT）：

- GCC 基址 `0x100000`，UFS host `0x1d84000/0x3000`；
- 先读 GCC 的 `GDSCR`（bit31 = PWR_ON）与 AXI/AHB 分支（bit31 = CLK_OFF）；
- **只有 powered 且 busClocks 成立才会映射并读控制器**（CAP/VER/IS/HCS/HCE…）。

因此 probe=10 报 `bring-up failed: …` 时，第一嫌疑是 **chenfeng 的 GCC 时钟/电源门没开**（SM8635 的时钟 ID/偏移与 SM8550 可能不同），而不是 UFS 控制器本身。

### 100.3 根卷发布的前置条件（重要）

`NativeUfs::startRoot()`：

1. `hostBringUp()`；
2. `findRootLayout()` —— 从 **userdata 分区**读「源存储根 manifest」；
3. `manifestStatus != 0` 直接拒绝（日志 `no valid root manifest in userdata`）；
4. 通过后才给 OS/SystemOS 窗口创建 `NativeUfsBlock` 并发布。

即：**根卷来自我们自己的 userdata 镜像**（sheng 线用 `make-userdata-full.py` 生成，内含 manifest + 根镜像），不是设备原有的 Android userdata。要在 chenfeng 上真正挂根，后续需要准备这种 userdata 镜像 + iPadOS 17.7.11 的根卷内容（当前工作区只有 kernelcache 与 trust cache，没有 OS 镜像）。
"""
text = status.read_text(encoding='utf-8')
if '100.1 三级镜像自检' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended 100.1-100.3')
else:
    print('already present')
PY
echo "STATUS_100_ADDENDUM_DONE"
