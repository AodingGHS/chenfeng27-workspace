#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/restore-doc.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$W/RESTORE-ANDROID.md" <<'EOS'
# 恢复安卓（一键包）

**用途**：任何时刻把手机从 XNU 实验状态恢复到「可正常进入安卓」。

## 包里有什么

| 文件 | 大小 | sha256（前 24 位）| 说明 |
|---|---|---|---|
| `vendor_boot-stock.img` | 100,663,296 | `0bf4a80a28ee09168bcc5b99` | 原厂 vendor_boot（从设备备份）|
| `misc-fixed.img` | 4,194,304 | `ff2d688bf1f88b2a968b043a` | 重建的 misc：BCB 清空 + 合法 `bootloader_control`（`_a` 优先、tries=15、CRC 校验）|
| `platform-tools/` | — | — | fastboot **34.0.5**（37.x 处理 >4 GB 镜像会 `bad_alloc`）|
| `restore-android.ps1` | — | — | 一键脚本 |

工作区镜像：`out/restore/`（同样两个镜像 + 脚本）；U 盘可用位置：`C:\cf\restore\`。

## 一键恢复

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\cf\restore\restore-android.ps1"
```

可选参数：

| 参数 | 作用 |
|---|---|
| `-PowerOff` | 恢复并开机确认后自动关机 |
| `-KeepUserdata` | 不格式化 userdata（默认会 `erase metadata` + `fastboot -w`，因为 userdata 里可能躺着 8.7 GiB 的 XNU 根镜像）|

脚本流程：

1. 等设备出现（adb 或 fastboot）；adb 在线则自动 `reboot bootloader`
2. `flash vendor_boot_a`、`flash vendor_boot_b` ← 原厂镜像
3. `flash misc` ← 重建的槽位元数据
4. `erase metadata` + `fastboot -w`（格式化 userdata）
5. `reboot`，最多等 5 分钟看 adb 是否回来

## 手工命令（脚本不可用时）

```powershell
$fb = "C:\cf\restore\platform-tools\fastboot.exe"
& $fb flash vendor_boot_a "C:\cf\restore\vendor_boot-stock.img"
& $fb flash vendor_boot_b "C:\cf\restore\vendor_boot-stock.img"
& $fb flash misc          "C:\cf\restore\misc-fixed.img"
& $fb erase metadata
& $fb -w
& $fb reboot
```

## 常见问题

| 现象 | 处理 |
|---|---|
| 开机进 **recovery** | 先 `flash misc`（上面的第 3 步）。我们清零过 misc，A/B 槽位元数据随之丢失，ABL 判不出可启动槽就回 recovery |
| 开机黑屏/反复重启 | userdata 里是我们的 8.7 GiB 根镜像 → 必须 `fastboot -w` |
| `bad_alloc` / 送包失败 | 用包里的 `platform-tools`（34.0.5），不要用 37.x |
| fastboot 看不到设备 | 长按「电源 + 音量下」10 秒进 fastboot |
| 仍是 recovery，且 misc 已刷 | 在 recovery 里选「重启到系统」；再不进就 `fastboot --set-active=a` 后重启 |

## 本项目在设备上改过什么（恢复时要覆盖的就是这些）

| 分区 | 改过 | 恢复方式 |
|---|---|---|
| `vendor_boot_a` / `_b` | 反复刷入 XNU 镜像 | 刷原厂 |
| `misc` | 写过 BCB、后来整块清零 | 刷重建镜像 |
| `userdata` | 刷入 8.7 GiB XNU 根镜像 | `fastboot -w` |
| `metadata` | — | `erase metadata`（与 userdata 配对）|
| `boot` / `init_boot` / `dtbo` / `vbmeta` / `super` | **从未写入** | 无需处理 |
EOS
echo "RESTORE-ANDROID.md: $(wc -l < "$W/RESTORE-ANDROID.md") lines"
echo "RESTORE_DOC_DONE"
