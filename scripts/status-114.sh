#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-114.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
## 114. UEFI 直接重启到 fastboot（2026-12-11 12:00）

### 114.1 实现

在 DarwinBoot（`drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c`）新增：

- `RebootToFastboot()`：
  1. 枚举所有 `EFI_BLOCK_IO_PROTOCOL` 的**整盘**句柄（`LogicalPartition == FALSE`、`BlockSize == 512`）；
  2. 读 LBA1 校验 GPT 头（`EFI PART`，`NumberOfEntries`/`EntrySize` 合法）；
  3. 读分区表，按名字找 **`misc`**；
  4. 在 misc 分区的首 LBA 写入 AOSP BCB：前 32 字节为 `"boot-fastboot"`（其余清零），`FlushBlocks` 后
     `gST->RuntimeServices->ResetSystem (EfiResetCold, …)`。
- 触发条件：payload 目录里存在文件 `\\EFI\\UniXNU\\Payloads\\fastboot`（任意内容）。

ABL 在下次启动时读到 BCB 的 `boot-fastboot` 就会进入 fastboot 模式（AOSP 标准路径；此前那次失败是
没有走 GPT 名字定位、写错了位置）。

### 114.2 产物

| 文件 | sha256 | 说明 |
|---|---|---|
| `out/Mu-chenfeng-fbreboot.img` | `5587a2cf944dcd76…` | 新 UEFI（含 `RebootToFastboot`）|
| `out/vendor_boot-chenfeng-ipad-fbreboot.img` | `9a144881bce109d2…` | 新 UEFI + 带 `fastboot` 标记文件的 payload |

### 114.3 用法

```bash
fastboot flash vendor_boot_a "E:\\新建文件夹 (2)\\out\\vendor_boot-chenfeng-ipad-fbreboot.img"
fastboot boot "E:\\新建文件夹 (2)\\out\\Mu-chenfeng-fbreboot.img"
```

UEFI 启动后会打印：

```
DARWINBOOT: fastboot marker present
DARWINBOOT: misc at LBA xxxx, writing boot-fastboot
DARWINBOOT: resetting to fastboot
```

然后设备自动重启进 fastboot 模式（无需按键组合）。

要恢复正常 XNU 启动，换回不带标记的 payload 即可（`out/vendor_boot-chenfeng-ipad-ufs*.img` 任意一张）。
"""
text = status.read_text(encoding='utf-8')
if '## 114. UEFI 直接重启到 fastboot' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 114')
else:
    print('already present')
PY
echo "STATUS_114_DONE"
