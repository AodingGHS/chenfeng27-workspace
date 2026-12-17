# chenfeng / UniXNU 交接文档（2026-12-10 22:2x 定版）

> **本文已归档。** 2026-12-15 的状态和待办见[当前交接](HANDOFF-P09B.md)。暂不操作手机，不要执行下文旧设备步骤。

## 一句话

**内核的 `entropy_init → SHA512_Init` 空指针崩溃已修好，QEMU 里稳定输出 panic 屏（带 pc/lr/寄存器/TCR/SCTLR）。产品线（iPhone10,3 / iOS 16.7.16）停在 Image4 的 `mix-n-match`；实验线（iPad_Pro 17.7.11）走过整个 kext 世界，停在 `bzero` 写只读页。**

---

## 1. 刷哪个

产品线（推荐先试这个）：

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-xnu.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-diag.img"
```

恢复原厂：

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot.img"
```

## 1b. 最新状态（第 116 节，2026-12-11 16:13）：首次启动镜像已就绪（不做签名验证）

第 1、2 步已完成，**第 3 步（刷 userdata）按你的要求未执行**。

| 产物 | sha256 | 说明 |
|---|---|---|
| 内核 | `7b2464b0c9d47168…` | `NativeUfs` 用 permissive VerifiedRoot 桩（`vr_*` 全部返回 VR_OK）|
| `out/vendor_boot-chenfeng-ipad-firstboot.img` | `924ad979c4427103…` | 参数 `cpus=1 pmgr=2 native-ufs-root=1 native-ufs-dma=1` |
| `out/chenfeng/userdata/userdata-root.img` | 8.74 GiB | OS `e5634d04…` + SystemOS `b4908cde…` |

将来要跑第一次根启动时（⚠️ 第一条会清空 Android 数据）：

```bash
fastboot flash userdata "E:\新建文件夹 (2)\out\chenfeng\userdata\userdata-root.img"
fastboot flash vendor_boot_a "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-firstboot.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

详见 [STATUS.md](STATUS.md) 第 116 节。

## 2. 产物哈希

| 文件 | 大小 | sha256 |
|---|---|---|
| `out/vendor_boot-chenfeng-xnu.img` | 100,663,296 | `41c1827c41188054…`（产品线，22:17）|
| 产品线内核 `kernel.macho` | 56,315,904 | `2bec6dcc7adace0e…` |
| `out/chenfeng-trust.bundle` | 67,764 | `eb1475f643f45a97…`（合法 bundle，`ValidTrustCaches` 通过）|
| `out/ipad-trust.bundle` | 61,356 | `7416ca4f83771466…`（实验线用）|
| `out/Mu-chenfeng-crumb2.img`（boot/UEFI，品红面包屑 + 跳转，无 misc 代码）| 1,155,072 | `26b8576f2a2138dc…`（00:48）|
| `out/vendor_boot-chenfeng-ipad-mdroot4-iosroot.img`（mdroot4 + `IOSecureBSDRoot` 前复位）| 100,663,296 | `38f980bcd4e81c24…`（02:18）|

> 下一步：给 ADT 的 `/chosen` 加一个 `memory-map` 子节点，写 `RAMDisk = (0x2000000, 0x4000000)`，再配 `rd=md0` —— payload.img 就是 FAT32，内核会建出 `/dev/md0` 并把它挂成根卷（§88）。
| 实验线 payload 内核 | 51,073,024 | `a6896d3e95001507…`（payload.img `7cb7cc6b…`）|
| `out/Mu-chenfeng-crumb.img`（boot/UEFI）| 1,155,072 | `e6f811d899b38190…`（品红面包屑 + 正常跳转，22:47）|

## 3. 屏幕上该看到什么

| 现象 | 含义 |
|---|---|
| `initrd size = 0x4000000` | payload 到了 |
| 菜单里 `chenfeng first boot: UniXNU` 的 `xnu` 项 | 配置读到了 |
| 顶部绿条 | DarwinBoot 交接成功 |
| 白字 panic 屏 | 内核起来了（拍下来发我） |
| 一直黑 / 停 UEFI 日志 | 没进 DarwinBoot（拍最后几行） |

## 4. 已修的问题（按时间顺序）

| # | 问题 | 修法 |
|---|---|---|
| 1 | `entropy_init → SHA512_Init` 空指针（`g_crypto_funcs == NULL`）| entropy 加守卫 |
| 2 | `bzero` 的 `dc zva` | 换成 4 条 `stp`（`zzzz-chenfeng-bzero.patch`）|
| 3 | FIPS POST 失败 | `seal-source-crypto-kernel.py` 填完整性字段 |
| 4 | `Assertion failed: !prng_ready` | 第二次注册改为重新初始化 |
| 5 | trust cache 格式错误（IM4P 直接塞）| `bundle-ipsw-trust.py` 打成合法 bundle |
| 6 | 三处 `amfi == NULL` / `load_static_trust_cache` | 加守卫跳过 |
| 7 | kernelcache 与 iOS 17 内核不匹配 | 实验线改用 iPad_Pro 17.7.11 |
| 8 | `KERNEL_STACK_SIZE` 偏小 | 16 → 32 页（实验性）|

## 5. 现在的卡点

**产品线**：`Failed to get mix-n-match policy: 2`（AppleImage4）。这项策略需要真 iBoot 的 im4m 清单；DarwinBoot 直接交内核没有这层。

已试无效：`early_security_init` 指 AMFI start、去掉 `amfi_get_out_of_my_way`、最小 roots、`/chosen/manifest-properties` 加 `AMNM`。

**实验线**：`bzero` 在写**只读页**（permission fault L3，FAR 逐页 +0x1000）。下一步是在 `bzero+0x44` 下断拿调用者，或查 4K 页表移植里该区域的映射属性。

## 6. 复现命令

```bash
# 产品线内核（绕过在线清单解析）
./unixnu build kernel -D ~/UniXNU-chenfeng --local-drivers ~/chenfeng-local/drivers \
  --kernelcache ~/UniXNU/out/ipsw/20H392/kernelcache.decompressed --skip-preflight

# 实验线（iPad 17.7.11）：/mnt/e/新建文件夹 (2)/scripts/ipad-kernelcache-try2.sh

# payload + vendor_boot
./unixnu build payload -D ~/UniXNU-chenfeng --uefi ~/mu-silicium --trust-cache "<bundle>"
./unixnu vendor_boot -D ~/UniXNU-chenfeng --stock out/vendor_boot.img \
  --ramdisk ~/UniXNU/out/chenfeng/payload/payload.img --ramdisk-addr 0x2000000 \
  -o out/vendor_boot-chenfeng-xnu.img

# QEMU 跑 panic 屏
wsl -e bash "/mnt/e/新建文件夹 (2)/scripts/run-cf-screen.sh"

# 真实异常（不是 panic 屏上的误导 pc）
wsl -e bash "/mnt/e/新建文件夹 (2)/scripts/sync-exc.sh"
wsl -e bash "/mnt/e/新建文件夹 (2)/scripts/qemu-dint.sh"
```

## 7. 三个仓库补丁（必须删 tree 才生效）

```
~/UniXNU/patches/xnu/zzzz-chenfeng-bringup.patch
~/UniXNU/patches/xnu/zzzz-chenfeng-bzero.patch
~/UniXNU/patches/xnu/zzzz-chenfeng-kstack.patch
```

## 8. 详细记录

全部根因、实验、结论与截图见 [STATUS.md](STATUS.md) 第 14–67 节；截图在 `logs-shots/`（`cf-panic*.png`）。
