#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/root-doc.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== hashes for the record ==="
sha256sum /mnt/c/cf/sukisu/init_boot_stock.img /mnt/c/cf/sukisu/init_boot_patched.img \
          /mnt/c/cf/sukisu/ksud-aarch64-linux-android \
          /mnt/c/cf/sukisu/lkm-aarch64-android14-6.1_kernelsu.ko \
          /mnt/c/cf/sukisu/SukiSU_Nova_v3.0.0_35000-arm64-v8a-release.apk \
          /mnt/c/cf/sukisu/ksuinit-aarch64 2>/dev/null

cat > "$W/ROOT-SUKISU.md" <<'EOS'
# Xiaomi Civi 4 Pro（chenfeng）SukiSU Root 记录

2026-12-14　设备：Xiaomi Civi 4 Pro（24053PY09C / chenfeng / SM8635）
系统：**OS3.0.310.0.WNJCNXM** / Android 16 / BP2A.250605.031.A3 / 内核 **6.1.157-android14-11**
Bootloader：已解锁（`verifiedbootstate=orange`，`flash.locked=0`），当前槽位 **a**

## 结论

**已 root，且重启后保持。** 方式是 **SukiSU Nova v3.0.0 的 LKM（可加载内核模块）模式**：
只替换 `init_boot_a` 的 ramdisk（注入 ksuinit + `kernelsu.ko`），不动内核、不动 boot、不动 vbmeta。

验证（`adb shell su -c id`）：

```
uid=0(root) gid=0(root) ... context=u:r:ksu:s0
```

`/proc/modules`：`kernelsu 569344 ... Live (O)`；管理器主页显示 **工作中 / LKM / 版本 30000-6**，
钩子类型 `Tracepoint Syscall Redirect`，内核版本与本机一致。

## 做了什么

| 步骤 | 说明 |
|---|---|
| 1 | 从本地 OTA 包 `chenfeng-ota_full-OS3.0.310.0.WNJCNXM-user-16.0-d4b8d0785d.zip` 取 stock `init_boot`（`out/init_boot_stock.img`，8 MiB）|
| 2 | 下载 SukiSU Nova v3.0.0 资产：`ksud-aarch64-linux-android`、`ksuinit-aarch64`、`lkm-aarch64-android14-6.1_kernelsu.ko`、管理器 APK |
| 3 | 推送 `ksud` 与 `kernelsu.ko` 到 `/data/local/tmp`，用 `ksud boot-patch -b init_boot_stock.img --partition init_boot --kmi android14-6.1 -m kernelsu.ko -o /data/local/tmp/patched` 打补丁 |
| 4 | 校验补丁镜像与 stock 不同后，`fastboot flash init_boot_a`，重启 |
| 5 | 安装管理器 APK（`com.sukisu.nova`），启用「ADB Root」，`su -c id` 得到 uid=0 |
| 6 | 重启复测：模块自动加载，`su` 仍可用 |

## 文件与哈希（`C:\cf\sukisu\`）

| 文件 | 用途 |
|---|---|
| `init_boot_stock.img` | **原厂未改**的 init_boot（恢复用）|
| `init_boot_patched.img` | 打过 SukiSU 补丁、已刷入 `init_boot_a` 的镜像 |
| `ksud-aarch64-linux-android` | 设备端命令行（`/data/local/tmp/ksud`）|
| `lkm-aarch64-android14-6.1_kernelsu.ko` | 与本机 KMI 匹配的内核模块 |
| `SukiSU_Nova_v3.0.0_35000-arm64-v8a-release.apk` | 管理器 |
| `ksuinit-aarch64` | 补丁时随镜像注入的 init 引导程序 |
| `screen.png` / `screen2.png` | 管理器设置页 / 主页截图 |

哈希见 `build-logs/root-doc.log`。

## 如何恢复（去掉 root）

```powershell
$fb = "C:\cf\platform-tools\fastboot.exe"
adb reboot bootloader
& $fb flash init_boot_a C:\cf\sukisu\init_boot_stock.img
& $fb reboot
```

B 槽 `init_boot_b` **从未改动**，仍是原厂；如需切槽使用，root 不会跟随（需要另外打补丁）。

## 注意事项

1. **系统 OTA 会覆盖 `init_boot_a`**，root 会失效，升级后需重新执行第 2–4 步（用新 ROM 的 init_boot）。
2. 不要把打过补丁的镜像刷到**其他机型/其他 ROM**；`kernelsu.ko` 与 KMI 强绑定（本机 `android14-6.1`）。
3. 本次只改了 `init_boot_a`：`boot`、`vendor_boot`、`vbmeta` 均未改动。
4. 超级用户 0 个、模块 0 个——管理器里需要时为具体应用授权。
5. `Zygisk 实现：未安装`（SukiSU 的 Zygisk 需另外开启，属于可选）。

## 复现命令摘要

```powershell
# 打补丁（在设备上）
adb push C:\cf\sukisu\init_boot_stock.img /data/local/tmp/
adb push C:\cf\sukisu\ksud-aarch64-linux-android /data/local/tmp/ksud
adb push C:\cf\sukisu\lkm-aarch64-android14-6.1_kernelsu.ko /data/local/tmp/kernelsu.ko
adb shell chmod 755 /data/local/tmp/ksud
adb shell "/data/local/tmp/ksud boot-patch -b /data/local/tmp/init_boot_stock.img --partition init_boot --kmi android14-6.1 -m /data/local/tmp/kernelsu.ko -o /data/local/tmp/patched"

# 刷入
adb pull /data/local/tmp/patched/<输出名> C:\cf\sukisu\init_boot_patched.img
adb reboot bootloader
C:\cf\platform-tools\fastboot.exe flash init_boot_a C:\cf\sukisu\init_boot_patched.img
C:\cf\platform-tools\fastboot.exe reboot

# 管理器
adb install -r C:\cf\sukisu\SukiSU_Nova_v3.0.0_35000-arm64-v8a-release.apk
adb shell su -c id
```
EOS
echo "ROOT-SUKISU.md: $(wc -l < "$W/ROOT-SUKISU.md") lines"
echo "ROOT_DOC_DONE"
