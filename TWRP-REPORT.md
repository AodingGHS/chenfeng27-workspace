# chenfeng TWRP 3.7.1 构建报告（2026-12-11 19:17 – 23:58）

## 产物

| 项 | 值 |
|---|---|
| 镜像 | `out/twrp-chenfeng-12.1.img` |
| 大小 | 104,857,600 B（正好 `recovery` 分区大小 `0x6400000`） |
| SHA-256 | `39fc31c02d543f32c9ca35ea4def777e92f6a74f45451db1d2936a987c475018`（含触控修复的第二版） |
| 版本 | TWRP **3.7.1_12**（twrp-12.1 基座），`ro.product.system.name=twrp_chenfeng` |
| 构建机 | WSL Ubuntu 26.04，16 核 / 11 GB RAM，clang-r416183b1 |

## 镜像结构与原厂对照

```
magic ANDROID!   header v4   header_size 1584   page 4096
kernel_size  0            <- 与原厂一致（kernel 在 boot 分区）
ramdisk      27,634,846 B lz4-legacy（magic 02214c18）  原厂 28,149,864 B
AVBf footer  @104857536   与原厂同位置
```

ramdisk 内容抽查（`scripts/twrp-verify-ramdisk.sh`）：

```
OK system/bin/recovery     ELF aarch64 TWRP 3.7.1_12
OK twres                   6.7 MB（theme/fonts/languages）
OK system/etc/recovery.fstab
OK system/etc/twrp.flags
OK vendor/lib/modules/synaptics_tcm2.ko   <- chenfeng 的 S3905S 触控
OK vendor/lib/modules/xiaomi_touch.ko
OK init.recovery.qcom.rc / prop.default
```

## 设备树与源码

- 设备树：`RWA82/android_device_xiaomi_sm8650-twrp`（统一树，含 `twrp_chenfeng.mk` 与
  `prebuilts/chenfeng/`），已存档在 [twrp-device-tree](twrp-device-tree)；
- 源码：`minimal-manifest-twrp/platform_manifest_twrp_aosp` **twrp-12.1**，245 个项目 / 36 GB；
  AOSP 走清华镜像，GitHub 走 `gh-proxy.com` / 直连（`git url.insteadOf` 全局改写 + 失败轮换）；
- 日志：[build-logs/twrp12-sync.log](build-logs/twrp12-sync.log)、
  [build-logs/twrp12-build.log](build-logs/twrp12-build.log)。

### 为编译做的四处改动（都记在这里，便于复现）

1. `BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true`
   （AOSP 12 拒绝把 `.ko` 这类 ELF 通过 `PRODUCT_COPY_FILES` 拷贝，实测报
   `found ELF prebuilt in PRODUCT_COPY_FILES`）；
2. `external/icu` 用 GitHub tarball 解到源码树，并在 `local_manifests` 里移除该 repo 项目
   （TeamWin 的 icu 仓库全历史约 1 GB，代理拉到 ~30 KB/s）；
3. 移除三个 GCC-4.9 预编译包项目（arm64 clang 构建用不到）；
4. 构建不用 ccache（此 WSL 下 `ccache: error: Read-only file system`）。

### 放弃的路线

twrp-14（Android 14 基座）卡在 AOSP 14 的 starlark `release_config`：该 manifest 不带
`rbcrun`，`build/release` 也缺失，`lunch` 阶段即 `version_util.mk: Argument missing`。
twrp-12.1 没有这套机制，且社区 3.7.1_14-0 的 chenfeng TWRP 也是这个基座。

## 刷入（设备需在 fastboot）

```powershell
# 只刷当前槽（A/B），b 槽保持原厂
powershell -ExecutionPolicy Bypass -File scripts/twrp-05-flash.ps1 -Commit
# 或手动：
fastboot flash recovery_a "out\twrp-chenfeng-12.1.img"
```

进入 recovery：`fastboot reboot recovery`（部分 ABL 不支持则用 音量上 + 电源）。

验证：`adb devices` 应显示 `recovery`；`adb shell getprop ro.twrp.version`；拉 `/tmp/recovery.log` 看面板/触控初始化。

## 回退

```powershell
powershell -ExecutionPolicy Bypass -File scripts/twrp-06-rollback.ps1
```

原厂镜像 `out/recovery_stock.img`（sha256 `fec22845…`，与 OTA manifest 一致）。
本仓库另有 22:25 的「恢复安卓一键包」（`out/restore/`、`restore-android.ps1`）可用于整体回退。

## 真机结果（2026-12-12 08:2x）

- 刷入 `recovery_a`：`Sending/Writing OKAY`，设备分区 `sha256sum /dev/block/by-name/recovery_a`
  与本地镜像一致（`39fc31c0…`）；
- `fastboot reboot recovery` 后 TWRP 正常启动、**界面点亮**（`msm_drm` 加载，cmdline 里
  `msm_drm.dsi_display0=qcom,mdss_dsi_n9_42_02_0a_p2_dsc_cmd`，N9 面板）；
- 首版 **无触控**：`synaptics_tcm2.ko` 报 `Unknown symbol xiaomi_touch_mievent_report_*`、
  `xiaomi_touch.ko` 报 `disagrees about version of symbol panel_event_notifier_register`
  ——设备树自带的预编译 `.ko` 与本机内核符号版本（CRC）不匹配；
- **修复**：从设备 `vendor_dlkm`（`/dev/block/mapper/vendor_dlkm_a`）取同版本模块
  `panel_event_notifier.ko` / `xiaomi_touch.ko` / `synaptics_tcm2.ko`，替换
  `twrp-device-tree/prebuilts/chenfeng/lib/modules/`，并把 `init.recovery.qcom.rc` 的
  `early-init` 按 `modules.dep` 的依赖顺序改成这三条（原文件里 10 个 `.ko` 在本包中并不存在）；
- 重编 1 分 20 秒、重刷后：`lsmod` 三个模块全部加载，
  `/dev/input/event7 = synaptics_tcm_touch`，TWRP 进程已持有该 fd；
- 待确认：手指触摸是否响应（驱动、input 节点、TWRP 打开 event7 均已验证）。

## 风险与未验证项

- AVB：镜像用 test-key 签名，与 vbmeta 里 recovery 的 hash 描述符不匹配；解锁状态下未受影响
  （实测可正常进入 recovery）；
- 该设备树按 sm8650 命名（GPU 字段 Adreno750），chenfeng 实际是 SM8635/Adreno735：
  实测显示正常，说明 display 走的是 bootloader + GKI `msm_drm`，与这处命名差异无关；
- 触控模块必须与本机内核同版本，换 OTA/内核后要重新从 `vendor_dlkm` 取 `.ko`；
- `/vendor/lib/modules` 仍是 ramdisk 内那份（3 个 .ko），TWRP 界面坐标映射未单独调整。
