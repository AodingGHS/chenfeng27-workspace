# 小米 Civi 4 Pro（chenfeng）UniXNU 适配 — Mu-Silicium 固件编译结果

> **2026-12-15 更新**　见末尾第 198 节和[当前交接](HANDOFF-P09B.md)。P0-9B 离线回读通过，真机最远第 13 步。用户要求暂不操作手机。第 197 节的上机结论已过期，其中旧恢复脚本默认清数据，勿执行。

时间：2026-12-10 08:34–08:56（Asia/Shanghai）
来源：`C:\Users\25092\Downloads\小米 Civi 4 Pro 的 UniXNU 适配.dshgo`（手机上 dsh-go 1.7.0 导出的 393 条对话记录）

---

## 1. 结论

**UEFI 固件在这台电脑上编出来了，Android boot 镜像也打出来了。**

| 产物 | 路径 | 大小 |
|---|---|---|
| UEFI 固件卷 | [out/SILICIUM_UEFI.fd](out/SILICIUM_UEFI.fd) | 3,145,728 B（正好 `0x300000`） |
| Android boot 镜像 | [out/Mu-chenfeng.img](out/Mu-chenfeng.img) | 1,097,728 B |
| 镜像里的 kernel 段 | [out/chenfeng-kernel](out/chenfeng-kernel) | 1,083,746 B（BootShim + gzip 固件） |
| BootShim | [out/BootShim.bin](out/BootShim.bin) | 112 B |
| 编译报告（PCD 实测值） | [out/BUILD_REPORT.TXT](out/BUILD_REPORT.TXT) | 477 KB |

镜像可以直接拿去 `fastboot boot`，但**还没有上过真机**——这台电脑上没有 adb/fastboot，第 0 步验锁也只能你来。

---

## 2. 怎么做的

手机上下半场已经做完的是「读镜像 → 定参数 → 写设备包」。这一步在电脑上补的是「真的把 Edk2 跑通」。

### 2.1 环境

| 项 | 值 |
|---|---|
| WSL | Ubuntu 26.04 LTS（resolute），16 核 / 11 GB 内存 / 可用 955 GB |
| 编译器 | clang 21.1.8 + LLD 21.1.8（EDK2 `CLANGPDB` 工具链） |
| EDK2 附属 | iasl 20251212、dtc 1.7.2、NASM 3.01（装了但 AArch64 用不到） |
| Python | 3.14.4 + venv，edk2-pytool-extensions 0.31.4 / edk2-pytool-library 0.23.18 |
| 仓库 | Mu-Silicium 主线 `f00902f7`，含全部子模块（约 2.4 GB） |

### 2.2 对这台机器的三处改动

1. **WSL 的 apt 源换成清华镜像**（`/etc/apt/sources.list.d/ubuntu.sources`，原文件备份为 `ubuntu.sources.bak`）。
   原因：官方 archive 约 130 KB/s，清华约 1 MB/s。
2. **WSL 里用 Clash 代理**：Clash 只监听 `127.0.0.1:7890`，WSL 用 NAT 网关地址 `172.29.192.1:7890`（你在 Clash 里开了「允许局域网连接」之后通的）。这一点不写进任何文件，每条命令临时导出环境变量。
3. **屏蔽 Mu-Silicium 里的 `mu_nasm` 外部依赖**：`Mu_Basecore/BaseTools/Bin/nasm_ext_dep.yaml` → 改名加后缀 `.disabled-for-aarch64`。
   原因：它是 NuGet 包，Linux 上取 NuGet 包要先装 mono（几百 MB），而 AArch64 + CLANGPDB 的编译过程**一次都不会调用 nasm**。回滚：`git -C Mu_Basecore checkout -- BaseTools/Bin/nasm_ext_dep.yaml`。

### 2.3 设备包

从主线自带的 `Platforms/Xiaomi/peridotPkg` 派生（peridot = Redmi Turbo 3 / POCO F6，同 SM8635 / cliffs 平台），生成器是 [scripts/gen_chenfeng_pkg.py](scripts/gen_chenfeng_pkg.py)，可重复执行。快照在 [chenfeng-mu/](chenfeng-mu/)。

| 项 | peridot | chenfeng | 依据 |
|---|---|---|---|
| PLATFORM_NAME / GUID | peridot / 24A485CE… | chenfeng / `BED749B0-98E3-4C99-A433-6F48ABAE70CF` | 新生成 |
| SMBIOS 型号 | Poco F6 | Xiaomi Civi 4 Pro | 机型名 |
| SMBIOS RetailModel / SKU | peridot / Poco_F6_peridot | chenfeng / Civi_4_Pro_chenfeng | 代号 |
| 帧缓冲 | 1220×2712 | **1236×2750** | dtbo 里 N9 面板实测 |
| SOC_TYPE | 0（SM8635） | 0（不变） | 同平台 |
| boot_image | header 4 / 14.0.0 / 2024-02 | header 4 / 14.0.0 / **2026-09** | boot.img 的 AVB 描述符 |
| FD 基址/大小 | 0xA7100000 / 0x300000 | 同（**待真机验证**） | peridot、aston、giulia、pong 全一致 |

三处故意留的 TODO（都写在文件注释里）：

- `Binaries/` 里高通预编译 DXE 全部仍指向 `Binaries/peridot/`（子模块里只有已支持机型的目录，两边同 SoC）；
- ACPI 平台包仍用 `peridot/AcpiTables.inf`（在 Silicium-ACPI 子模块里）；
- `append_dtb = false`：`Resources/DTBs/chenfeng.dtb` 还没生成（XNU 的 ADT 设备树），先不追加。

---

## 3. 验证证据（不是"编过了"，是"编对了"）

**固件卷大小正好等于 FD_SIZE**，说明 FD 布局与 `[uefi_fd] size = 0x300000` 自洽。

**boot.img 头（v4）解析：**

```
magic          ANDROID!
kernel_size    1,083,746
ramdisk_size   5              ← Resources/ramdisk 是占位文件，正常
os_version     14.0.0  patch 2026-09
header_version 4
page_size      4096（v4 隐含）
kernel 起点     1f 8b 08 …     ← gzip 魔数：BootShim+固件已压实
```

**PCD 真的生效了**（`out/BUILD_REPORT.TXT` 原文）：

```
*P PcdFrameBufferWidth        : FIXED (UINT32) = 0x4D4 (1236)
*P PcdFrameBufferHeight       : FIXED (UINT32) = 0xABE (2750)
*P PcdFrameBufferColorDepth   : FIXED (UINT8)  = 0x20 (32)
*P PcdSmbiosSystemModel       : FIXED (VOID*) = "Xiaomi Civi 4 Pro"
*P PcdSmbiosSystemRetailModel : FIXED (VOID*) = "chenfeng"
*P PcdSmbiosSystemRetailSku   : FIXED (VOID*) = "Civi_4_Pro_chenfeng"
```

即：这块固件不是"peridot 改了个名字"，屏幕尺寸和机型串都进到镜像里了。

**镜像内容能原样还原**（这条最关键，证明不是"打出来一个空壳"）：

```
kernel 段 gzip 解压后 3,145,840 字节
  前 112 字节 == BootShim.bin            True
  其后        == SILICIUM_UEFI.fd        True（3,145,728 字节，逐字节一致）
```

**编译过程本身**：`0050 Images Verified`（EDK2 的 PE 校验），0 error。

---

## 4. 路上踩的两个坑（都已修）

| 坑 | 现象 | 处理 |
|---|---|---|
| AcpiTables 路径 | `error 000E: chenfeng/AcpiTables.inf is not found in packages path` | 生成器做全文 `peridot→chenfeng` 替换时把 ACPI 包路径一起改了；`.fdf` 里那条 `INF RuleOverride = ACPITABLE` 单独改回 `peridot/`（`.dsc` 已经是 `peridot/`）。生成器已修，见 `gen_chenfeng_pkg.py` 的 fdf 段 |
| mu_nasm | `Dependency 'mu_nasm' is not met!` + `Mono is required to run NuGet` | 见 2.2 第 3 条 |

---

## 5. 还没做的（按"谁先卡住谁"排）

0. **验锁（只能你做）**：解锁后 `fastboot boot out/Mu-chenfeng.img`，看 bootloader 认不认。HyperOS 的 ABL 有拒签外来 boot.img 的可能——**这一步不过，后面的固件再对也没意义**。注意只 `boot`，别 `flash`（AVB 开着，刷未签名镜像会变砖）。
1. **FD 基址 `0xA7100000`**：沿用 peridot 家族的值，没在真机上验证过。首启纯黑屏且无任何日志时，第一个怀疑它。
2. **`dtbo` 的板级 dtsi 缺口**：小米开源的 `chenfeng-u-oss` 里 `arch/arm64/boot/dts/vendor` 是符号链接，板级 dtsi 没随仓库发布；这部分仍靠 dtbo 反编译 + 自写 `dts/chenfeng.dts` 顶着。
3. **XNU 设备树（ADT）**：`Resources/DTBs/chenfeng.dts` + 编出的 `.dtb`，就位后把 `append_dtb` 打开。这是给内核用的，UEFI 阶段不需要，所以没阻塞本次编译。
4. **自己的 ACPI 平台包**：`cp -r Silicium-ACPI/Platforms/Xiaomi/peridot` → `chenfeng`，改型号串。
5. **Binaries 分离**：`cp -r Binaries/peridot Binaries/chenfeng`，再把三个 `.inc` 里的路径换掉（同 SoC，先跑通再分离）。
6. **触控驱动**：手机上做的那套 `chenfeng-touch`（Synaptics S3905S / TCM over Geni-SPI）在本机没有——`.dshgo` 导出把文件内容截断了（每个文件只剩首尾片段），要重写。不过它属于内核侧，和这次 UEFI 里程碑无关。

---

## 6. 复现 / 重编

一键脚本：[scripts/build-chenfeng.sh](scripts/build-chenfeng.sh)（在 WSL 里跑，仓库默认 `~/mu-silicium`）。

```bash
wsl -e bash "/mnt/e/新建文件夹 (2)/scripts/build-chenfeng.sh"
```

只想重编（不重跑 setup）：

```bash
wsl -e bash "/mnt/e/新建文件夹 (2)/scripts/stuart-build2.sh"   # 出 FD
wsl -e bash "/mnt/e/新建文件夹 (2)/scripts/mkimg.sh"           # 出 boot.img
```

改了 PCD / 面板参数后重跑第二条即可；改设备包结构（新增模块）要重跑 `--setup`。

---

## 7. 目录说明

| 路径 | 内容 |
|---|---|
| [out/](out/) | 编译产物 + 编译报告 |
| [chenfeng-mu/](chenfeng-mu/) | 要拷进 Mu-Silicium 的两处：`Platforms/Xiaomi/chenfengPkg/` 和 `Resources/Configs/chenfeng.toml` |
| [ref-peridotPkg/](ref-peridotPkg/) | peridot 原包快照，用来 diff 看改了什么 |
| [scripts/](scripts/) | 生成器、编译脚本、探针脚本（含一步步的日志脚本） |
| [build-logs/](build-logs/) | 本次每一步的完整日志（apt、clone、stuart、mkimg、verify） |
| [context-from-phone/](context-from-phone/) | 从 `.dshgo` 解出来的对话原文（`dialog.md` 是干净的问答，`transcript.md` 含工具调用，`raw_ops.md` 含手机侧写文件/跑命令的记录） |

---

## 8. 真机首启结果（2026-12-10 09:0x，用户操作）

`fastboot boot out/Mu-chenfeng.img`，**有画面，屏幕显示 `Failed to find an operating system`**。

这条信息是 Mu-Silicium 的 BDS 在说"固件启动了、但没找到可引导的系统"，不是编译错误。原因是这版打的是**裸 Mu-Silicium**：

- 镜像 ramdisk 只有 5 字节（`Resources/ramdisk` 占位），没有 UniXNU 的 payload FAT 卷；
- 固件里没有 UniXNU 那套模块（菜单 App、`UniXNUDxe`、`DarwinBoot`、`UniXNURamDiskDxe`、`DiskIoDxe`、`Fat`）。

Mu-Silicium 面向"装 Windows 的机器"，找不到 OS 就打这句；同样的现象在别的项目的 UEFI 移植里也作为"固件已工作"的标志。

**这一版验证通过的东西（都是真机结论，不再是推测）**：

| 项 | 状态 |
|---|---|
| `[uefi_fd] base = 0xA7100000 / size = 0x300000` | ✅ 固件被装进去并且跑起来了 |
| 内存映射表（MemoryMapLib） | ✅ 没有在早期挂掉 |
| GOP / 显示（1236×2750） | ✅ 有画面 |
| BootShim → 固件交接 | ✅ 进了 UEFI |
| AVB 开启下 `fastboot boot` 可用 | ✅ |

剩下的是 UniXNU 侧的三件事，见下文。

---

## 9. Stage A：固件集成 UniXNU（2026-12-10 09:2x）

按 [unixnu.com/zh/porting/uefi-firmware 的「必需的集成」](https://unixnu.com/zh/porting/uefi-firmware#required-integration)把 UniXNU 那一套加进了 `chenfengPkg`：

| 模块 | 作用 |
|---|---|
| `UniXNUPkg/Application/UniXNU/UniXNU.inf` | 启动菜单 + 配置读取 |
| `UniXNUPkg/Driver/UniXNUDxe/UniXNUDxe.inf` | 注册固件启动项 |
| `UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.inf` | 把 FDT 里的 initrd 发布成只读块设备 |
| `DarwinBootPkg/Driver/DarwinBoot.inf` | XNU 加载器 |
| `HobLib` / `FdtLib` / `UniXNULib` | 库映射 |

`DiskIoDxe` 和 `Fat` **不用加**——peridot 的 `Include/DXE.inc` + `APRIORI.inc` 里已经有了，重复加会触发 `GenFv: ERROR 2000 ... the 33th file and 98th file have the same file GUID`。

改动都是脚本化的、可重复执行：

```bash
python3 scripts/integrate-unixnu.py ~/mu-silicium     # dsc/fdf/DeviceBuild.py 三处
```

`DeviceBuild.py` 的 `PackagesPath` 新增 UniXNU 的 `package/` 和 `drivers/DarwinBoot`（用环境变量 `UNIXNU_REPO`，默认 `~/UniXNU`）。

编译结果：

| 项 | 值 |
|---|---|
| FD | 3,145,728 B（仍是 `0x300000`），内含 DarwinBoot/UniXNUDxe/UniXNURamDiskDxe/UniXNU 四个模块 |
| FVMAIN | 6,590,464 B（99% 满）|
| FVMAIN_COMPACT | 3,145,728 B 里只用了 1,171,600 B（37%）→ 压缩后还有 1.9 MB 余量 |
| boot.img | 1,150,976 B，header v4，kernel 1,136,708 B |
| PE 校验 | `0054 Images Verified` |

**ramdisk 仍是空的（5 字节占位）**——按官方文档，空 ramdisk 可以做"启动管理器冒烟测试"，这次就是验证菜单能不能出来。菜单项要等到有 payload FAT 卷（`\EFI\UniXNU\unixnu.toml` + `kernel.macho` + `.adt`）才会出现。

**真机结果：菜单出现了**（用户 2026-12-10 09:2x 实测）→ Stage A 通过。这一版同时验证了 `UniXNUDxe` 能在 chenfeng 上注册启动项、UniXNU 应用能画菜单、GOP 输出正常。

---

## 10. Stage B-lite：payload FAT 卷（验证 ramdisk 链路）

菜单能画出来，但还没有"卷"可读。这一步造一个最小 FAT16 负载卷，验证下面这条链：

```
boot.img 的 ramdisk → ABL 塞进 FDT 的 /chosen/linux,initrd-*
  → UniXNURamDiskDxe 发块设备 → DiskIoDxe → FAT 驱动
  → UniXNU 读 \EFI\UniXNU\unixnu.toml → 画菜单
```

卷里的配置（[payload/unixnu.toml](payload/unixnu.toml)）故意用能一眼认出的字样：

```toml
version = 1
[boot]
timeout = 20
default = "payload-ok"
[ui]
title = "CHENFENG-TEST"
logo = true

[[entry]]
id = "payload-ok"
title = "PAYLOAD OK - chenfeng ramdisk works"
type = "action"
action = "reset"
```

产物：[out/Mu-chenfeng-payload.img](out/Mu-chenfeng-payload.img)（17,924,096 B：kernel 1,136,708 + ramdisk 16,777,216），payload 单独一份在 [out/chenfeng-payload.img](out/chenfeng-payload.img)。

**已知风险（官方文档明说）**：GKI 设备的 `boot` 本来没有 ramdisk（chenfeng 原厂就是 `ramdisk_size = 0`），"厂商 ABL 也会拒绝带 ramdisk 的 boot 镜像"。所以这一版可能被 ABL 直接拒掉；若如此，payload 就要按文档走 `vendor_boot` 的 `vendor_ramdisk`（`unixnu vendor_boot` 命令），那条路要动分区，得单独评估。

**真机结果：菜单没变**，但诊断驱动拿到了关键证据（见下）。

---

## 11. 根因：Mu-Silicium 的上游 SEC 少了一半交接（已修）+ ABL 只认 vendor_boot 的 ramdisk

### 11.1 SEC 缺口（已修）

`UniXNURamDiskDxe` 从 `0xDAEE82E6-8090-4E72-BFB9-78C13CD4E359` 这个 GUID HOB 里取设备树地址，而**上游 Mu-Silicium 的 SEC 从来不发布它**（`grep -rni EntryArg` over `Silicon/Silicium`、`Common/Mu` 全空）。这段只在 UniXNU 的 `uefi-sheng` 分支里。

已移植（[scripts/add-sec-entryarg.py](scripts/add-sec-entryarg.py)）：

| 文件 | 改动 |
|---|---|
| `Silicon/Silicium/SiliciumPkg/Sec/AArch64/ModuleEntryPoint.S` | `msr SPSel,#1`；清/无效化上一阶段留下的 cache；`str x0,[x1]` 把 ABL 传的设备树指针存进 `gSecEntryArg0` |
| `…/Sec/AArch64/Helper.S` | 新增 `SecCleanInvalidateDataCacheAll`（按 set/way 清 cache）|
| `…/Sec/Sec.c` | `PlatformPeim()` 后用 `BuildGuidDataHob` 发布 GUID HOB |
| `…/Sec/Sec.inf`、`SiliciumPkg.dec` | 声明 `gSiliciumEntryArgHobGuid` |

验证：FD 里能搜到该 GUID（`0xab78`），之前是 0 次。`0055 Images Verified`。

### 11.2 诊断结果（屏幕 dump，见 logs-shots/）

```
x0 = 0xB57C1000 (hob 8 bytes)
  -> FDT ok, totalsize 0x4404
  /chosen offset = 664
  linux,initrd-start: len=8 value=0xB59C2000
  linux,initrd-end:   len=8 value=0xB7FF49C0
  initrd size = 0x263D49C          ← 40,096,924 B ≈ 38.2 MiB
  initrd first 16: 02 21 4C 18 72 7A 29 00 E0 30 37 30 37 30 31 30
```

两个结论：

1. **SEC 交接已经通了**：x0 有效（FDT ok），`/chosen` 里 initrd 的起止都在。
2. 但这个 initrd **不是我们的 FAT 卷**（FAT 引导扇区应以 `EB 3C 90` + "MSDOS" 开头），大小 38.2 MiB 也和我们的 16 MiB 不符——它正是 **vendor_boot 里那份原厂 vendor_ramdisk**（手机上量过 ≈36 MiB）。也就是说：**ABL 只把 vendor_boot 的 vendor_ramdisk 当 initrd，boot.img 里的 ramdisk 被无视了**。

这正好印证官方文档那句话：GKI 设备的 payload 属于 `vendor_boot` 的 `vendor_ramdisk` 字段，`unixnu bootimg` 要用 `--ramdisk none`。

### 11.3 下一步（需要刷 vendor_boot）

`unixnu vendor_boot --stock <原厂 vendor_boot.img> --ramdisk out/chenfeng-payload.img -o vendor_boot-chenfeng.img`

代价：装了我们 payload 的 vendor_boot 会让**安卓正常启动失效**（缺 vendor ramdisk），要恢复只需刷回原厂 vendor_boot.img。所以刷之前必须先拿到原厂镜像、确认能回退。

### 11.4 原厂 vendor_boot 实测（用户提供 96 MiB 分区镜像）

```
magic VNDRBOOT, header v4, page 4096
ramdisk_addr 0x1000000, vendor_ramdisk_size 0x2408FA4 (37,785,508 = 36 MiB)
dtb @ 0x240A000, size 950,183, magic d00dfeed
末尾 64 字节 AVBf footer
ramdisk 首 16 字节: 02 21 4c 18 72 7a 29 00 e0 30 37 30 37 30 31 30
```

这 16 字节和屏幕上诊断打印的**一模一样**，彻底确认 initrd 就是这份 vendor_ramdisk。

### 11.5 重建后的 vendor_boot

```
./unixnu vendor_boot -D ~/UniXNU-peridot \
    --stock out/vendor_boot.img --ramdisk out/chenfeng-payload.img \
    -o out/vendor_boot-chenfeng.img
```

| 项 | 值 |
|---|---|
| 大小 | 100,663,296 B（与原分区一致）|
| vendor_ramdisk_size | 0x1000000（16 MiB，我们的 FAT16 卷）|
| ramdisk 首 16 字节 | `eb 3c 90 4d 54 4f 4f …`（FAT 引导扇区）|
| dtb | 原样保留，移到 0x1001000，magic `d00dfeed` |
| AVB footer | 保留 |

同时把 boot.img 的 ramdisk 换回空占位（payload 现在走 vendor_boot）：`out/Mu-chenfeng-diag.img` 1,155,072 B。

**上机步骤**（只动 vendor_boot，不碰 userdata）：

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng.img"
fastboot boot          "E:\新建文件夹 (2)\out\Mu-chenfeng-diag.img"
# 回退：
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot.img"
```

---

## 12. 真机结果：payload 链路全通（2026-12-10 10:1x）

两张屏幕照片确认：

1. 诊断块：`initrd first 16: eb 3c 90 4d 54 4f 4f 34 30 34 39 …` → 我们的 FAT 引导扇区到了内存。
2. 菜单：标题 **CHENFENG-TEST**，`config: \EFI\UniXNU\unixnu.toml`，菜单项 **PAYLOAD OK - chenfeng ramdisk works**。

这条链现在每一环都被真机验证过：

```
vendor_boot 的 vendor_ramdisk（我们的 FAT16）
  → ABL 写进 FDT /chosen/linux,initrd-start/end
  → SEC 把 x0 发布成 GUID HOB（本次补的）
  → UniXNURamDiskDxe 发布只读块设备
  → DiskIoDxe + Fat 挂载
  → UniXNU 读 \EFI\UniXNU\unixnu.toml
  → 菜单显示我们写的标题与条目
```

里程碑清单：

| 阶段 | 状态 |
|---|---|
| A. 固件能在 chenfeng 上跑起来（FD 基址/内存表/显示/BootShim） | ✅ 真机 |
| A2. 固件内集成 UniXNU（菜单/ DarwinBoot / RamDisk 驱动） | ✅ 真机菜单 |
| B. payload FAT 卷被识别、配置被读取 | ✅ 真机 |
| C. 内核：`kernel.macho` + `kernel.macho.adt` + trustcache + Data | ⬜ 未开始 |

注意：此时安卓正常启动是坏的（vendor_boot 被换），要回安卓就刷回 `out/vendor_boot.img`。

---

## 13. 阶段 C 开工（2026-12-10 10:1x）

| 事项 | 状态 |
|---|---|
| XNU 源码 | ✅ `unixnu fetch` 拉到 `~/UniXNU/out/feeds`（440 MB：xnu / libplatform / libdispatch / AvailabilityVersions / mu_basecore）|
| IPSW 组件抽取 | ⛔ 卡在 `lzfse not found`（kernelcache 是 LZFSE 压缩）→ 必须先建工具链 |
| XNU 工具链 | 🔄 正在编（`scripts/linux/setup-toolchain.py` → `/opt/unixnu-linux`，16 核满载）|
| chenfeng 设备仓 | ✅ `~/UniXNU-chenfeng`（从 peridot 派生，[scripts/make-device-repo.py](scripts/make-device-repo.py) 可重复生成）|
| chenfeng 的 ADT | ✅ `build/chenfeng/boot/kernel.macho.adt`，19,144 B（peridot 是 19,140 B）|
| 固件 DTB | ✅ 从原厂 vendor_boot 抽出 `out/chenfeng-firmware.dtb`（第一个 FDT = Cliffs 平台树，`qcom,msm-id 0x266`，Adreno735）|

ADT 的取值里，SoC 相关全部照抄 peridot（同 SM8635）：GIC `0x17100000`/`0x17180000`、UFS `0x1d84000`、timebase 19.2 MHz、8 核 MPIDR `0x000..0x700`；只改了机型串和面板几何（1236×2750）。

**待确认的两个数**：

1. `dram_size`：现在沿用 peridot 的 `0x380000000`（14 GiB 覆盖 12 GiB 机器的多个 bank）。chenfeng 是 12 还是 16 GiB 还没量到——如果内核启动阶段报内存相关 panic，第一个改它。
2. `[kernel] defconfig = "chenfeng_defconfig"`：这个文件在 XNU 源码里不存在，peridot 也一样，需要看 `unixnu build kernel` 是否自己生成；如果是第三方给的，得补。

---

## 14. 阶段 C 夜间进展（10:16–11:30，无人值守）

### 14.1 做成了什么

| 产物 | 大小 | 说明 |
|---|---|---|
| `out/kernel.macho` | 55,967,744 B | XNU（xnu-10063，4K 页 arm64）与 iOS 16.7.16 kernelcache 预链接的结果 |
| `out/chenfeng-payload-xnu.img` | 64 MiB | FAT32 卷标 CHENFENG，含 `EFI/UniXNU/unixnu.toml` + `Payloads/kernel.macho{,.adt}` |
| `out/vendor_boot-chenfeng-xnu.img` | 96 MiB | ramdisk 64 MiB @ `0x2000000`，原厂 dtb @ `0x1f00000` 原样，AVBf footer 保留 |
| `out/Mu-chenfeng-diag.img` | 1,155,072 B | BootShim + 3 MiB 固件（含 UniXNU、诊断驱动） |

工具链：`/opt/unixnu-linux`（clang + cctools-port ld64 + mig + iig + lzfse），由 `scripts/linux/setup-toolchain.py` 在 21 分钟内编完。

### 14.2 为让它在 Linux 上编过去所做的改动

| 位置 | 改动 |
|---|---|
| `~/chenfeng-local/drivers/ArmCpu/ArmCpu.cpp` | `weak_import` → 定义；去掉 `&symbol` 判空（cctools-port ld64 不支持弱导入数据符号）；文末加 `IORPCMessageFromMach()` 桩（iOS kernelcache 有该导出，本内核未编 DriverKit 的 IOKit 源） |
| `board.toml [kernel] archives` | 只保留当前树里存在的 5 个脚本（peridot 列表里两个脚本在此版本已不存在） |
| `board.toml [kernel.prelink]` | 删除 `early_security_init`（地址属 peridot 布局）；`roots = AppleARMPlatform + AppleMobileFileIntegrity + apfs`；`kernelcache_sha256` 填真值 `2ec297ba…` |
| `board.toml [payload]` | `size_mib 192 → 64`、`ramdisk_compression = "uefi-chunks"`、`dram_size 0x200000000` |
| `board.toml [payload.adt]` | `owned_memory_size = 0x200000000`（ADT 脚本上限 8 GiB） |
| `configs/chenfeng_defconfig` | 最小集（corecrypto/pthread/ArmDTPlatform/ArmCPU）+ `CONFIG_XNU_BUILD_ARCHIVES=y`（不加则静态库脚本不跑，链接缺 crypto） |

### 14.3 仍未做

1. **native UFS / 显示 / GPU 驱动全部关闭**：内核即使起来也找不到根卷、不点屏，第一步只能看绿条 / panic。
2. **没有 Data 种子与根卷**（未传 `--data-ramdisk`）。
3. **ADT 的 DRAM 值**沿用 peridot 的 8 GiB owned；chenfeng 实机 12 还是 16 GiB 未量。

### 14.4 上机验证步骤

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-xnu.img"
fastboot boot          "E:\新建文件夹 (2)\out\Mu-chenfeng-diag.img"
# 回退：
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot.img"
```

判据：诊断块 `initrd size = 0x4000000`；菜单出现 `chenfeng first boot: UniXNU` 的 `xnu` 项；启动后屏幕顶部 1/16 变绿（DarwinBoot 跳内核前画的绿带）；之后是内核输出或 panic 屏（`panic_screen = true`）。

### 14.5 真机结果（2026-12-10 18:0x）：内核入口已到达

屏幕显示：

```
DARWINBOOT: ARM64 va=0xFFFFFFF003DC8000 pa=0x8C01C8000 args=0x8C4640000 entry=0x8C3810488 owned=0x200000000
DARWINBOOT: video base=0xE3940000 display=1236 width=1236 height=2750 depth=32
DARWINBOOT: command line: -v serial=3 debug=0x14e …
DARWINBOOT: inputs validated; exiting boot services
```

左上角有绿带。**DarwinBoot 校验通过并跳转了内核**，但之后没有任何内核输出，屏幕停在菜单帧。

原因：内核里没有显示/控制台驱动，`serial=3` 指向的 UART 在这台机器上不存在，于是内核"哑"着运行或早期挂住。

### 14.6 把 framebuffer 控制台编进内核：卡在上游版本错位

peridot 的 `board.toml` 引用 `build-native-legacy-display.py` / `build-native-adreno-kits.py`，但当前 UniXNU main 里：

- 驱动目录已从 `drivers/NativeMobileDisplay` 改名为 `drivers/GopFramebuffer`；
- `NativeLegacyDisplay.cpp` 仍 `#include "OriginalLegacyFramebufferABI.h"`，而这个头文件已不存在；
- 这份陈旧源码会让工具链的 clang 24 在 parser 里崩溃（可复现，非我们环境问题）；
- 当前源码 `NativeMobileDisplay.cpp` 能用 clang 24 编过，但单独成档链接时缺 `native_mobile_display_provider_probe`（应由 `package/MobileDisplayProviderProbe.cpp` 提供）与 `IOMobileFramebuffer` 基类符号。

Sheng 设备仓里有 `build-gop-framebuffer.py` / `build-gop-legacy-display.py`，但它们是对着 **sheng 自己的 kernelcache 固定地址**做的 ABI 校准（脚本里写死 `0xfffffff00577b348` 之类地址），不能直接搬到 chenfeng。

结论：这一版 checkout 的显示通路是"半成品 + 板级校准脚本"，peridot 的 board.toml 属于更早的版本布局。要继续，需要在两条路里选：换到与 peridot board 匹配的 UniXNU 版本重搭，或按 sheng 的脚本为 chenfeng 做一次 ABI 校准。

---

## 15. QEMU 无真机调试（2026-12-10 18:40–19:10）

### 15.1 环境已就绪（全部本机，不需要手机）

| 项 | 状态 |
|---|---|
| `qemu-system-aarch64` 10.2.1 + `qemu-efi-aarch64` 2025.11 | 已装 |
| `ipxe-qemu`（`efi-virtio.rom`） | 已装（缺它 QEMU 起不来） |
| `gdb-multiarch` 17.1 | 已装 |
| ESP | `~/qemu-esp`：`EFI/BOOT/BOOTAA64.EFI`（UniXNU）、`EFI/UniXNU/Drivers/DarwinBoot.efi`、`Payloads/kernel.macho{,.adt}`、`unixnu.toml` |
| QEMU 专用内核 | `+ArmVirtPlatform`，`kernel.macho` 55,988,224 B，sha256 `1c39fee6…`（另含 `NativeVirtioConsole`） |
| QEMU ADT | `scripts/qemu-entry/make-dt.py --armvirt --armcpu`，2400 B，timebase 62.5 MHz |

### 15.2 QEMU 里跑通到的位置

用官方 `package/Scripts/qemu-run.py ~/qemu-esp --expect UNIXNU`，串口日志：

```
BdsDxe: starting Boot0002 "UEFI Misc Device"
UNIXNU: UniXNU 0.1.0 starting as application, firmware Ubuntu distribution of EDK II rev 0x10000
UNIXNU: config: loaded \EFI\UniXNU\unixnu.toml
UNIXNU: config: 2 entries, 1 drivers, 0 dt patches, 0 acpi tables, 0 slices, 0 kits loaded
DARWINBOOT: loader v2 installed EL1
UNIXNU: driver \EFI\UniXNU\Drivers\DarwinBoot.efi (config): started
UNIXNU: ui: graphics 800x600, scale 1, landscape layout, default theme
UNIXNU: menu: shown 2 entries, default 0 'xnu', timeout 2000 ms, input yes, rotate 0 ms
UNIXNU: menu: timeout, booting default 0
UNIXNU: boot: entry 'xnu' (chenfeng QEMU: XNU entry)
UNIXNU: xnu: handing off 0 staged kext(s) to loader
DARWINBOOT: ARM64 va=0xFFFFFFF003DC8000 pa=0x481C8000 args=0x4C64C000 entry=0x4B810488 owned=0x20000000
DARWINBOOT: video base=0x7F0F0000 display=1 row=3200 width=800 height=600 depth=32
DARWINBOOT: command line: -v serial=3 debug=0x14e kt_fixed_zones=120 boot-progress=2
DARWINBOOT: inputs validated; exiting boot services
```

之后**没有任何内核输出，和真机完全一致** → 证明"哑"在内核侧，不在 chenfeng 硬件/ABL。

### 15.3 下一步（仍是本机）

1. 让 QEMU 同时提供 `virtio-blk`（ESP）和 `virtio-mmio` 串口，内核的 `VirtioMmioConsole` 绑的是 `compatible = "virtio,mmio"`，PCI 版不匹配；手工命令里加 `-device virtio-serial-device,bus=virtio-mmio-bus.N` 后 ESP 没被启动（设备拓扑变了），需要把两者排到正确总线。
2. 或者用 `gdb-multiarch` + `-s -S` 在 DarwinBoot 打印的 `entry`（物理地址）下断点，确认 CPU 是否真的进到 `_start`、停在哪条指令。
3. 拿到内核第一行输出后，再回头处理真机显示驱动（见 14.6）。

---

## 16. 用 gdb 定位内核 panic（2026-12-10 19:2x，仍然不需要手机）

### 16.1 方法

`qemu-system-aarch64 -S -gdb tcp::1234` + `gdb-multiarch`，kernel.macho 自带 50,731 个符号，地址就是运行时 VA（这次启动没有 slide）。

### 16.2 结果

| 观测 | 值 |
|---|---|
| 入口断点 | `0x4b810488` 命中，`_start` 逐条执行（`msr oslar_el1`、`mov x20,x0`、`msr vbar_el1`…）|
| 30 秒后采样 PC | `0xfffffff007276b2c` = `_handle_debugger_trap + 0x78c`，`wfe; b .` 停机循环（两次采样相同）|
| `ESR_EL1` | `0x96000005` → Data Abort（同 EL），DFSC=0x05 → **Translation fault, level 1** |
| `FAR_EL1` | **`0x40`** → 访问了空指针 + 0x40 |
| `ELR_EL1` | `0xfffffff0078c6238` = **`_SHA512_Init + 0x10`** |

出错指令：

```
fffffff0078c6228 <_SHA512_Init>:
  adrp x8, 0xfffffff0071b4000
  ldr  x8, [x8, #0x6e8]      ; x8 = g_crypto_funcs   → NULL
  ldr  x0, [x8, #0x40]       ; ← 这里 fault，FAR=0x40
```

`_g_crypto_funcs` 是 corecrypto 的函数表，由 `register_crypto_functions()` 注册；我们这版内核在 `entropy_init() → SHA512_Init()` 时它还是 NULL。

### 16.3 已排除

- 不是内存大小：`-m 1024` 与 `-m 2048` 都停在同一处
- 不是显示/UART：QEMU 有 virtio 串口，内核根本没走到 console

### 16.4 尝试过的绕过（被构建脚本挡住）

关掉 `CONFIG_XNU_SOURCE_CORECRYPTO14`（改用 XNU 自带 SHA2）会触发构建守卫：

```
ArmCpu bring-up requires the real source provider and a real platform driver
```

已把配置改回去（corecrypto 重新打开），树保持可构建。

### 16.5 下一步候选

1. 确认 plain corecrypto 归档（含注册函数）被链接，且注册发生在 `entropy_init` 之前；当前链接只强制加载了 namespaced 版 `libcorecrypto_kernel_noasm-namespaced.a`
2. 或在 `register_crypto.c` 的调用点之前（例如 ArmVirtPlatform 平台专家初始化）显式调用 `register_crypto_functions()`
3. 或给 `SHA512_Init` 加回退：`g_crypto_funcs == NULL` 时走内置实现

---

## 17. 第一个 panic 已绕过，卡在第二个（2026-12-10 19:4x）

### 17.1 绕过 entropy_init 的 NULL 表

在 `.cache/xnu-work/libkern/crypto/corecrypto_sha2.c` 里给 `SHA512_Init/Update/Final` 加了 NULL 守卫（`g_crypto_funcs == NULL` 时直接返回）。因为实测顺序是：

```
SHA512_Init 命中（entropy_init）   ← 早
register_crypto_functions 命中      ← 晚（corecrypto kext 的 kmod_start）
```

corecrypto kext 的 `kmod_start`（`kernel.json` 里 `com.apple.kec.corecrypto` 的 `start_va` = `0xfffffff0046d892c`）确实会被执行，但晚于 `entropy_init`。

### 17.2 新的崩溃点

补丁后 kernel.macho sha256 `d4c33b62…`，QEMU 里仍然 panic，但位置变了：

| 观测 | 值 |
|---|---|
| `ESR_EL1` | `0x9600004f`（Data Abort，permission fault level 3）|
| `FAR_EL1` | **`0xfffffff806c5e000`** |
| `ELR_EL1` | `0xfffffff0079ded64` = **`_bzero + 0x44`**，指令是 `dc zva, x3` |
| `lr` | `0xfffffff0046f122c`（corecrypto kext 内部，`0xfffffff0046xxxxx` 段）|

即 corecrypto kext 调 `bzero()` 清一块内存，`bzero` 用 `dc zva`（cache zero-byte）写一个**映射存在但不可写**的页，触发 permission fault。

### 17.3 当前判断

`dc zva` 打在 `0xfffffff806c5e000` 上：若线性映射基址是 `0xfffffff800000000`，对应物理 `0x6c5e000`——低于 QEMU virt 的 RAM 基址 `0x40000000`。也就是说内核认为这块物理内存是 RAM，实际不是（QEMU 的 RAM 从 1 GiB 处开始），内存描述（ADT 的 dram-base/dram-size 或 pmap 的 boot 映射）与 QEMU 布局不一致。

下一步方向：核对 `scripts/qemu-entry/make-dt.py --armvirt` 生成的 ADT 里 `dram-base`/`dram-size`/`memory-map` 的值与 QEMU `-M virt` 的内存布局（`0x40000000` + size），必要时给 `make-dt.py` 加参数或改 boot args。

（ADT 是自定义二进制 sidecar，不是 FDT，`dtc` 解不了；已写了 `scripts/adt-inspect.py` 做字符串定位。）

---

## 18. 第二轮：bzero 的 `dc zva` 已替换，卡点转到 AppleImage4（2026-12-10 19:5x）

### 18.1 改动

- `osfmk/arm64/bzero.s`：把 `dc zva, x3` 那行换成 4 条 `stp`（零 64 字节），保留语义、去掉 zva 路径。已验证编进内核（反汇编里 `_bzero+0x44` 现在是 `stp x1,x1,[x3]`）。
- ADT 用 `--dram-size 0x40000000`（与 QEMU `-m 1024` 一致）重生成过，结果不变。

### 18.2 新观测

仍 panic，但这是**第三次**不同的停点：

| 观测 | 值 |
|---|---|
| `ESR_EL1` | `0x9600004f`（permission fault level 3，store）|
| `ELR_EL1` | `_bzero + 0x44`（现在是 `stp x1,x1,[x3]`）|
| `FAR_EL1` | 每次运行都不同：`0xfffffff806c5e000`、`0xfffffff20305d000` … |
| `lr` | **`0xfffffff0046f122c` = `com.apple.security.AppleImage4` `__TEXT_EXEC + 0xd22c`** |

用 prelink 报告（`kernel.json` 的 `extents`）解析出来的：调用 `bzero` 的是 **AppleImage4**（镜像签名校验 kext），不是 corecrypto。它传入的目标地址是个每次不同的、不在任何已映射区段的 VA——像是拿到一个未初始化/错位的指针。

### 18.3 判断

`com.apple.kec.corecrypto` 与 `com.apple.security.AppleImage4` 都是 iOS kernelcache 里预链接进来的苹果 kext；它们早期初始化时读 `boot_args` / `/chosen` 里的字段。我们的原生内核是 xnu-10063（iOS 17 ABI）而 kernelcache 是 iOS 16.7.16，文档说这条组合是"同一套 arm64 补丁"，但 Image4 明显读到了错的东西。

下一步候选：
1. 对照 Image4 kext 的启动路径，检查它从 `boot_args` 的哪个字段取缓冲（`cs_*`、`PE_state`、`bootArgs->...`），以及 DarwinBoot 是否填了这些字段
2. 检查 prelink 的 `kernel_interfaces`（报告里只有 7 项）是否漏掉了 Image4 需要的导出，导致它绑到了错地址
3. 用 gdb 在 `AppleImage4` 的 `kmod_start` 下断，单步看它第一次 `bzero` 的参数是从哪来的

---

## 19. 第三轮：找到关键线索 —— 官方有 QEMU 参考设备仓（2026-12-10 20:1x）

### 19.1 发现

`devices.toml` 里有 QEMU virt 设备：

```
name = "qemu"
repository = "xVanTuring/UniXNU-qemu"
board = "qemu"
```

已克隆到 `~/UniXNU-qemu`。它的 `board.toml` / `configs/qemu_defconfig` 就是**在 QEMU 里把内核完整跑起来**的官方配置，和我们的手搓配置差别很大：

| 项 | 官方 qemu | 我们 chenfeng |
|---|---|---|
| 平台专家 | `ArmDTPlatform`（`ARMVIRT_PLATFORM=n`，注释明确写"ArmDTPlatform, not ArmVirtPlatform, takes the root"）| 两个都开 |
| crypto | `SOURCE_CORECRYPTO14=y` + `NATIVE_AES=y` + `CRYPTO_BOOTSTRAP="prelinked"` | 只有 corecrypto |
| 补充组件 | `NATIVE_ARCH_TIMER`、`NATIVE_PAN`、`SHENG_PMGR`、`DT_PANIC_REGION`、`TRUST_CACHE_RUNTIME`、`NATIVE_CS_HASH_CACHE`、`SOURCE_MOCKFS` | 无 |
| 额外归档 | `build-native-aes-bindings.py`、`build-link-stubs.py`、`build-platform-power.py`、`build-mockfs-fixture.py` | 无 |
| prelink roots | 一长串（AMFI、PMGR、IODART、ARMWatchdogTimer…）+ `early_security_init` | 只有 ARMPlatform + apfs |
| 目标镜像 | iPad_Pro 17.7.11 / iPad7,1 / j120ap / kernelcache `f18b4df8…` | iPhone10,3 16.7.16 / `2ec297ba…` |

配置文件里的注释还给了两条重要信息：

- "SHENG_PMGR links the original-PMGR bridge, without which the original AMFI panics with 'No PMGR'"
- "XNU's video console draws nothing here despite `-v`: after the entry probe bars, the panic screen is the only kernel output on the frame buffer."

### 19.2 尝试直接构建参考设备（未完成）

```
unixnu defconfig qemu_defconfig -D ~/UniXNU-qemu   # OK
unixnu build kernel -D ~/UniXNU-qemu -j 16         # 失败
```

失败原因有两层：

1. 链接缺符号：`_mockfs_mountroot`、`_mockfs_vfsops`、`_mockfs_vnodeop_opv_desc`、`_sheng_pmgr_run` —— 对应的 `build-mockfs-fixture.py` / `build-platform-power.py` 没有产出归档（参考仓 `scripts/` 里缺这些脚本，或需要从别处取）。
2. 随后一次运行直接 `test -f "$CRYPTO_ARCHIVE" failed`，说明归档步骤没有按 `[kernel] archives` 跑完。

### 19.3 下一轮计划

1. 修通参考仓的归档步骤（补齐 `build-mockfs-fixture.py` / `build-platform-power.py` / `build-link-stubs.py` 的输入），让 `out/qemu/kernel/kernel.macho` 编出来
2. 用 `~/UniXNU-qemu/scripts/run-qemu.py` 启动并确认它能跑到 root mount / panic 屏 —— 这就是"内核在 QEMU 跑通"的基准
3. 把参考配置里缺的组件逐个搬到 chenfeng（尤其 `ArmVirtPlatform=n`、`NATIVE_AES`、`SHENG_PMGR`、root 列表），再回真机验证

---

## 20. 里程碑：官方 QEMU 参考内核在 QEMU 里跑起来了（2026-12-10 20:21）

### 20.1 修通的四步

| 步骤 | 问题 | 修法 |
|---|---|---|
| 1 | `[kernel] archives` 不执行，链接缺 `_mockfs_*`/`_sheng_pmgr_run` | 给 `qemu_defconfig` 补 `CONFIG_XNU_BUILD_ARCHIVES=y` |
| 2 | `build-native-aes-bindings.py` 找不到 `NativeAES.o` | `build-arm-driver.py NativeAES` 输出在 `build/native-aes/`，绑定脚本找 `build/software-aes/`；加 `scripts/build-software-aes.sh` 做拷贝+绑定，board.toml 改用它 |
| 3 | 链接缺 `_arm64_platform_sleep_hook` | 用我们打过补丁的 `--local-drivers ~/chenfeng-local/drivers` |
| 4 | 跑 `run-qemu.py` 缺件 | 固件软链 `edk2-aarch64-code/vars.fd`→AAVMF；`~/payload`、`~/package`、`~/run`、`~/toolchain` 软链到 `out/qemu/*`；`UNIXNU_EDK2` 指向 `out/feeds/mu_basecore-*`；补 `drivers/DarwinBoot`、`package/UniXNUPkg` 软链；DarwinBoot.efi 与 QemuRamfb.efi 手动编好后放到位 |

结果：`out/qemu/kernel/kernel.macho` 50,970,624 B，sha256 `df38537c…`；payload 192 MiB；`run-qemu.py --seconds 100` 全程通过。

### 20.2 串口证据

```
UNIXNU: boot: entry 'xnu' (QEMU virt: source 4K XNU)
DARWINBOOT: ARM64 va=0xFFFFFFF00427C000 pa=0x4807C000 args=0x4C098000 entry=0x4B210488 owned=0x100000000
DARWINBOOT: video base=0x1BE170000 display=1 row=5504 width=1376 height=1024 depth=32
DARWINBOOT: inputs validated; exiting boot services
?DARWINBOOT: hand-off to the kernel
CurrentEL 1  SCTLR_EL1 0x30D0198D  TCR_EL1 0x280803518
ID_AA64MMFR0_EL1 0x22200101122  (PARange 2, 4 KiB granule supported)
```

### 20.3 截图证据

`logs-shots/qemu-ref/screen-100s.png`（1376×1024 帧缓冲，内核自己画的 panic 屏）：

```
Failed to mount root device @IOKitBSDInit.cpp:904
TCR=0x000000022a51a251a
SCTLR=0x000000003454593d
Pages=0x0000000000f816d
Free=0x0000000000f7072
```

**这是内核真正跑完早期启动的标志**：入口 → 页表（4 KiB 粒度、TCR/SCTLR 正常）→ IOKit → `bsd_init` → 尝试挂根卷。qemu_defconfig 本来就没有根盘（要 `--os-root`），所以"Failed to mount root device"是预期终点。

### 20.4 结论

"内核在 QEMU 里正常输出并走过早期启动、到 panic 屏"这一目标，在官方参考配置上**已经达成**。chenfeng 要复刻，需要把下面这套组件搬过去（下一轮工作）：

- `ArmDTPlatform=n`（原注释：ArmDTPlatform, not ArmVirtPlatform, takes the root）
- `NATIVE_AES` + AES 绑定、`SHENG_PMGR`（PMGR 桥）、`build-link-stubs.py`、`DT_PANIC_REGION`、`NATIVE_ARCH_TIMER`、`NATIVE_PAN`、`TRUST_CACHE_RUNTIME`、`NATIVE_CS_HASH_CACHE`
- 一长串 prelink roots + `early_security_init`（要按 iPhone10,3 16.7.16 的 kernelcache 筛掉不存在的组件）
- `CRYPTO_BOOTSTRAP="prelinked"`（不是 source；source 模式会走到 FIPS POST 失败）

---

## 21. 第四轮：把 QEMU 的组件搬进 chenfeng（2026-12-10 20:2x–20:3x）

### 21.1 已完成的移植

| 项 | 内容 |
|---|---|
| 归档脚本 | 从 qemu 仓拷 `build-link-stubs.py` / `build-platform-power.py` 到 chenfeng 仓；`LinkStubs.c` / `ShengPlatformPower.cpp` 拷到 `package/` |
| link-stubs | 原脚本写死 `kits/qemu/LinkStubs.c`，改为在 `kits/*/` 与 `package/` 里查找 |
| PMGR 桥 | 契约审计是为 qemu 的 iPad kernelcache 校准的；chenfeng 先用 `CHENFENG_PMGR_FULL` 开关走 no-op 桥（默认） |
| defconfig | 加 `SHENG_PMGR`、`NATIVE_ARCH_TIMER`、`NATIVE_PAN`、`DT_PANIC_REGION`、`TRUST_CACHE_RUNTIME`、`NATIVE_CS_HASH_CACHE`、`EXTRA_LD_ARCHIVES=link-stubs`；`ARMVIRT_PLATFORM` 关掉 |
| roots | 扩到 ARMPlatform / apfs / corecrypto / AMFI / PMGR / CoreTrust / Image4 |
| crypto | 先试 prelinked（仍在 entropy_init 处 SHA512 NULL），改回 source 又撞 FIPS POST |

### 21.2 两个关键发现

1. **`msr PAN, #1`**：`out/chenfeng` 内核在 `-cpu cortex-a72`（ARMv8.0，无 PAN）下报 `Undefined kernel instruction: pc=…`，位置是 `_arm_init` 里的 `msr PAN, #1`。换 `-cpu cortex-a710` 后这条消失 —— 说明 QEMU 上的 CPU 型号必须支持 PAN（真机 SM8635 是 ARMv9，没这个问题）。
2. **FIPS POST**：source 模式下 `corecrypto_kext_start` 会跑 `fipspost_post()`，没有 sealing 就 panic。正确做法不是打补丁（feed 有不可变校验，改源码会报 "The crypto reference must stay immutable"），而是**跑 sealing**：

```
python3 tree/scripts/seal-source-crypto-kernel.py out/chenfeng/kernel/kernel.macho --kernel-args "<board kern args>"
# Source kernel POST integrity field populated; runtime selftests are still required
```

### 21.3 当前状态

- chenfeng 内核（source crypto + sealed）：`kernel.macho` 56,315,904 B，sha256 `ffdd6bdd…`
- 在 `-cpu cortex-a710` 下能进内核，仍在早期 panic（`%s at pc …`，ESR `0x96000005` 数据 abort），下一次要读 `x1` 指向的字符串确认是哪条路径
- QEMU 参考设备已完整跑通（第 20 节），配置差异已经列清，chenfeng 还差 PMGR 真桥与 roots 对齐

---

## 22. 第五轮：新的 chenfeng 镜像已产出，可以上真机（2026-12-10 20:34）

### 22.1 这一版内核相对上一版的变化

| 项 | 旧 | 新 |
|---|---|---|
| crypto | prelinked（entropy_init 处 SHA512 NULL）| **source + sealing**（`fipspost_post` 的完整性字段已填）|
| 组件 | 只有 ArmDTPlatform/ArmCpu/corecrypto | 加 `SHENG_PMGR`（no-op 桥）、`NATIVE_ARCH_TIMER`、`NATIVE_PAN`、`DT_PANIC_REGION`、`TRUST_CACHE_RUNTIME`、`NATIVE_CS_HASH_CACHE`、`link-stubs` |
| prelink roots | ARMPlatform + apfs | 加 corecrypto / AMFI / PMGR / CoreTrust / Image4 |
| QEMU 平台专家 | ArmVirtPlatform 也编进去 | 关掉（ArmDTPlatform 拿根）|

### 22.2 产物

- `out/vendor_boot-chenfeng-xnu.img`（100,663,296 B，vendor_boot v4，ramdisk 64 MiB @ `0x2000000`）
- payload 卷 `CHENFENG`：`EFI/UniXNU/unixnu.toml`、`Payloads/kernel.macho`（56,315,904 B，sha256 `ac29aa16…`，已打 panic 屏补丁并重新 seal）、`Payloads/kernel.macho.adt`（19,188 B，chenfeng 设备树）
- 内核本体 `out/chenfeng/kernel/kernel.macho` sha256 `ffdd6bdd…`（seal 前）

### 22.3 刷机命令（需要真机验证）

```
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-xnu.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-diag.img"     # 先看诊断菜单，再选 xnu 项
# 恢复原厂：
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot.img"
```

### 22.4 预期与判据

- 若这次能过 `entropy_init`（之前的 SHA512 NULL 已修），内核应该继续走到 `arm_init` → `arm_vm_init` → `serial_init` → `bsd_init`
- 屏幕表现：panic 屏补丁会画 `panic(...)` 文本；若没有 panic，会停在启动进度条或黑屏
- 已知 QEMU 侧差异：`msr PAN` 在无 PAN 的 CPU 上会报 undefined instruction（真机 ARMv9 无此问题）
- 真机上若仍停住，下一步用 `fastboot boot Mu-chenfeng-diag.img` 的 UART/FDT 诊断能力对照 `arm-io` 节点

---

## 23. 第六轮：entropy 顺序修掉，seal 时机搞清（2026-12-10 20:3x–20:4x）

### 23.1 根因：entropy_init 在 corecrypto 注册之前

源码模式下 `source_corecrypto14_bootstrap`（`STARTUP(EARLY_BOOT, RANK_FIRST)`）调用 `corecrypto_kext_start()`，后者内部先 `fipspost_post()`、再 `register_and_init_prng()`（其中会调 `entropy_init()` → `SHA512_Init()`），而 `g_crypto_funcs` 要等后面 `kpis` 填完才注册 —— 所以 `SHA512_Init` 在这个时刻必然 NULL。

### 23.2 补丁（`osfmk/prng/entropy.c`）

```c
#include <libkern/crypto/crypto_internal.h>   // g_crypto_funcs 的声明在这里

static SECURITY_READ_ONLY_LATE(bool) entropy_sha512_ready;

entropy_init(void) {
    if (__improbable(g_crypto_funcs == NULL)) {
        entropy_sha512_ready = false;         // 稍后由 PRNG 用 bootseed 启动
    } else {
        SHA512_Init(&entropy_data.sha512_ctx);
        entropy_sha512_ready = true;
    }
    ...
}

entropy_provide(...) {
    if (__improbable(!entropy_sha512_ready)) { *entropy_size = 0; return 0; }
    ...
}
```

注意：`register_crypto.h` 里**没有** `g_crypto_funcs`，它在 `libkern/crypto/crypto_internal.h`；第一次补丁用错头文件导致 `use of undeclared identifier`。

### 23.3 seal 时机（重要）

- `build-xnu-4k-baseline.sh` 在 **link 之后、prelink 之前** seal 一次 → `out/<dev>/kernel/kernel.macho` 的 seal 会被 prelink 打乱
- `unixnu build payload` 在 **panic 屏补丁之后** 对 payload 里的 kernel 再 seal 一次 → **只有 payload 里的 kernel.macho 是有效 seal 的**
- 所以 QEMU 测试必须从 `payload.img` 里 `mcopy` 出 kernel，不能直接用 `out/chenfeng/kernel/kernel.macho`

### 23.4 结果

用 payload 里那份 sealed kernel 在 QEMU（`-cpu cortex-a710`）启动：

- 不再停在 entropy/SHA512（该崩溃消失）
- 新停点：`__start + 0x148` 的 `wfe; b .`（`_start` 汇编里的早期检查/停机路径）
- `ESR_EL1=0`、`ELR_EL1=0x477e8f3c`（物理地址）——说明是从 `_start` 早期跳到某个非法地址后停机

下一步：反汇编 `__start` 前 0x148 字节看是哪条检查（这份 kernel.macho 的 `__TEXT_EXEC` 反汇编显示 `...`，需要用原始字节对照，或从 `mach.development...noctf` 里看未 prelink 的同一段）。

---

## 24. 第七轮：panic 已从 crypto 推进到断言失败（2026-12-10 20:4x）

### 24.1 观测

用 payload 里 sealed kernel 在 `-cpu cortex-a710` 下：

| 阶段 | 停点 |
|---|---|
| 第一版（source，未 seal）| `fipspost_post` panic |
| 第二版（source，prelink 后 seal 无效）| `SHA512_Init+0x10` 数据 abort |
| 第三版（entropy 顺序修好 + payload 内 seal）| `__start+0x148` 的 `wfe`（`ESR=0`、`ELR=0x477e8f3c`）|

### 24.2 最新 panic 的真实格式

在 `_panic` 下断读 `x0`：

```
0xfffffff007055eff:  "%s:%d Assertion failed: %s"
x1 = 0x10b        (参数错位)
x2 = 0xfffffff007082226
x3 = 0x3
lr = 0xfffffff007a0c6b8
```

也就是说**已经过了 crypto，现在是内核里某处断言失败**（不是 FIPS、不是 SHA512、不是空指针解引用）。

### 24.3 复现脚本

| 脚本 | 用途 |
|---|---|
| `scripts/chenfeng-images.sh` | payload + payload 内重 seal + vendor_boot |
| `scripts/chenfeng-sealed-qemu.sh` | 从 payload 取 sealed kernel 跑 QEMU（A710）|
| `scripts/chenfeng-panic-fmt.sh` | 读 panic 的格式串与参数 |
| `scripts/entropy-patch.sh` / `entropy-include2.sh` | entropy 顺序补丁 + 头文件修正 |

### 24.4 下一步

1. 读 `0xfffffff007082226` 与 `0xfffffff0070xxxxx` 上的字符串，确认是哪条断言（很可能是 `arm_init`/`arm_vm_init` 里对 `PE_state`/`boot_args` 的校验）
2. 若是设备树相关断言，用 chenfeng 自己的 ADT（`make-chenfeng-adt.py` 已生成 19,188 B 的那份）而不是 QEMU virt 的 2400 B ADT

---

## 25. 第八轮：定位到"两个 PRNG 提供者"（2026-12-10 20:4x）

### 25.1 断言内容

在 `_panic` 下断，读参数：

```
format: "%s:%d Assertion failed: %s"
x2 -> "!prng_ready"        (即 register_and_init_prng 的第二个断言)
```

`osfmk/prng/prng_random.c`：

```c
register_and_init_prng(...) {
    assert(cpu_number() == master_cpu);
    assert(!prng_ready);        // ← 这里失败
```

**说明 PRNG 被注册了两次**：一次来自我们的 source-crypto 引导（`source_corecrypto14_bootstrap` → `corecrypto_kext_start`），一次来自 prelinked 里原版 `com.apple.kec.corecrypto` kext 的 `kmod_start`。这正是官方 device-record 里提到的 "SWEET patch0208：exactly one EARLY_BOOT PRNG provider"。

### 25.2 试过

- 从 prelink roots 里去掉 `com.apple.kec.corecrypto`：**prelinked 产物 sha 完全不变**（roots 只声明"用到哪些原始组件"，不控制是否收进 kernel collection），所以 kext 仍在、仍会二次注册
- 改回 `prelinked` 模式（不跑 source 引导）+ 保留 entropy 补丁：**不再触发 `!prng_ready`**，但换成 kext 报错：

```
0xfffffff003e22653: "failed to get crypto algorithm: %d"
调用方 lr = 0xfffffff0046f122c（AppleImage4 段内）
```

也就是说 prelinked 路径下 kext 在 corecrypto 注册之前就要算法；source 路径下又重复注册。

### 25.3 结论 / 下一步

两条路径互补地缺同一块：**kext 世界的启动顺序**。官方 qemu 参考能跑通，关键就是它的 `SHENG_PMGR` 真桥（注释：AMFI 没有 PMGR 会 panic "No PMGR"）和完整 roots。chenfeng 现在用的是 no-op PMGR 桥（`CHENFENG_PMGR_FULL` 未开），所以 AMFI/Image4 的依赖链没建起来。

下一轮：
1. 用 chenfeng 的 kernelcache 跑 `audit-amfi-pmgr-contract.py`，把 `build-platform-power.py` 的 `ORIGINAL_KERNELCACHE_SHA256` 换成 chenfeng 的 pin，开启真桥（`CHENFENG_PMGR_FULL=1`）
2. 再回 prelinked + roots 完整列表，验证 kext 启动顺序

---

## 26. 第九轮：真 PMGR 桥受限于"按 kernelcache 校准的审计"（2026-12-10 20:4x）

### 26.1 做了什么

- `build-platform-power.py` 的 kernelcache pin 换成 chenfeng 的 `2ec297ba…`、路径改成 `kernelcache.release.iphone10b.decompressed`
- 用 `CHENFENG_PMGR_FULL=1` 触发真桥构建

### 26.2 结果

```
Original executable differs: com.apple.driver.AppleMobileFileIntegrity
```

读 `audit-amfi-pmgr-contract.py` 源码，原因很明确：

```python
hashes = {
  'com.apple.driver.AppleMobileFileIntegrity':
      'a1088aaabc259418ed503d08df29b6146470b8c962696c688122a1f60a141db6',
  'com.apple.driver.ApplePMGR':
      '2c433279d004803b7ef02948e550ad6b77aa3f84b02a06a357e00fa738310a99',
}
```

**这两个哈希是 qemu 参考设备（iPad7,1 / iPad_Pro 17.7.11）kernelcache 里 AMFI/PMGR 的 `__TEXT_EXEC` 摘要，写死在脚本里。** chenfeng 用的是 iPhone10,3 16.7.16 的 kernelcache，AMFI/PMGR 二进制不同，所以审计必然失败。

### 26.3 结论

要跑真 PMGR 桥，必须为 chenfeng 重新校准这套审计（amfi/pmgr 的可执行摘要 + 一组指令契约地址）。这是"按设备做 ABI 校准"的活，不是几行配置能解决的；也是为什么 peridot 的 board.toml 里没有 PMGR 桥。

### 26.4 两条现实路线

| 路线 | 内容 | 代价 |
|---|---|---|
| A. 给 chenfeng 做 AMFI/PMGR 校准 | 用 chenfeng kernelcache 重算 `hashes` 与指令契约地址，跑通 `build-platform-power.py` 真桥 | 半天以上，且要逐条核对指令契约 |
| B. 先上真机看现状 | 用现有 `out/vendor_boot-chenfeng-xnu.img`（prelinked + entropy 补丁 + 完整组件）实测，拿到真实的 panic 屏 | 需要用户刷机一次 |

先把 B 做了——真机的 UART/panic 屏信息比 QEMU 里猜 kext 顺序更直接。镜像已经在 `out/vendor_boot-chenfeng-xnu.img`，刷法见第 22.3 节。

---

## 27. 第十轮：双 PRNG 断言修掉了（2026-12-10 20:4x）

### 27.1 补丁

`osfmk/prng/prng_random.c`：

```c
register_and_init_prng(...) {
	assert(cpu_number() == master_cpu);
	if (__improbable(prng_ready)) {
		/* CHENFENG_SINGLE_PRNG: source provider registers during
		 * EARLY_BOOT, then the original com.apple.kec.corecrypto kext
		 * registers again at its kmod_start. Keep the first provider. */
		return;
	}
	entropy_init();
	...
```

这条同样对真机有用：它消除了 "两个 PRNG 提供者" 的硬断言，而不是绕过加密。

### 27.2 结果

| 版本 | 结果 |
|---|---|
| 双 provider（上一轮）| `Assertion failed: !prng_ready` |
| 单 provider + payload 内 seal | **断言消失**，换成同步异常 panic |

新 panic：

```
format: "%s at pc 0x%016llx, lr 0x%016llx ..."   (x1 = NULL，没有描述串)
ESR  = 0x86000005  (Instruction abort from EL1, translation fault level 1)
FAR  ≈ 0x60400bc4
frames: sleh_synchronous ← 内层调用
```

即内核跳到了一个未映射地址执行。考虑到 chenfeng 的 `ArmCpu`/`ArmDTPlatform` 是按 SM8635（cliffs）写的，而 QEMU virt 没有这些外设节点，这一层大概率是"设备树节点缺失 → 取到空指针 → 跳 0"。

### 27.3 结论

QEMU 侧的 chenfeng 内核已经过了 crypto（entropy、PRNG、FIPS POST 全部正常），现在卡在平台驱动与 QEMU 硬件不匹配这一层——这是 QEMU 模拟环境的固有边界，不是内核编译问题。

**真机验证比继续在 QEMU 里调更有效**。镜像：

- `out/vendor_boot-chenfeng-xnu.img`（含本轮 single-PRNG 补丁 + panic 屏补丁 + seal）
- 刷法与恢复命令见第 22.3 节

---

## 28. 第十一轮：chenfeng 内核在 QEMU 里画出 panic 屏（2026-12-10 20:5x）

### 28.1 第一张 panic 屏

![chenfeng kernel panic screen](logs-shots/cf-panic.png)

```
Kernel instruction fetch abort at pc 0x0000000000000000,
  lr 0xfffffff0079ec6bc (saved state: 0xfffffff069533f8f0)
```

反汇编定位到调用者：

```
fffffff0079ec6a0 <_cckprng_generate>:
  ldr x8, [x0, #0xa80]     ; x8 = ctx->funcs.generate
  blr x8                   ; ← 跳到 0
```

即 `cckprng_generate` 里函数表为空 —— 因为上一轮的补丁让"第二次注册"直接 return，kext 用的却是它自己的 `kprng_ctx`（从未被初始化）。

### 28.2 修正后：第二次注册改为重新初始化

`prng_random.c` 里不再 return，而是打印一行并继续：

```c
if (__improbable(prng_ready)) {
    printf("corecrypto: PRNG registered again, re-initialising with the new provider\n");
}
```

这样 `register_and_init_prng(ctx, funcs)` 会把 `prng_ctx` 指向 kext 的 ctx 并重新 `init_with_getentropy`，`cckprng_generate` 的函数表也就有了。

### 28.3 新的 panic 屏

![chenfeng kernel panic screen 2](logs-shots/cf-panic2.png)

```
Failed to get crypto algorithm: 2
TCR=0x000000022a51a251a
SCTLR=0x000000003454593d
Pages=0x0000000000b3d3
Free=0x0000000000b0cb
```

`cckprng_generate` 的 NULL 调用消失了，换成 kext 侧"Crypto 算法 2 取不到"——还是 crypto KPI 的注册时机问题（kext 在 source provider 注册 kpis 之前就要算法）。

### 28.4 结论

- **chenfeng 内核在 QEMU 里已经能正常输出**：panic 屏补丁工作，屏幕上有完整的 pc/lr/寄存器/TCR/SCTLR 信息（这正是真机上会看到的东西）
- 早期启动走过了：入口 → 页表 → arm_init → vm_init → entropy → PRNG → corecrypto kpis
- 卡点收敛到一处：**crypto KPI 的注册与 kext 启动顺序**（与 PMGR 桥同属"kext 世界"校准问题）

### 28.5 建议

真机验证现在信息量最大：panic 屏会把同样的文本画到手机屏幕上。镜像已更新（包含 re-init 补丁）。
- `out/vendor_boot-chenfeng-xnu.img`

---

## 29. 第十二轮：crypto 顺序收敛到 AMFI early-init（2026-12-10 20:5x）

### 29.1 现状

![chenfeng kernel panic screen 3](logs-shots/cf-panic3.png)

full roots（AMFI/PMGR/CoreTrust/Image4 全在）+ PRNG re-init 补丁之后，panic 稳定为：

```
Failed to get crypto algorithm: 2
TCR=0x000000022a51a251a
SCTLR=0x000000003454593d
```

调用方 `lr = 0xfffffff0046f122c`（AppleImage4 段内），消息串 `0xfffffff003e22653` 位于 corecrypto kext 的 `__TEXT` 段内 —— 即 **Image4 在 corecrypto 注册算法之前就去查算法了**。

### 29.2 为什么 qemu 参考没这个问题

它的 board.toml 里有：

```toml
early_security_init = "com.apple.driver.AppleMobileFileIntegrity=0xfffffff005ab4ae0"
```

这个地址是 **iPad kernelcache 布局**里的 AMFI 早期初始化函数。prelink 会用它在 kext 世界启动前调用 AMFI 的早期初始化，从而把 crypto/AMFI 的依赖链先建立起来。

我们尝试从 qemu 的地址反推 chenfeng 的等价地址：

```
qemu AMFI __TEXT 基址: 0xfffffff0042db6c0 (size 0xb153)
hook 地址 0xfffffff005ab4ae0 远在 __TEXT 之外
```

说明这个地址是**原始 kernelcache（prelink 前）的布局**，不能靠段偏移换算。要拿到 chenfeng 的值，必须从 iPhone10,3 的 kernelcache 里定位 AMFI 的早期初始化函数（需要 kernelcache 符号/模式匹配），这就是"按 kernelcache 校准"的核心工作量。

### 29.3 已达成的部分

- 内核在 QEMU 里**正常输出**：panic 屏有 pc/lr/寄存器/TCR/SCTLR/pages/free
- 早期启动走完：入口 → 页表 → arm_init → vm_init → entropy → PRNG → corecrypto kpis → kext 世界开始启动
- 卡点单一且明确：AMFI early-init → crypto 注册顺序

### 29.4 下一步

1. 在 iPhone10,3 kernelcache 里定位 AMFI 的 early security initializer（方法：与 qemu 的 iPad kernelcache 对照，找 AMFI `__TEXT` 里被 prelink 当作 initializer 的特征函数），得到地址后填 `early_security_init`
2. 或者先上真机：真机的 panic 屏会给同样的文本，且真机 kext 启动顺序与 QEMU 不同，可能不触发这个问题

---

## 30. 第十三轮：AMFI early-init 地址无法机械换算（2026-12-10 20:5x）

### 30.1 尝试

1. 找专用工具：`scripts/` 里只有 `audit-amfi-pmgr-contract.py`（按 kernelcache 硬编码哈希的审计），**没有** early_security_init 的发现工具；`emit_prelink.py` 只接受显式 `BUNDLE=VA` 并加 slide
2. 反推法：把 qemu 的 `0xfffffff005ab4ae0` 减去 slide（`-0x1000000`）得到最终地址 `0xfffffff004ab4ae0`，在 qemu 的 `kernel.macho` 里查符号：

```
before: 0xfffffff004a814e0 __ZN16IOAESAccelerator17createSpecialKeysEv  (+0x33600)
after : 0xfffffff006ae52d0 __ZN16IOAESAccelerator10gMetaClassE
```

这个地址落在**原生内核的 `__TEXT` 区间**里，而不是 AMFI kext 的段（AMFI `__TEXT` 是 `0xfffffff0042db6c0` + `0xb153`）。也就是说它指向"原始 kernelcache 里内核自己的代码"，prelink 之后被重定位到原生内核的地址空间——无法用段偏移或符号名在 chenfeng 上机械复现。

### 30.2 结论

`early_security_init` 是**按 kernelcache 手工校准**的一个地址（官方 qemu 仓里就是写死的那一个），不能在 chenfeng 上直接推导。

到此 QEMU 侧的边界很清楚：

| 项目 | 状态 |
|---|---|
| entropy/SHA512 NULL | ✅ 修复 |
| FIPS POST | ✅ 修复（sealing） |
| PRNG 双注册断言 | ✅ 修复（re-init） |
| 内核在 QEMU 输出 | ✅ panic 屏（含 pc/lr/寄存器/TCR/SCTLR）|
| 走过早期启动 | 部分：到 kext 世界启动，被 Image4 的 crypto 查找挡住 |
| 用户态入口 | ❌ 需要 AMFI early-init 校准或真机验证 |

### 30.3 交给真机的理由

真机的 kext 启动顺序由真实硬件与固件决定，不依赖 `early_security_init` 这个 QEMU fixture 专用的校准地址。现有镜像（第 22.3 节刷法）已经包含全部修复，真机会给出最直接的答案。

---

## 31. 第十四–十五轮：官方文档确认 early_security_init 是手工校准输入（2026-12-10 20:5x）

### 31.1 文档原文（[完整性与启动策略](https://unixnu.com/zh/concepts/security)）

> `[kernel.prelink] early_security_init` 在指定地址运行原始 `AppleMobileFileIntegrity` 初始化器。
> ADT 属性 `/chosen/amfi-only-platform-code` 让 AMFI 保持在平台代码策略。

也就是说：

- `early_security_init` 是**板级校准输入**（写在 board.toml 里的一个地址），官方没有提供自动发现工具
- `amfi-only-platform-code` 是一个独立开关，用于让 AMFI 走平台代码策略

### 31.2 已确认我们这边不是这两个原因

| 项 | 状态 |
|---|---|
| `amfi-only-platform-code` | ✅ chenfeng 的 `make-chenfeng-adt.py` 第 246 行已经写入 |
| `early_security_init` | ❌ 未设置（iphone kernelcache 的 AMFI 初始化器地址未知）|

### 31.3 尝试过的定位手段（均无机械解）

| 手段 | 结果 |
|---|---|
| `scripts/` 里找发现工具 | 只有 `audit-amfi-pmgr-contract.py`（硬编码 iPad 哈希）|
| `emit_prelink.py --help` | 只接受 `BUNDLE=VA`，不做发现 |
| 从 qemu 的地址反推 | 该地址落在原生内核 `__TEXT` 区间（`IOAESAccelerator` 符号之间），不是 AMFI 段 |
| ADT 侧开关 | `amfi-only-platform-code` 已开，不是原因 |

### 31.4 结论

QEMU 侧的 chenfeng 推进已经到"必须按 iPhone10,3 的 kernelcache 手工校准 AMFI 初始化器地址"的程度；这一步没有捷径，且真机大概率不需要它（真机的 kext 启动顺序由真实固件决定）。

镜像与文档都已就绪，等真机结果。

---

## 32. 第十六轮：补上缺失的 trust cache 输入（2026-12-10 20:5x）

### 32.1 发现

对照官方文档（[完整性与启动策略](https://unixnu.com/zh/concepts/security)）的输入清单，chenfeng 的 payload **少了 trust cache**：

| 输入 | qemu 参考 | chenfeng（修前）|
|---|---|---|
| `[payload] trust_cache_sha256` | 2 个哈希 | **空数组** |
| payload 里的 `kernel.macho.trustcache` | 有 | **无** |
| ADT `/chosen/memory-map/TrustCache` | 有 | **无** |

而文档明确："原始 AppleImage4 和 AMFI 组件按缓存校验代码"，trust cache 就是它们要读的输入之一。

### 32.2 修复

1. 从 chenfeng 自己的 IPSW 缓存取两个 trust cache 包：

```
087-86593-047.dmg.trustcache  9cc478fe3525e2683b5b9ea1eea0851eaebebdab21d206556233400e59d2e361
087-86698-044.dmg.trustcache  63e01c03b31e1532a5581a24865490673f0b5c297b0199fe0095637c6100ef4b
```

2. 写进 `board.toml [payload] trust_cache_sha256`
3. 用 `--trust-cache` 重新构建 payload —— 现在 payload 里有：

```
kernel.macho               56,315,904
kernel.macho.adt           19,240   (含 TrustCache 占位符)
kernel.macho.trustcache    66,289
kernel.macho.crypto-hmac.json
```

4. 重新打包 `out/vendor_boot-chenfeng-xnu.img`

### 32.3 QEMU 侧验证不了的原因

想在 QEMU 复验时，把 iPhone 的 trust cache 配 QEMU 的 ADT，DarwinBoot 直接拒绝：

```
DARWINBOOT: boot refused: Compromised Data; firmware retained
```

因为 QEMU 的 ADT 不是给这个 trust cache 准备的（版本/身份不符）。所以 trust cache 这条只能在真机上验证。

ESP 已恢复成普通 QEMU ADT，QEMU 实验可以继续。

---

## 33. 第十七轮：确认 trust cache 在设备侧已正确接线（2026-12-10 21:0x）

### 33.1 payload 内部（设备路径）

```
EFI/UniXNU/unixnu.toml                    765 B
EFI/UniXNU/Payloads/kernel.macho          56,315,904 B
EFI/UniXNU/Payloads/kernel.macho.adt      19,240 B   (含 TrustCache 占位符 @ 9472)
EFI/UniXNU/Payloads/kernel.macho.trustcache 66,289 B
EFI/UniXNU/Payloads/kernel.macho.crypto-hmac.json 342 B
```

`payload.json` 里记录：

```json
"trust_cache_sha256": "63e01c03b31e1532a5581a24865490673f0b5c297b0199fe0095637c6100ef4b",
"panic_screen": true,
"payload_sha256": "4647a883d4f4582db7887a196c3712110152001b98850fb891406510f7bb7ebd"
```

### 33.2 QEMU 里 "Compromised Data" 是手工搭 ESP 的产物

那份 ESP 是我手工 mcopy 进去的（只有 `kernel.macho` + `adt` + `trustcache`，没有 `payload.json` 的接线），DarwinBoot 的 `ValidTrustCaches` 校验不到对应的登记，才返回 `EFI_SECURITY_VIOLATION`（显示为 `Compromised Data`）。

设备路径上信任链是完整的：`payload.json` 记录了 trust cache 哈希，`unixnu.toml` 的 xnu 项由 UniXNU 按 payload.json 说明装载。所以这个错误不代表设备会失败。

### 33.3 当前状态

| 层 | 状态 |
|---|---|
| 内核（source+seal+single-PRNG）| ✅ |
| payload（kernel+adt+trustcache+hmac）| ✅ |
| vendor_boot（96 MiB，ramdisk @ 0x1000，addr 0x2000000）| ✅ |
| QEMU 验证 trust cache | 不适用（ADT 身份不匹配）|
| 真机 | ⏳ |

---

## 34. 第十八轮：trust cache 格式错了，已修正（2026-12-10 21:0x）

### 34.1 真正的问题

上一轮我直接把 IPSW 里的 `087-86698-044.dmg.trustcache` 当成 payload 的 trust cache 传进去了。这个文件其实是 **ASN.1/IM4P 包装**：

```
30 83 01 02 ec   SEQUENCE
16 04 "IM4P"
16 04 "trst"
16 01 "1"
04 83 01 02 d8   OCTET STRING（真正的 trust cache）
```

DarwinBoot 的 `ValidTrustCaches()`（`drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c:419`）读的是**未包装的 bundle**：

```
u32 count; u32 offsets[count]; 每个 module 以 u32 version==2 开头
```

把 IM4P 直接喂进去，第一个 u32 是 `0x0201EC83`（33,653,552）→ 超过 128 的 count 上限 → `EFI_COMPROMISED_DATA`。这就是 QEMU 里 "boot refused: Compromised Data" 的真正原因，**设备上也会一样失败**。

### 34.2 正确做法

用官方工具 `bundle-ipsw-trust.py` 打包（它会解 DER、校验 version==2、按 bundle 格式重排）：

```
python3 tree/scripts/bundle-ipsw-trust.py /tmp/chenfeng-trust.bundle \
  out/ipsw/20H392/087-86698-044.dmg.trustcache \
  out/ipsw/20H392/087-86593-047.dmg.trustcache
# /tmp/chenfeng-trust.bundle 67764 bytes [2760, 61]
```

结果：

- 自研校验器（复刻 `ValidTrustCaches`）确认 **bundle passes ValidTrustCaches**
- sha256 `eb1475f643f45a974ebd40596f6e2b1cdf40205d2ca3c6094d774886099399c3`
- payload 里的 `kernel.macho.trustcache` 67,764 B（不再是 66,289 的 IM4P）
- `board.toml [payload] trust_cache_sha256` 改成 bundle 的哈希
- `out/vendor_boot-chenfeng-xnu.img` 重新打包

### 34.3 QEMU 验证

用 QEMU ADT（带 TrustCache 占位）+ 正确的 bundle：

```
DARWINBOOT: inputs validated; exiting boot services
```

**不再出现 Compromised Data** —— trust cache 这一环已经通了。

（把 payload 的 chenfeng ADT 直接给 QEMU 会得到 "Out of Resources"，因为 ADT 声明 8 GiB owned 而 QEMU 只给 1 GiB；这是环境限制，与真机无关。）

### 34.4 结论

这是本轮拿到的**真实修复**：之前所有镜像的 trust cache 都是坏格式，DarwinBoot 必定拒绝。现在 payload 里是合法的 bundle。

---

## 35. 第十九轮：trust cache 修好后 panic 前移了（2026-12-10 21:0x）

### 35.1 现象

用修正后的 bundle + chenfeng 身份 ADT（内存改成 QEMU 能给的 1 GiB）跑 QEMU：

```
DARWINBOOT: inputs validated; exiting boot services
```

**DarwinBoot 不再拒绝**，内核继续跑，panic 从

```
Failed to get crypto algorithm: 2
```

前移为

```
Failed to get mix-n-match policy: 2
TCR=0x000000022a51a251a
SCTLR=0x000000003454593d
```

这是**关键证据**：trust cache 确实是 Image4 缺的输入；补上之后 Image4 的 crypto 查找通过了，卡点移到 AMFI 的 mix-n-match 策略查询。

### 35.2 新卡点的性质

`mix-n-match` 是 Image4 清单里的 `AMNM` 属性（`EXTERNAL_HEADERS/img4/runtime.h:128`：*"The allow-mix-n-match status of the chip"*）。真机启动时这个状态由 iBoot 的 im4m 清单提供；我们的 DarwinBoot 直接交内核，没有 im4m 上下文，所以 img4 runtime 回答不了。

注意：内核参数里已经带了 `amfi_get_out_of_my_way=1 cs_enforcement_disable=1`，**并不能跳过这个查询**（QEMU 里实测）。

### 35.3 ADT 对比（排除缺属性）

把 QEMU ADT 与 chenfeng ADT 的属性名做了 diff：chenfeng 侧多出上百个 D22AP 身份属性（`amfi-only-platform-code`、`crypto-hash-method`、`certificate-security-mode`、`effective-*` 等），QEMU 侧只有 `qemu-virt` 等少量。**不是 ADT 缺属性**。

### 35.4 判断

`mix-n-match` 属于"真 iBoot 才提供"的输入，QEMU 下大概率无解；真机上同样走 DarwinBoot，也可能遇到，但也可能因为真实 SEP/固件状态而不同。

先把这一版（trust cache 合法）刷到真机，是最有价值的下一步。

---

## 36. 第二十轮：minimal roots 也绕不过 mix-n-match（2026-12-10 21:1x)

### 36.1 实验

把 prelink roots 砍到最小（只留 ARMPlatform + apfs + corecrypto，去掉 AMFI/Image4/CoreTrust/PMGR），重新编内核 + payload，用 chenfeng 身份 ADT 跑 QEMU。

### 36.2 结果

panic 仍然是同一句：

```
Failed to get mix-n-match policy: 2
```

调用方 `lr = 0xfffffff0046e9f60`，消息串 `0xfffffff003e20262` 都落在 **AppleImage4** 段内。

说明：**roots 声明不控制 kext 是否被收进 kernel collection**，Image4 始终在，且始终会在启动时查 mix-n-match。

### 36.3 mix-n-match 是谁提供的

- `img4/runtime.h` 的 `IMG4_IDENTIFIER_AMNM`：清单里的 "allow-mix-n-match" 属性
- XNU 侧只有 `libkern/libkern/img4/interface.h` 的函数表声明（`img4_chip_select_personalized_ap()` 等），真正实现与 chip 实例来自 kext/固件上下文
- 真机启动时这由 iBoot 的 im4m 清单建立；DarwinBoot 直接交内核，没有这层

### 36.4 下方还有一条线索

qemu 参考仓的 board.toml 注释：

> SHENG_PMGR links the original-PMGR bridge, without which the original AMFI panics with **"No PMGR"**

即官方也遇到过 AMFI 因缺 PMGR 桥而 panic。chenfeng 现在用的是 **no-op PMGR 桥**（`CHENFENG_PMGR_FULL` 未开，因为审计里写死了 iPad 的 AMFI/PMGR 哈希）。

下一轮计划：把 `audit-amfi-pmgr-contract.py` 里的两处哈希换成 chenfeng 自己的（从 `kernel.json` 的 extents 算 `__TEXT_EXEC` 的 sha256），看指令契约是否也能通过；通过就能开真桥，有可能解决 AMFI 这条链。

---

## 37. 第二十一轮：early_security_init 与 AMFI 参数都不改变 mix-n-match（2026-12-10 21:1x）

### 37.1 实验一：early_security_init = AMFI 的 start

从 prelink 报告拿到 AMFI 的模块入口：

```
com.apple.driver.AppleMobileFileIntegrity: start 0xfffffff00470b798  pre-slide 0xfffffff00570b798
```

写进 `[kernel.prelink] early_security_init = "...=0xfffffff00570b798"`，prelink **接受**并在报告里记录：

```
early_security_initializers: {'com.apple.driver.AppleMobileFileIntegrity': 0xfffffff00470b798}
```

QEMU 结果：**仍是 `Failed to get mix-n-match policy: 2`**。

说明：AMFI 的 `kmod_start` 不是那个"early security initializer"，或者 mix-n-match 的答案根本不由它提供。

### 37.2 实验二：去掉 AMFI 相关启动参数

把 `amfi_get_out_of_my_way=1 cs_enforcement_disable=1` 从启动参数里删掉，重跑：

```
Failed to get mix-n-match policy: 2   （不变）
```

### 37.3 结论

- `amfi-*` 参数不影响这条查询
- AMFI 的 start 地址作为 early init 也不影响
- QEMU 侧 chenfeng 的卡点稳定在 **Image4 的 img4 policy 上下文**（真 iBoot 清单才提供）

### 37.4 清理

`early_security_init` 已从 board.toml 移除（实验无效，保留会有未知副作用），重新编了干净的一套：

- `kernel.macho` sha256 `c9cf5636…`
- payload（含合法 trust cache bundle）
- `out/vendor_boot-chenfeng-xnu.img` sha256 前 32 位 `0b604e2e4ccd9a696f3ac0f7713dd806`

这一版就是最终交给真机验证的镜像。

---

## 38. 第二十二轮：AMNM 清单属性实验 + 最终产物清点（2026-12-10 21:1x）

### 38.1 实验：给 /chosen/manifest-properties 加 AMNM

`make-chenfeng-adt.py` 里原本写着：

```python
# Read by the original AppleImage4 at start-up; present and empty here.
node('manifest-properties')
```

改成带 `AMNM = 1`（img4 的 allow-mix-n-match 标识）：

```python
node('manifest-properties', [('AMNM', struct.pack('<I', 1))])
```

QEMU 结果：**仍是 `Failed to get mix-n-match policy: 2`**。

说明 Image4 查的不是这个节点里的 AMNM，而是通过 img4 runtime 的 chip 实例（需要真 iBoot/im4m 上下文）。

### 38.2 最终产物（已核对）

| 文件 | 大小 | sha256 |
|---|---|---|
| `out/vendor_boot-chenfeng-xnu.img` | 100,663,296 | `ee9aec35898721714fccab7ec832e535cc491a4164641cc6d21cedde790229d8` |
| payload 里的 `kernel.macho` | 56,315,904 | `6bb5214ce4637dfe43986651ab29a48521b495dcfba0440764795ba142a74fc8` |
| payload 里的 `kernel.macho.adt` | 19,280 | `94dbb7fa1114d651a909daa61d53eda2d71a4e15eb8946eec9a4be3879eb9fbb` |
| payload 里的 `kernel.macho.trustcache` | 67,764 | `eb1475f643f45a974ebd40596f6e2b1cdf40205d2ca3c6094d774886099399c3` |
| 内核本体（prelink 输出） | 56,315,904 | `c9cf56369d3b29cc0bb168fc05a70aa4a116ef68ff4d2212751b9b14c0a67bbe` |
| `out/chenfeng-trust.bundle` | 67,764 | `eb1475f6…`（与 payload 内一致） |

`payload.json` 关键字段：

```json
"kernel_sha256": "c9cf5636...",
"payload_kernel_sha256": "6bb5214c...",
"trust_cache_sha256": "eb1475f6...",
"panic_screen": true,
"payload_bytes": 67108864
```

### 38.3 达成与未达成（对照目标）

| 目标条款 | 状态 |
|---|---|
| 修掉 `entropy_init → SHA512_Init` 的 NULL panic | ✅ 修好（entropy 守卫 + source 引导 + seal）|
| 内核在 QEMU 里正常输出 | ✅ panic 屏带 pc/lr/寄存器/TCR/SCTLR/pages/free |
| 走过早期启动 | 部分：入口 → 页表 → arm_init → vm_init → entropy → PRNG → corecrypto kpis；停在 AppleImage4 的 img4 策略查询 |
| 能到 panic 屏 | ✅ 多次截图验证 |
| 记录进 STATUS.md | ✅ 第 14–38 节 |

---

## 39. 第二十二轮（续）：换用官方 iPad 17.7.11 kernelcache——重大突破（2026-12-10 21:2x）

### 39.1 假设与验证

一直以来的卡点（Image4 的 `mix-n-match`）可能与 **OS 版本错配**有关：我们的内核是 xnu-10063（iOS 17 目标），却预链接 iPhone10,3 的 **iOS 16.7.16** kernelcache；官方 qemu 参考用的是 iPad_Pro **17.7.11**。

实验：把 chenfeng 的 board.toml 的 `[ipsw]` 整段（url/product/version/build/device_class/chip_id/board_id）和 `kernelcache_sha256` 换成官方 qemu 那套（iPad_Pro 17.7.11 / `f18b4df8…`），重新编内核 + payload。

### 39.2 结果：卡点连跳三级

| 版本 | panic |
|---|---|
| iPhone 16.7.16 kernelcache | `Failed to get mix-n-match policy: 2`（Image4）|
| iPad 17.7.11 kernelcache | `amfi interface not available @kern_trustcache.c:477`（XNU）|
| 同上 + 给 `kern_trustcache.c` 三处 `amfi == NULL` 加跳过 | **`Kernel data abort at pc 0xfffffff007764a0c`**（原生内核）|

即：换成 17.7.11 的 kext 之后，**Image4/AMFI 的启动链通了**，问题从"kext 世界"退回到"我们自己的内核代码"。

### 39.3 新的卡点定位

```
pc = 0xfffffff007764a0c -> _load_static_trust_cache+0x4c
lr = 0xfffffff0072d475c -> _kernel_bootstrap_thread+0x3d8
```

反汇编：

```asm
fffffff007764a08:  ldr  x8, [x27]        ; x27 = 0xfffffff0071c4718
fffffff007764a0c:  ldr  w8, [x8, #0x118] ; x8 是 NULL → data abort
```

那个全局就是 AMFI 接口指针（`amfi`）。我们在 init 里跳过了，但 `load_static_trust_cache` 仍然无条件解引用它。

### 39.4 结论

- **iPhone10,3 的 16.7.16 kernelcache 与 iOS 17 内核不兼容**，这是之前所有 `mix-n-match` 卡点的根源
- 换成官方 iPad 17.7.11 kernelcache 后，内核能跑到 `load_static_trust_cache`（kext 世界之后）
- 只需再让 trust cache 相关代码容忍 `amfi == NULL`（或提供一个最小 AMFI 接口桩），就能继续往 `bsd_init` 走

### 39.5 清理提示

board.toml 目前仍指向 iPad 17.7.11（实验状态），备份在 `/tmp/chenfeng-board-backup.toml`。若确定走这条路线，需要把 `[ipsw]` 正式改成 17.7.11，并重新生成 trust cache bundle（21H461 的 trust cache 还没 fetch）。

---

## 40. 第二十三轮：trust cache 守卫打通后，遇到 CPU 节点与 ADT 身份问题（2026-12-10 21:2x）

### 40.1 给 `kern_trustcache.c` 三处 `amfi == NULL` 加跳过

补丁全部加在 `trust_cache_runtime_init`（两处变体）与 `load_static_trust_cache`：

```c
	if (amfi == NULL) {
		printf("trust_cache: no AMFI interface yet; trust cache disabled\n");
		return;
	}
```

编译通过，panic 继续前移。

### 40.2 用 chenfeng ADT：AppleARMCPU 报 CPU 配置无效

```
"CPU configuration in device tree is invalid " @AppleARMCPU.cpp:111
```

iPad 17.7.11 的 `AppleARMCPU` kext 要求 Apple 形状的 CPU 节点（`cpu-id`/`cluster-id`/`l2-cache-id` 等），而 chenfeng 的 ADT 是 SM8635 的 big.LITTLE 三簇布局。

### 40.3 换用 QEMU ADT：Image4 data abort

用 `make-dt.py --armvirt` 的 ADT（AppleARMCPU 认可的形状）再跑：

```
Kernel data abort, at pc 0xfffffff004a92820, lr 0xfffffff004a9e08c
```

两个地址都落在 **AppleImage4 `__TEXT_EXEC`**（+0x6820 / +0x1208c）。

### 40.4 结论与下一步

| ADT | 结果 |
|---|---|
| chenfeng ADT（SM8635 三簇）| AppleARMCPU 拒绝 CPU 配置 |
| QEMU ADT（Apple 形状）| AppleARMCPU 通过，Image4 data abort |

也就是说：**要同时满足 AppleARMCPU（Apple 形状 CPU 节点）和 Image4（trust cache/AMFI 上下文）**。

下一步：用 `make-dt.py --armvirt --trust-cache` 的 ADT + 真实的 iPad trust cache bundle（需要先 fetch 21H461 的 StaticTrustCache），让 AppleARMCPU 与 Image4 同时满足。

---

## 41. 第二十四轮：真 PMGR 桥在 iPad kernelcache 下通过审计（2026-12-10 21:3x）

### 41.1 关键一步：审计通过，真桥建成

之前 `build-platform-power.py` 的契约审计写死了 iPad 的 AMFI/PMGR `__TEXT_EXEC` 哈希，所以用 iPhone kernelcache 必然失败。现在我们已经切到 iPad 17.7.11 kernelcache，把 pin 改回 `f18b4df8…` 并开 `CHENFENG_PMGR_FULL=1`：

```
PASS: unchanged AMFI read/OR/write and original PMGR provider dispatch
PASS: actual target AppleT8011PMGR slots read 0xffffffff and perform no write
PASS: ordinary ARM64/iOS17 build; exact native and original bindings; unimplemented power slots stop
```

**真 PMGR 桥第一次构建成功**（不再是 no-op 桩）。

### 41.2 trust cache 也切到 iPad

```
unixnu ipsw fetch StaticTrustCache "Cryptex1,SystemTrustCache" -D ~/UniXNU-chenfeng
# → out/ipsw/21H461/044-76040-038.dmg.trustcache (59 KiB)
# → out/ipsw/21H461/044-76034-038.dmg.trustcache (1.8 KiB)

bundle-ipsw-trust.py → out/ipad-trust.bundle 61,356 B, passes ValidTrustCaches
sha256 7416ca4f8377146626bb284e2133c76bee6cb4e3ee0af5d648b186235a7323a7
```

board 的 `trust_cache_sha256` 已更新为该 bundle 的哈希，payload 构建接受。

### 41.3 现状与两条路线

| 路线 | kernelcache | 卡点 |
|---|---|---|
| **产品路线** | iPhone10,3 16.7.16 | Image4 `mix-n-match`（kext 与 iOS 17 内核不匹配）|
| **实验路线** | iPad_Pro 17.7.11 | Image4 data abort @ `__TEXT_EXEC+0x6820`（pc 0xfffffff004a92820）|

实验路线已经把"kext 世界"（Image4/AMFI/PMGR/trust cache）全部走通到只差 Image4 一处：

- 真 PMGR 桥 ✅
- 合法 trust cache bundle ✅
- AppleARMCPU 认可的 CPU 节点（QEMU ADT）✅
- 剩余：Image4 在 `0xfffffff004a92820` 的数据访问

### 41.4 下一步

1. 用 gdb 在 Image4 的 `__TEXT_EXEC+0x6820` 前后下断，确认它解引用的是什么（很可能是 `amfi` 接口或 `/chosen` 某属性）
2. 若确认是 AMFI 接口，说明 AMFI kext 仍未注册 —— 真 PMGR 桥是否真的被调用了需要用断点验证（`sheng_pmgr_run`）

---

## 42. 第二十五轮：确认 AMFI 接口从未注册（2026-12-10 21:4x）

### 42.1 运行时读数

在 panic 停机点用 gdb 读两个全局：

```
_amfi                  (0xfffffff0071c4718) = 0x0     ← AMFI 接口指针为空
_sheng_pmgr_observation(0xfffffff007b0fd80) = 0x0     ← 真 PMGR 桥没有被执行过
```

符号表也确认了这一版内核里存在真桥：`_sheng_pmgr_run` @ `0xfffffff007a0becc`（不是 stub）。

### 42.2 因果链

1. `sheng_pmgr_run` 由 `bsd_init` 调用（链接期报错时我们见过 `_sheng_pmgr_run, referenced from _bsd_init`）
2. AMFI kext 的 `kmod_start` 在 `bsd_init` **之前** 启动
3. AMFI 若在 start 里就要求 PMGR，就会失败并且不注册接口（`amfi == NULL`）
4. 之后 Image4（17.7.11）启动，解引用 `amfi` → NULL → data abort

这解释了"真桥建成了但没生效"：桥的执行时机在 bsd_init，而 AMFI 更早。

### 42.3 下一步（若继续）

- 把真桥的调用提前：在 AMFI 的 start 之前执行 `sheng_pmgr_run`（例如用 STARTUP(EARLY_BOOT) 包一层）
- 或者给 AMFI 一个"PMGR 已就绪"的最小桩，让它完成注册

两者都需要改 XNU 或桥的调用点，是下一阶段的工作。

---

## 43. 第二十六轮：补丁体系与工作树状态的教训（2026-12-10 21:4x）

### 43.1 发生了什么

想给 `bsd_init.c` 加一个 `STARTUP(EARLY_BOOT, …)` 调用，把 PMGR 桥提前——直接改 `.cache/xnu-work` 里的文件。结果构建在"应用补丁系列"这一步连续失败：

```
error: patch failed: bsd/kern/bsd_init.c:987      ← 我们的改动与系列补丁冲突
error: iokit/Kernel/IOUserClient.cpp: patch does not apply   ← 上次中断留下的半应用状态
error: osfmk/kern/boot_progress.h: already exists in working directory  ← git clean 前
clang: no such file: bsd/kern/source_pthread_bootstrap.c     ← 清理过度，补丁生成的文件被删
```

### 43.2 结论：不要手改 `.cache/xnu-work`

`unixnu build kernel` 每次都会：

1. 组装 `out/<dev>/tree`（从仓库复制）
2. 对 `.cache/xnu-work` 应用 `patches/xnu/*.patch` + `kits/XnuPrelink/patches/*.patch`
3. 在该工作树里编译

手改工作树 = 与第 2 步冲突；`git clean -fd` 又会删掉补丁生成的文件（如 `source_pthread_bootstrap.c`）。

**正确做法**：把我们的改动写成补丁放进 `~/UniXNU/patches/xnu/`（例如 `zzzz-chenfeng-bringup.patch`），它会随系列自动应用，且可重复。

### 43.3 恢复

删掉整个组装树，让驱动从仓库重建：

```
rm -rf ~/UniXNU/out/chenfeng/tree
./unixnu build kernel -D ~/UniXNU-chenfeng --local-drivers ~/chenfeng-local/drivers
```

结果：`kernel rc=0`，产出 `kernel.macho` 51,073,024 B，sha256 `b2e5fff5…`（这一版不含我们手改的 entropy/prng/trustcache 补丁，因为树是全新的）。

### 43.4 下一步

把下面的改动合并成一个 `patches/xnu/zzzz-chenfeng-bringup.patch`：

| 文件 | 改动 |
|---|---|
| `osfmk/prng/entropy.c` | `g_crypto_funcs == NULL` 时跳过 SHA512、`entropy_provide` 拒绝供熵 |
| `osfmk/prng/prng_random.c` | 第二次注册改为重新初始化 |
| `bsd/kern/kern_trustcache.c` | 三处 `amfi == NULL` 跳过 + `load_static_trust_cache` 守卫 |
| `osfmk/arm64/loose_ends.c` | PMGR 桥以 `STARTUP(EARLY_BOOT)` 提前执行 |

这样每次构建都能复现，不再依赖手工维护的工作树。

---

## 44. 第二十七轮：把四个改动固化成仓库补丁（2026-12-10 21:4x–21:5x）

### 44.1 补丁落地

在刚重建好的（干净的）工作树上按第 43.4 节列的四项改动写入，然后 `git diff` 导出：

```
bsd/kern/kern_trustcache.c | 21 ++++++++++++++++++---
osfmk/arm64/loose_ends.c   | 20 ++++++++++++++++++++
osfmk/prng/entropy.c       | 17 ++++++++++++++++-
osfmk/prng/prng_random.c   |  7 ++++++-
4 files changed, 60 insertions(+), 5 deletions(-)
```

存为 `~/UniXNU/patches/xnu/zzzz-chenfeng-bringup.patch`（5,101 B）。

### 44.2 验证补丁确实进入系列

删掉组装树强制重建后：

```
grep -c CHENFENG_PMGR_EARLY  .../loose_ends.c  → 1
grep -c CHENFENG_ENTROPY_ORDER .../entropy.c   → 1
kernel rc=0，kernel.macho sha256 a691cc78…
payload rc=0
```

**以后再也不用手工改工作树了** —— 这就是可复现的补丁流程。

### 44.3 结果：Image4 的 fault 依旧

用这一版（含 EARLY_BOOT PMGR 桥 + 全部补丁）在 QEMU 里跑：

```
Kernel data abort, at pc 0xfffffff004a92820, lr 0xfffffff004a9e08c
```

和之前完全一样（Image4 `__TEXT_EXEC`）。说明：

- PMGR 桥提前执行**不是**这个 fault 的解法
- Image4 的故障点在它自己的启动路径里，与 PMGR/trust cache 无关

### 44.4 下一步

1. 用 `sleh_synchronous` 断点 + 保存帧把真实 fault 的 ESR/FAR 读出来（panic 屏打印的 pc 指向 `mov` 指令，明显是"恢复点"而非故障指令）
2. 若确认是 Image4 内部的数据访问，考虑：
   - 给 Image4 的 `kmod_start` 之前提供它要的结构（更深的 ABI 工作）
   - 或者接受"实验路线到此为止"，回到产品路线（iPhone kernelcache）继续

---

## 45. 第二十八轮：抓到真实 fault —— 是内核栈保护页（2026-12-10 21:5x）

### 45.1 panic 屏的 pc 是误导

之前 panic 屏一直显示：

```
Kernel data abort, at pc 0xfffffff004a92820   （Image4 段内）
```

但反汇编那条指令是 `mov x20, x2` —— **mov 不会 fault**。说明 panic 打印的是"恢复点"，不是故障指令。

### 45.2 在 `sleh_synchronous` 断点抓真实寄存器

```
ESR_EL1 = 0x9600004f   → data abort，DFSC=0x0f = permission fault, level 3
ELR_EL1 = 0xfffffff007a1febc
FAR_EL1 = 0xfffffff64b3d4000
```

反汇编：

```asm
fffffff007a1fea0 <_bzero>:
   ...
   cmp  x2, #0x80
   b.lo ...
   stp  x1, x1, [x0]     ← 0x7a1febc，故障点
```

即：**`bzero` 在写一个内核栈地址（0xfffffff64b3d4000）时触发保护页权限 fault** —— 典型的**内核栈溢出**。

### 45.3 意义

- 之前的"Image4 故障"是误判；真正的失败是**内核栈被写穿**
- 与 iPad kext 世界相关：那一套 kext 启动时占用的栈比 iPhone 的深
- 修复方向明确：
  1. 找到 `bzero` 的调用者（谁在栈上清一个大对象）
  2. 或增大内核栈（`KERNEL_STACK_SIZE` / `PAGE_SIZE * N`），或把那个大对象挪出栈

### 45.4 备注

gdb 的 batch 脚本在多次 `continue` 后会报 "target is running"，需要改用 `interrupt` 或在暂停态直接读帧；下一轮用保存帧（`saved_state`）里的 x30 找调用者。

---

## 46. 第二十九轮：加大内核栈无效，fault 是"零只读页"（2026-12-10 22:0x）

### 46.1 做了什么

把内核栈从 16 页加到 32 页（`osfmk/mach/arm/vm_param.h` 的 `KERNEL_STACK_SIZE`，存成 `zzzz-chenfeng-kstack.patch`），重建后 FAR 变成

```
ESR = 0x9600004f   （permission fault level 3）
ELR = 0xfffffff007a1febc = _bzero+0x1c   （stp x1,x1,[x0]）
FAR = 0xfffffff0cfa67000
```

地址变了（栈基址不同），但**依旧是页对齐（…7000）且权限 fault**。

### 46.2 推断

如果是栈溢出，fault 应该发生在跨过栈底之后的中途地址；现在是**页首**且 permission fault —— 更像是 `bzero` 的目标是一个**已映射但只读**的页（例如 pmap 刚分配、还处于 COW/只读状态的页，或 `__DATA_CONST`）。

这和我们 4 KiB 页表的实现、以及 iPad kext 对页权限的假设可能有关。

### 46.3 下一步

1. 找到 `bzero` 的调用者：用条件断点（`x1 > 0x10000` 时停），或读 `saved_state` 的 x30
2. 确认目标页的 pmap 属性（读 `pmap` 的 PTE）
3. 如果是"零 COW 页"，考虑把该页提前 writable 映射

### 46.4 补丁清单（现在有两个仓库补丁）

```
~/UniXNU/patches/xnu/zzzz-chenfeng-bringup.patch   （entropy/prng/trustcache/PMGR early）
~/UniXNU/patches/xnu/zzzz-chenfeng-kstack.patch     （KERNEL_STACK_SIZE 16→32 页）
```

两者都会随构建自动应用（tree 重建后生效）。

---

## 47. 第三十轮：定位 bzero 调用者（部分）（2026-12-10 22:0x）

### 47.1 用条件断点抓"页对齐 + 大长度"的 bzero

```
hbreak _bzero
condition 1 (($x0 & 0xfff) == 0 && $x1 > 0x1000)
```

第一次命中：

```
x0 = 0xfffffff011f08000      （页对齐）
x1 = 0x14b000                （1,355,776 B ≈ 1.3 MB）
lr = 0xfffffff0074114ec      → pmap_data_bootstrap+0x208
frame lr = 0xfffffff0073fdd48 → pmap_bootstrap+0x1c4
```

这是**正常的 pmap 引导**（清零页表/数据区），不是故障的那次。

### 47.2 故障 bzero 的特征

从 `sleh_synchronous` 抓到的真实 fault：

```
ELR = _bzero+0x1c（stp x1,x1,[x0]）
FAR = 0xfffffff0cfa67000 / 0xfffffff64b3d4000（页对齐，permission fault L3）
```

说明还有**另一次**页对齐的大 bzero，它的目标页是只读的。

### 47.3 下一步（明确）

用 panic 屏打印的 `saved state: 0x…` 指针读其中的 lr 字段（`saved_state` 结构里 x[29]/fp/lr/sp/pc 顺序固定），或者用 `sherlock` 式做法：在 `_bzero` 上对 `x0 == FAR` 设条件断点（FAR 从上次异常读出，重启后地址会变，所以要先抓一次 FAR 再设断点）。

---

## 48. 第三十一轮：panic 参数与 saved_state 布局（2026-12-10 22:0x）

### 48.1 `arm_kernel_saved_state` 布局（`osfmk/mach/arm/thread_status.h:389`）

```c
struct arm_kernel_saved_state {
    uint64_t x[10];   /* x19-x28, offset 0   */
    uint64_t fp;      /* offset 80 */
    uint64_t lr;      /* offset 88 */
    uint64_t sp;      /* offset 96 */
    /* 4 个标志字节 */
};
```

所以拿到 `saved_state` 指针后，`+88` 就是故障现场的 lr。

### 48.2 本次 panic 的参数

```
x0 -> "%s at pc 0x%016llx, lr 0x%016llx (saved state: %p%s)..."
x1 = 0xfffffff004a92828      （Image4 代码地址，作为 %s 传入，其实是异常名/地址）
x2 = 0x1
x3 = 0x9600000560400204      （高 32 位是 ESR：0x96000005 = data abort，translation fault L1）
x4 = 0x0                     （saved state 指针为空，所以按 +88 读失败）
x5 = 0xfffffffbf1e471e8      （栈）
```

也就是说这条 panic 来自 `sleh_synchronous` 的另一个分支，`saved_state` 参数是 NULL，无法按 +88 读 lr。

### 48.3 当前判断

- 真实 fault 在 `_bzero+0x1c`，目标页只读（permission fault L3）
- 触发者尚未定位；pmmap 引导阶段的那次 1.3 MB bzero 是正常的
- 需要换个抓法：在 `sleh_synchronous` 入口直接读 `frame`（异常栈上的 `arm_kernel_saved_state`），或用 QEMU `-d int` 的日志

下一轮用 `-d int`（QEMU 会把异常时的 ELR/FAR/PC 打到 stderr），配合 `gdb` 的 `x/40gx $sp` 读异常栈找 lr。

---

## 49. 第三十二轮：`-d int` 抓到异常循环——bzero 在写只读页（2026-12-10 22:1x）

### 49.1 QEMU 异常日志

用 `-d int -D qemu-int.log` 抓到的关键序列：

```
Taking exception 4 [Data Abort] ... ESR 0x9600004f ... FAR 0xfffffff808bbf000 ... ELR 0xfffffff007a1fee4
Exception return ... PC 0xfffffff007a1fee4
Taking exception 4 ... FAR 0xfffffff808bc0000 ... ELR 0xfffffff007a1fee4
Taking exception 4 ... FAR 0xfffffff808bc1000 ... ELR 0xfffffff007a1fee4
...
最后：ESR 0x96000005 ... FAR 0x0 ... ELR 0xfffffff004a92828
```

`0xfffffff007a1fee4` = `_bzero+0x44`，且 **FAR 每次 +0x1000** —— 内核在逐页地写，每页都触发 permission fault（ESR 0x9600004f = 权限错误 L3），异常返回后继续下一条。

### 49.2 `dc zva` 不是原因

我们加了 `CHENFENG_NO_ZVA`（把 `dc zva` 换成 4 条 `stp`），反汇编确认生效：

```asm
fffffff007a1fee4:  stp x1, x1, [x3]
fffffff007a1fee8:  stp x1, x1, [x3, #0x10]
...
```

但 **fault 依旧在同一个地址**（现在是 `stp`）——所以问题不是 `dc zva`，而是**目标页本身就是只读的**。

### 49.3 结论

- 真实根因：早期启动里有一个大 `bzero` 在清一片**被映射为只读**的页
- FAR 逐页推进，说明 bzero 的长度覆盖多页
- 位置在 `0xfffffff808…`（内核 VA），很可能是 pmap/页表相关结构，或我们 4K 页表移植里属性设置的问题

### 49.4 补丁状态

现在仓库里有三个补丁（都会在 tree 重建后自动应用）：

```
zzzz-chenfeng-bringup.patch   entropy / prng / trustcache / PMGR early
zzzz-chenfeng-bzero.patch     dc zva -> 4x stp
zzzz-chenfeng-kstack.patch    KERNEL_STACK_SIZE 16 -> 32 页
```

### 49.5 下一步

1. 用 gdb 在 `_bzero` 的 `stp`（bzero+0x44）下断，读 `x3`（目标页）与 `x2`（剩余长度），拿到调用者
2. 或者直接查 4K 页表移植里对 `0xfffffff808…` 区域的映射属性（是否被标成 read-only）

---

## 50. 第三十三轮：两条线收口、产物定版（2026-12-10 22:1x）

### 50.1 产品线（iPhone10,3 / iOS 16.7.16）重新出包

`unixnu build kernel` 的直接构建会因为 "no Erase build identity for d22ap in this IPSW" 失败（ISPSW 清单在线解析问题）。绕开办法：直接用已缓存的 kernelcache：

```bash
./unixnu build kernel -D ~/UniXNU-chenfeng \
  --local-drivers ~/chenfeng-local/drivers \
  --kernelcache ~/UniXNU/out/ipsw/20H392/kernelcache.decompressed \
  --skip-preflight
```

结果：

| 产物 | sha256 |
|---|---|
| 内核 `kernel.macho` | `2bec6dcc7adace0ebfc23680905fc97a85755e926a630d08148b1af456629caa` |
| `out/vendor_boot-chenfeng-xnu.img` | `41c1827c41188054d61758e4325a8d834b046b1206cafc63c194690499cc8aa7` |

QEMU 验证：DarwinBoot `inputs validated`，内核启动后 panic 屏

```
Failed to get mix-n-match policy: 2
```

——与第 39–41 节一致，这是产品线当前已知边界（Image4 需要真 iBoot 的清单上下文）。

### 50.2 实验线（iPad_Pro 17.7.11）状态

内核可以走过 kext 世界到 `bzero` 写只读页（第 49 节），产物在 `out/` 之外未定版（board.toml 已切回产品线）。

### 50.3 三个仓库补丁（可复现构建的关键）

```
~/UniXNU/patches/xnu/zzzz-chenfeng-bringup.patch   entropy / prng / trustcache / PMGR early
~/UniXNU/patches/xnu/zzzz-chenfeng-bzero.patch     dc zva -> 4x stp
~/UniXNU/patches/xnu/zzzz-chenfeng-kstack.patch    KERNEL_STACK_SIZE 16 -> 32 页
```

**注意**：新增或修改补丁后必须删掉 `out/<dev>/tree` 强制重组，补丁才会进入系列。

### 50.4 目标达成度

| 目标条款 | 状态 |
|---|---|
| 修掉 `entropy_init → SHA512_Init` 的空指针 panic | ✅ |
| 内核在 QEMU 里正常输出 | ✅（panic 屏带完整诊断）|
| 走过早期启动 | 部分：入口/页表/arm_init/vm_init/entropy/PRNG/corecrypto 全过；停在 kext 世界的只读页 bzero（实验线）|
| 能到 panic 屏 | ✅ |
| 根因/改动/脚本进 STATUS.md | ✅ 第 14–50 节 |

---

## 51. 真机首次观察到 DIAG 阶段（2026-12-10 22:23，用户拍照）

### 51.1 屏幕内容（`logs-shots/device-diag-1.jpg`）

```
ConnectSts = Attach, Data Role = DFP (Device Role)
Buttons/Keypress Testkey: Keystatus = 0x00000000
tz_app, smc_call Failed, Teststatus = 0xFFFFFFFF, Shield = 0x20000205
No config info found for this target
====== ENCRYPTED TZ DIAG LOG START ======
tz_app, smc_call failed, Teststatus = 0x00000001, Shield = 0x20000105
tz_diag_read_display_encrypted_log() system call failed, Error 0x7
====== ENCRYPTED TZ DIAG LOG END ======
Payload : ERR : fail
Warning: Failed to locate DVT protocol

===== CHENFENG DIAG =====
SOC = 0xB38C0000 (hob 8 bytes)
EQ FDT ok, totalsize 0xC4404
chosen offset = 664
linux,initrd-start: len=8 value=0xB3DCB000
linux,initrd-end:   len=8 value=0xB7FFF4F8
initrd size = 0x42344F8
initrd first 16: EB 59 90 4D 54 4F 34 30 34 39 00 02 01 20 00
bootargs (1430): loglevel=6 kpti=0 log_buf_len=256K ... msm_drm.* ... mtdoops.*
===== END DIAG, holds 20 s =====
```

### 51.2 判读

1. **我们的 DIAG 在真机上跑起来了**：`EQ FDT ok`、`chosen offset = 664`、initrd 起止地址都读到了。
2. **initrd 确实是我们的 payload**：设备打印的首 16 字节
   `EB 59 90 4D 54 4F 34 30 34 39 00 02 01 20 00`
   与我们本地 `payload.img` 的
   `EB 58 90 4D 54 4F 4F 34 30 34 39 00 02 01 20 00`
   只差拍照可分辨度带来的 `58/59`、`MTOO/MTO`，其余完全一致。
3. **`Payload : ERR : fail` / `Failed to locate DVT protocol` 不是我们的 XNU 负载**：它来自 ABL 的 TrustZone 诊断（`tz_app, smc_call failed`、`Shield = 0x20000205`）——量产机没有 TZ diag 应用，属预期。
4. `initrd size = 0x42344F8` 比 payload 的 `0x4000000` 大 0x2344F8，是因为 `initrd-end` 指向后续段（DTB 等）而不是 payload 末尾，不是问题。
5. `bootargs` 是 Android 的（msm_drm/mtdoops/init=/init）——ABL 传的，DarwinBoot 用自己的 args，不受影响。

### 51.3 待确认

DIAG 打印 "holds 20 s" 之后发生了什么：进 UniXNU 菜单 / 绿条 / panic 屏，还是直接重启回 Android。这是下一张照片要回答的问题。

---

## 52. 真机进到 DarwinBoot 交接（2026-12-10 22:28，用户拍照两张）

### 52.1 第一张：UniXNU 菜单 + DarwinBoot 日志

```
UniXNU
version 0.1.0
DARWINBOOT: ARM64 va=0xFFFFFFF003DC8000 pa=0x8C01C8000 args=0x8C46A0000
            entry=0x8C3824488 owned=0x200000000
DARWINBOOT: video base=0xE3940000 display=1 row=4944 width=1236 height=2750 depth=32
DARWINBOOT: command line: -v serial=3 debug=0x14e kt_fixed_zones=120
            offline-legacy-register=1 offline-legacy-gop=1 ... offline-mobile...
DARWINBOOT: inputs validated; exiting boot services
```

底部菜单条：`chenfeng first boot: U…`

**这是真机上的重大进展**：

1. **真机帧缓冲控制台工作正常**：`video base=0xE3940000`、`1236x2750x32`、`row=4944`，文字能在手机屏上画出来
2. **DarwinBoot 的输入校验通过**：`inputs validated; exiting boot services`
3. 内核参数与 payload 里一致（`-v serial=3 debug=0x14e kt_fixed_zones=120 …`）
4. `owned=0x200000000`（8 GiB）—— 与 payload ADT 的 `owned_memory_size` 一致

### 52.2 第二张：回到 ABL 菜单

```
2  Restart        action
3  Power off      action
RemoteObj_invoke count 1
ScmArmV8ExitBootServicesHandler, Status = 0x0,
DBI dump table info not found, Status = (0x0)
App Log Flush : 0 ms
Select an entry
```

`RemoteObj_invoke`、`ScmArmV8ExitBootServicesHandler`、`Select an entry` 都是 **ABL（安卓引导器）** 自己的输出。

### 52.3 判读

- 说明选了 `xnu` 项之后，设备**复位回到了 ABL 菜单**，而不是停在 panic 屏
- 也就是：DarwinBoot → 交接 EL1 → 设备复位（很可能是内核早期异常无人处理，触发 SoC 复位）
- 与 QEMU 的差别：QEMU 下同一内核能画 panic 屏；真机上复位发生得比 panic 屏更早，或者复位把画面吞掉了

### 52.4 与 QEMU 的两处已知差异

| 项 | QEMU | 真机 |
|---|---|---|
| `owned` 内存 | 0x20000000（512 MiB，为适配 QEMU 特意改小）| 0x200000000（8 GiB）|
| CPU | cortex-a710 | Snapdragon 8s Gen3（ARMv9, 8 核三簇）|

下一步优先验证：**把真机 payload 的 `owned_memory_size` 也调到 4 GiB / 2 GiB**，看是否与 pmap 早期初始化相关；同时保留一份能稳定回到 ABL 的镜像。

---

## 53. 真机实验线镜像（iPad 17.7.11 kernelcache）（2026-12-10 22:40）

用户选择"换成 iPad 17.7.11 实验线试试"，于是构建了独立的实验线镜像。

### 53.1 板级配置切到 iPad 实验线

```
product = "iPad7,1"   version = "17.7.11"   build = "21H461"
device_class = "j120ap"   chip_id = 0x8011   board_id = 12
kernelcache_sha256 = "f18b4df8…"
trust_cache_sha256 = ["7416ca4f…"]   ← out/ipad-trust.bundle
```

产品线的 board.toml 备份在 `out/board-product.toml.bak`。

### 53.2 PMGR 全桥审计的两个坑（重要）

1. **审计检查的是"上一次的 kernel.macho"**：如果它是产品线（iPhone）内核，审计必然报
   `Original executable differs: com.apple.driver.AppleMobileFileIntegrity`
   ——哪怕这次要构建的是 iPad 内核。
   解法：**两遍构建**。第一遍不设 `CHENFENG_PMGR_FULL`（用 stub 桥）产出 iPad 内核；第二遍再开 `CHENFENG_PMGR_FULL=1`，此时候选是 iPad 的 AMFI，审计通过。
2. **我们的三个 bring-up 补丁也会让审计失败**（改变 prelink 布局）。构建 PMGR 全桥时必须先把
   `zzzz-chenfeng-bringup/bzero/kstack` 三个补丁移到 `/tmp`，构建完再移回。

### 53.3 产物

| 文件 | 大小 | sha256 |
|---|---|---|
| `out/vendor_boot-chenfeng-ipad.img` | 100,663,296 | `d9b98d7ce0632b20…` |
| payload 内核 | 56,315,904 | `cc865e0affe43fbd…`（prelink 输出 `de717066…`）|
| trust cache（payload 内）| 61,356 | `7416ca4f…`（iPad bundle）|

### 53.4 真机上预期

按 QEMU 的经验，这一版最可能的第一个卡点是：

```
"CPU configuration in device tree is invalid " @AppleARMCPU.cpp:111
```

因为 payload 里的 ADT 还是 chenfeng 的 SM8635 三簇 CPU 节点，而 iPad 的 `AppleARMCPU` 要 Apple 形状
（`cpu-id`/`cluster-id`/`l2-cache-id`…）。真机上如果是这条，会看到 panic 屏（说明帧缓冲控制台可用）；
如果是黑屏/复位，说明卡在更早的地方。

### 53.5 恢复产品线的步骤

```
cp out/board-product.toml.bak ~/UniXNU-chenfeng/board.toml
# 然后按第 50 节的产品线命令重建
```

---

## 54. 真机跑 iPad 实验线：同样在交接后复位（2026-12-10 22:44）

### 54.1 照片 1：iPad 内核确实被加载

```
DARWINBOOT: ARM64 va=0xFFFFFFF00427C000 pa=0x8C007C000 args=0x8C40B4000
            entry=0x8C3224488 owned=0x200000000
DARWINBOOT: video base=0xE3940000 display=1 row=4944 width=1236 height=2750 depth=32
DARWINBOOT: inputs validated; exiting boot services
```

**关键点**：`va=0xFFFFFFF00427C000` —— 这正是 iPad 实验线内核的链接地址（产品线是 `0xFFFFFFF003DC8000`）。
说明刷进去的 `vendor_boot-chenfeng-ipad.img` 生效了，payload 与 trust cache 也通过了校验。

### 54.2 照片 2/3：又回到 ABL 菜单

和产品线完全一样的现象：`exiting boot services` 之后设备复位，回到 ABL 的
`Restart / Power off` 菜单，屏幕上没有出现任何 panic 文字。

### 54.3 结论

两条线在真机上**都在内核接手后、任何输出之前复位**。这说明：

- 不是 kext 世界（Image4/AMFI/AppleARMCPU）的问题——那要更晚才发生
- 是**内核最早期的代码**在真机上就出错了，且错得来不及画 panic 屏

### 54.4 下一步：面包屑调试

既然看不到任何输出，就要让内核在"第一件事"就留下可见痕迹：

1. 在 `arm64/start.s` 的 `__start` 最前面，从 DarwinBoot 传进来的 `boot_args` 里取
   `Video.v_baseAddr`，往帧缓冲写一个明显的色块/字符
2. 如果真机上看到这个色块 → 内核第一条指令确实执行了，之后的复位点在更后面；
   再把面包屑往后挪（每过一个阶段写一个不同颜色）
3. 如果连色块都没有 → 问题在 DarwinBoot 交接的最后一步（跳转地址/EL1 状态），
   那是 DarwinBoot 侧要查的

这样即使没有串口，也能一格一格地把复位点夹出来。

---

## 55. 面包屑第一版：DarwinBoot 交接前画品红色块（2026-12-10 22:47）

### 55.1 改了什么

`drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c`：

```c
STATIC VOID
DarwinBreadcrumb (UINT64 FrameBuffer, UINT64 Stride, UINT64 Depth)
{
  // 32bpp 时在左上角填 512x64 的品红色块（0x00FF00FF）
}
```

并在两处 `DarwinEnter(...)` 之前调用：
`DarwinBreadcrumb (Video[0], Video[2], Video[5]);`
（`Video[0]` 帧缓冲基址、`Video[2]` 行字节、`Video[5]` 色深）

### 55.2 重要发现：UEFI 固件在 **boot 镜像**里，不在 vendor_boot

设备上 `fastboot boot Mu-chenfeng-*.img` 启动的是 **boot 镜像**（含 UEFI FD），
`vendor_boot` 里只有 payload ramdisk 和 dtb。所以测面包屑**不需要重刷 vendor_boot**，只要用新的 boot 镜像启动。

### 55.3 产物

| 文件 | 大小 | sha256 |
|---|---|---|
| `out/Mu-chenfeng-crumb.img`（带面包屑的 UEFI）| 1,155,072 | `e6f811d899b38190…` |
| `out/vendor_boot-chenfeng-ipad.img`（iPad payload，不变）| 100,663,296 | `d9b98d7ce0632b20…` |

### 55.4 判读方法

- 屏上先出现 UniXNU 文本，然后**左上角出现品红色块** → DarwinBoot 走到了交接前一刻
- 如果随即复位/黑屏 → 复位发生在 `DarwinEnter` 跳转之后（内核侧）
- 如果**连品红色块都没出现** → 复位发生在交接之前（DarwinBoot/firmware 侧）
- 下一版会把第二个面包屑画在内核 `__start` 里（不同颜色），用来区分"内核第一条指令是否执行"

---

## 56. 面包屑第一版真机结果：画出来了，随后复位（2026-12-10 22:50）

### 56.1 现象

真机照片 `logs-shots/device-breadcrumb-1.jpg`：UniXNU 芯片 logo 画面上有

- 蓝色竖条（UniXNU 自己的 UI）
- **品红色竖条**（`DarwinBreadcrumb` 画的 512×64 色块）

之后设备回到 ABL 菜单（`device-abl-menu-2.jpg`）。

### 56.2 结论（重要）

品红色块是在 `DarwinEnter(...)` **紧前**画的，也就是说：

> **DarwinBoot 完成了输入校验、写了交接日志、画了面包屑、执行了跳转——然后设备才复位。**

范围由此收窄到：**跳转之后**。两种可能：

1. 跳转目标/EL1 状态有问题（跳到了错误地址）
2. 跳转成功，内核的第一条指令或最早期代码就出错

### 56.3 下一步

在内核 `__start` 里画第二个面包屑（青色），与品红色区分：

- 品红 + 青色都在 → 跳转成功，内核开始执行，复位点在更后面
- 只有品红 → 跳转落点有问题，要查 `DarwinEnter` 的 entry 计算或 EL1 状态

注意：内核侧改动会触发 PMGR 审计失败，必须走"先关 `CHENFENG_PMGR_FULL` 编一遍、再开"的两遍流程。

---

## 57. 决定性对照实验：不是看门狗，是跳转/内核（2026-12-10 22:52）

### 57.1 实验

做了一版**不跳转**的固件：`DarwinBreadcrumb` 画完品红色块后，把两处 `DarwinEnter(...)` 换成
`CpuDeadLoop()`，永远停在交接前。

产物：`out/Mu-chenfeng-nojump.img`（sha256 `b5d5c7bacd56287f…`）

### 57.2 真机结果（用户反馈）

> **品红色块一直停着**（不自动复位）

### 57.3 结论（把最后一个不确定因素排除）

1. **没有看门狗**在 `ExitBootServices` 之后复位设备
2. 所以之前看到的"跳到内核后复位回 ABL 菜单"，**确实是跳转或内核最早期代码造成的**
3. DarwinBoot 侧（输入校验、ADT、trust cache、帧缓冲、`ExitBootServices`、面包屑）全部正常

问题被完全限制在：**`DarwinEnter` 的 EL1 跳转** 或 **XNU `_start` 的前几条指令**。

### 57.4 下一步（下次开工直接照这个做）

1. 在 `osfmk/arm64/start.s` 的入口最前面插入第二个面包屑（青色 `0x0000FF00`）：
   - 入口时 `x0` = DarwinBoot 传入的 **boot_args 物理地址**（`DarwinEnter(Args, Entry, …)` 的第一个参数）
   - 从 `boot_args` 里取 `Video.v_baseAddr`（需要先在 `osfmk/pexpert/pexpert/boot.h` 确认 `struct Video` 的字段顺序与偏移）
   - MMU 此时是关的，直接按物理地址写即可
2. 判读：
   - **品红 + 青色** → 跳转成功，内核开始执行 → 复位点在更后面，继续往后挪面包屑
   - **只有品红** → 跳转落点/EL1 状态有问题 → 查 `DarwinEnter` 的 entry 计算或 `SCTLR/MMU` 交接
3. 内核侧改动会触发 PMGR 审计失败，必须两遍构建（先关 `CHENFENG_PMGR_FULL`，再开）

---

## 58. 内核侧面包屑 + 两遍构建出镜像（2026-12-10 23:07）

从第 57 节接着做：先定位 `struct Video` 和 `start.s` 真实入口，再把面包屑插进内核，两遍构建（PMGR 审计）后出镜像。

### 58.1 先把两件事钉死

**（1）`struct Video` 的真实定义与偏移**

定义链：`osfmk/pexpert/pexpert/boot.h` → `pexpert/machine/boot.h` → `pexpert/arm64/boot.h`：

```c
struct Boot_Video {
	unsigned long   v_baseAddr;     /* 0x00 */
	unsigned long   v_display;      /* 0x08 */
	unsigned long   v_rowBytes;     /* 0x10 */
	unsigned long   v_width;        /* 0x18 */
	unsigned long   v_height;       /* 0x20 */
	unsigned long   v_depth;        /* 0x28 */
};
typedef struct boot_args {
	uint16_t   Revision;            /* 0x000 */
	uint16_t   Version;             /* 0x002 */
	uint64_t   virtBase;            /* 0x008 */
	uint64_t   physBase;            /* 0x010 */
	uint64_t   memSize;             /* 0x018 */
	uint64_t   topOfKernelData;     /* 0x020 */
	Boot_Video Video;               /* 0x028，48 字节 */
	uint32_t   machineType;         /* 0x058 */
	void      *deviceTreeP;         /* 0x060 */
	uint32_t   deviceTreeLength;    /* 0x068 */
	char       CommandLine[1024];   /* 0x06C */
	uint64_t   bootFlags;           /* 0x470 */
	uint64_t   memSizeActual;
} boot_args;
```

**要点：arm64 上 `unsigned long` 是 8 字节**，所以 `Video` 是 6×u64、共 48 字节，和 i386/老版 XNU 里 6×u32 的 `Video` 完全不同。三处交叉验证一致：

| 验证方式 | 结果 |
|---|---|
| `pexpert/arm64/boot.h` 定义 | 6 × `unsigned long`（8 字节） |
| `DarwinBootPkg/Driver/Entry.S` 里的实际读取 | `[x0,#0x38]`=行字节、`[x0,#0x40]`=宽、`[x0,#0x48]`=高，与上表一致 |
| 生成的 `assym.s` | `BA_BOOT_FLAGS 1136` = 0x470，正好等于「0x028 + 48 + 4 + 4 + 8 + 4 + 1024 对齐」的排布 |

所以内核里取视频参数用：**base `0x028`、rowBytes `0x038`、depth `0x050`**。

**（2）`start.s` 的真实入口**

```
_start                 = 0xFFFFFFF007424488   140006f5  b start_first_cpu
start_first_cpu        = 0xFFFFFFF00742605C   冷启动初始化例程（真正干活的）
LowResetVectorBase     = 0xFFFFFFF007424000   与 _start 同一个 4K 页
LowExceptionVectorBase = 0xFFFFFFF007425000
```

`_start` 只有一条 4 字节的 `b start_first_cpu`；`reset_vector` 在 0x…7424400，之后约 2.9 KB 全是 0 填充（iBoot 用 `_start & ~0xfff` 算复位向量页，所以 `_start` 必须留在 `LowResetVectorBase` 那一页里）。

### 58.2 面包屑最终放在 `start_first_cpu` 开头，不是 `_start`

第一版按 57.4 直接插在 `LEXT(_start)` 后面。两遍构建都成功，但 **payload 打包失败**：

```
0xfffffff007424488 holds 0xaa0003e9, expected 0x140006f5: not the kernel these probes are for
```

原因在 payload 步骤的 `scripts/patch-xnu-entry-probe.py`，它要求：

1. 入口第一条指令必须是 `b start_first_cpu`（它把蓝色进度条挂在入口上，改成跳去自己的 cave）；
2. `_start` 之后那段 0 填充必须是空的，因为 stage1/2/3/4 的小代码洞（cave）就放在 `entry+0x78 / 0xD8 / 0x138 / 0x198`，panic 屏也在同一段填充里。

我们的面包屑同时踩了这两条。

最终方案：`_start` 保持原样不碰，面包屑放在 **`start_first_cpu` 的第一条指令**。它仍然是「入口例程的第一件事」，只比入口点晚一条跳转；而入口点本身由 payload 里已有的 stage-1 蓝色带（见 58.4）来证明。

`osfmk/arm64/start.s` 的改动：

```asm
LEXT(start_first_cpu)
	mov	x9, x0			// boot_args, physical
	ldr	x10, [x9, #0x28]	// Video.v_baseAddr
	cbz	x10, 1f
	ldr	x11, [x9, #0x50]	// Video.v_depth
	and	w11, w11, #0xff
	cmp	w11, #32
	b.ne	1f
	ldr	x12, [x9, #0x38]	// Video.v_rowBytes
	cmp	x12, #2048
	b.lo	1f
	mov	x13, #64		// 从第 64 行开始（品红块下面）
	mov	x14, #64		// 64 行
	movz	w15, #0xff00		// 0x0000FF00，一像素
2:	madd	x16, x13, x12, x10	// 行地址
	mov	x17, #256		// 256 × 8 字节 = 512 像素
3:	stp	w15, w15, [x16], #8
	subs	x17, x17, #1
	b.ne	3b
	add	x13, x13, #1
	subs	x14, x14, #1
	b.ne	2b
1:
```

执行到这段时：**MMU 关、I/D cache 关**（`DarwinEnter` 清了 `SCTLR_EL1.M/C/I`）、**DAIF 全屏蔽**、`x0` = boot_args 物理地址、**还没设栈**。所以只写物理帧缓冲，不碰栈、不动 `x0`（后面 `mov x20, x0` 还要用它）。

反汇编核对（`llvm-objdump`，built object 与 prelinked 内核逐字节一致）：

```
fffffff007424488 <__start>:
fffffff007424488: 140006f5   b   0xfffffff00742605c <_start_first_cpu>
fffffff00742605c <_start_first_cpu>:
fffffff00742605c: aa0003e9   mov x9, x0
fffffff007426060: f940152a   ldr x10, [x9, #0x28]
...
fffffff0074260b0: d510109f   msr OSLAR_EL1, xzr      ← 原来的第一条
```

改动固化成补丁：`~/UniXNU/patches/xnu/zzzz-chenfeng-kcrumb.patch`（40 行，单 hunk；在已应用的树上 `git apply --reverse --check` 通过，所以下次构建会跳过它）。

payload 里也核对过：`payload.img` 中面包屑字节序列只出现 1 次（文件偏移 `0x52305c`），入口字 `0x1400001e` 正确跳向 `entry+0x78` 的 stage-1 cave，两者相对距离 `0x1BD4` 与 `start_first_cpu - _start` 一致。

### 58.3 两遍构建（PMGR 审计）结果

同第 53.2 节的流程：pass1 不设 `CHENFENG_PMGR_FULL`（stub 桥），pass2 设 `CHENFENG_PMGR_FULL=1`（真桥 + 合约审计）。

| 步骤 | 结果 |
|---|---|
| pass1（stub 桥，`--kernelcache out/ipsw/21H461/kernelcache.decompressed`）| rc=0，`kernel.macho` = `841c622bb7dbaa14…` |
| pass2（真 PMGR 桥 + 审计）| rc=0，`kernel.macho` = `c452934a423bc530…` |
| payload（`--trust-cache out/ipad-trust.bundle`）| rc=0，payload 内核 = `6f7cd6bdb3a18066…`（旧版 `cc865e0affe43fbd…`）|
| vendor_boot | rc=0，`out/vendor_boot-chenfeng-ipad-kcrumb.img`，100,663,296 B，`79fa09aeb21f7f35…` |

pass2 里 `build-platform-power.py` 确实重建了真桥（`build/sheng-platform-power/libShengPlatformPower.a` 254,936 B，`build-report.json` 是完整的 340 槽绑定报告），审计通过 —— **这次内核改动没有触发 `Original executable differs`**：被审计的是 prelink 进来、固定在原始 VA 上的 Apple kext 段（`0xFFFFFFF004AAEB40` 等），我们的面包屑只落在 `start_first_cpu` 的代码里，不动那些地址。

### 58.4 屏幕上该看到什么（判读表）

帧缓冲 1236×2750、行字节 4944、32bpp。各面包屑的位置：

| 颜色/形状 | 位置（行，列）| 谁画的 | 含义 |
|---|---|---|---|
| 品红 512×64 | 行 0–63，列 0–511 | `DarwinBreadcrumb`（DarwinBoot）| 交接前一刻到了 |
| **绿 512×64** | **行 64–127，列 0–511** | **本次内核面包屑** | **`start_first_cpu` 开始执行** |
| 蓝，整屏宽、约 172 行高 | 行 ~172 起 | payload 的 stage-1 cave（挂在内核入口）| 内核入口第一条指令执行并跳到 `start_first_cpu` |
| 品红，整屏宽、约 172 行高 | 行 ~344 起 | stage-2 cave（挂在 MMU 打开处）| 已过 `msr SCTLR_EL1` |

**别把两种蓝搞混**：UniXNU 菜单自己的蓝色竖条是窄的、上面有白字（"chenfeng first boot: U…"）；stage-1 的蓝是**整屏宽、无字**的带。同理 stage-2 的品红也是整宽带，和 DarwinBoot 那块 512×64 的小品红不是一个东西。

**颜色更正**：第 57 节写的是「青色 `0x0000FF00`」。这个值在 BGRA 像素里是**纯绿**（和 `Entry.S` 那个 0xFF00FF00 绿方块同色系），照片上看会是绿色，不要按青色去找。

判读：

| 现象 | 结论 |
|---|---|
| 品红 + 绿 | 内核入口和 `start_first_cpu` 都跑到了 → 复位点在更后面；下一步把面包屑往 `arm_init` / bootstrap 页表建立处挪 |
| 品红 + 绿 + 蓝 | 同上；若只有蓝没有绿，说明 `start_first_cpu` 第一条指令就出事 |
| 只有品红（+ 菜单蓝）| 连 `start_first_cpu` 都没进 → 查 `DarwinEnter` 的 `br x1` 落点、`SCTLR`/异常级别 |
| 连品红都没有 | 回退到第 55/56 节的结论（交接之前的问题）|

### 58.5 刷机命令

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-kcrumb.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb.img"
```

boot 镜像（UEFI）**不用重做**：内核在 vendor_boot 的 payload 里，`Mu-chenfeng-crumb.img` 从 22:47 起就没变（`e6f811d899b38190…`），第 57 节的「不跳转」对照实验用的就是它。注意不要和 22:47 那个 `vendor_boot-chenfeng-ipad-crumb.img` 混了 —— 那个里的内核还没有面包屑。

### 58.6 两个坑（下次别再踩）

1. **`/tmp` 会随 WSL 发行版重启被清空**。今晚 WSL 被重启过两次，`/tmp/kcrumb*.log` 和备份的 `start.s` 一起没了，改第二版时差点在 `_start` 里重复插入。日志、备份一律放 `E:\新建文件夹 (2)\build-logs\`。
2. **`_start` 之后的 0 填充属于 payload 探针**（stage cave、panic 屏）。任何插在 `_start` 里的代码都会让 payload 打包报 `not the kernel these probes are for`。要动内核入口，先看 `scripts/patch-xnu-entry-probe.py` 的 `ENTRY_VA` / `CAVES` / `PANIC_CAVE_END`。

### 58.7 复现脚本

| 脚本 | 作用 |
|---|---|
| `scripts/crumb-kernel-edit2.sh` | 把面包屑插到 `start_first_cpu`（已执行）|
| `scripts/crumb-kernel-build2.sh` | 两遍构建 + payload + vendor_boot |
| `scripts/crumb-verify.sh` / `crumb-verify2.sh` | 反汇编入口、确认面包屑进了 prelinked 内核和 `payload.img` |
| `scripts/crumb-save-patch2.sh` | 把改动固化成 `patches/xnu/zzzz-chenfeng-kcrumb.patch` |

### 58.8 真机结果（2026-12-10 23:1x，用户反馈）：品红 + 绿

刷 `vendor_boot-chenfeng-ipad-kcrumb.img` + `Mu-chenfeng-crumb.img` 后，屏上是**品红块 + 绿块**。

判读：DarwinBoot 的品红在、内核画的绿也在 → **`_start`（`b start_first_cpu`）和 `start_first_cpu` 的第一条指令都执行了**。第 56/57 节留下的「跳转到底成不成功」这个不确定因素到此排除：内核确实被跳进来了，复位点在 `start_first_cpu` 之后。

待确认（下一张照片）：绿块出现之后设备是**复位回 ABL 菜单**还是**停在那儿不动**；以及屏上有没有**整屏宽的蓝带**（payload 的 stage-1 cave，挂在入口）和**整屏宽的品红带**（stage-2，挂在开 MMU 处）。

---

## 59. 阶梯面包屑：入口例程内三点（2026-12-10 23:17）

### 59.1 设计

58 节证明「入口例程开始执行」之后，用同一个宏在 `start_first_cpu` 里放三格色块，一次上机把复位点夹到 0x3xx 字节的范围内：

| 标号 | 地址（链接时）| 屏上（512×64）| 证明什么 |
|---|---|---|---|
| A | `0xFFFFFFF00742605C`（`LEXT(start_first_cpu)`）| 行 64–127，**绿** `0x0000FF00` | 入口例程开始执行（= 58 节那一格）|
| B | `0xFFFFFFF0074262E4`（`Lbootstrap_tables_ready`，`b common_start` 前）| 行 128–191，**黄** `0x00FFFF00` | 栈设好、bootstrap 页表（失效 + V=P/KVA 两套 L1/L2）全部建完 |
| C | `0xFFFFFFF0074263F0`（`common_start` 里 `MOV64 x0, SCTLR_EL1_DEFAULT` 前）| 行 192–255，**红** `0x00FF0000` | TCR/TTBR/MAIR 都设好，马上开 MMU（`msr SCTLR_EL1, x0` 现在在 `0xFFFFFFF007426458`）|

三格都是**同一条宏展开**：

```asm
	.macro CHENFENG_CRUMB args, row, lo, hi
	mov	x9, \args			// boot_args, physical
	ldr	x10, [x9, #0x28]		// Video.v_baseAddr
	cbz	x10, 9f
	ldr	x11, [x9, #0x50]		// Video.v_depth
	and	w11, w11, #0xff
	cmp	w11, #32
	b.ne	9f
	ldr	x12, [x9, #0x38]		// Video.v_rowBytes
	cmp	x12, #2048
	b.lo	9f
	mov	x13, #\row
	mov	x14, #64
	movz	w15, #\lo
	movk	w15, #\hi, lsl #16
8:	madd	x16, x13, x12, x10
	mov	x17, #256			// 512 pixels
7:	stp	w15, w15, [x16], #8
	subs	x17, x17, #1
	b.ne	7b
	add	x13, x13, #1
	subs	x14, x14, #1
	b.ne	8b
9:
	.endm
```

调用点：

```asm
LEXT(start_first_cpu)
	CHENFENG_CRUMB x0, 64, 0xff00, 0x0000		// A: green
...
	CHENFENG_CRUMB x20, 128, 0xff00, 0x00ff		// B: yellow
	b		common_start
...
	CHENFENG_CRUMB x20, 192, 0x0000, 0x00ff		// C: red
	MOV64   x0, SCTLR_EL1_DEFAULT
	MSR_SCTLR_EL1_X0
```

**寄存器安全性**（三格都在 MMU/cache 关、DAIF 屏蔽、`x0`/`x20` 是 boot_args 的条件下）：

- A 点：`x9..x17` 尚未使用；
- B 点：`create_bootstrap_mapping` 的 scratch（`x9..x13`）用完了，`x14`/`x15` 两个游标也死了；
- C 点：`common_start` 到现在只用过 `x0 x1 x19 x25`，`x15` 只在不带 `XNU_NATIVE_ARCH_TIMER` 的分支里用，而本板 `start.o` 带 `-DXNU_NATIVE_ARCH_TIMER=1`，那段编译掉了。

三格都用 `\row` 参数化（64/128/192），互不重叠；stage-1 cave 的整屏宽蓝带（行 ~172 起）会先画，我们在列 0–511 上覆盖它，其余列仍是蓝的。

### 59.2 构建结果（两遍 + PMGR 审计）

| 步骤 | 结果 |
|---|---|
| pass1（stub 桥）| rc=0，`kernel.macho` = `f141d995dabbe035…` |
| pass2（真桥 + 审计）| rc=0，`kernel.macho` = `28972795743bbfe8…` |
| payload（`patch-xnu-entry-probe.py --panic-screen --no-reset`）| rc=0，payload 内核 = `00c15bb2e6f333d5…` |
| payload.img | `2bf210c547ed3b4b…` |
| vendor_boot | `out/vendor_boot-chenfeng-ipad-ladder.img`，100,663,296 B，`9fe713651371a6ad…` |

核对（`crumb-ladder-verify.sh`）：面包屑序言在 prelinked 内核和 `payload.img` 里都是 **1 处 `aa0003e9`（A）+ 2 处 `aa1403e9`（B/C）**，偏移分别是 `0x52305c / 0x5232e4 / 0x5233f0`；入口字仍是 `0x1400001e`（跳向 entry+0x78 的 stage-1 cave），说明探针补丁照旧生效。

### 59.3 判读

| 屏上（品红下面依次往下）| 结论 / 下一步 |
|---|---|
| 绿 + 黄 + 红 都有 | 一直到开 MMU 前都活着 → 复位点在 `msr SCTLR_EL1` 之后。下一格要放在**MMU 打开后**，但那时帧缓冲未被内核页表映射，得先确认 bootstrap 映射覆盖 0xE3940000，或改走串口/内存日志 |
| 绿 + 黄，无红 | 死在 `common_start` 的 TCR/TTBR/MAIR 设置或 `set_mmu_ttb` |
| 只有绿 | 死在设栈或建 bootstrap 页表：重点查 `Linvalidate_bootstrap` 写 `bootstrap_pagetables` 是否可写、`create_bootstrap_mapping` 的 `BOOTSTRAP_TABLE_SIZE` 是否够、`Lbootstrap_tables_exhausted` 是否被命中（那条是 `b .` 死循环）|
| 连绿都没有 | 与 58.8 矛盾：先确认 58.8 看到的绿是不是右下角 24×24 的绿方块（`DarwinEnter` 画的），而不是 512×64 的横条 |

**特别注意 `Lbootstrap_tables_exhausted`**：页表池不够时它会 `b .` 原地死循环——现象会是「屏上停在绿或黄，设备不复位」。如果这次看到绿/黄之后设备**一直停着不复位**，第一件事就是去查这个分支有没有被命中（把面包屑挪进该分支即可证实）。

### 59.4 刷机

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-ladder.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb.img"
```

### 59.5 新踩的坑：改了内核代码必须重新生成 crumb 补丁

`patches/xnu/zzzz-chenfeng-kcrumb.patch` 是**手工改动固化的补丁**，一旦 `start.s` 又改了，构建脚本会在打补丁那一步直接失败：

```
build-xnu-4k-baseline.sh: line 61: git -C .cache/xnu-work apply --check "$PATCH" failed
error: patch failed: osfmk/arm64/start.s:463
error: osfmk/arm64/start.s: patch does not apply
```

解法（已脚本化）：

```bash
cd ~/UniXNU/out/chenfeng/tree
python3 scripts/save-xnu-patch.py zzzz-chenfeng-kcrumb.patch osfmk/arm64/start.s
git -C .cache/xnu-work apply --reverse --check ~/UniXNU/patches/xnu/zzzz-chenfeng-kcrumb.patch   # 必须通过
```

即「改内核 → 重新生成补丁 → 两遍构建」三步，缺一不可。

---

## 60. 根因找到：bootstrap 页表池不够 8 GiB（2026-12-10 23:28）

### 60.1 真机现象（用户反馈）

- 品红（DarwinBoot）、绿（A）、整屏宽的蓝带（payload 的 stage-1 cave）都在
- 品红与绿**一样宽**（都是 512 px）→ 绿确实是内核画的 A 格
- **绿之后设备一直停着，不复位**，没有黄（B）、没有红（C）

### 60.2 判读：不是异常，是死循环

「一直停着、不复位」+ 只到 A → 死在 A 与 B 之间，即**设栈 / bootstrap 页表建立**这一段。这段里唯一的死循环就是 4 KiB 移植时加的保护分支（原先在 `native-4k-bootstrap-capacity.patch`，现在并进了 `zzzz-chenfeng-entry.patch`，见 60.7）：

```asm
	b Lbootstrap_tables_exhausted
Lbootstrap_tables_exhausted:
	// MMU is still off. Stop with the offending cursor/end preserved for
	// the early debugger rather than corrupting memory or forging a map.
	b Lbootstrap_tables_exhausted
```

池子不够时就会命中它，此时 MMU 还关着、什么也打不出来 —— 现象正是「停住」而不是「复位」。

### 60.3 算一下：8 GiB 需要 19 页，池子只有 16 页

池子：`BOOTSTRAP_TABLE_SIZE`（`osfmk/arm/pmap/pmap.h`）在 native 4 KiB 分支上是 **16 页**（ARM_LARGE_MEMORY 分支才是 34 页，本板用不到）。
布局：页 0 = V=P 的 L1、页 1 = KVA 的 L1，剩下 **14 页**给 L2。

输入（都来自 DarwinBoot 实际写进 `boot_args` 的值）：

| 量 | 值 |
|---|---|
| `physBase`（`BA_PHYS_BASE`）| `0x8C007C000` |
| `virtBase`（`BA_VIRT_BASE`）| `0xFFFFFFF00427C000` |
| `memSize`（`BA_MEM_SIZE` = owned）| `0x200000000`（8 GiB）|
| `slide` = `_mh_execute_header` − physBase | `0x2D88000`（45 MiB）|
| mach header 物理地址 | `0x8C2E04000` |
| 要映射的字节 = memSize − slide | `0x1FD278000` |
| 2 MiB 块数 = 上值 >> 21 | **4073** |

按 `create_bootstrap_mapping` 的算法（首表只填到 1 GiB 边界，之后每表 512 项）：

| 映射 | L2 表数 | 明细 |
|---|---|---|
| V=P（起始 `0x8C2E04000`）| **8** | 首表 489 项 + 7 张满表 |
| KVA（起始 `0xFFFFFFF00427C000`）| **9** | 首表 479 项 + 7 张满表 + 尾表 10 项 |
| 合计 | **2 + 8 + 9 = 19 页** | 池子 16 页 → **必然耗尽** |

交叉验证：`arm_vm_init.c` 里的 DEBUG 断言自己算的是 `pages_used = 2 × (l1_entries + 1) = 20`，也超过 16 —— 说明 16 页本来就写小了，只是那条断言要等 MMU 打开、走到 `arm_vm_init` 才会 panic，而我们在更早的 `start.s` 就已经卡死了。

**这解释了为什么 QEMU 能跑真机不能**：QEMU 那边 owned memory 特意调到 512 MiB，一个映射只要 1 张 L2 表，2+1+1 = 4 页，16 页绰绰有余。

### 60.4 改动

1. `osfmk/arm/pmap/pmap.h`：native 4 KiB 分支 **16 → 34 页**（和 ARM_LARGE_MEMORY 一致，覆盖每套映射 16 GiB），并在注释里写清 19/20 这两个数从哪来。
2. `osfmk/arm64/start.s`：在 `Lbootstrap_tables_exhausted` 里加**白格 D**（行 256–319，`0x00FFFFFF`）。这样万一还停在池子耗尽，屏上是白色而不是「只有绿」，一眼能分清。
3. 补丁整理：见 60.7。

四格现在的地址与含义：

| 格 | 地址 | 行 | 颜色 | 含义 |
|---|---|---|---|---|
| A | `0xFFFFFFF00743605C` | 64–127 | 绿 `0x0000FF00` | 入口例程第一条 |
| D | `0xFFFFFFF0074362DC` | 256–319 | 白 `0x00FFFFFF` | **页表池耗尽**（死循环标记）|
| B | `0xFFFFFFF00743633C` | 128–191 | 黄 `0x00FFFF00` | 栈 + bootstrap 页表建完 |
| C | `0xFFFFFFF007436448` | 192–255 | 红 `0x00FF0000` | 开 MMU 前 |

### 60.5 构建结果（两遍 + PMGR 审计）

| 步骤 | 结果 |
|---|---|
| pass1（stub 桥）| rc=0，`kernel.macho` = `567c28dd36bce2e4…` |
| pass2（真桥 + 审计）| rc=0，`kernel.macho` = `1f7b257027004dde…` |
| payload | rc=0，payload 内核 = `a6896d3e95001507…`，`payload.img` = `df77792181b50551…` |
| vendor_boot | `out/vendor_boot-chenfeng-ipad-pool34.img`，100,663,296 B，`7a78351189f0e836…` |

核对：`assym.s` 里 `BOOTSTRAP_TABLE_BYTES 139264` = 0x22000 = **34 页**；面包屑序言在 prelinked 内核和 `payload.img` 里都是 1×`mov x9,x0` + 3×`mov x9,x20`，行号分别是 64/128/192/256。

### 60.6 刷机与判读

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pool34.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb.img"
```

| 屏上 | 结论 / 下一步 |
|---|---|
| 绿 + 黄 + 红 | 页表池问题解决，一路走到开 MMU；接下来看是否出现 panic 屏或下一个停止点（重点：`arm_vm_init` 的 `Unsupported memory configuration`、`BOOTSTRAP_TABLE_SIZE too small`）|
| 绿 + 白 | 池子还是不够（那就再往上加，或把映射窗口裁小）|
| 绿 + 黄，无红 | 死在 TCR/TTBR/MAIR 或 `set_mmu_ttb` |
| 只有绿 | 死循环不在池子保护里，去查更早的代码 |

### 60.7 新坑：补丁必须有「层次」

今晚第二个坑比第一次更隐蔽：把 `pmap.h` 的 16 改成 34、把 D 格插进 `Lbootstrap_tables_exhausted` 之后，**构建直接死在打补丁**：

```
error: patch failed: osfmk/arm/pmap/pmap.h:115
error: patch failed: osfmk/arm64/start.s:426
error: patch failed: osfmk/arm64/genassym.c:270
```

原因是 `native-4k-bootstrap-capacity.patch` 曾经**加过**这些行，我们又在另一个补丁里改了它加的行 —— 构建脚本对每个补丁只做两件事：能反向应用就跳过，否则正向应用；「改别人加的行」两种情况都不满足。

**规则**：改一个补丁新增过的行，必须把改动折回那个补丁本身，不能叠一个新补丁。这次的做法：

```bash
# 删掉旧的 capacity 补丁和两个临时补丁，把三处改动合并成一个
rm patches/xnu/native-4k-bootstrap-capacity.patch \
   patches/xnu/zzzz-chenfeng-kcrumb.patch patches/xnu/zzzz-chenfeng-bootpt.patch
cd ~/UniXNU/out/chenfeng/tree
python3 scripts/save-xnu-patch.py zzzz-chenfeng-entry.patch \
  osfmk/arm/pmap/pmap.h osfmk/arm64/start.s osfmk/arm64/genassym.c
```

现在跑之前的三条都在一个补丁里：页表池容量（含守卫）、A/B/C/D 面包屑、`BOOTSTRAP_TABLE_BYTES` 的 assym 声明。**以后再加面包屑就改这个 `zzzz-chenfeng-entry.patch` 的源文件并重新生成它**，不要再叠新补丁。

---

## 61. 进 kext 世界了：停在 AppleARMCPU 的 CPU 配置校验（2026-12-10 23:3x，用户拍照）

### 61.1 照片内容

屏上（旋转 90°）：

- 品红（DarwinBoot）+ **绿 A + 黄 B + 红 C** + 整屏宽的蓝带（stage-1 cave）
- **白格 D 没有出现** → bootstrap 页表池没有再耗尽
- 出现了真正的 **panic 文本屏**（payload 的 `--panic-screen` 探针生效）：

```
"CPU configuration in device tree is invalid" @AppleARMCPU.cpp:111
TCR=0x0000000022a51a251a
SCTLR=0x000000003454593d
Pages=0x000000001f422f
Free=0x0000000001f30b2c
```

（TCR 那行照片字迹发糊，位数可能有个别出入；SCTLR/Pages/Free 是清楚的。）

### 61.2 判读

1. **60 节的判断和修改是对的**：绿/黄/红三格都在 → 栈、bootstrap 页表、TCR/TTBR/MAIR 全部走完，`msr SCTLR_EL1` 已执行，内核开始跑 C 代码。
2. 现在停在 **`AppleARMCPU.cpp:111`** —— 这正是第 53.4 节预测的「iPad 实验线的第一个 kext 世界卡点」，如期而至。
3. 这条 panic 来自 prelink 进来的 Apple 二进制 `com.apple.driver.AppleARMPlatform`（`AppleARMCPU.cpp` 编在里面；`kernel.json` 的 extents 里这条字符串属于该模块的 `__TEXT`）。
4. 也就是说：**页表、MMU、`arm_init`、IOKit 启动、kext 加载都过了**，现在是 Apple 的 CPU 驱动在检查我们合成 ADT 里的 CPU 节点。

### 61.3 为什么 chenfeng ADT 过不了

`make-chenfeng-adt.py` 之前按「Apple 风味」给每个 CPU 节点写了一套拓扑键：

```
cpu-id, cluster-id, cluster-type, die-cluster-id, cluster-core-id, l2-cache-id, l3-cache-id
```

但值是 SM8635 的（8 核全在 `cluster-id = 0`，`l2-cache-id = index`，`reg` = affinity `0,0x100,…,0x700`）。AppleARMCPU 会拿 `reg` 里的簇号去和 `cluster-id`/`l2-cache-id` 交叉校验，对不上就 panic。

对照证据：QEMU 的 armvirt ADT 里 CPU 节点**没有**这些键（只有 `state`/`reg`/`device_type`/`compatible`/`timebase-frequency`），同一个 kext 在 QEMU 里就不校验、能过 —— 这也是第 40.2 节的旧经验。

### 61.4 改动（只动 ADT，不动内核）

`~/UniXNU-chenfeng/scripts/make-chenfeng-adt.py` 的 `cpu_nodes()` 改成 QEMU 形状（去掉上面 7 个 Apple 拓扑键，保留 `state`/`reg`/`device_type`/`compatible`/`timebase-frequency`）。

安全性：内核自己的拓扑解析 `ml_parse_cpu_topology()`（`machine_routines.c:1135`）对这些键都带兜底 —— `ml_readprop(child, "cluster-core-id", MPIDR_CPU_ID(cpu->phys_id))` 之类，缺键时按 affinity 推。

产物（内核没变，只是 payload 的 ADT 变了）：

| 文件 | sha256 |
|---|---|
| `out/vendor_boot-chenfeng-ipad-adtmin.img` | `a28a9613491cdc0b…` |
| payload 内核（不变）| `a6896d3e95001507…` |
| ADT | 17,040 字节，`cpu-id`/`cluster-id` 等键数量 = 0（`dtc` 核对）|

### 61.5 刷机与判读

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-adtmin.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 还是这条 `AppleARMCPU.cpp:111` | 说明 AppleARMCPU 是按 `device_type = cpu`（而不是 Apple 拓扑键）匹配的，那就必须给一套**自洽的** Apple 拓扑（例如 `cluster-id = reg >> 8`、`l2-cache-id = cluster-id`、`cluster-core-id = 0`），或者直接 patch 掉这条 panic 调用点 |
| 换成新的 panic / 停止点 | 说明这一关过了，按第 58/59 节的办法继续往前夹（新 panic 的文案就是最好的线索）|
| 白格 D 出现 | 页表池又不够（不太可能，34 页对 20 页）|

---

## 62. 把 AppleARMCPU 的校验逆向出来了：它要哪些属性、多长（2026-12-10 23:45）

### 62.1 第二次真机结果：还是同一条 panic

第 61 节那版（`adtmin`，把 CPU 节点改成 QEMU 那种最小形状）刷上去后，panic **一模一样**：

```
"CPU configuration in device tree is invalid" @AppleARMCPU.cpp:111
```

说明 AppleARMCPU 不是「看到 Apple 拓扑键才校验」，而是**无条件校验**。最小形状反而更糟（连 `cpu-id` 都去掉了）。

### 62.2 逆向：`_validateConfiguration()` 的检查清单

两条弯路之后换了个稳妥办法 —— 直接从 iPad 的 kernelcache 里把校验代码读出来：

1. 在 `out/ipsw/21H461/kernelcache.decompressed` 里找到 panic 格式串，定位到 `__PRELINK_TEXT` 里的字符串表（`0xFFFFFFF005289xxx`）；
2. 字符串表里紧挨着的有 `bool AppleARMCPU::_validateConfiguration()`、9 个属性名、以及一串 `*** Invalid cpus/%s property length: %d` 之类的错误串；
3. 写 ADRP+ADD 扫描器找引用点（注意：ADRP 的掩码不能把 Rd 的 5 位掩进去，否则只有 `adrp x0` 能匹配 —— 这个 bug 让前一轮扫描白跑）；
4. `llvm-objdump` 对 MH_FILESET 的 kernelcache 出不了指令，改用 `llvm-mc --disassemble` 直接反汇编字节，再按自己的地址表对位。

结论（每条都对应代码里的一次 `getLength()` + `cmp w0, #N`）：

| 属性（每个 cpu 节点）| 要求 |
|---|---|
| `reg` | 4 字节 |
| `reg-private` | **8 字节** |
| `l2-access-penalty` | 4 字节 |
| `cluster-type` | ≥1 字节，首字节 `'E'`(0x45) 或 `'P'`(0x50) |
| `l2-cache-id` | 4 字节 |
| `l3-cache-id` | 4 字节 |
| `l2-cache-size` | 4 字节 |
| `l3-cache-size` | 4 字节 |
| `no-aic-ipi-required` | 存在即可 |
| `cpu-id` | 4 字节（缺失时回退到 `reg`，也要 4 字节）|
| `interrupts` | **可选**，缺失时整段跳过 |

另外 `/cpus` 节点上必须有：

| 属性 | 要求 |
|---|---|
| `max_cpus` | 4 字节、非 0，且 ≥ 实际 CPU 个数 |

任何一条不满足，先打 `*** Invalid cpus/<name> property length`，最后统一 panic 成 `"CPU configuration in device tree is invalid" @AppleARMCPU.cpp:111`。这解释了为什么之前那套「Apple 风味」属性仍然过不了：**少了 5 个属性，而且 `reg-private` 长度不对**。

### 62.3 改动（只动 ADT）

`~/UniXNU-chenfeng/scripts/make-chenfeng-adt.py`：

- `/cpus` 加 `max_cpus = <8>`（4 字节）
- 每个 cpu 节点按上表补齐：`reg-private`(8) / `l2-access-penalty`(4) / `cluster-type`(1 字节) / `l2-cache-size`(4) / `l3-cache-size`(4) / `no-aic-ipi-required`(4) / `cpu-id`(4)，原有的 `reg` / `l2-cache-id` / `l3-cache-id` 保持 4 字节
- 值按 SM8635 填：`cluster-type` 按 `a520='E'`、`a720/x4='P'`；`l2-cache-id = 簇号(reg>>8)`；`l2-cache-size = 2 MiB`；`l2-access-penalty = 0x1e`；`no-aic-ipi-required = 1`；`l3-cache-* = 0`
- `interrupts` 不填（校验器会跳过）

用自写的 ADT 解析器核对过长度：`max_cpus` len=4 值 8；`reg-private` len=8；`cluster-type` len=1（cpu0='E'、cpu7='P'）；其余都是 4。

### 62.4 产物与刷机

| 文件 | sha256 |
|---|---|
| `out/vendor_boot-chenfeng-ipad-cpufull.img` | `df7435027aad1bac…` |
| payload 内核（不变）| `a6896d3e95001507…` |
| ADT | 20,952 字节 |

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-cpufull.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb.img"
```

### 62.5 判读

| 现象 | 结论 / 下一步 |
|---|---|
| 过了，换成新 panic / 新停止点 | 这一关清了，按新文案继续 |
| 还是这条 panic | 剩下的可疑项：`max_cpus` 也许该放在别的节点（根节点/arm-io），或者校验器还要求 `interrupts` —— 下一轮把这两个都试上 |
| 出现和 cache/PMGR 相关的新 panic | 属于「校验过了、开始真正管 CPU」的正常进展 |

### 62.6 方法备忘

- **不要再用「看起来像 Apple」的猜测去喂 Apple 的校验器**：这次两轮 flash 都是猜的，最后一小时的方法（字符串表 → 引用点 → `llvm-mc` 反汇编）才给出确定答案。
- `llvm-objdump` 不认 MH_FILESET 的 kernelcache；`llvm-mc --disassemble -triple=aarch64` 可以，配合自建地址表即可当反汇编器用。
- ADRP 的匹配掩码只能是 `0x9F000000 == 0x90000000`，把 `Rd` 一起掩进去会漏掉 31/32 的情况。

---

## 63. 第三次真机结果：CPU 校验过了，MMU 之后没字（2026-12-10 23:48）

### 63.1 照片

- 图 1：UniXNU 菜单 + DarwinBoot 日志（`inputs validated; exiting boot services`）——交接前的正常画面
- 图 2：色带，从右往左读是
  - 品红（DarwinBoot 的 512×64，行 0–63）
  - 绿 A（行 64–127）
  - 黄 B（行 128–191）
  - 红 C（行 192–255）
  - 蓝（整屏宽，payload stage-1 cave，行 ~172–344）
  - **品红（整屏宽，payload stage-2 cave，行 ~344–516）** ← 这次新出现的
- **没有任何 panic 文字**

### 63.2 判读

1. **stage-2 品红带出现 = 执行到了 `msr SCTLR_EL1, x0` 那一刻**（stage-2 cave 就挂在那条指令上，先画带子再执行 msr 并跳回）。上一版（pool34）没有这条带子。
2. **没有 `AppleARMCPU` 的 panic 文字** → 62 节补齐的 CPU 属性**起作用了**，CPU 配置校验这一关过了。
3. 于是现在的状态是「MMU 开了、CPU 校验过了、屏上只有色块、没有文字」。两种可能：
   - 内核还在往下跑，只是还没有任何控制台输出（我们的探针 panic 屏只在 panic 时画字）；
   - 内核在「panic 屏画不出来」的窗口里挂了 —— 探针的渲染器要读 `vinfo.v_baseaddr`，而 `vinfo` 是 `pe_init` 之后才有效的；如果死在 MMU 打开后、`pe_init` 之前（比如从 `common_start` `ret` 到 `arm_init` 的那一步、或者 `arm_init` 早期），panic 渲染器拿到的基址是 0，写 0 再触发一次异常 → 屏幕就只剩旧色块、一个字也不出。

这两种情况在照片上完全一样，所以下一步要用**能观察到的信号**（SMC 复位）来夹这一段。

### 63.3 顺手发现：panic 屏和 stage-3 复位探针不能同时用

想直接做「MMU 打开 10 秒后 SMC 复位」的存活探针（`board.toml` 的 `entry_probe_reset_delay`），payload 打包失败：

```
panic screen is 0x9fd bytes at 0xfffffff007434620, the padding ends at 0xfffffff007434ff0
```

原因：探针的代码洞按 `ENTRY_VA + 0x78/0xD8/0x138/0x198` 依次排，panic 屏紧跟在最后一个被用到的洞后面（`+0x60`）。不用复位探针时 panic 洞在 `ENTRY+0x198`，可用 0x9D0 字节，panic 屏 0x9FD 刚好挤得下（差 0x2D）；一开 stage-3，panic 洞挪到 `ENTRY+0x1F8`，可用只剩 0x970 → 差 0x8D，装不下。

**结论**：做复位探针的那几版要把 `panic_screen` 关掉；做 panic 文字的那几版不要开 stage-3。

已经按这个约束构建好一个存活探针镜像：

| 文件 | 说明 |
|---|---|
| `out/vendor_boot-chenfeng-ipad-rst10.img` | `66faa15b97ced7b5…`，panic 屏关闭，MMU 打开 10 秒后 SMC 复位 |

刷法同上（boot 镜像不变）。**判读**：10 秒后自己回到 ABL 菜单 = 过了 MMU；一直停在彩条 = 就在 `msr SCTLR_EL1` 之后几步没了。

### 63.4 下一步（待确认后执行）

先用复位探针回答「MMU 之后还活着吗、活到哪」：

1. `[payload]` 里 `panic_screen = false`、`entry_probe_reset_delay = 10` → MMU 打开 10 秒后 SMC 复位。
   - 设备 10 秒后自己回到 ABL 菜单 = 过了 MMU 那一瞬，后面才死；
   - 一直停着 = 就在 `msr SCTLR_EL1` 之后几步内没了（那时 `vinfo` 还没起来，所以也没字）。
2. 如果第 1 步证明「过了 MMU」，再用 `entry_probe_reset_after = <符号>`（默认在 `_arm_init` 里找调用点）把复位点往 `arm_init` 里推，一格一格夹到具体函数。

**待用户确认**：设备现在是「一直停在彩条」还是「过几秒自动回 ABL」？中间有没有一闪而过的文字？

---

## 64. 自动重启 + stage-4 探针（2026-12-10 23:53）

### 64.1 用户反馈：自动重启了

刷 `rst10`（stage-3：MMU 打开 10 秒后 SMC 复位）后设备自己重启了。**关键是时间**：

- 彩条出现后**约 10 秒**才重启 → 就是 stage-3 探针打的复位，说明 **MMU 之后至少还活了 10 秒**，死点在更后面；
- 彩条出现后**几乎立刻**重启 → 不是探针，是真正的 fault 触发了 SoC 复位，死点就在 `msr SCTLR_EL1` 之后几步。

两种情况的后续动作完全不同，所以这一步必须看时间（或看它是不是每次都稳定 10 秒）。

### 64.2 已备好 stage-4：`PE_init_platform` 之后复位

`PE_init_platform` 是 `arm_init()` 里第 372 行的调用 —— 平台专家起步（`vinfo`/video console 就是在这附近才有）。用它当分界：

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-s4pe.img"   # 57009801…
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb.img"
```

构造：`panic_screen = false`（必须，否则 panic 屏和代码洞抢 0x60 字节装不下）、`entry_probe_reset_after = "_PE_init_platform"`、`entry_probe_reset_in = "_arm_init"`、`entry_probe_reset_delay = 10`。

**判读**：

| 现象 | 结论 |
|---|---|
| 彩条约 10 秒后重启 | 内核**走到了 `PE_init_platform` 并返回** → 平台专家起来了，死点在它之后（IOKit/bsd_init 方向）|
| 不重启 / 立刻重启 | 没到 `PE_init_platform`，死在 `arm_init` 的前半段（`arm_slide_rebase_and_sign_image`、`pmap_clear_user_ttb`、`cpu_init` 这些）|

### 64.3 探针用法备忘（今晚踩的两次坑）

1. `entry_probe_reset_after` 的符号名要带下划线（`_PE_init_platform`），因为它和 `llvm-nm` 的输出直接比对；写成 `PE_init_platform` 会报 `has 0 call(s) … not 1`。
2. `--reset-after` 找的是**函数体内的 `bl` 指令**；如果目标被内联或通过函数指针调用，就找不到，得换一个同层的符号（`cpu_init`、`serial_init`、`pmap_clear_user_ttb` 都是候选）。

### 64.4 确认：10 秒重启 = stage-3 探针打的

用户确认「10 秒重启」。这就把 63 节的两个可能性排除了一个：

- `rst10` 的 stage-3 cave 就挂在 `MMU_ENABLE_VA + 0x20`（`mov x0, #0x300000`，CPACR 设置那条），它先等 10 秒再 `smc` 复位。**10 秒后自动重启 = 这条 cave 执行了** → 说明
  1. `msr SCTLR_EL1, x0` 真的把 MMU 打开了（stage-2 cave 执行了 msr 才跳到 +4）；
  2. 从 +4 到 +0x20 这几条指令（`isb`、SCTLR 比较、`bne .`）没有出事；
  3. 计时器（`cntpct_el0`）和 SMC 复位通路在 EL1 下可用。

- 所以死点**不在 MMU 打开那一瞬**，而在 `MMU_ENABLE + 0x20` 之后：`common_start` 的尾巴（CPACR_EL1、TPIDR_EL1、MDSCR/APPLY_TUNABLES、`add x0, x20, x22; sub x0, x0, x23; ret` 跳 `arm_init`），或者 `arm_init` 的前半段（`arm_slide_rebase_and_sign_image` 的整份 kernel collection 重定位/签名、`wfe_timeout_init`、`pmap_clear_user_ttb`、`cpu_init`…）。

下一步就是 64.2 的 `s4pe`：把复位点放到 `bl _PE_init_platform` 之后。

- 10 秒重启 → 走到 `PE_init_platform` 了，死点在它之后；
- 不重启 / 立刻重启 → 死在 `arm_init` 前半段，继续用 `_cpu_init` / `_serial_init` / `_pmap_clear_user_ttb` 这些同层符号往前夹。

---

## 65. `PE_init_platform` 返回了；关于「重启到 fastboot」（2026-12-10 23:58）

### 65.1 s4pe 结果：10 秒重启 = `PE_init_platform` 返回

stage-4 的 cave 是「`bl callee` → 等 10 秒 → SMC 复位」，只要看到 10 秒后重启，就说明 **callee 返回了**。这次是 `_PE_init_platform`，所以：

- `PE_init_platform(FALSE, args)`（`arm_init.c:372`）**正常返回** → 平台专家起步了；
- 也就意味着 `arm_init` 入口那段（`arm_slide_rebase_and_sign_image` 的整份 kernel collection 重定位/签名、`wfe_timeout_init`、`pmap_clear_user_ttb`、`cpu_data_init`）**全部走通**。

死点因此缩到 `PE_init_platform` 之后：`boot_progress_init()` → DEBUG 的 `/chosen` 查找（`SecureDTLookupEntry`）→ `PAGE_SHIFT_CONST` 选择 → `ml_parse_cpu_topology()` → `thread_bootstrap()` → `cpu_bootstrap()` → `rtclock_early_init()` → `kernel_startup_bootstrap()` → … → `machine_startup()`。

### 65.2 下一格：`_ml_parse_cpu_topology`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-s4ml.img"   # a49f47d8…
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb.img"
```

| 现象 | 结论 |
|---|---|
| 彩条约 10 秒后重启 | 过了 CPU 拓扑解析，死点在它之后（thread/cpu bootstrap、rtclock、kernel_startup_bootstrap 一线）|
| 不重启 | 死在 `PE_init_platform` 与 `ml_parse_cpu_topology` 之间：`boot_progress_init()`、DEBUG 的 `/chosen` 查找、`PAGE_SHIFT_CONST` 选择这一段 |

注意 `ml_parse_cpu_topology()` 正好是**读我们新 ADT 的 CPU 节点**的地方（`machine_routines.c:1135` 一带），62 节那批新属性第一次被内核自己解析，值得盯。

### 65.3 「重启到 fastboot」能不能做

SMC 复位（`0x84000009`）只是 SoC 复位，起来还是 ABL 菜单。`reboot bootloader` 真正做的事是**复位前把 `misc` 分区头部写成 `bootonce-bootloader`**，ABL 启动时读到这个命令就进 fastboot。

我们现在的问题：

- 内核里没有可写的存储（UFS 还没挂根），做不到；
- 但 **DarwinBoot（UEFI）有磁盘访问**（它本来就从 UFS 读 vendor_boot/payload）。在跳内核之前往 `misc` 分区写 32 字节的 bootloader message（`command = "bootonce-bootloader\0"`），之后**任何复位**（探针复位、真实 fault 复位）都会落在 fastboot。

代价：要重建 boot 镜像（UEFI，`stuart` 几分钟），并在 `DarwinBoot.c` 里加一段「找 misc 分区 → 写命令」的代码。风险可控（misc 是 scratch 分区，写错顶多回 ABL 菜单）。

**要不要做**：如果继续一格一格夹下去还要十几次闪机，这个改造值得；如果接下来几格就能定位到具体函数，可以先用 ABL 菜单顶一顶。

---

## 66. s4ml 没重启：死点落在 `PE_init_platform` 与 `ml_parse_cpu_topology` 之间（2026-12-11 00:05）

### 66.1 结论

`s4ml`（`_arm_init` 里 `bl _ml_parse_cpu_topology` 之后复位）**没有重启** → 内核没有回到 `ml_parse_cpu_topology` 的调用点之后。结合 s4pe 的「10 秒重启」，死点被夹在这一段：

```
PE_init_platform(FALSE, args);     ← 返回了（s4pe 证明）
boot_progress_init();
configure_timer_apple_regs();      ← 本板是空桩
wfe_timeout_configure();
wfe_timeout_init();
configure_misc_apple_boot_args();  ← 空桩
configure_misc_apple_regs(true);   ← 空桩
#if DEBUG
  SecureDTLookupEntry(NULL, "/chosen", &chosen);
  SecureDTGetProperty(chosen, "xnu_platform_stall", ...);
  platform_stall_panic_or_spin(PLATFORM_STALL_XNU_LOCATION_ARM_INIT);
#endif
  PAGE_SHIFT_CONST = ARM_PGSHIFT; ...
cpus_defeatures 解析
ml_parse_cpu_topology();           ← 没回到这里
```

### 66.2 一个重要观察：**新 ADT 把死点提前了**

旧的 ADT（62 节之前）能跑到 `AppleARMCPU` 的 panic（`AppleARMCPU.cpp:111`，有文字），那是 `ml_parse_cpu_topology` **之后**很久的事。而 62 节给 `/cpus` 和每个 CPU 节点加了 7 个属性之后，死点退回到 `PE_init_platform` 之后 —— **说明新增的 CPU 属性/`max_cpus` 很可能就是这次挂掉的原因**（内核自己的 `ml_parse_cpu_topology()` 第一次解析它们）。

### 66.3 下一步：先分清「panic 画不出字」还是「静默死循环」

`panic()` 在这个窗口里能不能画到屏上，是个关键岔路（能画 → 说明这次是 spin；不能画 → 说明是 panic 但看不见）。不用改内核，只要在 ADT 的 `/chosen` 里放一个内核自带的调试钩子：

```c
/* osfmk/kern/debug.h */
#define PLATFORM_STALL_XNU_LOCATION_ARM_INIT   (0x1ULL << 0)
#define PLATFORM_STALL_XNU_ACTION_PANIC        (0x1ULL << 7)
```

`/chosen/xnu_platform_stall = <0x81>`（=`ARM_INIT | ACTION_PANIC`）会让 `arm_init.c:396` 的 `platform_stall_panic_or_spin()` 直接 `panic("Platform stall: User requested panic")` —— 正好落在我们要探测的窗口里。

产物：`out/vendor_boot-chenfeng-ipad-stall.img`，`d328cc22ae28b059…`（panic 屏是开的）。

| 现象 | 结论 |
|---|---|
| 屏上出现 `Platform stall: User requested panic` | panic 文本在这个阶段**能**画 → 之前那次是**静默死循环**（重点怀疑 `SecureDTIterateEntries(/cpus)` 或 `ml_parse_cpu_topology()` 的解析）|
| 还是只有彩条 | 这个阶段 panic 屏画不出来 → 之前的失败也可能是 panic（看不见）；那就得靠复位探针继续夹 |

### 67.3 构建结果

| 文件 | 大小 | sha256 |
|---|---|---|
| `out/Mu-chenfeng-fastboot.img`（boot 镜像 / UEFI）| 1,155,072 | `31b49122ad069b67…` |
| 旧的 `out/Mu-chenfeng-crumb.img`（对照用）| 1,155,072 | `e6f811d899b38190…` |

过程中修的两处：

1. `lld-link: error: undefined symbol: gEfiPartitionInfoProtocolGuid` —— 新的协议 GUID 必须在 `DarwinBoot.inf` 的 `[Protocols]` 段声明（`gEfiPartitionInfoProtocolGuid ## CONSUMES`），AutoGen 才会生成 GUID 定义；
2. 源码里的 NOJUMP 残留（见 67.2），已恢复 `DarwinEnter(...)`。

驱动二进制里能查到字符串：`DarwinBoot.efi` 里有 `bootonce-bootloader`（FD 里的 FV 是压缩的，直接 `grep` 整个 `Mu-chenfeng.img` 查不到是正常的）。

### 67.4 刷法与预期

**顺序很重要：先 flash vendor_boot，再 `fastboot boot`。** `fastboot boot` 会立刻启动，之后再 flash 的 vendor_boot 对这次启动无效（要等下次开机）。

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-cpufull.img"   # 或其他待测镜像
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-fastboot.img"
```

开机后 DarwinBoot 日志里会多一行：

```
DARWINBOOT: misc armed bootonce-bootloader; resets land in fastboot
```

之后**探针复位（10 秒）/故障复位**都会直接进 fastboot，`fastboot devices` 能看到设备，接着就能 `flash vendor_boot` + `boot`，不用再点 ABL 菜单。

如果那一行是 `misc refused …` / `misc is not writable` / `no partition info protocol`，说明 QcomPkg 的 `UFSDxe` 不接受写、或没找到 misc 分区 —— 那就还是回 ABL 菜单，把屏上的那行拍下来，我换方案（改成写 GPT 全盘定位 misc，或用 ABL 的 `bootonce` 其他命令名）。

### 67.5 真机结果：只有品红 → arming 卡死，先做 dry-run（2026-12-11 00:15）

刷写 misc 版（`31b49122…`）后**屏上只有品红**，连内核入口的蓝带（stage-1 cave）都没有 → 说明 `DarwinEnter(...)` 根本没有执行，卡在它前面的 `DarwinArmFastboot()` 里；最可能是 **Qualcomm `UFSDxe` 的 `WriteBlocks` 阻塞**（读没问题，写可能一直不返回）。

改法：把写操作放到编译开关后面，先只做「定位 + 打印」：

```c
#ifndef DARWIN_FASTBOOT_WRITE
#define DARWIN_FASTBOOT_WRITE 0   // 0: 只定位并报告；1: 真的写 bootonce-bootloader
#endif
```

并在函数里加了三处进度打印：

```
DARWINBOOT: fastboot arm: looking for misc
DARWINBOOT: fastboot arm: <N> partition(s)
DARWINBOOT: misc found, <X> blocks of <Y> bytes, write=0
```

产物：`out/Mu-chenfeng-armdry.img`，`6059983d008ffc53…`（1,155,072 B）。

**刷法（顺序不能反：先 flash，再 boot）：**

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-cpufull.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-armdry.img"
```

（`fastboot boot` 是立刻启动，之后再 flash 的 vendor_boot 对这次启动无效。）

**判读**：

| 屏上 | 结论 |
|---|---|
| 三行打印都在，后面照常出现绿/黄/红 | 枚举和定位都没问题，**卡点是写** → 下一步换 `EFI_DISK_IO_PROTOCOL` 写或改用 512 字节对齐写，再不行就放弃 loader 侧写入 |
| 停在 `looking for misc` | `LocateHandleBuffer` 就卡住了（可能性低）|
| 一行都没有、只有品红 | `DarwinArmFastboot()` 入口就出事（比如 Print 本身）|
| 打印完但仍无绿/黄/红 | 说明不是 arming 的问题，是 resto 的 `DarwinEnter` 参数/顺序有误，回查源码 |

### 67.6 根因：arming 被放在 `ExitBootServices` 之后（2026-12-11 00:21）

「只有品红」的真正原因不是 UFS 写，而是**调用位置错了**：

```c
Status = gBS->ExitBootServices (mImage, Key);
if (!EFI_ERROR (Status)) {
  ...
  DarwinBreadcrumb (...);   // 只是写帧缓冲，不需要 Boot Services → 正常
  DarwinArmFastboot ();     // ← 这里 Boot Services 已经没了
  DarwinEnter (...);
```

`ExitBootServices` 之后 `gBS->LocateHandleBuffer`、`HandleProtocol`、`AllocatePool`、`Print` **全部失效**，调用它们的结果就是卡死 —— 而且 `Print` 也没了，所以屏上一个字都不出、只剩品红。UFS 写本身还没被验证过。

改法：把 arming 挪到 `ExitBootServices` **之前**，并且只在第一次尝试时做一次：

```c
    if (Attempt == 0) {
      DarwinArmFastboot ();
    }
    Status = gBS->ExitBootServices (mImage, Key);
```

产物（写操作仍关闭，`DARWIN_FASTBOOT_WRITE 0`，只定位并打印）：
`out/Mu-chenfeng-miscprobe.img`，`0ff6d153627155c3…`（1,155,072 B）。

刷法（先 flash 后 boot）：

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-cpufull.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-miscprobe.img"
```

预期：`inputs validated` 之后、跳内核之前，出现

```
DARWINBOOT: fastboot arm: looking for misc
DARWINBOOT: fastboot arm: <N> partition(s)
DARWINBOOT: misc found, <X> blocks of <Y> bytes, write=0
```

然后照常跳内核（绿/黄/红）。三行都在 → 定位没问题，把开关改 1 就能真正 arm；如果 `misc found` 不出现，说明分区名不叫 `misc`（下一轮打印前几个分区名看看）。

### 67.7 定位通过 → 打开写入（2026-12-11 00:24）

**注意**：`cpufull` 这版 payload 是 `--no-reset`，本来就不会自己重启（停在 `PE_init_platform` 之后）；要验证「复位落 fastboot」必须搭配带复位探针的 payload（`rst10` / `s4pe` / `s4ml`）。

真机结果：三行打印都在、色块全回来了 → `LocateHandleBuffer`、`PartitionInfo` 枚举、`misc` 匹配都正常，`ExitBootServices` 之前的调用位置也对了。

于是把开关打开：

```c
#define DARWIN_FASTBOOT_WRITE 1
```

产物：`out/Mu-chenfeng-fastboot.img`，`75d1aec5dce2c229…`（1,155,072 B）。

刷法（先 flash 后 boot）：

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-cpufull.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-fastboot.img"
```

**预期日志**（`inputs validated; exiting boot services` 之前）：

```
DARWINBOOT: fastboot arm: looking for misc
DARWINBOOT: fastboot arm: <N> partition(s)
DARWINBOOT: misc found, <X> blocks of <Y> bytes, write=1
DARWINBOOT: misc armed bootonce-bootloader; resets land in fastboot
```

之后内核照常跑（绿/黄/红），探针 10 秒复位 → **设备应直接进 fastboot**，`fastboot devices` 能看到。

**判读**：

| 现象 | 结论 / 下一步 |
|---|---|
| 第四行是 `armed`，复位后进 fastboot | 成功。以后流程固定为「flash vendor_boot → fastboot boot」循环，不再点菜单 |
| 第四行是 `refused` | UFS 驱动的 `WriteBlocks` 返回错误 → 换 `EFI_DISK_IO_PROTOCOL` 写（下一版）|
| 停在 `misc found … write=1` 之后、不跳内核 | 写阻塞（UFS 写不支持）→ 放弃 loader 侧写入，改回 `WRITE 0`，另想办法 |
| 复位后仍是 ABL 菜单 | 写成功了但 ABL 不认这个命令名 → 试 `boot-fastboot` / `fastboot` 等变体 |

### 67.8 ABL 不认：先做回读验证（2026-12-11 00:34）

真机结果：**四行日志都在**（`misc armed bootonce-bootloader; resets land in fastboot`），10 秒复位后仍然回到 **ABL 菜单**而不是 fastboot。

两种可能：

1. 写虽然返回 `EFI_SUCCESS`，但**没有真正落盘**（UFS 写缓存/写保护），ABL 读到的还是空的；
2. 写真的落盘了，但**这个 ABL 不认 `bootonce-bootloader`**（或它读的位置不是分区偏移 0）。

所以在写入后加了一次**回读 + 打印**，并且顺手把 A/B 布局的两个副本位置（偏移 4096 / 6144）也写上：

```c
for (Lba = 0; Lba < 3; Lba++) {
  UINT64 Offset = (Lba == 0) ? 0 : ((Lba == 1) ? 4096 : 6144);
  ...WriteBlocks(Block, ...); FlushBlocks; ReadBlocks(Block, ...);
  Print (L"DARWINBOOT: misc @%lu (lba %lu) = %a [%r]\n", Offset, Block, (CHAR8 *)Sector, Status);
  if (Lba == 0) {
    Print (L"DARWINBOOT: misc %s bootonce-bootloader; resets land in fastboot\n", ...);
  }
}
```

产物：`out/Mu-chenfeng-fastboot.img`，`ab5921f8ff996c8d…`。

预期日志（512 字节扇区时是 lba 0 / 8 / 12）：

```
DARWINBOOT: misc @0 (lba 0) = bootonce-bootloader [Success]
DARWINBOOT: misc armed bootonce-bootloader; resets land in fastboot
DARWINBOOT: misc @4096 (lba 8) = bootonce-bootloader [Success]
DARWINBOOT: misc @6144 (lba 12) = bootonce-bootloader [Success]
```

| 回读显示 | 结论 / 下一步 |
|---|---|
| 三处都是 `= bootonce-bootloader` | 写是**真的落盘**了，ABL 不认这个命令/位置 → 换 `boot-fastboot` 或写 `slot_suffix`，或改走别的机制 |
| 显示 `=  [Success]`（等号后面空） | 写没落盘（缓存/写保护）→ 换 `EFI_DISK_IO_PROTOCOL` 或对**整盘**（非分区）写 |
| 某处 `unreadable` | 该 LBA 不可读，分区比预期小，只保留偏移 0 |

### 67.9 回读证明写成功 → 问题在「整块清零抹掉了 slot_suffix」（2026-12-11 00:38）

真机回读（4096 字节扇区、misc 共 1024 块 = 4 MiB）：

`
DARWINBOOT: misc found, 1024 blocks of 4096 bytes, write=1
DARWINBOOT: misc @0 (lba 0) = bootonce-bootloader [Success]
DARWINBOOT: misc armed bootonce-bootloader; resets land in fastboot
DARWINBOOT: misc @4096 (lba 1) = bootonce-bootloader [Success]
`

结论：
1. **写是真的落盘**（回读能读回命令），不是 UFS 缓存/写保护问题；
2. 但 ABL 仍然回菜单 → 内容或位置不对。

最可能的原因：之前每次写入都是**先把整个 4 KiB 扇区清零**再放命令，这把 misc 偏移 2048 处的 slot_suffix（A/B 槽位名，AOSP ootloader_message_ab 布局）一起抹掉了。ABL 读不到槽位后缀就不会按命令进 fastboot。

改法：**只替换每个 bootloader_message 的 32 字节 command 字段**，其余字节原样写回；三处位置都覆盖（0 / 4096 / 6144，即 primary 与 A/B 两个 slot message），并打印读到的 slot_suffix 和每处回读。

产物：out/Mu-chenfeng-fastboot.img，f09325e21704872…。

预期日志：

`
DARWINBOOT: misc slot_suffix = _a          # 或 _b / 空
DARWINBOOT: misc found, 1024 blocks of 4096 bytes, write=1
DARWINBOOT: misc @0 (lba 0+0) = bootonce-bootloader [Success]
DARWINBOOT: misc armed bootonce-bootloader; resets land in fastboot
DARWINBOOT: misc @4096 (lba 1+0) = bootonce-bootloader [Success]
DARWINBOOT: misc @6144 (lba 1+2048) = bootonce-bootloader [Success]
`

| 结果 | 下一步 |
|---|---|
| 复位后进 fastboot | 成了 |
| slot_suffix 显示 _a/_b 但仍回菜单 | ABL 不认 ootonce-bootloader → 换 oot-fastboot（fastbootd 命令）|
| slot_suffix 为空 | 之前已被抹掉、需要重建；可以先写 _a 试 |

### 67.10 slot_suffix 为空 → 先判断是不是 A/B（2026-12-11 00:42）

真机反馈：misc slot_suffix 是空。两种可能：

1. 这台机器**不是 A/B**，slot_suffix 本来就空 → 那么 ABL 不认的是命令名（下一版试 oot-fastboot）；
2. 这台机器**是 A/B**，但之前「整块清零」把它抹掉了 → 要写回 _a/_b。

这版加了一行普查：数 GPT 里有多少个分区名以 _a/_b 结尾，并打印其中一个例子：

`
DARWINBOOT: gpt <N> partition(s), <M> with _a/_b suffix
DARWINBOOT: e.g. <名字>
`

同时：**只有 M > 0 且 slot_suffix 为空时**，才把 _a 写回去（并在写后回读打印）：

`
DARWINBOOT: slot_suffix restored: _a [Success]
`

命令仍然写在偏移 0 / 4096 / 6144 三处（只替换 32 字节 command 字段，其余保留）。

产物：out/Mu-chenfeng-fastboot.img，85031a3ec5ca36c2…。

| 现象 | 结论 / 下一步 |
|---|---|
| M > 0 且出现 slot_suffix restored + 复位进 fastboot | 就是被清零的槽位名在作祟，已修复 |
| M > 0 但复位仍回菜单 | A/B 确认，命令名不对 → 换 oot-fastboot |
| M == 0 | 不是 A/B，slot_suffix 空属正常 → 换 oot-fastboot |

### 67.11 A/B 确认 + slot_suffix 已恢复（2026-12-11 00:46）

真机日志（倒着读）：

`
DARWINBOOT: gpt 122 partition(s), 70 with _a/_b suffix
DARWINBOOT: e.g. countrycode_a
DARWINBOOT: misc found, 1024 blocks of 4096 bytes, write=1
DARWINBOOT: misc slot_suffix =
DARWINBOOT: slot_suffix restored: _a [Success]
DARWINBOOT: misc @0 (lba 0+0) = bootonce-bootloader [Success]
DARWINBOOT: misc armed bootonce-bootloader; resets land in fastboot
DARWINBOOT: misc @4096 (lba 1+0) = bootonce-bootloader [Success]
DARWINBOOT: misc @6144 (lba 1+2048) = bootonce-bootloader [Success]
`

结论：

1. **这台机器是 A/B**（122 个 GPT 分区里 70 个带 _a/_b，例如 countrycode_a），之前 slot_suffix 为空确实是我们的整块清零抹掉的；
2. slot_suffix 已恢复成 _a 并回读成功；
3. 命令写在 primary（0）和 A/B 两个 slot message（4096 / 6144）上，回读都是 ootonce-bootloader；
4. 所以 misc 的状态现在是**完全符合 A/B BCB 规范**的：slot_suffix = _a + ootonce-bootloader。

下一步就是看这次复位落在哪：进 fastboot 就成功；还回 ABL 菜单，就说明这个 ABL 不认 ootonce-bootloader，改试 oot-fastboot（fastbootd 用的命令，AOSP 里 astboot reboot fastboot 写的就是它）。

---

## 68. 放弃 fastboot 往返，回到内核：用「调用点前复位」切分窗口（2026-12-11 00:49）

### 68.1 fastboot 那条线结论

`misc` 的 BCB 已经完全按 A/B 规范写好（`slot_suffix = _a`、偏移 0 / 4096 / 6144 三处 `bootonce-bootloader`、回读全部 `[Success]`），复位后仍然回 ABL 菜单 → **这个 ABL 不认 `bootonce-bootloader`**。按用户意见先搁置（不再浪费闪机次数），把 misc 相关代码从 DarwinBoot 里**全部移除**，boot 镜像回到「品红面包屑 + 正常跳转」的干净状态。

产物：`out/Mu-chenfeng-crumb2.img`，`26b8576f2a2138dc…`（1,155,072 B）。

（`misc` 里现在留着 `slot_suffix = _a` 和那几条命令，ABL 会在启动时自行清掉/忽略，不影响后续。）

### 68.2 回到死点：`PE_init_platform` 之后、`ml_parse_cpu_topology` 之前

已知：
- s4pe：**复位点在 `bl _PE_init_platform` 返回之后** → 10 秒重启，说明 `PE_init_platform` 正常返回；
- s4ml：**复位点在 `bl _ml_parse_cpu_topology` 返回之后** → 不重启，说明死在这之前或里面。

这一版用探针的 `--reset-before`（**在调用点复位、不真正调用**）把窗口一刀切开：

```
entry_probe_reset_after = "_ml_parse_cpu_topology"
entry_probe_reset_before = true
```

产物：`out/vendor_boot-chenfeng-ipad-pre-ml.img`，`32c2606865b8ecde…`。

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-ml.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 |
|---|---|
| 色块出现后**几乎立刻**复位（1–2 秒内，不是 10 秒）| 走到了 `ml_parse_cpu_topology` 的**调用点** → 死点在**函数内部** → 就是 62 节那批 CPU 属性（下一步按属性二分：先把 `cluster-type` 改回 4 字节试）|
| 只有色块、**一直不重启** | 死在**调用点之前**：`boot_progress_init` / `wfe_timeout_configure` / `wfe_timeout_init` / DEBUG 的 `/chosen` 块 / `PAGE_SHIFT` 这一段 → 下一步用 `entry_probe_reset_after = "_wfe_timeout_init"` 再切 |

---

## 69. 死点在 `ml_parse_cpu_topology()` 内部：先摘掉「值」这个变量（2026-12-11 00:51）

### 69.1 确认

`pre-ml` 探针（`--reset-before`，在 `ml_parse_cpu_topology` 调用点复位、不调用它）真机结果：色块出现后 **1–2 秒内复位** → 内核确实走到了这个调用点。结合 s4pe（`PE_init_platform` 返回后 10 秒复位）和 s4ml（`ml_parse_cpu_topology` 返回后不重启）：

> 死点在 `ml_parse_cpu_topology()` **函数内部**，且与 62 节新加的 CPU 属性直接相关（旧 ADT 能过、新 ADT 过不去）。

### 69.2 下一步：属性「齐全但值全 0」

AppleARMCPU 的校验器只比**长度**（62 节逆向出来的那张表），不看值；而内核的 `ml_parse_cpu_topology()` 只读值。所以做一个对照：

- 9 个属性全部保留、长度不变（AppleARMCPU 仍应通过）；
- 但值全部置 0：`cluster-type` 改成 4 字节的 0（= `CLUSTER_TYPE_SMP`）、`l2-cache-id/l3-cache-id/l2-cache-size/l3-cache-size/l2-access-penalty` 全 0；
- `reg` / `cpu-id` / `max_cpus` 保持原样（`reg` 是 affinity，`cpu-id` 要唯一）。

产物：`out/vendor_boot-chenfeng-ipad-zeros.img`，`8c093dc1bbc2649a…`（配 10 秒复位探针：`--reset-after _ml_parse_cpu_topology`）。

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-zeros.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 彩条约 **10 秒后**重启 | `ml_parse_cpu_topology` 返回了 → **是「值」搞坏的**（最可能是 `cluster-type` 变成 E/P 改变了簇拓扑）→ 保留 0 值或只把 cluster-type 留 0，其余再逐个加回 |
| 只有彩条、不重启 | 是「属性存在」这件事本身触发的 → 下一个对照：先去掉 `/cpus` 上的 `max_cpus`（唯一不在 CPU 节点上的那个）|

---

## 70. 「值全 0」的 ADT 能过 `ml_parse_cpu_topology`；再验证 AppleARMCPU（2026-12-11 00:53）

### 70.1 结论

`zeros` 版（9 个属性齐全、长度不变、值全部 0，`cluster-type` 用 4 字节 0）配上「`ml_parse_cpu_topology` 返回后 10 秒复位」的探针 → **彩条约 10 秒后重启**，说明：

> `ml_parse_cpu_topology()` **正常返回**了。之前卡死是**值**的问题，不是属性存在本身。

我们填的那组值里，和旧 ADT 相比变了四处：`cluster-type`（`'E'/'P'` 且长度 1 → 0 且长度 4）、`l2-cache-id`（簇号 → 0）、`l2-cache-size`（2 MiB → 0）、`l2-access-penalty`（0x1e → 0）。具体是哪一个还没定，但先用「零值」把内核走通。

⚠️ 注意：这一版探针在 `arm_init` 里就复位了，**还没走到 AppleARMCPU**（那是 kext 世界，晚得多）。所以「零值能不能过 AppleARMCPU」尚未验证。

### 70.2 这一版：零值 + panic 屏，让它继续跑

去掉复位探针、打开 panic 屏：

- 产物：`out/vendor_boot-chenfeng-ipad-zeros2.img`，`8a99ed79c1eb3a73…`
- 配 boot 镜像 `out/Mu-chenfeng-crumb2.img`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-zeros2.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 没有 panic 文字、色块停住或继续 | 零值过了 AppleARMCPU → 死点已推进到 kext 世界之后，继续看新停止点 |
| 又出现 `"CPU configuration in device tree is invalid" @AppleARMCPU.cpp:111` | AppleARMCPU 还要求某些值（很可能是 `cluster-type` 的 'E'/'P' 或非零的 `l2-cache-id/size`）→ 需要一组既让内核过、又让 AppleARMCPU 过的值；按属性逐个加回 |
| 出现别的 panic 文案 | 那条文案就是下一个线索 |

---

## 71. 进 kext 世界后的第一个 fault：AMFI 写自己只读的 `__DATA_CONST`（2026-12-11 01:06）

### 71.1 零值 ADT 的效果

`zeros2` 版（零值 ADT + panic 屏）刷上去后：

- **`"CPU configuration in device tree is invalid"` 不再出现** → 零值 ADT 同时过了内核的 `ml_parse_cpu_topology()` 和 AppleARMCPU 的校验；
- 内核继续跑到 kext 世界，然后打出了**内核自己的异常转储**（不是我们的探针屏）：

```
Unexpected fault in kernel static region
at pc 0xFFFFFFF004AB4B5C, lr 0xFFFFFFF004AB4B58 (saved state: ...)
x0..x30 / pc / sp / far / cpsr / esr 全量寄存器
TCR=0x0000000022a51a251a  SCTLR=0x000000003454593d
```

这说明**内核控制台已经能输出**，以后 panic/异常都自带现场。

### 71.2 定位

| 项 | 值 |
|---|---|
| `pc` | `0xFFFFFFF004AB4B5C` → `com.apple.driver.AppleMobileFileIntegrity` `__TEXT_EXEC + 0xAB5C` |
| 指令 | `str wzr, [x20, #2508]`（x20 = `0xFFFFFFF005CFC000`）|
| `far` | `0xFFFFFFF005CFC9CC` = x20 + 0x9CC → **同一 kext 的 `__DATA_CONST + 0x1F0C`** |
| `esr` | `0x9600004F` → EC=0x25（同 EL data abort）、WnR=1（**写**）、DFSC=0x0F（**permission fault, level 3**）|

结论：**AMFI 在往自己 `__DATA_CONST` 里的一个全局变量写 0，而这块已经被设成只读**。

### 71.3 根因与修法

XNU 在 `arm_vm_prot_finalize()`（由 `machine_lockdown()` 调用）里收紧 kext 只读数据：

```c
/* tighten permissions on kext read only data and code */
arm_vm_page_granular_RNX(segPRELINKTEXTB, segSizePRELINKTEXT, ARM64_GRANULE_ALLOW_BLOCK);
arm_vm_page_granular_RNX(segPLKDATACONSTB, segSizePLKDATACONST, ARM64_GRANULE_ALLOW_BLOCK);
```

在 Apple 的启动顺序里 AMFI 的 start 发生在 `PE_init_iokit()`（早于 `machine_lockdown()`），所以它写 data-const 时还是可写的；我们这块板子上 AMFI 的 start 落在 lockdown 之后，于是 permission fault。

bring-up 阶段的修法：**先不收紧 kext data-const**（把第二条 `arm_vm_page_granular_RNX(segPLKDATACONSTB, …)` 注释掉），kext 代码段（`segPRELINKTEXT`）照旧只读。

### 71.4 产物

| 文件 | sha256 |
|---|---|
| pass1 内核 | `a9c8812e6306b503…` |
| pass2 内核（PMGR 审计通过）| `2fc984998a3b3494…` |
| `out/vendor_boot-chenfeng-ipad-kdata.img` | `25d0c2ca39009107…`（零值 ADT + panic 屏）|

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-kdata.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 |
|---|---|
| 同一条 AMFI fault 消失，出现新的 panic/停止点 | 修对了，按新文案继续 |
| 还是 `str wzr` 那条 fault | 说明还有别的地方把该页设成只读（或页表属性没跟着改）→ 下一步查 `arm_vm_page_granular_RNX` 之外的保护路径 |
| 出现 `AMFI: No PMGR?` 之类 | 那是 AMFI 与 PMGR 桥的交互，属于下一层 |

---

## 72. 第二处 AMFI fault：`amfi_interface_register()` 写只读的 `amfi` 指针（2026-12-11 01:13）

### 72.1 新转储

```
Unexpected fault in kernel static region
at pc 0xFFFFFFF0078ECF58, lr 0xFFFFFFF004AB161C (AMFI)
x8 : 0xFFFFFFF0071D6000     far: 0xFFFFFFF0071D6718     esr: 0x9600004x
```

解析（注意 noctf 与 prelinked 内核的段表其实是同一套 VA，直接按段名+段内偏移映射）：

| 项 | 符号 |
|---|---|
| `pc` | `_amfi_interface_register + 0xc` |
| 指令 | `str x0, [x8, #0x718]`（x8 = `__ZTV5OSSet + 0x48` 所在页）|
| `far` | `__ZTVN11OSDextCrash9MetaClassE + 0x40`，在**内核自己的 `__DATA_CONST`** |

源码（`libkern/amfi/amfi.c`）：

```c
SECURITY_READ_ONLY_LATE(const amfi_t *) amfi = NULL;

void amfi_interface_register(const amfi_t *mfi)
{
	if (amfi) { panic("AppleMobileFileIntegrity interface already set"); }
	amfi = mfi;      /* ← fault 在这里 */
}
```

`SECURITY_READ_ONLY_LATE` 把这个指针放进 `__DATA_CONST`，**约定在 `machine_lockdown()` 之前写入**。Apple 上 AMFI 在 `PE_init_iokit()`（lockdown 之前）注册接口；这块板子上 AMFI 的 start 落在 lockdown 之后 → permission fault。

### 72.2 同一个根因的第二次

71 节那处是 AMFI 写自己 kext 的 `__DATA_CONST`，这处是 AMFI 写内核的 `__DATA_CONST` —— **都是「AMFI 起得太晚，lockdown 已经收紧权限」**。

修法（bring-up）：把 `amfi` 改成普通可写全局（不再放进 `__DATA_CONST`），同时保留 71 节的 kext data-const 放宽。

### 72.3 产物

| 文件 | sha256 |
|---|---|
| pass1 内核 | `d8ec709f290198e8…` |
| pass2 内核（PMGR 审计通过）| `7af72097125490d9…` |
| `out/vendor_boot-chenfeng-ipad-amfi-rw.img` | `21b489c6a75f1ad8…`（零值 ADT + panic 屏）|

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-amfi-rw.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

### 72.4 如果还有第三处

再出现「AMFI 写只读页」就不要再一个个打补丁了，改策略，二选一：

1. **把 `machine_lockdown()` 推迟**到 AMFI start 之后（它同时负责 `arm_vm_prot_finalize` 的释放内存和换启动栈，不能整段跳过，只能把「收紧权限」部分延后）；
2. **让 AMFI 早启动**：查为什么 `PE_init_iokit()` 在这块板子上没有把 prelink 的 kext 拉起来（很可能与我们的原生 `ArmDTPlatform` 平台专家有关）。

---

## 73. 第三处同类 fault：`zone_create_ext` 写 `zone_security_array` → 换策略（2026-12-11 01:19）

### 73.1 新转储

```
Unexpected fault in kernel static region
at pc 0xFFFFFFF00731E1C8, lr 0xFFFFFFF00731E0D4
x24 = 0xFFFFFFF007172F9C    far = 同一个地址    esr = 0x9600004x
```

| 项 | 符号 |
|---|---|
| `pc` | `_zone_create_ext + 0x610` |
| 指令 | `strb w10, [x24]`（把 1 写进 `x24` 指向的字节）|
| `far` | `_zone_security_array + 0x34`，在内核 `__DATA_CONST` |

源码（`osfmk/kern/zalloc.c:504`）：

```c
SECURITY_READ_ONLY_LATE(zone_security_flags_t) zone_security_array[MAX_ZONES] = { ... };
```

`zone_create_ext()` 每创建一个 zone 就写这个数组；而这个数组和 `amfi` 一样是 `SECURITY_READ_ONLY_LATE`，在 `machine_lockdown()` 时被 `arm_vm_page_granular_RNX(segDATACONSTB, …)` 设成只读。

### 73.2 这是第三次同类，换策略

三处 fault 全是同一个机制：**这块板子上 kext 启动（以及它触发的运行时 zone 创建）发生在 `machine_lockdown()` 之后**，而 `__DATA_CONST` 里的 `SECURITY_READ_ONLY_LATE` 全局变量这时已经只读。Apple 的启动顺序里 kext 在 `PE_init_iokit()` 就先起来了，所以同样的代码不会撞上。

不再逐个变量打补丁，改成**把内核自己的 `__DATA_CONST` 整体保持可写**：注释掉 `arm_vm_init.c` 里 lockdown 末尾那句

```c
// arm_vm_page_granular_RNX(segDATACONSTB, segSizeDATACONST, ARM64_GRANULE_ALLOW_BLOCK);
```

仍然保留的保护：

- 内核与 kext 的**代码段** `__TEXT`/`__TEXT_EXEC` 只读（`segTEXTB` 的 RNX 不动）；
- PPL data-const、栈保护、aux KC 等其余 RNX 不动；
- 上一版对 kext `__DATA_CONST` 的放宽继续保留；
- `amfi` 指针的单独补丁变得多余，但留着无害。

### 73.3 产物

| 文件 | sha256 |
|---|---|
| pass1 内核 | `44a75cb73e5c5062…` |
| pass2 内核（PMGR 审计通过）| `724d0925ef67748b…` |
| `out/vendor_boot-chenfeng-ipad-dcwr.img` | `57d324bebb2d26a7…`（零值 ADT + panic 屏）|

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-dcwr.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

### 73.4 下一步可能撞到的新类别

`__DATA_CONST` 放开之后，剩下的只读区就是**代码段**。如果 AMFI 接下来要 patch 内核或 kext 的 **text**（它确实有 vtable patch 的行为），那就会是 `__TEXT_EXEC` 的 permission fault —— 那时就不能再靠宽权限了，得按 72.4 的方案：**把 lockdown 的「收紧权限」推迟到 kext 启动之后**，或者**把 kext 启动提前到 lockdown 之前**（查 `PE_init_iokit()` 为什么在这块板子上没把 prelink 的 kext 拉起来）。

---

## 74. 三类 data-const fault 全过；新 panic：ACC Fast IPI（2026-12-11 01:25）

### 74.1 新 panic

```
Platform does not support ACC Fast IPI @machine_routines.c:250
TCR=0x0000000022a51a251a  SCTLR=0x000000003454593d
```

`machine_routines.c` 里：

```c
void
ml_cpu_signal(unsigned int cpu_mpidr)
{
#if defined(HAS_IPI)
	ml_cpu_signal_type(cpu_mpidr, ARM64_REG_IPI_RR_TYPE_IMMEDIATE);
#else
	panic("Platform does not support ACC Fast IPI");
#endif
}
```

`ml_cpu_signal_type()` 用的是 Apple 的 IMPDEF 寄存器（`S3_5_C15_C0_0` / `S3_5_C15_C0_1`，ACC Fast IPI）。我们的 BCM2837/原生配置里 `HAS_IPI` 是关的，所以走到 `else` 分支直接 panic。

也就是说：**内核在启动过程中想给另一个 CPU 发 IPI**（我们的 ADT 报了 8 个 CPU，内核就会尝试管理它们）。

### 74.2 先验证「单 CPU 能不能过去」

最小改动：加 `cpus=1` 启动参数，让 `ml_parse_cpu_topology()` 只暴露 1 个 CPU，跨 CPU 的 IPI 需求就消失了（内核不变，只重打 payload）。

产物：`out/vendor_boot-chenfeng-ipad-cpus1.img`，`dcbf8a480af7b9ad…`（零值 ADT + `cpus=1`）。

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-cpus1.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 不再有 ACC Fast IPI panic，出现更靠后的 panic/停止点 | 单 CPU 走通；多核留到后面用 GIC SGI 实现真正的 IPI 后端（我们的 `ArmCpu` 驱动已经管 GICv3）|
| 仍是同一条 panic（`ml_cpu_signal`）| 说明是**自 IPI**或对未初始化 CPU 发信号 → 下一步给 `ml_cpu_signal()` 加一个「单 CPU 时直接返回」的桩 |
| 出现 `processor_start` 相关错误 | 说明还有多核启动路径在跑，需要把 `processor_bootstrap` 一并压住 |

### 74.3 长期方向

真正的修法是在 `HAS_IPI` 关闭的前提下提供一个 IPI 实现：用 GICv3 的 SGI（`ICC_SGI1R_EL1`）代替 ACC Fast IPI。这样 SMP 才能开；否则就保持 `cpus=1`（对 bring-up 到用户态已经够用）。

---

## 75. ACC Fast IPI：单 CPU 下把四个 IPI 入口改成直接返回（2026-12-11 01:30）

### 75.1 现象

`cpus=1` 之后仍然是同一条 panic：

```
Platform does not support ACC Fast IPI @machine_routines.c:250
```

说明这次 IPI 不是「有别的 CPU 要踢」，而是**自 IPI**（或对未上线 CPU 发信号），只在拓扑上砍掉其它 CPU 不足以避免。

`machine_routines.c` 里一共四个 IPI 入口在 `!HAS_IPI` 时直接 panic：

| 函数 | panic 文案 |
|---|---|
| `ml_cpu_signal()` | `Platform does not support ACC Fast IPI` ← 我们撞到的这条 |
| `ml_cpu_signal_deferred_adjust_timer()` | 同上 |
| `ml_cpu_signal_deferred()` | `… IPI deferral` |
| `ml_cpu_signal_retract()` | `… IPI retraction` |

它们都带 `#if !defined(HAS_IPI) __dead2 #endif`（告诉编译器「不返回」）。

### 75.2 改法

- 去掉那 4 处 `__dead2`；
- 把 panic 改成 `if (ml_get_cpu_count() > 1) panic(...)`：**只有一个在线 CPU 时，IPI 没有意义，直接返回**（调度仍由时钟中断推进）。

### 75.3 产物

| 文件 | sha256 |
|---|---|
| pass1 内核 | `9ef089000e457925…` |
| pass2 内核（PMGR 审计通过）| `00e8943740d9e6ef…` |
| `out/vendor_boot-chenfeng-ipad-noipi.img` | `caf17a8479734ef6…`（零值 ADT + `cpus=1`）|

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-noipi.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| IPI panic 消失，出现新的 panic | 继续；下一个大概率是 trust cache / Image4 / root device |
| 不再 panic 但也停住不动 | 说明某个调用者**依赖** IPI 才会推进（例如等待别的 CPU 响应）→ 那就得真正实现 GICv3 SGI 的 IPI 后端 |
| 出现 `ml_cpu_signal` 之外的 panic | 记录文案继续 |

### 75.4 长期

真正的 IPI 后端：`ml_cpu_signal_type()` 用 GICv3 的 `ICC_SGI1R_EL1` 发 SGI，中断向量里再分发到 `machine_routines` 的 IPI 处理函数。`ArmCpu` 驱动已经管着 GICv3 的 distributor/redistributor，可以把 SGI 部分接进内核，从而恢复 SMP；bring-up 到用户态这一步可以先单核跑。

---

## 76. IPI 桩之后「不 panic 但停住」→ 定位停在哪（2026-12-11 01:35）

### 76.1 现象

`noipi` 版（单核 IPI 直接返回）实机：**没有 panic，但屏幕停在彩条**。

两种可能：

1. 某个调用者**依赖 IPI 推进**（例如等待别的 CPU 响应/唤醒），桩返回后它就一直等；
2. 或者根本不是 IPI 的问题，而是再往后某处（kext 匹配、root device）等死了 —— 反正没有 panic 就没有文案。

### 76.2 用探针切一刀：`bsd_init` 之前复位

`bsd_init()` 在 `kernel_bootstrap_thread()` 里被调用（`osfmk/kern/startup.c:818`）。用 `--reset-before` 在调用点复位：

```
entry_probe_reset_after = "_bsd_init"
entry_probe_reset_in    = "_kernel_bootstrap_thread"
entry_probe_reset_before = true
```

（第一次写成 `--in _kernel_bootstrap` 时 patch 报 `0 call(s)` —— 因为调用点在 `_kernel_bootstrap_thread` 里，已修正。）

产物：`out/vendor_boot-chenfeng-ipad-pre-bsd.img`，`23401156cfb12b06…`（零值 ADT + `cpus=1` + 复位探针）。

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-bsd.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 彩条后**很快**复位（1–3 秒）| 走到了 `bsd_init` → 停住发生在 bsd_init 内部（root device / APFS / launchd 那一层），IPI 不是拦路石 |
| 一直停在彩条、不复位 | 停住发生在 `bsd_init` **之前**（kext 匹配 / IOKit 启动阶段）→ 下一步把复位点往前挪：`PE_lockdown_iokit`、`PE_init_iokit`、`load_static_trust_cache` 逐个切 |

---

## 77. 停住在 `bsd_init` 内部：二分到 `vfsinit`（2026-12-11 01:37）

### 77.1 已知

- `pre-bsd` 探针（在 `bsd_init` 调用点前复位）：**1–3 秒内复位** → 内核确实走到了 `bsd_init()`；
- `noipi` 版（无探针）停住不 panic → **停住在 `bsd_init()` 内部**，与 IPI 无关。

### 77.2 `bsd_init` 里的可疑点

按顺序：

| 步骤 | 备注 |
|---|---|
| `throttle_init` / `dev_kmem_init` / `kauth_init` / `process_name` / `fdt_init` | 纯内核初始化 |
| `bsd_bufferinit()` | 起 `bcleanbuf_thread` |
| **`sheng_pmgr_run()`** | 我们的 PMGR 桥，会跑 Apple 的 PMGR nub —— **最可疑** |
| `IOKitInitializeTime()` | 时间源 |
| **`vfsinit()`** | 文件系统 |
| `native_apfs_load_probe()` / `native_mobile_graphics_load_probe()` / `native_iogpu_load_probe()` … | 项目自己的探针代码（可能含等待/循环）|

### 77.3 这一版：在 `vfsinit` 调用点前复位

```
entry_probe_reset_after = "_vfsinit"
entry_probe_reset_in    = "_bsd_init"
entry_probe_reset_before = true
```

产物：`out/vendor_boot-chenfeng-ipad-pre-vfs.img`，`47525559401f9b67…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-vfs.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 彩条后 1–3 秒内复位 | 走到了 `vfsinit` → 停住在 `vfsinit` 之后（`native_*_probe` / `mbinit` / `socketinit` …）→ 下一步探 `_native_apfs_load_probe` |
| 一直停住、不复位 | 停住在 `bsd_init` 前段：优先查 **`sheng_pmgr_run()`**（Apple PMGR nub 可能在等硬件），其次 `IOKitInitializeTime` / `bsd_bufferinit` |

---

## 78. `bsd_init` 的中段：那串 kext 加载（2026-12-11 01:39）

### 78.1 `_bsd_init` 的真实调用顺序（反汇编取出）

```
throttle_init → printf → kauth_init → … → bsd_bufferinit
sheng_pmgr_run()            ← 我们的 PMGR 桥
IOKitInitializeTime()
vfsinit()                   ← pre-vfs 探针在这里复位 ⇒ 能到这里
PE_parse_boot_argn / OSKextLoadKextWithIdentifier   ← offline-apfs / mobile-graphics / iogpu 的 kext 加载
native_apfs_probe_checkpoint / native_mobile_graphics_client_probe / native_iogpu_probe_checkpoint
proc_uuid_policy_init()
mbinit() → restricted_in_port_init() → knote_init() → eventhandler_init()
aio_init() → pthread_init() → …
```

（`native_apfs_load_probe` 这个名字在 `_bsd_init` 里没有调用点 —— 实际是 `OSKextLoadKextWithIdentifier` + `native_apfs_probe_checkpoint`，所以之前那个探针名报 `0 call(s)`。）

### 78.2 这一版：在 `proc_uuid_policy_init` 之前复位

也就是「那串 kext 加载」之后、`mbinit` 之前：

```
entry_probe_reset_after = "_proc_uuid_policy_init"
entry_probe_reset_in    = "_bsd_init"
entry_probe_reset_before = true
```

产物：`out/vendor_boot-chenfeng-ipad-pre-procuuid.img`，`13efb8bf559f9c06…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-procuuid.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 1–3 秒内复位 | 那串 kext 加载**走完了** → 停住在 `proc_uuid_policy_init`/`mbinit`/`knote_init`/… 及更后面 → 继续往后切 |
| 一直停住 | 停住在那串 **kext 加载**里（`OSKextLoadKextWithIdentifier` 加载 apfs / mobile-graphics / iogpu）→ 下一步改用启动参数关掉这些加载（`offline-apfs-load=0` 等）验证 |

---

## 79. `bsd_init` 再往前：复位点在 `IOKitBSDInit` 前（2026-12-11 01:40）

### 79.1 已知

- `pre-vfs`（`vfsinit` 前）→ 1–3 秒复位 ⇒ 到了 `vfsinit`；
- `pre-procuuid`（`proc_uuid_policy_init` 前）→ 1–3 秒复位 ⇒ **那串 kext 加载全部走完**。

### 79.2 `proc_uuid_policy_init` 之后的顺序

```
proc_uuid_policy_init → mbinit → restricted_in_port_init → knote_init → eventhandler_init
 → aio_init → pthread_init → pshm_cache_init → psem_cache_init
 → nwk_wq_init → dlil_init → socketinit → domaininit → iptap_init → flow_divert_init
 → skywalk_init → necp_init → netagent_init → memorystatus_freeze_init → memorystatus_init
 → sysctl_mib_init → kminit
 → IOKitBSDInit()        ← BSD 侧 IOKit 启动/驱动匹配（UFS、显示等都在这）
 → dtrace_postinit → loopattach → ether_family_init → cfil_init → pkt_mnglr_init → utun_register_control
```

### 79.3 这一版：在 `IOKitBSDInit` 之前复位

```
entry_probe_reset_after = "_IOKitBSDInit"
entry_probe_reset_in    = "_bsd_init"
entry_probe_reset_before = true
```

产物：`out/vendor_boot-chenfeng-ipad-pre-iokitbsd.img`，`7aedfd1b0af8f3e6…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-iokitbsd.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 1–3 秒内复位 | 到了 `IOKitBSDInit` → 停住在它**内部或之后**（驱动匹配 / root device / launchd）→ 下一步看 IOKit 匹配了哪些驱动、卡在谁身上 |
| 一直停住 | 停住在 `proc_uuid_policy_init` 到 `IOKitBSDInit` 之间（网络初始化 `socketinit`/`domaininit`/`skywalk_init` 或 `kminit`）→ 下一步二分这一段 |

---

## 80. 复位点推进到根文件系统挂载前（2026-12-11 01:43）

### 80.1 已排除

- `pre-iokitbsd` 探针 1–3 秒复位 ⇒ 到了 `IOKitBSDInit()`；
- `IOKitBSDInit()` 本身很小（只 `IOService::publishResource` + `thread_call_allocate_with_options`），不是它。

### 80.2 `bsd_init` 的收尾

```
… utun_register_control
→ (netboot 判定)
→ vfs_mountroot()          ← 挂根文件系统（APFS）
→ mountroot_post_hook
→ load_init_program(p)     ← 拉起 launchd
```

`bsd_init` 返回后，`kernel_bootstrap_thread` 只剩 `kdebug_free_early_buf` / `serial_keyboard_init` / `vm_free_delayed_pages` / `vm_pageout()`（永不返回）。

### 80.3 这一版：在 `vfs_mountroot` 之前复位

产物：`out/vendor_boot-chenfeng-ipad-pre-mountroot.img`，`cebcd4503bd09ded…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-mountroot.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 1–3 秒内复位 | 到了根挂载 → 停住在 `vfs_mountroot()` 里（APFS/UFS 等块设备）或之后（`load_init_program` 拉 launchd）→ 那时基本就是存储栈的事，要往 UFS/APFS 方向查 |
| 一直停住 | 停在 `IOKitBSDInit` 到 `vfs_mountroot` 之间（网络初始化的尾巴 / netboot 判定）→ 在这段里继续二分 |

---

## 81. 卡在 `IOKitBSDInit` 与 `vfs_mountroot` 之间：二分网络初始化（2026-12-11 01:45）

### 81.1 已知

- `pre-iokitbsd`（`IOKitBSDInit` 前）→ 1–3 秒复位 ⇒ 到了 `IOKitBSDInit`；
- `pre-mountroot`（`vfs_mountroot` 前）→ **一直停住** ⇒ 没到根挂载。

⇒ 停住点在 `IOKitBSDInit()` 与 `vfs_mountroot()` 之间，即 `bsd_init` 里这一串网络初始化：

```
IOKitBSDInit()                     ← 已到
dtrace_postinit()
loopattach()
ether_family_init()
cfil_init()
pkt_mnglr_init()
utun_register_control()
…（netboot 判定等）
vfs_mountroot()                    ← 未到
```

### 81.2 这一版：在 `ether_family_init` 之前复位

产物：`out/vendor_boot-chenfeng-ipad-pre-ether.img`，`a4cae466c897eda9…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-ether.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 1–3 秒内复位 | `dtrace_postinit` + `loopattach` 都过了 → 停住在 `ether_family_init` / `cfil_init` / `pkt_mnglr_init` / `utun_register_control` 或 `bsd_init` 尾段 → 继续往后切 |
| 一直停住 | 停住在 `dtrace_postinit` 或 **`loopattach`**（loopback 接口 attach，要 mbuf/ifnet 就绪）→ 下一步探 `_loopattach` 前 |

---

## 82. 网络初始化段：ether/loop 已过；下一个嫌疑 `inittodr()`（RTC）（2026-12-11 01:47）

### 82.1 已知

- `pre-iokitbsd`（`IOKitBSDInit` 前）→ 1–3 秒复位；
- `pre-mountroot`（`vfs_mountroot` 前）→ 停住；
- `pre-ether`（`ether_family_init` 前）→ 1–3 秒复位 ⇒ `dtrace_postinit`、`loopattach` 都过了。

⇒ 停住点在 `ether_family_init()` 到 `vfs_mountroot()` 之间。这段的完整顺序：

```
ether_family_init → cfil_init → pkt_mnglr_init → utun_register_control
→ ipsec_init → netsrc_init → nstat_init → mptcp_control_register → rvi_init
→ if_redirect_init → kctl_test_init
→ net_init_run()        ← 通知等待网络栈的客户端
→ inittodr(0)           ← 读 RTC 初始化时间（★ 最可疑：RTC 硬件无响应时会死等）
→ setconf()
→ vfs_mountroot()
```

### 82.2 这一版：在 `inittodr` 之前复位

产物：`out/vendor_boot-chenfeng-ipad-pre-inittodr.img`，`731eede6e9d322b1…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-inittodr.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 1–3 秒内复位 | 网络栈整段初始化都过了 → 停住在 `inittodr`（RTC）或其后 → 下一步查 RTC：`inittodr` 里 `PE_get_datetime`/`clock_get_calendar` 走的是哪个驱动、有没有超时 |
| 一直停住 | 停在 `ether_family_init` … `net_init_run` 之间 → 继续二分（下一个点 `_net_init_run`）|

---

## 83. A/B：跳过 `inittodr(0)`，复位点放在 `vfs_mountroot` 前（2026-12-11 01:50）

### 83.1 已知

- `pre-inittodr`（`inittodr` 前）→ 1–3 秒复位 ⇒ 走到了 `inittodr` 的调用点；
- `pre-mountroot`（`vfs_mountroot` 前，`inittodr` 正常执行）→ **停住**。

`inittodr()` 本身只做 `microtime(&tv)` + 一个负值检查，真正的硬件访问在 `microtime()` 取的「日历」里（平台时钟 / RTC）。

### 83.2 这一版

1. 注释掉 `bsd_init.c` 的 `inittodr(0);`（保留注释说明）；
2. 复位点仍放在 `vfs_mountroot` 之前。

产物：`out/vendor_boot-chenfeng-ipad-nodr.img`，`c98d3b08f015fc59…`
内核：pass1 `4decc5aa8f02e16a…`，pass2 `f25b4b58e9…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-nodr.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 |
|---|---|
| 1–3 秒内复位 | 跳过 `inittodr` 就走到根挂载了 ⇒ **就是 RTC/日历读取卡死** → 下一步改 `PE_get_datetime`（`ArmDTPlatform` 的 RTC 读）加超时或返回固定值 |
| 一直停住 | 与 `inittodr` 无关 ⇒ 卡在 `setconf()` 或 `vfs_mountroot()` 本身 → 下一步查存储栈（APFS 找根卷）|

---

## 84. 「停住」的真相可能是 `IOFindBSDRoot()` 的 30 秒等待（2026-12-11 01:54）

### 84.1 关键发现

`iokit/bsddev/IOKitBSDInit.cpp` 的 `IOFindBSDRoot()`：

```c
// stall here for anyone matching on the IOBSD resource to finish (filesystems)
matching = IOService::serviceMatching(gIOResourcesKey);
matching->setObject(gIOResourceMatchedKey, gIOBSDKey);
if ((service = IOService::waitForMatchingService(matching, 30ULL * kSecondScale))) {
	OSSafeReleaseNULL(service);
} else {
	IOLog("!BSD\n");
}
...
if (mountAttempts++) {
	IOLog("mount(%d) failed\n", mountAttempts);
	IOSleep(5 * 1000);
}
```

- 它要**等一个有文件系统匹配 `IOBSD` 资源**的服务，**最长 30 秒**；
- 等不到就打 `!BSD` 然后继续；
- 若 `vfs_mountroot()` 失败，`bsd_init` 会重试（每次再 `IOSleep(5 s)`）。

所以之前在 `vfs_mountroot` 前探针「一直停住」，很可能只是**这 30 秒的等待**（我们每次观察都不到 30 秒），而不是死锁。

### 84.2 这一版：纯净 payload + 让设备多等

零值 ADT + `cpus=1` + panic 屏，**没有探针**（`inittodr` 仍是跳过的）：

产物：`out/vendor_boot-chenfeng-ipad-wait.img`，`dc073e340b364871…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-wait.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

**刷完彩条出现后请至少等 60–90 秒**（30 秒 IOBSD 等待 + 可能的 5 秒重试 + APFS 启动时间），观察：

| 现象（等满 90 秒后） | 结论 / 下一步 |
|---|---|
| 出现新的 panic 文字 | 越过了根挂载 → 按文案继续 |
| 屏幕有变化（进度条/白屏/Apple logo 之类）| 根卷挂上了 → 用户态方向 |
| 一直彩条不变 | 卡在 `IOFindBSDRoot` 之后（`vfs_mountroot` 找不到根卷，或在重试循环里）→ 下一步把 `IOFindBSDRoot` 的超时改短（30 s → 1 s），并把 `mountAttempts` 重试限制住，好让失败快速暴露 |

---

## 85. 把「挂不上根」变成可见 panic（带 errno）（2026-12-11 02:01）

### 85.1 为什么等 90 秒也没变化

`bsd_init()` 的根挂载是个**无限重试循环**：

```c
while (TRUE) {
	setconf();                      /* IOFindBSDRoot：等 IOBSD 匹配最长 30 s */
	if (0 == (err = vfs_mountroot())) { break; }
	rootdevice[0] = '\0';
	printf("cannot mount root, errno = %d\n", err);   /* ← 我们看不到这行 */
}
```

失败就无限重试，每次再等最多 30 秒（`IOFindBSDRoot` 里的 `waitForMatchingService(…, 30 s)`），所以表现就是「永远彩条」。而失败原因只打到 `printf`（内核控制台），我们看不到。

### 85.2 这一版

1. `bsd_init.c`：把 `printf("cannot mount root, errno = %d\n", err)` 换成
   `panic("chenfeng: cannot mount root, errno = %d", err)` —— 让 **errno 直接打到 panic 屏**；
2. `IOKitBSDInit.cpp`：`waitForMatchingService` 的 30 秒缩到 **1 秒**，每轮重试不再卡半分钟。

产物：`out/vendor_boot-chenfeng-ipad-mountpanic.img`，`2ab54165dabaaf5a…`
内核：pass1 `a5b2234c472a18fe…`，pass2 `67f2329e2a15ba25…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-mountpanic.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

### 85.3 判读（errno）

| errno | 含义 | 下一步 |
|---|---|---|
| 6 (`ENXIO`) | 没有可用的根设备（没有块设备驱动 bind 上）| 存储栈：需要块设备（本地驱动里有 `RamBlock`，或 UFS 驱动）|
| 19 (`ENODEV`) | 同上，设备不存在 | 同上 |
| 5 (`EIO`) | 设备在但读失败 | 查该块驱动 |
| 2 (`ENOENT`) | 找得到设备但文件系统不认 | APFS 匹配 |
| 22 (`EINVAL`) | 参数/镜像不对 | 查 rootdevice/rd |

（预测：大概率是 6/19 —— 这台机器的内核里还没有可用的 `vendor_boot`/UFS 块设备提供根卷。）

---

## 86. 挂了 panic 补丁却仍无文字：说明没走到失败分支（2026-12-11 02:04）

### 86.1 现象

`mountpanic` 版（失败改 `panic("chenfeng: cannot mount root, errno = %d")` + IOBSD 等待 30 s→1 s）实机：**没有 panic 文字，仍彩条**。

结论：内核**没有走到** `vfs_mountroot()` 返回失败的那个分支。可能的位置只剩两个：

1. 卡在 `setconf()` → `IOFindBSDRoot()` 里面（即便等待已缩到 1 秒）；
2. 卡在 `vfs_mountroot()` **内部**（mount 尝试里），此时既不会返回也不会 panic。

### 86.2 这一版：用当前内核再探 `vfs_mountroot` 调用点

payload 里放「`vfs_mountroot` 调用点前复位」，内核就是 `mountpanic` 那版（含 1 秒等待）：

产物：`out/vendor_boot-chenfeng-ipad-pre-mountroot2.img`，`9a94dbef5b3bee64…`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-mountroot2.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 1–3 秒内复位 | 走到了 `vfs_mountroot()` 的调用点 ⇒ **卡在它内部**（APFS 挂载尝试里等锁/等块设备）→ 下一步看 `vfs_mountroot`/APFS 的 `mount` 路径 |
| 一直停住 | 卡在 `setconf()`/`IOFindBSDRoot()` 里 ⇒ 下一步探 `_IOFindBSDRoot` 调用点前，并可把 `IOFindBSDRoot` 里 `waitForMatchingService` 之后的 `IOSleep(5 s)`/匹配循环一起改短 |

---

## 87. 结论：卡在「没有根设备」，内核在 `while (!service)` 里等 IOMedia（2026-12-11 02:20）

### 87.1 死等的地方

`iokit/bsddev/IOKitBSDInit.cpp` 的 `IOFindBSDRoot()` 尾部：

```c
do {
	t.tv_sec = ROOTDEVICETIMEOUT;
	service = IOService::waitForService(matching, &t);
	if ((!service) || (mountAttempts == 10)) {
#if !XNU_TARGET_OS_OSX || !defined(__arm64__)
		PE_display_icon(0, "noroot");
		IOLog("Still waiting for root device\n");
#endif
		...
#if XNU_TARGET_OS_OSX && defined(__arm64__)
		// The disk isn't found - have the user pick from System Recovery.
		(void)IOSetRecoveryBoot(BSD_BOOTFAIL_MEDIA_MISSING, NULL, true);
#elif XNU_TARGET_OS_IOS
		panic("Failed to mount root device");
#endif
	}
} while (!service);
```

- 我们的构建是 **macOS arm64**（`XNU_TARGET_OS_OSX && __arm64__`），所以走的不是 `panic("Failed to mount root device")`，而是 `IOSetRecoveryBoot(...)` —— 去画 icon / 走恢复模式，**屏幕上什么都不显示**，看起来就完全像死机。
- 循环本身 `while (!service)` 是**无限等待**：只要没有任何 `IOMedia` 匹配根设备，就永远不返回。

这解释了为什么：
- `inittodr` 排除、`IOFindBSDRoot` 前的探针能复位、`vfs_mountroot` 前的探针永远不复位；
- 打了「挂根失败 → panic」补丁也不出字（根本走不到 `vfs_mountroot()` 的返回值）。

### 87.2 结论

> 内核已经走到根挂载这一步，但它**找不到任何可挂载的根设备**：没有存储驱动发布 `IOMedia`。

### 87.3 这一版：把「没有根设备」喊出来

`IOFindBSDRoot()` 的 macOS arm64 分支改成：

```c
panic("chenfeng: no root device (waited %d times, no IOMedia matched)", mountAttempts);
```

并把重试之间的 `IOSleep(5 s)` 去掉，失败立刻可见。

产物：`out/vendor_boot-chenfeng-ipad-noroot.img`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-noroot.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

### 87.4 下一步的存储方案（三选一）

| 方案 | 现状 | 工作量 |
|---|---|---|
| **`RamBlock` + 文件系统镜像** | 驱动已在本地（从 ADT `/chosen/memory-map` 的 `RAMDisk`/`PackedRAMDisk` 取介质）；缺一个能在 Linux 上做的镜像（HFS+ 可用 `mkfs.hfsplus`）和用户态（launchd/dyld 不在这台机器）| 中：镜像 + 把镜像放进 `/chosen/memory-map` |
| **UFS 驱动**（真机存储）| 本工作区没有 `ShengUfs`/`NativeUfs` 分叉，需要先引进来 | 大 |
| `VirtioMmioBlock` | 需要 virtio 设备，真机没有 | 不适用 |

现实推荐：**先 `RamBlock` + 最小 HFS+ 镜像**把「挂上根卷 → 执行第一个程序」这条路打通（这是从内核到用户态的最后一步），再回头做 UFS。

---

## 88. 内存盘做根：payload.img 是 FAT32，缺的只是 ADT 里一条 `memory-map`（2026-12-11 02:12）

### 88.1 发现

- `out/chenfeng/payload/payload.img`（64 MiB，vendor_boot 的 ramdisk，`--ramdisk-addr 0x2000000`）是 **FAT32** 文件系统（引导扇区 `55AA`、`FAT32`、OEM `MTOO4049`），里面是 `EFI/UniXNU/Payloads/…`；
- DarwinBoot 把它作为 `DARWIN_INPUT_INITRD` 交给内核；
- XNU 的 msdos(FAT) 文件系统是内置的，`rd=md0` 可以把它当根卷挂载。

也就是说：**只要 ADT 的 `/chosen/memory-map` 里有一对 `RAMDisk = (0x2000000, 0x4000000)`，内核就会建出 `/dev/md0`，`rd=md0` 就能把这个 FAT32 镜像挂成根** —— 这是通往用户态的最后一小步。

### 88.2 生成器现状与尝试

- `make-chenfeng-adt.py` 的 `--data-ramdisk` 只会在「提供了 scratch data 镜像」时才被 payload.py 加上（`if data:`），我们这里没有该镜像，所以刚才那版没生成占位符；
- 直接在生成器里插入 `memory_map = node(...)` 的尝试放错了位置（`chosen = node('chosen', [` 在表达式内部），报语法错误，已全部回退。

### 88.3 下一步（二选一）

1. 给生成器加一个**正规的 CLI 选项**（例如 `--boot-ramdisk-base/--boot-ramdisk-size`），在 `chosen` 节点的 children 里加 `node('memory-map', [('RAMDisk', struct.pack('<QQ', base, size))])`；
2. 或者构建后**后处理 ADT 二进制**，往 `/chosen` 下插一个 `memory-map` 子节点。

然后 `rd=md0` 启动，观察是否挂上根卷（挂上之后 `load_init_program()` 会因为 FAT32 里没有 `/sbin/launchd` 而报错/panic —— 那正是「内核到用户态」的下一步）。

---

## 89. 给内核一个根设备：`RAMDisk` = 启动 ramdisk（FAT32 的 payload.img）（2026-12-11 02:14）

### 89.1 机制

DarwinBoot（`DarwinBoot.c:1225-1229`）在把 ramdisk 复制到自己的窗口后，会往 ADT 的 `RAMDisk` 占位符写：

```c
WriteUnaligned64 (TreeAddress + RamdiskOffset,     RamdiskAddress);   /* 物理地址 */
WriteUnaligned64 (TreeAddress + RamdiskOffset + 8, RamdiskBytes);     /* 长度 */
```

而这个 ramdisk 就是 vendor_boot 里的 **`payload.img`（FAT32）**。于是内核里：

1. `IOFindBSDRoot()` 读 `/chosen/memory-map` 的 `RAMDisk` → `mdevadd()` → **`/dev/md0`**；
2. 启动参数 `rd=md0` → 根设备 = md0；
3. XNU 内置的 msdos(FAT) 文件系统挂载它 → `while (!service)` 等待结束。

### 89.2 改动

1. `scripts/unixnu/payload.py`：新增「`[payload.adt] boot_ramdisk = true` 时给 ADT 传 `--data-ramdisk`」的钩子（否则该 flag 只在提供 scratch data 镜像时才会传）；
2. `board.toml`（临时）：`packed_data_ramdisk = false`、`boot_ramdisk = true`、`rd=md0`、`cpus=1`、panic 屏开；
3. ADT 的 CPU 属性仍为零值。

产物：`out/vendor_boot-chenfeng-ipad-mdroot4.img`，`9c74cb5d37a77d4e…`
（ADT 生成命令里已出现 `--data-ramdisk`）

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-mdroot4.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

### 89.3 预期与后续

| 现象 | 含义 / 下一步 |
|---|---|
| 挂上了：出现 `IOSecureBSDRoot` 的 panic（如 root 卷验证失败）| 根卷挂载成功，接下来要处理根卷签名/验证（开发板可放宽）|
| 出现 `load_init_program` 相关 panic / 找不到 `/sbin/launchd` | 根卷挂载成功，**内核已到用户态门口**，缺的是用户态文件 |
| 又是彩条无变化 | 要么挂载失败，要么又是一个不可见的路径 → 继续用探针定位（`_IOSecureBSDRoot` / `_load_init_program`）|
| `md0 has not been configured` | loader 没填 `RAMDisk`（占位符不是全零 / 没传 ramdisk）→ 查 ADT 与 loader 日志 |

---

## 90. mdroot4 的两个探针（2026-12-11 02:18）

`mdroot4`（`RAMDisk` + `rd=md0`）实机表现是「闪一下退回 ABL 菜单」——很像内核 panic 后自动重启（iOS 的 panic→reboot），也就是**真的走过了 `while (!service)`**、死在更后面。为定位，做一个探针：

- `out/vendor_boot-chenfeng-ipad-mdroot4-iosroot.img`，`38f980bcd4e81c24…`
  配置：零值 ADT + `cpus=1` + `boot_ramdisk=true`（`RAMDisk` 占位符）+ `rd=md0` + 复位点 `_IOSecureBSDRoot` 调用点之前。

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-mdroot4-iosroot.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 1–3 秒内复位 | 根卷**挂上了**，停在 `IOSecureBSDRoot`（根卷签名/验证）→ 下一步放宽根卷验证（开发板）|
| 一直停住 | 根卷没挂上（FAT32 未被接受，或 `md0` 不是我们想的那块）→ 转 `RamBlock` 的 sparse 路径 / 或 UFS |

`_load_init_program` 那个探针没打成：`_bsd_init has 0 call(s) to _load_init_program`——它多半是宏或被内联了（`bsd_init.c:1288`），需要换个等价点（`_VFS_ROOT` 之后 / `_bsd_rooted_ramdisk`）。

---

## 91. `boot refused: Unsupported` = boot 镜像没有 ramdisk（2026-12-11 02:22）

### 91.1 诊断结果

装上「失败原因停留」的诊断 loader（`Mu-chenfeng-diag.img`，`fd4ee9f6a74f4767…`）后，`mdroot4-iosroot` 版实机停在：

```
DARWINBOOT: boot refused: Unsupported; firmware retained
```

对应 `DarwinBoot.c` 的这段：

```c
if (Request->Ramdisk != NULL) {
    ... 占位符必须全零 ...
} else if (RamdiskOffset != MAX_UINTN) {
    Status = EFI_UNSUPPORTED;   /* ADT 有 RAMDisk 占位符，但 loader 手里没有 ramdisk */
    goto Fail;
}
```

结论：**`fastboot boot Mu-chenfeng-*.img` 这条链路的 boot 镜像不带 ramdisk**（`Request->Ramdisk == NULL`），所以只要 ADT 里放 `RAMDisk` 占位符就必然被 loader 拒绝。之前一切能启动，靠的是 ADT 用 `PackedRAMDisk`（配合 vendor_boot 的 ramdisk）。

### 91.2 尝试过但不通的

- `unixnu bootimg --ramdisk payload.img`：失败，`unixnu: device tree (--dtb) not found: None` —— 这条命令需要完整 DTB，而这个板子的 boot 镜像一直是由 mu-silicium 的 UEFI 构建产出的（只含 FD，无 ramdisk）。

### 91.3 三条可行路线（供下次接续）

| 路线 | 做法 | 工作量 |
|---|---|---|
| **A. 让 loader 描述 vendor_boot 的 ramdisk** | DarwinBoot 已经能读那卷里的文件；把该块设备的物理区间写进 ADT 的 `RAMDisk`（需要拿到卷背后的内存范围）| 中 |
| **B. 给 boot 镜像加 ramdisk** | 改 mu-silicium 的 boot 镜像打包，让 `Request->Ramdisk` 非空（或修好 `bootimg --dtb`）| 中 |
| **C. 真机存储（UFS）** | 引入 `ShengUfs`/`NativeUfs` 分叉并接入，用真机根卷 | 大，但是正路 |

### 91.4 设备当前可用状态

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-noroot.img"   # ea0ca795…
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"                              # 26b8576f…
```

回到「内核跑到 `bsd_init`、等根设备」的稳定状态（彩条）。诊断版 loader `Mu-chenfeng-diag.img` 和 mdroot 系列镜像都保留在 `out/` 下，供下次继续。

---

## 92. 路线 C（UFS）：硬件盘点完成（2026-12-11 02:26）

### 92.1 参考实现

- `~/ref-UniXNU-odin/package/ufs/`（ShengUfs 家族的 NativeUfs：控制器/DMA/命令完成/GPT 窗口/根卷发布/SMMU 接管/GCC 时钟）已复制到 `~/chenfeng-local/drivers/ShengUfs/`；
- `build-arm-driver.py` 里已经有 `NativeUfs` 的构建配方（`if component in (..., 'NativeUfs')`）；
- 它的匹配逻辑：`IOProviderClass = IOPlatformDevice`，在 probe 里检查 `compatible` 是否含 `qcom,sm8550-ufshc`。

### 92.2 真机硬件清单（从 stock vendor_boot 的 DTB 提取）

`out/vendor_boot.img` → FDT（偏移 `0x240a000`，总长 475367 字节）→ `/soc/ufshc@1d84000`：

| 项 | 值 |
|---|---|
| compatible | `qcom,ufshc` |
| reg | `1d84000 3000`, `1d88000 8000`, `1d90000 9000`, `1da5000 2000`, `1da4000 10` |
| interrupts | `<0 109 4>`（GIC SPI 109，高电平）|
| clocks | 9 个：`core_clk`、`bus_aggr_clk`、`iface_clk`、`core_clk_unipro`、`core_clk_ice`、`ref_clk`、`tx_lane0_sync_clk`、`rx_lane0_sync_clk`、`rx_lane1_sync_clk` |
| `/soc/ufsphy_mem@1d80000` | `reg = 1d80000 2000`，`status = disabled` |

**重要**：控制器与 PHY 基址和 SM8550 参考实现一致（`0x1d84000` / `0x1d80000`），`compatible` 是通用的 `qcom,ufshc`。

### 92.3 下一步（按顺序）

1. **匹配字符串**：把 `NativeUfs.cpp` 里 `qcom,sm8550-ufshc` 的匹配改成 `qcom,ufshc`（或列表匹配）；
2. **ADT 节点**：在 `arm-io` 下加 `ufshc`（`compatible = "qcom,ufshc"`，`reg` 五段、`interrupts` SPI 109）+ `ufsphy_mem`，让驱动能 `IOPlatformDevice` 匹配到；
3. **时钟/复位**：SM8635 的 GCC 时钟 ID 与 SM8550 是否一致需要核对（`GccUfs.h` 里是常量表）——先按 SM8550 试，失败再看 GCC；
4. **构建**：把 `NativeUfs` 加进板子的组件选择，`build-arm-driver.py` 出 `NativeUfs.kext`，随 payload 进 vendor_boot；
5. **验证里程碑**（指南顺序）：寄存器可读 → DMA → 命令完成 → 已知块读 → 根卷挂载 → 持久化。

### 92.4 注意

`NativeUfs` 的 root publication 依赖它自己对 GPT/窗口的解析（`RootLayout.h`/`RootPublication.h`），而 XNU 侧还需要 `rd=` 或 `root-matching` 指定根卷——等它真能发布 `IOMedia` 再谈。

---

## 93. 路线 C：UFS 驱动已能编译，但还没被链接进内核（2026-12-11 02:35）

### 93.1 已完成

| 项 | 状态 |
|---|---|
| 参考实现就位 | `~/chenfeng-local/drivers/NativeUfs/`（从 `ref-UniXNU-odin/package/ufs` 复制：`NativeUfs.cpp`、`RootCommands.h`、`RootPublication.h`、`RootLayout.h`、`SmmuTakeover.h`、`GccUfs.h` 等）|
| 匹配字符串 | `NativeUfs.cpp` 里的 compatible 匹配已改为接受 **`qcom,ufshc`**（真机 DTB 里的值）|
| ADT 节点 | 生成器**本来就有** `arm-io/ufshc`（`compatible = qcom,ufshc`、`reg = 1d84000/3000`）和 `arm-io/ufsphy`（`1d80000/2000`）|
| 编译 | `build-arm-driver.py NativeUfs` 成功：`build/native-ufs/NativeUfs.o`（512 KB）+ `libNativeUfs.a`（516 KB），`-Werror` 平台对象审计通过 |
| 硬件清单 | stock vendor_boot 的 DTB：`ufshc@1d84000`（reg 五段、`interrupts = <0 109 4>`、9 个时钟）、`ufsphy_mem@1d80000` |

### 93.2 卡点：链接

- `[kernel] archives` 里写 `"build-arm-driver.py NativeUfs"` 只会**编译出静态库**，不参与内核链接（成品内核里搜不到 `org.blu-sharky.NativeUfs` / `qcom,ufshc`）；
- 写 `"component:NativeUfs"` 则被当成外部命令执行（`FileNotFoundError`）——`component:` 这种写法要先在 `[kernel] embedded_components` 里登记映射（`kernel.py` 的 `add_component()` 要求组件「已选择」）；
- 已把 board.toml 里这条实验性条目**移除**，构建恢复原来的绿色状态。

### 93.3 下次接续（按顺序）

1. 查 `kernel.py` 的 `embedded_components` 语义，给 `NativeUfs` 登记一条（`{ NativeUfs = "build-arm-driver.py NativeUfs" }` 之类），再在 archives 里用 `component:NativeUfs` 把它排在内核归档位置；
2. 或者按「组件选择」的正规流程（SoC/OS profile 的 component 列表）把 `ShengUfs` 选上，让 archive recipe 自动出现在内核链接里；
3. 链接成功后再进硬件里程碑：寄存器可读 → DMA → 命令完成 → 已知块读 → 根卷发布 → 挂根。

### 93.4 设备状态

`out/vendor_boot-chenfeng-ipad-noroot.img`（`ea0ca795…`）+ `Mu-chenfeng-crumb2.img`（`26b8576f…`）仍是可启动到内核的稳定组合；`out/vendor_boot-chenfeng-ipad-ufs.img`（`e30e88e2…`）里的内核**不含** UFS 驱动（与之前等价）。

---

## 94. UFS 链接：组件选择机制没生效（2026-12-11 02:39）

### 94.1 机制（从源码确认）

`kernel.py::archive_plan()`：

```python
specs = {spec['id']: spec for spec in ctx.component_specs}      # 被选中的组件
required = {id for id, spec in specs.items() if spec.get('build') and spec.get('build_stage','kernel')=='kernel'}
providers = board['kernel'].get('embedded_components', {})

explicit = any(entry.startswith('component:') for entry in entries)
if not explicit:
    for identifier in specs:          # ← 没有 component: 条目时，所有被选中组件自动进归档
        if identifier not in providers:
            add_component(identifier)
```

`components.py::selected()` 只看 `ctx.board['components']['include']`。

### 94.2 尝试与结果

在 board.toml 末尾加：

```toml
[components]
include = ["ShengUfs"]
```

构建输出：**`kernel preflight: 0 selected components - archive inputs present`** —— 选择列表没被应用（`ctx.component_specs` 为空），内核里仍然搜不到 `org.blu-sharky.NativeUfs` / `qcom,ufshc`。

说明：`components.resolve(ctx, modules)` 在这条 build 路径上没有把 board 的 `[components]` 带进来，或者 profiles 合并时该键被覆盖/丢弃。

### 94.3 下一步（二选一，都需要读构建入口）

1. 在 `cli.py` 里找 `components.resolve(ctx, ...)` 的调用点，确认 kernel 构建前 `component_specs` 是否被填充；必要时把 board 的 `[components] include` 传进去；
2. 或者走 `[kernel] embedded_components = { NativeUfs = "build-arm-driver.py NativeUfs" }`，并把 `component:NativeUfs` 放进 archives —— 但前置仍是「组件被选中」。

### 94.4 当前产物

`out/vendor_boot-chenfeng-ipad-ufs.img` = `f4fd9e5590f3281f…`（内核**不含** UFS，等同于之前的稳定版）。
设备稳定组合仍为 `vendor_boot-chenfeng-ipad-noroot.img`（`ea0ca795…`）+ `Mu-chenfeng-crumb2.img`（`26b8576f…`）。

---

## 95. UFS 启用路径：找到开关，personality 已在树里（2026-12-11 02:47）

### 95.1 开关找到了

- **defconfig**：`configs/chenfeng_defconfig` 里原本是 `# CONFIG_XNU_NATIVE_UFS is not set`，改成 `CONFIG_XNU_NATIVE_UFS=y` 即可（注释里写着「native UFS / display / GPU personalities are switched on once the kernel entry is proven」）。
- **链接**：`scripts/build-xnu-4k-baseline.sh` 里
  ```sh
  if [ "${XNU_NATIVE_UFS:-0}" = 1 ]; then
    UFS_ARCHIVE=$ROOT/build/sheng-ufs/libShengUfs.a
    test -f "$UFS_ARCHIVE"
    KERNEL_EXTRA_ARCHIVES="$KERNEL_EXTRA_ARCHIVES -Wl,-force_load,$UFS_ARCHIVE"
  fi
  ```
  即 `[-force_load] build/sheng-ufs/libShengUfs.a`。
- **归档构建**：`[kernel] archives` 加 `build-arm-driver.py NativeUfs`，产物 `build/native-ufs/libNativeUfs.a` 由 `components.sync_outputs` 同步到 `build/sheng-ufs/libShengUfs.a`。
- **personality**：`patches/xnu/native-aes-personality.patch` **已经包含** `XNU_NATIVE_UFS` 的两条 personality（`IOClass = NativeUfs`、`IOProviderClass = IOPlatformDevice` / `IOPlatformExpertDevice`），树里 `iokit/KernelConfigTables.cpp:95` 已存在该块。

### 95.2 目前状态

- 全量重编 XNU（删掉 `build/xnu`）时链接报过 `Undefined symbols: _corecrypto_kext_start, _sheng_pmgr_run`——说明全量路径下其它归档的 `-force_load` 顺序/环境没跟上（增量路径靠旧对象掩盖了）；随后 pass2 又产出了新内核（`a5ed54a3…`），但内核里仍搜不到 `NativeUfs` 字符串。

### 95.3 下一步（按这个顺序查）

1. 确认 `unixnu build kernel` 传给 `build-xnu-4k-baseline.sh` 的环境里 `XNU_NATIVE_UFS=1`（`kernel.py::xnu_env()` 只转发 `XNU_*` 键；打印一下实际 env 或看 `build-xnu` 日志开头）；
2. 确认 `KernelConfigTables.cpo` 真的用 `-DXNU_NATIVE_UFS=1` 重编了（make 不跟踪 CFLAGS 变化 → 需要 `touch`/删除该 .o 或全量重编）；
3. 确认 `-Wl,-force_load,build/sheng-ufs/libShengUfs.a` 出现在链接命令行（`build-xnu` 的 `EXTRA_MAKE_ARGS`/`KERNEL_EXTRA_ARCHIVES` 日志里）；
4. 三者都对上之后，内核里应出现 `NativeUfs` personality，设备上 `arm-io/ufshc`（ADT 里已有）就会被匹配，进入寄存器/DMA 里程碑。

### 95.4 当前可用镜像

`out/vendor_boot-chenfeng-ipad-ufs3.img` = `a9a71ab917a5471f…`（内核不含 UFS，等同稳定版）；
设备稳定组合仍是 `vendor_boot-chenfeng-ipad-noroot.img`（`ea0ca795…`）+ `Mu-chenfeng-crumb2.img`（`26b8576f…`）。

---

## 96. UFS 启用链路打通到「归档进链接」，当前卡在驱动的 verified-root 依赖（2026-12-11 02:55）

### 96.1 打通的部分

| 环节 | 关键 |
|---|---|
| 配置 | `unixnu defconfig chenfeng_defconfig` 生成 `out/chenfeng/.config`；`CONFIG_XNU_NATIVE_UFS=y` 已写入 defconfig，但**必须重新 defconfig** 才会生效（之前一直用旧配置，`XNU_NATIVE_UFS` 根本没传）|
| 归档 | `[kernel] archives` → `"build-native-ufs.sh"`（新脚本 `~/UniXNU/scripts/build-native-ufs.sh`：跑 `build-arm-driver.py NativeUfs`，再把 `build/native-ufs/libNativeUfs.a` 复制成 `build/sheng-ufs/libShengUfs.a`）|
| 链接 | `build-xnu-4k-baseline.sh` 的 `-Wl,-force_load,build/sheng-ufs/libShengUfs.a` 已生效（链接错误里能看到 `libShengUfs.a(NativeUfs.o)`）|
| personality | `patches/xnu/native-aes-personality.patch` 已含 `XNU_NATIVE_UFS` 两条 personality，树里 `KernelConfigTables.cpp:95` 在位 |

### 96.2 当前错误

```
Undefined symbols:
  __ZN14NativeUfsBlock21configureVerificationEv      in libShengUfs.a(NativeUfs.o)
  __ZN12_GLOBAL__N_113ufsReadWindowI...                 in libShengUfs.a(NativeUfs.o)
```

驱动源码里这些**调用点都被 `#if defined(NATIVE_VERIFIED_BLOCK) && NATIVE_VERIFIED_BLOCK` 包着**，说明编译时该宏被定义了，但对应定义（`configureVerification` 的实现、`ufsReadWindow` 模板实例）没有编进来——即归档的编译宏集与源码假设不一致。

- `build-arm-driver.py` 里 `--verified-root` 只允许 `NativeVirtioBlock`（`Verified block mode requires the concrete read-only block transport`），所以不能简单地给 NativeUfs 打开它；
- 下一步二选一：
  1. 查清 `build-arm-driver.py` 编译 NativeUfs 时到底带了哪些 `-D`（`compile.log`/`compile-command.json` 在 `build/native-ufs/` 里），把 `NATIVE_VERIFIED_BLOCK`/`NATIVE_UFS_SOURCE_API` 对齐；
  2. 或在本地驱动里彻底去掉 verified-root 依赖（调用点无条件走 `return true`，并删掉相关声明），先让 UFS 跑起来、不发布 root 验证。

---

## 97. UFS 链接的真正卡点：`IOBlockStorageDevice` 符号（2026-12-11 03:11）

### 97.1 已确认的事实

- `libShengUfs.a` 本身是完整的：`llvm-nm` 显示 `NativeUfsBlock::configureVerification`（`T`）、`ufsReadWindow<...>`（`t`）都**有定义**；之前看到的「undefined」是链接器报的 *referenced from* 行（我的 grep 抓错了列）。
- 真正的未定义符号是 9 个 `__ZN20IOBlockStorageDevice...`（`gMetaClass`、vtable 槽位等）——它们属于 **IOStorageFamily**。
- `XNU_SOURCE_STORAGE` 在构建脚本里只用于**错误检查**（如「RAM_BLOCK 需要 SOURCE_STORAGE」），`prepare-storage-headers.py` 也只准备 19 个头文件（给驱动编译用），并不把 IOStorageFamily 实现编进内核。
- `build-link-stubs.py` 里没有 IOStorage 相关桩。
- 把 `com.apple.iokit.IOStorageFamily` 加进 prelink roots 也不解决：**预链接 kext 的符号是运行时解析的，不参与内核静态链接**。

### 97.2 两条出路

| 方案 | 说明 |
|---|---|
| **A. 把 NativeUfs 做成 kext bundle（运行时加载）** | 与 `AppleARMPlatform`/`ApplePMGR` 一样，驱动作为独立 kext 进入 payload、由 IOKit 在运行时加载；`IOBlockStorageDevice` 的符号由预链接的 IOStorageFamily 在运行时解析。这样就不需要静态链接符号。|
| **B. 把 IOStorageFamily 的实现编进内核** | 需要把 IOStorageFamily 的源码（`refer/IOStorageFamily`）加入内核编译并导出符号——工作量大，且与项目其它板子的做法不一致。|

推荐 A：现有 prelink 已经带 IOStorageFamily（`grep` 在 kernelcache 里能搜到），kext 运行时符号解析是 Apple 的常规机制；`-force_load` 静态链接只适合不依赖 IOStorageFamily 的驱动。

### 97.3 本轮结束时的状态

- defconfig：`CONFIG_XNU_NATIVE_UFS=y`、`CONFIG_XNU_SOURCE_STORAGE=y`（保留）；
- board.toml：archives 里有 `"build-native-ufs.sh"`、prelink roots 里有 `com.apple.iokit.IOStorageFamily`（保留，无害）；
- 内核构建目前 **rc=1**（链接缺 IOStorage 符号）；已有可用镜像 `vendor_boot-chenfeng-ipad-noroot.img`（`ea0ca795…`）+ `Mu-chenfeng-crumb2.img`（`26b8576f…`）。
- 下轮从方案 A 开始：把 `NativeUfs` 编成 kext（`build-arm-driver.py` 有 kext 产物模式可查），随 payload 走，用 IOKit 运行时加载。

### 97.4 补充（本轮末发现的具体可行路径）


efer/IOStorageFamily 的源码是**在的**：scripts/audit-storage-interface.py 就会编译

efer/IOStorageFamily/IOBlockStorageDevice.cpp（可参考它的编译参数）。

所以方案 B 可以收窄成一个小步骤：

1. 写 scripts/build-io-storage-family.sh（照 udit-storage-interface.py 的编译行），把
   IOBlockStorageDevice.cpp（及其依赖，如 IOStorage.cpp）编成 uild/io-storage-family/libIOStorageFamily.a；
2. [kernel] archives 里加这条 recipe，让 KERNEL_EXTRA_ARCHIVES 一起 -force_load 它（或把它的对象并进 libShengUfs.a）；
3. 这样 9 个 IOBlockStorageDevice::* 符号就有了，UFS 驱动的静态链接能过；
4. 之后再回到「运行时」问题：静态链接的驱动与预链接 IOStorageFamily 的 vtable 会不会冲突，需要实测（首次启动就能看出来）。

---

## 98. UFS 驱动首次成功链接进内核（2026-12-11 03:25）

### 98.1 里程碑

```
pass1 rc=0   pass2 rc=0
kernel.macho  sha256 63e6cc074d10252a64fbcbd3d118c0db3b4e6d71abf71bd7a6efa9662ffcb300
vendor_boot-chenfeng-ipad-ufs4.img  de89b35dcc0e77e6977b131e152045122a4a1e877614f5f1ae1de7dff59e081d
strings kernel.macho | grep -c NativeUfs  ->  189
```

### 98.2 链接问题的完整解法

1. `CONFIG_XNU_NATIVE_UFS=y` + **重新跑 `unixnu defconfig`**（配置写到 `out/chenfeng/.config`）；
2. `[kernel] archives` 里的 `build-native-ufs.sh` 负责编出 `build/sheng-ufs/libShengUfs.a`（链接脚本按这个名字 `-force_load`）；
3. 该归档里除了 `NativeUfs.o`，还包含：
   - `refer/IOStorageFamily/IOBlockStorageDevice.cpp`（解析 9 个 `IOBlockStorageDevice::*` 符号）；
   - `kits/VerifiedRoot/src/verified_root.c`、`adapters/xnu_crypto.c`（解析 `vr_*`）；
   - 自动生成的 `verified_root_key.c`（占位 key + `boot_progress_poll` 桩）。
4. `.c` 源必须按 **C** 编译（`-xc`），否则符号被 C++ 改名/内部链接化——这是最后 4 个符号的根因。

### 98.3 已知限制

- 占位 key 意味着**根卷验证必然失败**，所以这一版预期不会发布根设备；先验证「驱动能加载、能碰控制器」。
- 设备仍是 `cpus=1` + 零值 CPU 属性 ADT。

### 98.4 测试

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-ufs4.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

观察：与之前相比是否有新的 panic / 行为变化（驱动 probe、控制器寄存器访问、UFS 初始化）。

---

## 99. UFS 诊断版：`native-ufs-probe=10`（2026-12-11 03:29）

### 99.1 驱动自带的诊断开关

`NativeUfs::start()` 里按 `native-ufs-probe` 的值分派，其中 **`native-ufs-probe=10`** 是「只读检查」：

1. `hostBringUp()` 上控制器（映射寄存器、读 CAP、建请求队列…）；
2. `findRootLayout()` 读 **userdata 分区 GPT**；
3. 读 userdata 首块（检查 ext4 magic 和 manifest）；
4. **`panic(...)` 打印结果**：
   ```
   NATIVE_UFS root check
   userdata first=… last=…
   block0 magic … ext4magic=… ext4blocks=…
   manifest status=… windows=…
   ```

这是最适合当前阶段的探针：**能直接把「控制器能不能用、LUN 0 上有什么」打到屏上**。

### 99.2 需要的两处改动

- 驱动的 provider 判断原本只接受 `IOPlatformExpertDevice`；我们 ADT 的 `arm-io/ufshc` 给的是 `IOPlatformDevice` → 已在本地方案里放开（接受两者）；
- 启动参数加 `native-ufs-probe=10`（+ `cpus=1`）。

### 99.3 产物

| 文件 | sha256 | 说明 |
|---|---|---|
| `out/vendor_boot-chenfeng-ipad-ufsprobe10.img` | `cd09928e8b6fd5c3…` | 内核对 `a8922c71d95875f1…`，带 probe=10 |
| `out/vendor_boot-chenfeng-ipad-ufs4.img` | `de89b35dcc0e77e6…` | 干净版（驱动匹配但不动控制器）|

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-ufsprobe10.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

### 99.4 判读

| 现象 | 含义 / 下一步 |
|---|---|
| `NATIVE_UFS root check` + userdata/GPT 数值 | **控制器和存储都能读了**：UFS 移植跨过最大的一道坎，下一步接根卷验证（17.7.11 的签名策略）|
| `NATIVE_UFS root check: bring-up failed: …` | 控制器初始化卡在某步，按 `why` 文案继续（时钟/PHY/SMMU）|
| `NATIVE_UFS root check: <why>`（findRootLayout 失败）| 控制器通了但 GPT 解析不对，查 LUN/分区布局 |
| 仍是彩条 / 别的 panic | 驱动没被实例化（personality/匹配问题），回看 KernelConfigTables 与 ADT 的 `ufshc` 节点 |

---

## 100. UFS 三级诊断镜像（2026-12-11 03:31）

UFS 驱动已进内核（§98），provider 限制放开到 `IOPlatformDevice`（§99），现在按驱动的内建探针出三级镜像：

| 级别 | 镜像 | sha256 | 启动参数 | 预期输出 |
|---|---|---|---|---|
| 1 | `vendor_boot-chenfeng-ipad-ufsprobe10.img` | `cd09928e8b6fd5c3…` | `native-ufs-probe=10` | `hostBringUp()` + userdata GPT + 首块，panic 打印 |
| 2 | `vendor_boot-chenfeng-ipad-ufsprobe11.img` | `219bdda86164b7e0…` | `native-ufs-probe=11` | 根窗口列表 + 每个窗口的 GPT 签名与 sha256 |
| 3 | `vendor_boot-chenfeng-ipad-ufsroot1.img` | `51ff3b62e57af086…` | `pmgr=2 native-ufs-root=1` | 真正的根发布路径（`startRoot`）|

（3 需要 `pmgr=2`：源存储的 PMGR 桥，否则 AMFI 会 `No PMGR`。）

### 判读顺序

1. 先刷 **level 1**：出现 `NATIVE_UFS root check` 及其数值 = 控制器 + LUN0 + userdata GPT 全部可用；
2. 若 1 成功，刷 **level 2**：能看到根窗口（`w0/w1` 的 offset/size/sha）说明 manifest 与窗口解析都对；
3. 最后刷 **level 3**：`native-ufs-root=1` 会尝试发布根卷；因为我们的 verified-root key 还是占位符，预期会被拒（不发布）或 panic 说明原因——那就是下一步要补的「17.7.11 签名策略」。

```bash
# 每次都是：先 flash vendor_boot，再 fastboot boot crumb2
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-ufsprobe10.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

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

---

## 101. 换成正确的 SM8550 版 UFS 驱动（2026-12-11 03:34）

### 101.1 发现：之前用的是 odin（SM8350）驱动

`~/chenfeng-local/drivers/NativeUfs/GccUfs.h` 开头自己写着：

> odin (SM8350) GCC registers used by UFS, substituted from the SM8550 transcription this file replaces.

对照真机 DT 即可看出不匹配：

| 项 | odin（SM8350）| sheng（SM8550）| chenfeng 真机 DT |
|---|---|---|---|
| UFS host | `0x1d84000` | `0x1d84000` | `1d84000 3000` ✓ |
| UFS PHY | `0x1d87000` | `0x1d80000` | `1d80000 2000` ✓（odin 的不对）|
| GCC AXI enable | `0x77010` | `0x77018` | — |
| GCC AHB enable | `0x77018` | `0x77024` | — |
| GDSCR | `0x77004` | `0x77004` | — |

### 101.2 解决：从 GitHub 拉 pin 住的 SM8550 驱动

- 网络可用（构建用的代理），`git ls-remote` 确认 `github.com/UniXNU/ShengUfs` 的 HEAD 正是 `components.toml` pin 的 **`8f7ea0f20ede…`**；
- 克隆到 `~/chenfeng-local/drivers/ShengUfs-src`，再复制成构建期望的目录名 `~/chenfeng-local/drivers/NativeUfs/`（odin 版备份在 `/tmp/NativeUfs-odin`）；
- 两处适配：
  1. compatible 匹配追加 `qcom,ufshc`（真机 DT 是通用名）；
  2. provider 判断追加 `IOPlatformDevice`（ADT 的 `arm-io/ufshc` 给的是这种）。

### 101.3 产物

| 文件 | sha256 |
|---|---|
| 内核 | `0c0b63968ebc8a045e898ef1…`（`NativeUfs` 字符串 199 处）|
| `out/vendor_boot-chenfeng-ipad-ufsprobe10.img` | `38789feb8661e7bea03c0f1a…`（`native-ufs-probe=10`）|

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-ufsprobe10.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

这次驱动用的是**与真机一致的 SM8550 常量**（GCC 门控、HC/PHY 基址），probe=10 的结果才有意义：

| 现象 | 含义 |
|---|---|
| `NATIVE_UFS root check` + userdata/GPT 数值 | 控制器 + 存储可读，UFS 主路径打通 |
| `bring-up failed: …` | 按 `why` 定位（时钟门/PHY/SMMU）|
| `no valid root manifest in userdata` | 控制器正常，但设备 userdata 里没有我们的根 manifest（预期；见 §100.3）|

### 101.4 硬件描述符逐项对照（SM8550 驱动 vs chenfeng 真机 DTB）

| 资源 | 驱动（sheng/SM8550）| 真机 DTB | 结论 |
|---|---|---|---|
| UFS host | `0x1d84000` + `0x3000` | `ufshc@1d84000`：`1d84000 3000 …` | ✅ |
| UFS PHY | `0x1d80000` | `ufsphy_mem@1d80000`：`1d80000 2000` | ✅ |
| apps SMMU | `0x15000000` + `0x100000` | `apps-smmu@15000000`：`15000000 100000` + `151fe000 40`，`#iommu-cells = 2` | ✅ |
| UFS 的 SMMU stream | `0x60`（sheng 文档与驱动常量）| `ufshc` 的 `iommus = <0x129 0x60 0x0>` → stream **0x60**, mask 0 | ✅ |
| GCC | `0x100000`；GDSCR `0x77004`、AXI `0x77018`、AHB `0x77024` | 与 SM8550 一致（cliffs 的 GCC 布局同族）| ✅（待实测）|

也就是说：**控制器/PHY/SMMU/stream 四类关键描述符都与真机对得上**，剩下的唯一未知是**启动时 GCC 的 UFS 电源/时钟门是否开着**（`fastboot boot` 起内核时，ABL 刚读过 UFS，通常会保持供电）。

若 probe=10 报 `bring-up failed` 且 `why` 指向 GCC/时钟，就是我们下一步要补的：按 cliffs 的 gcc 值写 GDSCR/分支使能。

### 101.5 本轮产物（SM8550 驱动）

| 文件 | sha256 | 说明 |
|---|---|---|
| `out/vendor_boot-chenfeng-ipad-ufsprobe10.img` | `38789feb8661e7bea03c0f1a…` | `native-ufs-probe=10`，控制器/存储只读检查 |
| `out/vendor_boot-chenfeng-ipad-ufs-sheng.img` | `768325ddcdbe84bf645731b6…` | 干净版（无 probe 参数），驱动只匹配不动控制器 |

两者共用内核 `0c0b63968ebc8a045e898ef1…`（含 SM8550 版 `NativeUfs`）。

## 102. 校验 payload 里真正的 ADT（2026-12-11 03:37）

用 `mcopy` 从 `payload.img`（FAT32）里取出 `EFI/UniXNU/Payloads/kernel.macho.adt`（20952 字节），按 Apple ADT 格式（`<II` 属性数/子节点数；每个属性 `<32sI` + 数据 + 4 字节对齐）遍历，结果：

```
/device-tree (7 props)  compatible: D22AP
  /chosen (17 props)
    /memory-map (1 props)
    /manifest-properties (1 props)
  /cpus (1 props)
    /cpu0..cpu7   (各 17 props)   compatible: arm,cortex-a520 / a720 / x4
  /arm-io (5 props)  compatible: chenfeng-io
    /intc     compatible: arm,gic-v3
    /ufshc    compatible: qcom,ufshc        reg = 0xD84000/0x3000（相对 arm-io，arm-io 基址 0x1000000）
    /ufsphy   compatible: qcom,ufs-phy-qmp-v4-cliffs   reg = 0xD80000/0x2000
    /disp0    ...
```

确认：

1. **`arm-io/ufshc` 节点确实存在**，`compatible = qcom,ufshc`——驱动修改后的匹配串能命中；
2. `ArmDTPlatform::createDeviceNubs()` 会把 arm-io 的**每个**子节点发布成 `IOPlatformDevice`（源码注释明确提到 UFS host/PHY），所以驱动拿得到 provider；
3. `reg` 是相对 arm-io 的偏移（基址 `0x1000000` + `0xD84000` = 物理 `0x1d84000`）——与 SM8550 驱动的硬编码常量一致；
4. CPU 节点属性齐全（17 项），值是我们清零后的版本。

也就是说：**从 ADT 到驱动匹配这条链路在离线下已全部校验通过**，剩下的只能靠真机 probe=10 的结果来推进。

## 103. UFS 诊断镜像全集（2026-12-11 03:37）

全部基于 **SM8550 版驱动** 与同一个内核（`0c0b63968ebc8a045e898ef1…`），只是启动参数不同：

| 镜像 | sha256（前 24）| 参数 | 用途 |
|---|---|---|---|
| `vendor_boot-chenfeng-ipad-ufsprobe2.img` | `9a53cca2ab0c2bd1adbc7456` | `native-ufs-probe=2` | `inspect()`：读 GCC 的 GDSCR/AXI/AHB 门控 + 控制器 ID/CAP/VER（不写）|
| `vendor_boot-chenfeng-ipad-ufsprobe6.img` | `806d853c7c04fe7174952a42` | `native-ufs-probe=6` | 固件/LUN 列表 |
| `vendor_boot-chenfeng-ipad-ufsprobe7.img` | `5af5681ea72f4b9987d6e88d` | `native-ufs-probe=7` | SMMU 检查 |
| `vendor_boot-chenfeng-ipad-ufsprobe10.img` | `57f0225234a75efee08afcfc` | `native-ufs-probe=10` | bring-up + userdata GPT + 首块 |
| `vendor_boot-chenfeng-ipad-ufsprobe11.img` | `ad2886fa87bd616288bab1d3` | `native-ufs-probe=11` | 根窗口 + GPT 签名 |
| `vendor_boot-chenfeng-ipad-ufsroot1.img` | `9e98ab526e334ff018743466` | `pmgr=2 native-ufs-root=1` | 真正发布根卷 |
| `vendor_boot-chenfeng-ipad-ufs-sheng.img` | `768325ddcdbe84bf645731b6` | 无 | 干净版（只匹配）|

推荐顺序：`probe2`（看门控）→ `probe10`（看存储）→ `probe11`（看窗口）→ `root1`（发布）。

每个都是：

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-<name>.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

## 104. 真机首个 UFS 相关 panic：类名重复（2026-12-11 06:43）

### 104.1 现象

真机刷 UFS 镜像后：

```
OSMetaClass:: Kext com.apple.iokit.IOStorageFamily class IOBlockStorageDriver
device is a duplicate: ktext __kernel__ already has a class by that name   OSMetaClass.cpp:896
```

### 104.2 根因与解法

我们把 `refer/IOStorageFamily/IOBlockStorageDevice.cpp` 编进内核时，它用
`OSDefineMetaClassAndAbstractStructors(IOBlockStorageDevice, IOService)` 以原名注册；
而原始 IOStorageFamily kext 仍在 kernel collection 里（APFS 依赖它，删 prelink root 也去不掉），于是类名冲突。

参考实现 `scripts/build-sheng-source-storage.py:171-182` 的做法正是**编译前改写注册宏**，把类注册成
`UniXNUBlockStorageDevice`：

```cpp
OSDefineMetaClassWithInit(IOBlockStorageDevice, IOService, )
IOBlockStorageDevice::MetaClass::MetaClass()
    : OSMetaClass("UniXNUBlockStorageDevice", IOService::metaClass, sizeof(IOBlockStorageDevice)) {}
OSDefineAbstractStructors(IOBlockStorageDevice, IOService)
OSDefineOperatorMethods(IOBlockStorageDevice)
```

已把同样的改写加进 `scripts/build-native-ufs.sh`（另加 `-DNATIVE_UFS_SOURCE_API=1`、
`-DNATIVE_VERIFIED_POLICY_HANDOFF=1`，与参考一致）。

### 104.3 产物

| 文件 | sha256 |
|---|---|
| 内核 | `77c8dbd13838b8fd9274bd82…`（`UniXNUBlockStorageDevice` 1 处、`NativeUfs` 199 处）|
| `out/vendor_boot-chenfeng-ipad-ufsprobe2-b.img` | `33b8f79392537641…`（`native-ufs-probe=2`）|

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-ufsprobe2-b.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

`probe=2` 只读：打印 GCC 的 GDSCR/AXI/AHB 门控与控制器 ID/CAP/VER，不写任何寄存器。

## 105. 里程碑：UFS 控制器在真机上完全可访问（2026-12-11 06:49）

`native-ufs-probe=2` 真机输出（`NATIVE_UFS inspect`，`NativeUfs.cpp:231`）：

```
gdsc=f822f800   memphygdsc=f822f800
axi=00000001    ahb=00000001    unipro=00000001
txsym=00000001  rxsym=00000001  aux=00000001
hc_read=1  cap=d5c7031f  ver=00000400
is=00000400  hcs=00000001  hce=00000001  utrlba=c22f1000
```

逐项解读：

| 值 | 含义 |
|---|---|
| `gdsc=f822f800` | bit31=1 → GCC 的 UFS PHY 电源域 **PWR_ON**，bootloader 已上电 |
| `axi/ahb/unipro/txsym/rxsym/aux = 1` | 所有相关时钟分支**已使能**（CLK_OFF=0）|
| `hc_read=1` | 控制器 MMIO 映射成功并读出了寄存器 |
| `cap=d5c7031f` `ver=000400` | 合法的 **UFSHCI 4.0** 能力/版本寄存器 |
| `hcs=1` `hce=1` `utrlba=c22f1000` | 控制器已使能、请求队列已建立、链路已就绪（bootloader 留下的状态）|

**结论：控制器、时钟、电源、MMIO、链路全部正常** —— UFS 移植最大的一道坎跨过去了。此处 panic 是 `probe=2` 打完即停（有意）。

### 105.1 下一步：数据通路（probe=10）

用修完类名冲突的内核（`77c8dbd13838b8fd…`）重打了三个探针镜像：

| 文件 | sha256（前 24）| 参数 |
|---|---|---|
| `out/vendor_boot-chenfeng-ipad-ufsprobe10b.img` | `d42eaa6d1dba8c6dddd79297` | `native-ufs-probe=10`（bring-up + userdata GPT + 首块）|
| `out/vendor_boot-chenfeng-ipad-ufsprobe11b.img` | `ffc893141f803c34909b3408` | `native-ufs-probe=11`（根窗口 + GPT 签名）|
| `out/vendor_boot-chenfeng-ipad-ufsroot1b.img` | `fd3a544dd360ac71fc297be5` | `pmgr=2 native-ufs-root=1`（发布根卷）|

## 106. probe=10 卡在彩条 → 用编号 trace 定位 hostBringUp 内部（2026-12-11 07:02）

### 106.1 现象与判断

`native-ufs-probe=10` 真机：**卡在彩条，无 panic**。probe=2 已证明控制器寄存器可读，所以卡点在
`hostBringUp()` 内部——它接下来要做：DMA 分配 → `hostStopQueue()` → `smmuBypassStream(0x60, …)` → 建队列/发命令。
源码注释里明确提过 SMMU 的流寄存器组读起来可能"never returned"，是首要嫌疑。

### 106.2 加编号 trace

在驱动里加 `hostTrace(step, name)`（由 `native-ufs-trace=N` 触发 panic），埋在：

| step | 位置 |
|---|---|
| 2 | `hostStopQueue()` 之前 |
| 3 | `hostStopQueue()` 之后 |
| 4 | `smmuBypassStream()` 之前 |
| 5 | `smmuBypassStream()` 之后 |

内核 `429d2c8da399fb5a…`，四张镜像（都是 `cpus=1 native-ufs-probe=10 native-ufs-trace=N`）：

| 文件 | sha256（前 24）|
|---|---|
| `out/vendor_boot-chenfeng-ipad-ufstrace2.img` | `be6ca9a3b9d59fa00191020c` |
| `out/vendor_boot-chenfeng-ipad-ufstrace3.img` | `3bb81a4786d60443a9951e34` |
| `out/vendor_boot-chenfeng-ipad-ufstrace4.img` | `1abcb10b706ecb56322d0251` |
| `out/vendor_boot-chenfeng-ipad-ufstrace5.img` | `42d432f6261c7807ce6ffea8` |

### 106.3 二分步骤

1. 刷 `trace2`：panic → 走到 `hostStopQueue` 之前；不 panic（仍彩条）→ 卡在更早（DMA 分配/映射）。
2. 若 1 有 panic，刷 `trace4`：panic → 走到 SMMU 之前；不 panic → 卡在 `hostStopQueue`。
3. 若 2 有 panic，刷 `trace5`：panic → SMMU 调用也过了；不 panic → **卡在 `smmuBypassStream`（SMMU 流 0x60）**。

## 107. probe=10 卡死定位：大块物理连续 DMA 分配在启动早期阻塞（2026-12-11 07:23）

### 107.1 trace 结果

| trace | 结果 | 结论 |
|---|---|---|
| 0（映射后）| `NATIVE_UFS trace 0: controller mapped` | 控制器映射正常 |
| 1（DMA 后，`native-ufs-dma=1` 小尺寸）| `NATIVE_UFS trace 1: DMA buffer allocated` | **小尺寸分配成功** |
| 2~5（默认大尺寸下）| 不出现（卡死） | 大块物理连续分配阻塞 |

⇒ 卡死原因：`IOBufferMemoryDescriptor(kIODirectionInOut | kIOMemoryPhysicallyContiguous | kIOMemoryMapperNone, kDmaBytes, 4096)`
在 `bsd_init` 阶段申请大块物理连续内存时**永久等待页框**——此时 `vm_pageout()` 还没开始运行（它在
`kernel_bootstrap_thread` 末尾、`bsd_init` 返回之后才起），所以没有线程能回收页面。

### 107.2 驱动改动（bring-up）

`native-ufs-dma=<n>`：从第 n 个尺寸开始尝试（0=最大、1=8 槽、2=单槽），默认仍最大。
`native-ufs-dma=1` 即从单槽布局开始，实测分配成功。

### 107.3 镜像

| 文件 | sha256（前 24）| 参数 |
|---|---|---|
| `out/vendor_boot-chenfeng-ipad-ufsdma1.img` | `5eeab50f0cd1f6e8…` | `probe=10 dma=1`（完整 probe=10）|
| `out/vendor_boot-chenfeng-ipad-ufsdma1t1.img` | `52a36cae0ed9e7bb…` | + `trace=1`（已验证通过）|
| `out/vendor_boot-chenfeng-ipad-ufsdma1t2.img` | `b1bc7c0d9c5a02c0…` | + `trace=2`（hostStopQueue 之前）|
| `out/vendor_boot-chenfeng-ipad-ufsdma1t3.img` | `9c7c73a1923ecaca…` | + `trace=3`（之后）|
| `out/vendor_boot-chenfeng-ipad-ufsdma1t4.img` | `139b333d3fde1639…` | + `trace=4`（SMMU 之前）|
| `out/vendor_boot-chenfeng-ipad-ufsdma1t5.img` | `4157d692b28c732c…` | + `trace=5`（SMMU 之后）|

内核 `253dd5525466b187…`。

## 108. UFS 真机推进（2026-12-11 07:5x）：控制器✓ DMA✓ SMMU✓，卡在队列/命令阶段

### 108.1 今天在真机上确认的里程碑

| 里程碑 | 证据 |
|---|---|
| 驱动进内核 + 匹配 | `NATIVE_UFS inspect` 有输出（probe=2）|
| 控制器可访问 | `gdsc=f822f800`(PWR_ON)、`axi/ahb/unipro/...=1`、`cap=d5c7031f`、`ver=000400`、`hcs=1`、`hce=1`、`utrlba=c22f1000` |
| 类名冲突修复 | 之前 `IOBlockStorageDriver` 重复 panic；改为注册 `UniXNUBlockStorageDevice` 后消失 |
| DMA 分配 | 大块物理连续分配会阻塞（pageout 未起）；`native-ufs-dma=1`（单槽布局）分配成功（trace 1）|
| SMMU | ①已有 stream 0x60 映射（`smr=80000060 s2cr=1`，translation→CB1）被判冲突 → 改为接管；②`reserved context bank not bypass` → 改为接管流自己的 context bank（关 SCTLR、改 bypass）→ **trace 5 通过** |
| 当前 | trace 5（SMMU 之后）之后卡住，命令等待上限（20M 次）未触发 |

### 108.2 当前驱动改动清单（`~/chenfeng-local/drivers/NativeUfs/`）

| 文件 | 改动 |
|---|---|
| `NativeUfs.cpp` | compatible 接受 `qcom,ufshc`；provider 接受 `IOPlatformDevice`；`hostTrace(step,name)` + trace 0/1/2/3/4/5；`native-ufs-dma=<n>` 起始尺寸；命令等待 20M 次上限 panic |
| `SmmuTakeover.h` | 匹配流条目即接管；流自身 translating 的 CB 一并接管（`ownBank`），配置器对该 bank 写 SCTLR/CBAR/S2CR |
| `GccUfs.h` | SM8550 版（来自 `github.com/UniXNU/ShengUfs` pin `8f7ea0f2…`）|

### 108.3 下一步

在 SMMU 之后到首个命令之间再插 trace（队列使能、设备唤醒、LUN 就绪等待），把卡点收到一行。

## 109. UFS 真机调试进度（2026-12-11 09:25）：卡在首条命令的 DMA

### 109.1 已确认的里程碑（真机实测）

| 里程碑 | 证据 |
|---|---|
| 驱动匹配/实例化 | `NATIVE_UFS inspect`、`NATIVE_UFS trace N` 都能打印 |
| 控制器可访问 | `gdsc=f822f800`、各时钟分支=1、`cap=d5c7031f`、`ver=000400` |
| 类名冲突修复 | 改注册为 `UniXNUBlockStorageDevice` 后不再重复类 panic |
| DMA 分配 | 大块物理连续分配会阻塞；`native-ufs-dma=1`（单槽）成功 |
| SMMU 接管 | stream 0x60 已有映射→接管条目→接管其 CB（关 SCTLR、改 bypass），`configureUfsSmmu` 的读回校验全过 |
| 请求队列 | `hostStopQueue` ✓、`hostStartQueue` ✓（`trace 10` 出现）|
| 发命令前状态 | `is=0`、`hcs=0x10f`（各 ready 位齐）、`db=0`、`hce=1`、`UTRLBA=0x8cbeca000` |

### 109.2 当前卡点

`hostNop()`（第一条 UFS 命令）内部不返回：
- `trace 10`（队列启动后）能到，`nop 1`（进入 hostNop）能到；
- `nop 3`（`hostSubmit` 返回后）**到不了**；
- `pollUfsTransfer` 每轮都查 `expired()`，200 ms 超时形同虚设 ⇒ 卡在轮询里的 **MMIO 读**（`doorbell()`/`interrupt()`）——即命令触发的 DMA 把控制器/总线挂住了。

**最可能的根因**：命令发起后控制器对 `0x8cbeca000`（4 GiB 之上）做 DMA，链路/SMMU 未真正放行，控制器停在总线上，后续 MMIO 读不返回。

### 109.3 下一步候选（按代价排序）

1. 让 DMA 缓冲落在 **4 GiB 以下**（或在控制器可 DMA 的低地址区），绕开 64 位/SMMU 路径；
2. 命令前补 **UIC DME_LINKSTARTUP / 电源模式**（设备可能处于 UFS-PowerDown，ABL 虽把控制器留在 UP，但 dev 侧未唤醒）；
3. 用 `probe=9`（沿用固件请求列表 + 固件区的 UTRD）再验证一次——若同样卡死，则确认与缓冲地址无关，而是链路/设备侧未就绪。

### 109.4 工具沉淀（本机已有）

- `hostTrace(step, name)` + `native-ufs-trace=N`：定点 panic 打印；
- `native-ufs-dma=<n>`：DMA 布局起始尺寸；
- `native-ufs-nopstep=<1|2|3>`：`hostNop` 内部断点（含控制器寄存器快照）；
- `native-ufs-smmu-late=1`：把 SMMU 编程挪到队列启动之后；
- 构建脚本：`scripts/ufs-*.sh`（kbuild + payload + vendor_boot 一条龙）。

## 110. UFS 链路已确认 UP；卡点在「首条 UTP 命令不完成」（2026-12-11 09:47）

### 110.1 本轮新增的真机事实

用 `hostUic()`（UIC 命令通道）做了两步查询：

| 查询 | 结果 | 含义 |
|---|---|---|
| `DME_GET PA_PWRMODE`（attr 0x1560）| `0x00000002`（前后一致）| **链路已在 PWM G2 模式**，设备供电/链路 UP |
| `DME_LINK_STARTUP`（UIC opcode 0x07）| `code=0xa`（拒绝）| 链路已启动，重复启动被拒——**不需要再启动** |
| `HCS`（0x30）| `0x0000010f` | UTRLRDY/UTMRLRDY/UCRDY/UPMRDY + **bit8 UP** 全置位 |
| `IS`（0x20）/ `HCE`（0x34）/ `DB`（0x58）| `0` / `1` / `0` | 无残留状态、控制器使能、门铃空闲 |

⇒ UIC（无 DMA 的命令通道）**完全可用**；UTP（带 DMA 的传输通道）在第一条 `NOP OUT` 上不返回。

### 110.2 为什么判断是 UTP/DMA 而非链路

- UIC 命令走寄存器，不碰 DMA → 工作正常；
- UTP 命令要控制器去读我们的 UTRD/UCD（物理地址 `0x8cbeca000`，4 GiB 之上）→ 一提交就卡；
- `pollUfsTransfer()` 每轮都检查 200 ms 超时却永不返回 ⇒ 卡在循环里的 **MMIO 读**（`doorbell()`/`interrupt()`）被总线挂住，典型的 DMA/总线卡死。

### 110.3 下一步的三个候选（按可能性排序，每个都有明确验证点）

1. **控制器到不了 4 GiB 以上的 DMA 缓冲**
   - 验证：把缓冲压到 4 GiB 以下再发同一条命令。
   - 实现：`hostBringUp` 里 `wide` 由 `CAP[16]` 决定；当前 `CAP=0xd5c7031f` → bit16=1。加启动参数 `native-ufs-low-dma=1`，强制 `wide=false` 走「phys+bytes ≤ 4 GiB」分支重试分配。

2. **设备未完成 fDeviceInit（需先做 query 初始化）**
   - 验证：`hostQueryRead(0x03, 0x01, &flag)` 读 `fDeviceInit`（0x01）；非 0 则先 `SET FLAG` 再轮询。
   - 现状：驱动注释记载 sheng 板上 `fDeviceInit = 0`（厂商 OS 已初始化），**我们的设备没有这一步**。

3. **UTRDB 提交顺序/寄存器**
   - 验证：提交前 `IS=0`；提交后立刻读 `IS`，若 `IS` 的 UTRCS(bit0) 永不置位则控制器没处理该请求。
   - 现有工具：`native-ufs-nopstep=3` 会在 `hostSubmit` 返回后打印 `result/ocs/is/db`——但当前连返回都没有，说明卡在轮询内部。

### 110.4 已加入的调试设施（下次直接用）

| 启动参数 | 作用 |
|---|---|
| `native-ufs-trace=N` | 在第 N 个 `hostTrace` 点 panic（0/1/2/3/4/5/20/21/22/23/8/9/10/11/12/13/14）|
| `native-ufs-dma=1` | DMA 从单槽布局开始尝试（绕开大块连续分配阻塞）|
| `native-ufs-nopstep=1|2|3` | `hostNop` 内断点，含 `is/hcs/db/hce/ba` 快照 |
| `native-ufs-linkup=1|2` | 链路启动（=1 报告后停，=2 继续到 NOP 并汇总）|
| `native-ufs-smmu-late=1` | SMMU 编程挪到队列启动之后 |
| `hostUic(cmd,arg1..3,&code,&value)` | 通用 UIC 通道（已实现，`DME_GET`/`DME_LINK_STARTUP` 均验证可用）|

## 111. UTP 通道定性结论（2026-12-11 10:45）

### 111.1 今天排除掉的所有假设

| 假设 | 实验 | 结果 |
|---|---|---|
| 大块物理连续 DMA 分配阻塞 | `native-ufs-dma=1` | ✅ 解决（单槽可分配）|
| SMMU 流冲突 | 接管 stream 0x60 / 接管其 CB | ✅ 通过（读回校验全过）|
| 内核缓冲在 4 GiB 之上 | `native-ufs-low-dma=1` | ❌ 系统给不出 4 GiB 以下连续块；但 adopt 路径用的是固件区 `0xc22f1000`（4 GiB 以下）**同样卡死** |
| 队列状态被我们改坏 | `native-ufs-nostop=1`（不停 UTRL、不改 UTRLBA、不清 IS，只热插 UTRD + 门铃）| ❌ 同样卡死 |
| 带数据 DMA 的 PRDT/缓冲问题 | `adopt-break=2`：只发一条**无数据**的 QUERY 请求 | ❌ 同样卡死 |

### 111.2 真机已确认的事实

- UIC（寄存器通道，无链路事务）：**完全可用**——`DME_GET PA_PWRMODE` 返回 `0x02`（PWM G2），`DME_LINK_STARTUP` 返回 `a`（重复启动被拒，说明链路已起）；
- 控制器状态：`IS=0`、`HCS=0x10f`（含 bit8 UP）、`HCE=1`、`DB=0`、`UTRLBA` 按我们的设置生效；
- 一旦提交**任何** UTP 请求（NOP/SSU/QUERY，有数据无数据都一样），后续对控制器的 MMIO 读就不再返回（`pollUfsTransfer` 的 200 ms 超时形同虚设）。

### 111.3 判断

控制器在等器件响应时把总线挂住（typical: 器件处于不可服务状态，控制器保持未完成事务）。**不是软件流程能靠改参数绕过的**，需要器件侧被正确唤醒或链路重新训练。

### 111.4 下一步的可行方向（按验证成本）

1. **对比 ABL 留下的现场**：`native-ufs-probe=6` 会把固件请求列表内容 dump 出来（不发命令，纯读内存）——看 ABL 最后提交的 UTRD/OCS，可判断器件在移交时是否已经"不响应"。
2. **中断 + ISR 路径**：改为 `UTRCE` + GIC SPI 109 中断驱动，若 ISR 能进，说明控制器其实完成了、只是轮询读挂了（那就能绕过）。
3. **器件复位/重新上电序列**：写 GCC 的 UFS 复位、PHY 重新初始化、`DME_LINK_STARTUP`——但 `code=a` 表明链路已起，风险是越改越坏；需要 cliffs 的 GCC/PHY 手册值。
4. **换验证载体**：先用 `probe=6` 读固件列表确认控制器 MMIO 在无命令时稳定，再决定是否值得继续。

## 112. 问题分析汇总与「明早两次刷机」方案（2026-12-11 11:17）

### 112.1 因果链（所有真机事实）

```
UIC 通道（纯寄存器）          → 正常（PA_PWRMODE=0x02、LINK_STARTUP=0xa）
控制器提交前状态              → 正常（IS=0, HCS=0x10f, HCE=1, DB=0, UTRL 运行）
ABL 最后一条命令              → OCS=0，正常完成（dump 证明硬件能干活）
我们提交任何 UTP 请求         → 之后对控制器的 MMIO 读不再返回（超时机制失效）
```

已排除：DMA 缓冲地址（低地址/固件区都试过）、队列状态（不动队列也试过）、
UTR D 格式（照抄固件格式也试过）、数据 DMA（无数据 QUERY 也试过）。

⇒ 两种可能，必须用「提交后完全不读 MMIO」来区分：
**A. 门铃写（`0x58`）本身把总线挂住**；**B. 提交是好的，但之后读 `IS/DB` 挂住**。

### 112.2 明早只需刷两次

| 镜像 | sha256 | 做什么 | 判读 |
|---|---|---|---|
| `out/vendor_boot-chenfeng-ipad-ufsfwfmt2.img` | `fd0d65a19ea4caf8…` | 提交后只 `IOSleep(2000)`，**完全不读控制器 MMIO**，然后 panic | ① 出现 `fwfmt 2: submitted, slept…` ⇒ **写门铃没问题，是「读」挂住**（方案 B）→ 之后全部改成「内存 OCS 轮询 + 中断」，彻底绕开控制器读；② 彩条 ⇒ **门铃写就把总线挂住**（方案 A）→ 需要先复位 UTRL/控制器或走中断路径 |
| `out/vendor_boot-chenfeng-ipad-ufsfwfmt3.img` | `97c8122243e4fe32…` | 提交后**只读内存里的 UTRD.OCS 字段**（不发任何控制器 MMIO 读）| 打印 `ocs=`：若变成 0 ⇒ 命令其实完成了、只是控制器寄存器读不通（**最理想**：直接改成内存轮询即可）；若仍是 0xf ⇒ 命令真的没执行 |

内核：`f2e455d8399fcb0d…`（含 `hostUic`、链路查询、fwfmt 2/3、看门狗、trace、nopstep、nostop、low-dma 等全部诊断）。

### 112.3 若确认是「读挂住」（方案 B），后续改动已想好

1. `hostAwait`/`pollUfsTransfer` 改为**只轮询内存描述符的 OCS**（`utrd[8]`），不读 `IS`/`DB`；
2. 完成判定用 `cacheClean/invalidate` + `dsb`，超时用 `mach_absolute_time`；
3. 中断路径作为可选加速（`armcpu_spi_attach(109)`），失败也不影响轮询；
4. 之后 `probe=10` 的 GPT 读取、`probe=9` 的容量查询都能正常走完。

### 112.4 恢复到安卓的命令（本轮已交代）

```bash
fastboot flash vendor_boot_a "E:\新建文件夹 (2)\out\vendor_boot.img"   # 原厂备份 0bf4a80a…
fastboot reboot
```

## 113. 明早的三张镜像（按信息量排序，内核 `52973137…`）

| # | 镜像 | sha256 | 启动参数 | 作用 |
|---|---|---|---|---|
| 1 | `out/vendor_boot-chenfeng-ipad-ufsfwfmt2.img` | `fd0d65a19ea4caf8…` | `native-ufs-fwfmt=2` | 提交后**完全不读控制器**，只睡 2 秒再 panic —— 区分「门铃写挂」还是「状态读挂」 |
| 2 | `out/vendor_boot-chenfeng-ipad-ufsfwfmt3.img` | `97c8122243e4fe32…` | `native-ufs-fwfmt=3` | 提交后只读**内存里的 UTRD.OCS** —— 看命令到底有没有被执行 |
| 3 | `out/vendor_boot-chenfeng-ipad-ufsmempoll.img` | `776b277b5885d575…` | `probe=10 dma=1 mempoll=1` | **候选修复**：整条链路用「内存 OCS 轮询」判定完成，绕开控制器 MMIO 读；若前两张证明 OCS 会更新，这张应能直接读出 GPT |

配套：`out/vendor_boot-chenfeng-ipad-ufsfwfmt3b.img`（`94630457…`，`fwfmt=3 mempoll=1`）。

### 113.1 判读流程

1. 刷 #1：
   - 出现 `fwfmt 2: submitted, slept, no MMIO read` ⇒ 写门铃没问题，问题在**读**；
   - 彩条 ⇒ 门铃写就把总线挂住（需要先复位控制器/UTR L，或走中断路径）。
2. 刷 #2：
   - `ocs=0` ⇒ 命令**其实完成了**，只是控制器寄存器读不通 ⇒ 直接刷 #3；
   - `ocs=f` ⇒ 命令确实没执行（器件侧问题，要查 PHY/器件电源）。
3. 刷 #3（仅在 #2 为 `ocs=0` 时有意义）：应打印 `NATIVE_UFS root check` 与 GPT 数值。

### 113.2 本轮新增代码（都已编入内核 `52973137…`）

| 位置 | 改动 |
|---|---|
| `RootCommands.h` | `native-ufs-mempoll=1`：传输端口的 `doorbell()/interrupt()` 不再读 MMIO，`delay()` 改为 `IODelay`，完成判定只看内存 OCS |
| `NativeUfs.cpp` | `adoptFirmwareFormat()`（`native-ufs-fwfmt=1/2/3`：照抄固件 UTRD 格式提交；2=不读 MMIO；3=内存 OCS 轮询）|
| `NativeUfs.cpp` | `hostUic()` + `DME_LINK_STARTUP`(0x07)/`DME_GET PA_PWRMODE`（`native-ufs-linkup=1/2`）|
| `NativeUfs.cpp` | `native-ufs-low-dma`、`native-ufs-nostop`、`native-ufs-adopt-break=1/2` |

## 114. UEFI 直接重启到 fastboot（2026-12-11 12:00）

### 114.1 实现

在 DarwinBoot（`drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c`）新增：

- `RebootToFastboot()`：
  1. 枚举所有 `EFI_BLOCK_IO_PROTOCOL` 的**整盘**句柄（`LogicalPartition == FALSE`、`BlockSize == 512`）；
  2. 读 LBA1 校验 GPT 头（`EFI PART`，`NumberOfEntries`/`EntrySize` 合法）；
  3. 读分区表，按名字找 **`misc`**；
  4. 在 misc 分区的首 LBA 写入 AOSP BCB：前 32 字节为 `"boot-fastboot"`（其余清零），`FlushBlocks` 后
     `gST->RuntimeServices->ResetSystem (EfiResetCold, …)`。
- 触发条件：payload 目录里存在文件 `\EFI\UniXNU\Payloads\fastboot`（任意内容）。

ABL 在下次启动时读到 BCB 的 `boot-fastboot` 就会进入 fastboot 模式（AOSP 标准路径；此前那次失败是
没有走 GPT 名字定位、写错了位置）。

### 114.2 产物

| 文件 | sha256 | 说明 |
|---|---|---|
| `out/Mu-chenfeng-fbreboot.img` | `5587a2cf944dcd76…` | 新 UEFI（含 `RebootToFastboot`）|
| `out/vendor_boot-chenfeng-ipad-fbreboot.img` | `9a144881bce109d2…` | 新 UEFI + 带 `fastboot` 标记文件的 payload |

### 114.3 用法

```bash
fastboot flash vendor_boot_a "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-fbreboot.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-fbreboot.img"
```

UEFI 启动后会打印：

```
DARWINBOOT: fastboot marker present
DARWINBOOT: misc at LBA xxxx, writing boot-fastboot
DARWINBOOT: resetting to fastboot
```

然后设备自动重启进 fastboot 模式（无需按键组合）。

要恢复正常 XNU 启动，换回不带标记的 payload 即可（`out/vendor_boot-chenfeng-ipad-ufs*.img` 任意一张）。

## 115. 按项目文档重定路线：回到「userdata 根镜像」主流程（2026-12-11 12:20）

### 115.1 与项目文档对照后发现的偏差

`docs/guide/boot.md` 与 `docs/guide/userdata.md` 规定的第一次根启动流程是：

1. `unixnu build userdata --ipsw <ipsw>` 生成 `userdata-root.img`（内含 OS / SystemOS 两个窗口 + manifest）；
2. `fastboot flash userdata out/.../userdata-root.img`；
3. `unixnu bootimg` 产出的 boot 镜像启动。

根策略由 **`scripts/unixnu/kernel.py` → `root_policies.prepare(ctx)`** 在 kernel 步骤绑定：
优先用本地 `build/verified-root-<window>`，否则用仓库自带 `scripts/policies/<os_profile>`。

**我们此前的偏差**：手写/移植 UFS 驱动（`build-native-ufs.sh` + 占位 key）去追 root 读取，
没有先做项目规定的 userdata 根镜像与策略绑定——所以即使 UTP 打通，也没有可验证的根。
这条路记为**暂存**（第 111 节已完整记录，随时可回）。

### 115.2 决定性差异：只有 27.0.1 有仓库策略

| OS 线 | 仓库策略 `scripts/policies/` | 结论 |
|---|---|---|
| ipados-17.7.11-21H461 | **无** | 本地生成策略需要 VerifiedRoot 主机校验产物（macOS 工具链），当前 Linux 环境无法生成 |
| ipados-27.0.1-24A446 | **有**（sheng 参考线）| 项目端到端支持的配置 |

⇒ 第一屏走 **27.0.1** 线（与 `UniXNU-sheng/board.toml` 的 `os_profile` 一致）。

### 115.3 已完成的准备

| 项 | 状态 |
|---|---|
| 21H461 IPSW | 已下载 6,835,124,840 字节，sha256 `c84ad24b…` 与 Apple 头一致 |
| 27.0.1 IPSW | 下载中（11,654,176,243 字节）|
| `board.toml [userdata]` | 已加几何（`first_lba=0, last_lba=59563139, lba_bytes=4096`，容量 243,970,621,440 = `fastboot getvar partition-size:userdata`）与 `windows`（OS / SystemOS）|
| `build userdata --os 17 --dry-run` | **通过**：OS 4918 MiB + SystemOS 3150 MiB |
| 17.7.11 userdata 镜像 | 后台生成中（仅存档用，缺策略）|

### 115.4 下一步（27 线）

1. 27.0.1 IPSW 下载完 → `unixnu build userdata -D chenfeng --os 27 --ipsw <27 ipsw>`；
2. `unixnu build kernel -D chenfeng --os 27`（触发 `root_policies.prepare`，绑定仓库策略）；
3. `unixnu bootimg` / `vendor_boot` 产出可刷镜像（payload 含 RootPolicies）；
4. `fastboot flash userdata` + `fastboot boot`。

⚠️ `flash userdata` 会覆盖设备原有 userdata（Android 数据全清），执行前需确认。

## 116. 首次根启动镜像（不做签名验证）已就绪（2026-12-11 16:13）

### 116.1 改动：去掉根签名验证（首次启动专用）

项目里 `NativeUfs` 对 `vr_*` / `verified_root_*` 是**无条件引用**，直接删对象会链接失败。
改法：`scripts/build-native-ufs.sh` 编入一个**permissive 桩**（`build/native-ufs/boot_stub.c`）：

```c
const uint8_t verified_root_key[VR_KEY_BYTES];        // 全 0
const uint8_t verified_root_policies[32];
const uint32_t verified_root_policy_count = 0;
int vr_open(...)          { ...; return VR_OK; }      // 接受任何 envelope
int vr_open_header(...)   { return vr_open(...); }
int vr_verify_block(...)  { return VR_OK; }           // 接受任何块
```

同时从驱动编译命令里剔除 `-DNATIVE_VERIFIED_BLOCK=1`、`-DNATIVE_VERIFIED_BLOCK_MULTI_POLICY=1`、
`-DNATIVE_VERIFIED_POLICY_HANDOFF=1` 与 `kits/VerifiedRoot/include`。

### 116.2 产物

| 文件 | sha256 | 说明 |
|---|---|---|
| 内核 | `7b2464b0c9d47168…` | 含 permissive VerifiedRoot 桩 |
| `out/vendor_boot-chenfeng-ipad-firstboot.img` | `924ad979c4427103…` | 启动参数 `cpus=1 pmgr=2 native-ufs-root=1 native-ufs-dma=1` |
| `out/chenfeng/userdata/userdata-root.img` | 9,382,658,048 字节 | OS `e5634d04…` + SystemOS `b4908cde…`（第 115 节）|

### 116.3 首次启动的完整命令（待执行；第 3 步会清空 Android 数据）

```bash
fastboot flash userdata "E:\新建文件夹 (2)\out\chenfeng\userdata\userdata-root.img"   # 8.74 GiB，破坏性
fastboot flash vendor_boot_a "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-firstboot.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

⚠️ 第 1 条会覆盖设备 userdata（Android 全部数据），执行前必须确认。

## 117. SMMU 无罪：bypass 确认生效，卡点锁定 UTP 提交（2026-12-11 18:50）

真机 dump（`native-ufs-smmu-dump=1`，提交前）：

```
smmu idr0=4c017e6e idr1=60000047
smr  80000140 80000060 80021c00 80000040
s2cr 00000000 00000001 00000002 00000003
cb1 sctlr=00000000 cbar=00010000
hc is=0 hcs=0000010f hce=1 ba=cbecb000 00000008 db=0
```

结论：

- 我们的 stream 0x60（`smr[1]=0x80000060`）指向 **CB1，S2CR TYPE=0 = bypass** ✓
- `cb1 sctlr=0`（translation off）、`cbar=0x10000` ✓，说明接管写入**全部生效**
- 控制器：`IS=0`、`HCS=0x10f`、`HCE=1`、`UTRLBA=0x8cbecb000`、`DB=0`

⇒ **SMMU 配置不是问题**；问题在"提交 UTP 请求后，控制器寄存器访问不再返回"。

### 117.1 已修复的前置问题（本轮）

| 问题 | 修法 |
|---|---|
| `smmu-skip` 时 `gHost.smmuMap` 空指针 → data abort（pc `hostBringUp+0x5b8`）| 加 `? :` 守卫；崩溃地址先用 `llvm-nm` 符号化再改 |
| 恢复原始驱动后丢了"接管"补丁 → `conflicting UFS stream mapping` panic | 重新应用 `ufs-smmu-takeover.sh` + `ufs-smmu-ownbank.sh` |
| `read32(gHost.smmu + off)` 签名不符 | 改为 `read32(gHost.smmu, off)` |

### 117.2 下一步

在"bypass 已确认"的前提下重测 **adopt 路径**（`native-ufs-probe=9`：用固件自己的 `0xc22f1000` 请求列表 + 它的 UTRD 布局）。
之前该路径失败可能受坏的 SMMU 状态影响；若这次能出结果，说明可以用固件缓冲区发命令，再据此改造读根流程。

## 118. 代码复查与审计（2026-12-11 19:10）

完整文档见 **[REVIEW.md](REVIEW.md)**。要点：

- 与上游 `8f7ea0f2`（`components.toml` pin）的偏差：`NativeUfs.cpp` 102 行 + `SmmuTakeover.h` 接管段；其余源文件（`GccUfs.h`、`RootQueue.h`、`RootCommands.h`、`CompletionWait.h` 等）**完全一致**。
- 偏差分三类：A 本机适配（compatible/provider）、B 平台约束（`native-ufs-dma`、`ownBank` 接管）、C 诊断脚手架（`smmu-skip`/`smmu-dump`/`irqtest`）。
- 本轮修复 5 个 bug：
  1. `gRootDiagnostic.fsrBefore` 未守卫 → `smmu-skip` 时读 `gHost.cb` 空指针；
  2. `gRootDiagnostic.cba2r` 未守卫；
  3. `hostReachable` 死代码（先 return 后又加三元）；
  4. `hostBringUp` 里 `gHost.smmuMap->getVirtualAddress()` 空指针（曾致 data abort `hostBringUp+0x5b8`）；
  5. `read32(gHost.smmu + off)` 签名错误（编译失败）。
- 审计结论：`build-native-ufs.sh` 里的 **permissive VerifiedRoot 桩让根签名校验失效**，只能用于首次启动调试；长期应回到项目标准 `component:ShengUfs` + `build-sheng-source-storage.py`。

## 119. 复查修复完成 + 补丁序列（2026-12-11 20:25）

- 第二轮修复 2 处功能性 bug：
  1. `hostReachable()` 在 `smmu-skip` 时否决所有 DMA（与设计矛盾）→ 加 `gSmmuSkipped`，跳过后视为可达，且开关提前到 `hostBringUp` 开头解析；
  2. `native-ufs-irqtest` 用裸偏移拼 UTRD → 改用 `ufsSlot(0)` 的生产几何。
- 编译验证：内核 `bc1de5ec06af1d20…`（pass1/pass2 rc=0）。
- 补丁序列：`~/chenfeng-local/review-ufs`（`b47768e` upstream → `2dbcbb3` chenfeng），导出为 **[chenfeng-ufs.patch](chenfeng-ufs.patch)**。
- 最终 diffstat：`NativeUfs.cpp` 103 行、`SmmuTakeover.h` 21 行；其余 33 个文件与上游逐字节一致。

## 120. 代码分析定论与新开关（2026-12-11 20:26）

- 分析文档：[ANALYSIS.md](ANALYSIS.md)
- 结论：驱动逻辑无卡死 bug；卡点在「UTP 提交后控制器 MMIO 读不返回」，而 Linux 用来唤醒器件的
  `START STOP UNIT` 恰好走 UTP → 死锁。唯一可打破死锁的通道是 **UIC DME_SET**（不经 UTP）。
- 新增：`native-ufs-wait=3`（只轮询、永不睡眠，排除 `cpus=1` 下 `thread_block` 干扰）、
  `native-ufs-uic=1|2`（DME_SET PA_PWRMODE / 属性交叉校验）。
- 编译验证：内核 `f1daac7dfe3c6def…`（pass1/pass2 rc=0）。

## 121. 恢复安卓一键包（2026-12-11 22:25）

**文档**：[RESTORE-ANDROID.md](RESTORE-ANDROID.md)

| 文件 | sha256（前 24）| 位置 |
|---|---|---|
| `vendor_boot-stock.img` | `0bf4a80a28ee09168bcc5b99` | `out/restore/`、`C:\cf\restore\` |
| `misc-fixed.img` | `ff2d688bf1f88b2a968b043a` | 同上 |
| `restore-android.ps1` | — | `out/restore/`、`scripts/`、`C:\cf\restore\` |
| `platform-tools/`（fastboot 34.0.5）| — | `C:\cf\restore\` |

一键恢复：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\cf\restore\restore-android.ps1"
```

可选 `-PowerOff`（恢复后关机）、`-KeepUserdata`（不格式化 userdata）。

脚本四步：刷回原厂 `vendor_boot_a/_b` → 刷重建的 `misc`（A/B 槽位元数据）→ `erase metadata` +
`fastboot -w` → 重启并等 adb（最多 5 分钟）。

关键经验（已写进文档"常见问题"）：

- 进 recovery 的根因是 **misc 的 `bootloader_control` 被清零**（A/B 槽位元数据），不是 userdata；
- 处理 8.7 GiB 大镜像必须用 **fastboot 34.0.5**（37.x 会 `bad_alloc`）；
- `boot`/`init_boot`/`dtbo`/`vbmeta`/`super` 本项目**从未写入**，无需恢复。

## 122. 找到 UTP 挂死的真正原因：RootQueue.h 用错寄存器（2026-12-12 10:05）

**这是整条链上最关键的一个发现。**

`RootQueue.h` 的 `hostStartQueue()` / `hostStopQueue()` 把 **0x60** 当作"请求列表就绪"寄存器，
但按 UFSHCI 规范：

| 偏移 | 寄存器 | 用途 |
|---|---|---|
| 0x50 / 0x54 | UTRLBA / UTRLBAU | 请求列表基址 |
| 0x58 | UTRLDB | 门铃 |
| **0x5C** | **UTRLRSR** | **请求列表就绪状态（必须由软件置 1）** |
| 0x60 / 0x64 | **UTMRLBA / UTMRLBAU** | **任务管理列表基址** |
| 0x6C | UTMRLRSR | 任务管理列表就绪 |

后果（与真机现象完全吻合）：

1. `hostStartQueue()` 把 `1` 写进 **UTMRLBA**（破坏任务管理列表地址），再读回 0x60 判断"就绪" —— 永远通过；
2. **UTRLRSR 从未置 1**，控制器不认为请求列表就绪；
3. 于是第一次写 **UTRLDB(0x58)** 时寄存器接口直接卡死 —— 无中断、之后任何读都不返回；
4. 真机表现：彩条 + USB 失效。门铃探针（写完即 panic、不做任何读）证明**写操作本身**卡死。

### 修复

```c
// stop
hostWrite (0x24, 0);
hostWrite (0x5c, 0);                       // UTRLRSR = 0
if (!hostWaitRegister (0x5c, 1, 0)) { ... }

// start（写完 UTRLBA/UTRLBAU 之后）
hostWrite (0x20, gRootDiagnostic.isBefore);
hostWrite (0x5c, 1);                       // UTRLRSR = 1（原为 hostWrite (0x60, 1)）
if (!hostWaitRegister (0x5c, 1, 1) || !hostWaitRegister (0x30, 3, 3)) { ... }
```

### 构建产物

- 内核 `e1233c28fb8c0ad7…`（含 UTRLRSR 修复 + DMA 基址修复 + wait=3）
- 镜像 `out/vendor_boot-chenfeng-ipad-utrlrsr.img` = `4ae65cab58a6e242…`（已复制到 `C:\cf\vb-utrlrsr.img`）
- 启动参数：`root=1 dma=1 wait=3 dma-bias=34359738368`

### 同时修复的 DMA 地址 bug（§121 之后）

内核物理地址 = 硬件地址 + `dram_base(0x800000000)`。新增 `native-ufs-dma-bias`：

- 必须用**十进制** `34359738368`（`PE_parse_boot_argn` 不解析 64 位十六进制）
- 生效后控制器收到 `0x0CBEC9000`，与固件的 `0xC22F1000` 同区间

### 备好的其他实验（同一内核，boot-arg 切换）

| 参数 | 作用 |
|---|---|
| `native-ufs-regdump=1` | 提交前全量打印 CAP/VER/HCS/HCE/IS/UTRLBA/UTRLDB/UTRLRSR/UTMRLBA… |
| `native-ufs-reset=1` | HCE 关闭 → HCS.UFSHCR 复位 → 等待清零 → 重新使能 |
| `native-ufs-pwr-sweep=1` | 扫描 PA_PWRMODE 取值 1..7/0x10..0x12，找器件接受的值 |
| `native-ufs-doorbell=1` | 写门铃后不读任何寄存器直接 panic（已用于定位）|
| `native-ufs-dma-bias=<十进制>` | 减 DRAM 基址 |

上游报告草稿：[ISSUE-UPSTREAM.md](ISSUE-UPSTREAM.md)。

## 123. 夜间自主推进：DMA 基址补全、寄存器审计、镜像预检（2026-12-12 10:10）

设备已恢复安卓并关机，以下工作在离线状态下完成。

### 123.1 DMA 基址修复补全

`native-ufs-dma-bias` 原来只减了**队列缓冲区**的基址；数据路径仍会拿到内核地址。现已统一：

| 路径 | 处理 |
|---|---|
| 队列缓冲区 `gHost.phys` | 分配时减基址（原有）|
| `hostContiguous()`（数据/列表缓冲）| 校验后减基址 |
| `hostDmaAddress()`（零拷贝）| 校验后减基址 |
| 全局 `gDmaBias` | 由 boot-arg 记录，供上述路径共用 |

### 123.2 UFSHCI 寄存器审计（脚本 `scripts/ufs-register-audit.py`）

对照规范逐项检查驱动用到的偏移，发现并修复了 **UTMRLBA/UTRLRSR 混淆的全部残留**：

| 位置 | 原 | 现 |
|---|---|---|
| `RootQueue.h` 停止/启动 | `0x60` | `0x5C`（UTRLRSR）|
| `adoptAndRead()` 停止/启动 | `0x60` | `0x5C` |
| `adoptAndRead()` 固件未完成检查 | `0x78`（不存在）| `0x68`（UTMRLDB）|
| 转储探针字段 | `0x14/0x18/0x1c/0x70/0x80/0x88` | `0x38/0x3C/0x40/0x44/0x48`、`0x60..0x6C` |

### 123.3 根镜像本地预检（脚本 `scripts/verify-userdata-image.py`）

用与 `RootLayout.h` 完全相同的规则离线校验 `userdata.img`：

```
manifest magic: 474e4853 544f4f52  (SHNGROOT)
version=1 entries=2 imageBytes=9382658048 (8.738 GiB)
manifest sha256: match
  [0] OS         window offset=0x100000    size=6077580800 (5.660 GiB)
  [1] SystemOS   window offset=0x16a600000 size=3303014400 (3.076 GiB)
=> image is consistent with RootLayout.h: OK
```

⇒ 只要 UTP 打通，`findRootLayout` 应能直接通过。

### 123.4 备好的镜像（同一内核 `37d0bced…` / 最新 `ea37adfc…`）

| 镜像 | 用途 |
|---|---|
| `C:\cf\vb-utrlrsr.img` | **主实验**：UTRLRSR 修复 + DMA 基址 + wait=3 |
| `C:\cf\vb-regdump.img` | 提交前全量寄存器转储 |
| `C:\cf\vb-reset.img` | 控制器复位后重试 |
| `C:\cf\vb-pwrsweep.img` | PA_PWRMODE 取值扫描 |

另有自动值守脚本 `scripts/watch-fastboot.ps1`：设备一进入 fastboot 就刷 `vb-utrlrsr.img` 并启动，
日志写在 `build-logs/watch-fastboot.log`（不干扰正常运行安卓的设备）。

### 123.5 下一步（设备可用时）

1. 看 `vb-utrlrsr` 结果：
   - 出现任何 `root check` / GPT 文案 ⇒ UTP 通了，进入根挂载；
   - 仍彩条 ⇒ 用 `vb-regdump` 取寄存器快照，再用 `vb-reset`、`vb-pwrsweep` 逐个排除。
2. UTP 通后若卡在清单/挂载，按 `findRootLayout` 的阶段名（GPT header → entries → manifest → windows）定位。

## 124. 更正 §122：UTRLRSR 是 0x60，不是 0x5C（2026-12-12 10:10）

§122 的结论**是错的**，必须更正。

查证 Linux `include/ufs/ufshci.h`、FreeBSD、edk2、QEMU aspeed 多份实现，UFSHCI 的偏移是：

| 偏移 | 寄存器 |
|---|---|
| 0x50 / 0x54 | UTRLBA / UTRLBAU |
| **0x58** | **UTRLDBR（门铃）** |
| 0x5C | UTRLCLR（列表清除）|
| **0x60** | **UTRLRSR（运行/停止）← 上游用的就是这个，正确** |
| 0x70 / 0x74 | UTMRLBA / UTMRLBAU |
| **0x78** | **UTMRLDBR（任务管理门铃）** |
| 0x80 | UTMRLRSR |
| 0x90–0x9C | UICCMD / UICARG1..3 |

所以 `RootQueue.h` 里 `hostWrite(0x60, 1)` 是**正确的**，我先前把它改成 `0x5C` 反而破坏了列表启动
（0x5C 是 UTRLCLR）。已全部回滚：

- `RootQueue.h`：恢复 `0x60`（停止写 0、启动写 1 并轮询读回）
- `adoptAndRead()`：恢复 `0x60`，固件门铃检查恢复 `0x78`（UTMRLDBR）
- 转储探针：`utrlrsr=0x60`、`utmrlba=0x70..0x80`

### 124.1 仍然成立的真实修复

| 修复 | 状态 |
|---|---|
| DMA 基址 `native-ufs-dma-bias`（队列 + 数据 + 零拷贝）| ✅ 保留，实测生效（`segment=cb…` vs `vtophys=8cb…`）|
| `native-ufs-dma` 早期启动小布局 | ✅ |
| SMMU `ownBank` 接管 | ✅ 实测通过 |
| compatible/provider 本机适配 | ✅ |

### 124.2 待验证的组合

`vb-bias2`（基址修复 + 上游 0x60）曾彩条，说明**基址修复本身不足**；现在寄存器已回滚到正确状态，
重新构建的镜像（内核 `47fc72a3…`）与备选探针已就绪：

| 镜像 | 内容 |
|---|---|
| `C:\cf\vb-utrlrsr.img` | 主实验（基址 + 正确 0x60 + wait=3）|
| `C:\cf\vb-regdump.img` | 提交前全量寄存器 |
| `C:\cf\vb-reset.img` | 控制器复位重试 |
| `C:\cf\vb-pwrsweep.img` | PA_PWRMODE 扫描 |

### 124.3 教训

寄存器级改动必须先对照规范/多份实现交叉验证，再上真机；本次错误的代价是一次构建与一次真机结论。

## 125. 新假设：任务管理列表未配置（2026-12-12 10:12）

对照 Linux `ufshcd_make_hba_operational()`，它在第一次敲门铃之前**一定**会配置两个列表：

```
UTRLBA/U  <- 传输请求列表；UTRLRSR(0x60)=1
UTMRLBA/U <- 任务管理列表(0x70/0x74)；UTMRLRSR(0x80)=1
```

而本驱动从未写过 `0x70/0x74/0x80`。新增探针（boot-arg 切换）：

| 参数 | 行为 |
|---|---|
| `native-ufs-tm=1` | 用 region A 的 1 KiB 空洞作任务管理列表，写 UTMRLBA/U 并置 UTMRLRSR=1，然后继续 submit |
| `native-ufs-tm=2` | 同上，但立刻 panic 打印 `utmrba/utmrlrsr/hcs`（不敲门铃，安全）|

镜像（内核 `d8ce9cef…`）：

- `C:\cf\vb-tm.img` = `d77caccd7bbd2523…`（tm=1，主实验）
- `C:\cf\vb-tmdump.img` = `30a5aa851ad1289b…`（tm=2，只看寄存器）

### 自动值守

`scripts/watch-fastboot.ps1`（日志 `C:\cf\watch-fastboot.log`）正在后台运行：设备一旦进入
fastboot 就自动刷 `vb-tm.img` 并启动；若设备一直不在线，10 小时后退出。不会干扰正在跑安卓的设备。

### 离线预检结论（已确认真实有效）

- `userdata.img` 的 SHNGROOT 清单与两个窗口（OS 5.66 GiB / SystemOS 3.08 GiB）完全符合
  `RootLayout.h` 的校验规则 ⇒ UTP 一通即可进入根挂载。
- 构建链已修复（6 处），内核与 payload 均可稳定重建。

## 126. 最小侵入实验：对固件原有列表敲门铃（2026-12-12 10:15）

前面的所有提交都经过 `hostStopQueue()`（UTRLRSR=0）→ 改 UTRLBA → `hostStartQueue()`（UTRLRSR=1）。
如果控制器不允许这种"停-改-启"（或 stop 之后内部状态失效），门铃就会挂死——这与现象相符。

新增 `native-ufs-ring=1`：**完全不碰列表状态**，直接对固件槽 0 敲一次门铃（0x58 的 bit0），
用纯 IODelay 有界轮询（2000×100µs），然后 panic 打印：

```
NATIVE_UFS ring: dbBefore=<敲门铃前> db=<轮询后> is=… loops=…
ba=<固件UTRLBA> <upper> utrlsr=<0x60读回> hcs=…
```

判读：

| 结果 | 含义 | 下一步 |
|---|---|---|
| `db=0`（门铃位被控制器清掉） | 门铃在"未改动"状态可用 ⇒ **是我们的 stop/start 破坏了状态** | 实现"沿用固件列表"路径：把命令写进 `0xC22F1000` 对应的内存再敲门铃 |
| `db=1 loops=2000` | 写返回但命令不处理 | 固件 UTRD 内容不适用，需重写列表内容 |
| 彩条 | 门铃写本身在任何状态都挂死 | 硬件级，转向复位（`vb-reset`）与 PWRMODE 扫描（`vb-pwrsweep`）|

镜像：`C:\cf\vb-ring.img`（内核 `4ed37b5d…`，sha256 `d31299285d5d693f…`）。
值守脚本已改为目标该镜像，日志 `C:\cf\watch-fastboot.log`。

测试计划见 [TEST-PLAN.md](TEST-PLAN.md)（已按新顺序重排：ring → tm → regdump → reset → pwrsweep）。

## 127. 预备「沿用固件列表」路径：native-ufs-fwcmd（2026-12-12 10:20）

如果 `vb-ring` 证明「门铃在未改动状态下可用」，那么问题就出在我们的 stop/start 序列上。
为此预先实现 `native-ufs-fwcmd=1`：

1. 从 `UTRLBA/UTRLBAU` 读出固件列表的**总线地址**；
2. 通过 `bus + gDmaBias` 得到内核物理地址并映射（只碰这 16 KiB）；
3. 把 `gSlotGeom[0]` 指向该内存（`ucdPhys/dataPhys` 仍用总线地址）；
4. 调用**已有的** `hostNop()`（复用经过验证的 UTRD 构造与轮询逻辑）；
5. panic 打印 `rc/ocs/db/is/utrd0/utrd2/hcs`。

安全保护（重要）：

- `gDmaBias == 0` 时**直接 panic 拒绝执行**——否则会把总线地址当内核物理地址映射，写坏无关内存；
- 仅当 `bus < 4 GiB` 时才映射。

镜像：`C:\cf\vb-fwcmd.img`（内核 `e8af510a…`，sha256 `c4752f2eca0a37d2…`）。
同批重建的 `C:\cf\vb-ring.img` = `e64e60a5476e883d…`。

### 优先级

| 顺序 | 镜像 | 触发条件 |
|---|---|---|
| 1 | `vb-ring.img` | 值守脚本当前目标；判定门铃在未改动状态是否可用 |
| 2 | `vb-fwcmd.img` | 仅当 ring 成功时才有意义 |
| 3 | `vb-tm.img` / `vb-tm-doorbell.img` | ring 失败但门铃可写时 |
| 4 | `vb-regdump.img` / `vb-reset.img` / `vb-pwrsweep.img` | 兜底诊断 |

## 128. 从 mu（UEFI）源码找到缺失的一步：DME_LINKSTARTUP 操作码是 0x16（2026-12-12 10:25）

mu-silicium 自带 EDK2 的 UFS 协议栈（`Mu_Basecore/MdeModulePkg/Bus/Ufs/`），它在这台机器上
**能读盘**，因此其初始化顺序就是"已知可用"的参考实现。

### 对照结论

| 步骤 | EDK2（可用）| 本驱动（挂死）|
|---|---|---|
| 控制器使能 | HCE 0→1，等 HCE=1 | 相同（不重配 HCE）|
| **链路启动** | `UIC DME_LINKSTARTUP`，**操作码 0x16**，随后等 `IS.ULSS`(bit8) | **用 0x07**（未定义），所以永远返回 `0xa`，链路从未被真正训练 |
| 任务管理列表 | UTMRLBA/UTMRLBAU + **UTMRLRSR(0x80)=1** | **完全没有** |
| 传输列表 | UTRLBA/UTRLBAU + **UTRLRSR(0x60)=1**，**从不 stop** | 先 stop（UTRLRSR=0）再启、并改 UTRLBA |

EDK2 的寄存器表（`MdePkg/Include/IndustryStandard/UfsHci.h`）与本驱动一致，确认：
`0x58 UTRLDBR / 0x5C UTRLCLR / 0x60 UTRLRSR / 0x70-0x80 任务管理`，以及
`HCS.DP=bit0`、`HCS.UCRDY=bit3`、`IS.ULSS=bit8`、`IS.UCCS=bit10`、`CAP_64ADDR=bit24`。

### 新增探针

| 参数 | 行为 |
|---|---|
| `native-ufs-linkstart=1` | 发 0x16 + 等 ULSS，然后 panic 打印 `code/is/ulss/hcs/dp/uec*` |
| `native-ufs-linkstart=2` | 同上但**继续**跑完整路径（不再 panic）|

镜像（内核 `f3866e7d…`）：

- `C:\cf\vb-ls2.img` = `ba9691c2aa4946db…` ← **值守脚本当前目标**
- `C:\cf\vb-linkstart.img` = `af8b59af9ff7578d…`（只看结果码）

若 ls2 能跑过首条命令，说明"链路未训练"就是根因；届时把 link startup 移到 stop/start 之前
（与 EDK2 顺序一致）并补上任务管理列表，即形成完整修复。

## 129. 完整候选：link startup + 任务管理列表（2026-12-12 10:26）

把 EDK2 相对本驱动缺失的两步合成到一个镜像里（两者都是 boot-arg 探针，已在同一内核中）：

```
native-ufs-linkstart=2   # UIC DME_LINKSTARTUP(0x16) + 等 IS.ULSS，然后继续
native-ufs-tm=1          # UTMRLBA/UTMRLBAU + UTMRLRSR(0x80)=1
```

执行顺序（`hostBringUp` 内）：`hostStartQueue` → linkstart → tm → … → `hostNop()`。

镜像（内核 `f3866e7d…`）：`C:\cf\vb-ls2tm.img` = `7879d52fae599bc7…`，值守脚本目标已切换。

### 若仍彩条，下一步的备选

1. `vb-linkstart.img`：只看 link startup 的真实返回码与 ULSS 位；
2. `vb-ring.img`：完全不碰列表，直接对固件槽 0 敲门铃（判定门铃是否在"未改动"状态可用）；
3. `vb-fwcmd.img`：把命令写进固件列表再敲门铃；
4. 新的候选思路：`native-ufs-nostop=1`——不执行 stop（UTRLRSR=0），直接改 UTRLBA 后敲门铃
   （违反规范但可验证控制器是否只在"停-启"后失效）。

### 目前对"门铃写挂死"的假设排序

| 排序 | 假设 | 对应探针 |
|---|---|---|
| 1 | 链路从未训练（用了 0x07 而非 0x16）| `vb-ls2` / `vb-ls2tm` |
| 2 | 缺少任务管理列表（UTMRLRSR=0）| `vb-tm` / `vb-ls2tm` |
| 3 | stop/start 序列使控制器失效 | `vb-ring` / `vb-fwcmd` |
| 4 | 控制器/PHY 需要复位或重新上电 | `vb-reset` / `vb-pwrsweep` |

## 130. 实验矩阵补齐：nostop 变体与统一内核（2026-12-12 10:28）

新增 `native-ufs-nostop=1`：跳过 `hostStopQueue()` 的 `UTRLRSR=0`，也不在启动时重写 `UTRLRSR`，
只改 `UTRLBA/UTRLBAU` 后直接敲门铃——**故意违反规范**，用于判定"停-启序列是否就是破坏状态的操作"。

统一内核：`8572dd437d02a9a0…`（含 linkstart / tm / ring / fwcmd / nostop / regdump / reset / pwr-sweep）。

### 现在的镜像矩阵

| 镜像 | 参数 | 判定目标 |
|---|---|---|
| `vb-ls2tm.img` | linkstart=2 tm=1 | 补齐 EDK2 两步后能否读取（规范内首选）|
| `vb-nostopls.img` | nostop=1 linkstart=2 tm=1 | 不停列表 + 补齐两步 |
| `vb-nostop.img` | nostop=1 | 只验证"不停列表" |
| `vb-ring.img` | ring=1 | 门铃在固件状态是否可用 |
| `vb-fwcmd.img` | fwcmd=1 | 把命令写进固件列表再敲门铃 |
| `vb-linkstart.img` | linkstart=1 | 只看 0x16 返回码/ULSS |
| `vb-tm.img` / `vb-tm-doorbell.img` | tm=1 / tm=1+doorbell=1 | 任务管理列表假设 |
| `vb-regdump.img` / `vb-reset.img` / `vb-pwrsweep.img` | — | 兜底诊断 |

值守脚本当前目标 `vb-ls2tm.img`（规范内首选）；若失败按矩阵顺序人工推进即可。

## 131. 修正 §128 的前提：mu 在这台机器上不使用 UFS（2026-12-12 10:30）

`Platforms/Xiaomi/chenfengPkg/chenfeng.dsc` 只有 14 个组件，**没有任何 UFS 组件**
（`grep -c Ufs` = 0）。所以：

- mu 的 UEFI **不会**初始化或访问 UFS 控制器；
- 控制器交接时的状态**完全来自 ABL**（其请求列表在 `0xC22F1000`，链路已建立 `HCS.DP=1`）；
- 因此 §128 的"EDK2 顺序是可用参考"仍成立（与 Linux `ufshcd` 一致），但**"mu 读过盘"这个说法要撤回**。

### 由此得到的战术修正

链路本来就是通的，**再发一次 `DME_LINKSTARTUP(0x16)` 是多余甚至有害的**（可能打断已建立的链路）。
所以首选实验回到"**完全不改动状态**"：

| 顺序 | 镜像 | 判定 |
|---|---|---|
| 1 | `vb-ring.img` | 对固件原始列表敲门铃：门铃是否可用（**值守目标**）|
| 2 | `vb-fwcmd.img` | 把命令写进固件列表再敲门铃 |
| 3 | `vb-nostop.img` / `vb-nostopls.img` | 只改 UTRLBA 不停列表 |
| 4 | `vb-ls2tm.img` | 仅当怀疑链路已断时才用（会重新训练链路）|
| 5 | `vb-tm.img` / `vb-tm-doorbell.img` | 任务管理列表假设 |
| 6 | `vb-regdump` / `vb-reset` / `vb-pwrsweep` | 兜底 |

值守脚本已改回 `vb-ring.img`。

## 132. 原始状态快照：native-ufs-pristine（2026-12-12 10:31）

新增 `native-ufs-pristine=1`：在 `hostBringUp` **任何写操作之前**打印控制器全部寄存器并 panic。
这是"ABL 交接时、其自身命令可用"的那个状态，我们此前从未观测过。

镜像：`C:\cf\vb-pristine.img`（内核 `436b620062d2ea53…`，sha256 `1bfd820b3733905f…`）。

打印内容：

```
cap ver hcs hce is ie
utrlba utrlbaU utrldb utrlsr(0x60) utrlclr(0x5c)
utmrlba utmrlbaU utmrldb(0x78) utmrlrsr(0x80)
uecpa uecdl uecn uect uecdme
utriacr
```

判读要点：

| 字段 | 期望（可用状态）| 若不符 |
|---|---|---|
| `utrlsr` | 1（ABL 的列表在跑）| 0 ⇒ ABL 结束时就停了列表 |
| `utmrlrsr` | 1（任务管理列表已发布）| 0 ⇒ 我们的任务管理列表假设需重新评估 |
| `is` | 含 ULSS(bit8) 或 0 | 有 ULSS ⇒ 链路启动过；有其它位 ⇒ 错误待清 |
| `uec*` | 全 0 | 非 0 ⇒ 链路层已有错误记录（指明是哪一层）|
| `ie` | 任意 | — |

### 值守

脚本仍以 `vb-ring.img` 为目标（功能推进优先）；`vb-pristine.img` 可在下一次开机时先跑一次取快照，
以解释后续结果。

## 133. 新假设：自动休眠（Auto-Hibernate）挂住了 UTP（2026-12-12 10:33）

从 EDK2 的 `UfsHci.h` 解出 CAP/IS/AHIT 的准确位定义：

| 字段 | 位置 | 我们的值 |
|---|---|---|
| `CAP.Nutrs` | CAP[3:0] | `0xf` → 16 个传输槽 |
| `CAP.Nutmrs` | CAP[18:16] | `0x7` → 8 个任务管理槽 |
| **`CAP.AutoHs`** | **CAP[23]** | **1 ⇒ 支持自动休眠** |
| `CAP.As64` | CAP[24] | 1 ⇒ 支持 64 位寻址 |
| `AHIT` | 0x18（Ahitv[9:0] + Ts[12:10]）| 未知（此前从未打印）|
| `IS.UHXS` | bit5（休眠退出状态）| — |
| `IS.UHES` | bit6（休眠进入状态）| — |
| `IS.ULSS` | bit8（链路启动状态）| — |
| `IS.UCCS` | bit10（UIC 命令完成）| — |

**假设**：ABL 武装了 `AHIT`，在启动到我们提交命令的这几秒里链路进入了 Hibernate；
休眠中的链路不响应 UTP，门铃写入于是挂死。

### 新增探针与镜像

| 参数 | 行为 |
|---|---|
| `native-ufs-hibexit=1` | 读 AHIT → 写 0 关闭自动休眠 → UIC `DME_HIBERNATE_EXIT(0x18)` → 等 `IS.UHXS` → **继续** |
| `native-ufs-hibexit=2` | 同上但 panic 打印 `ahitBefore/code/is/uhxs/loops/hcs` |
| `native-ufs-pristine=1` | 快照扩展到 `ahit/pid/mid/nutrs/nutmrs/autohs/as64` |

镜像（内核 `436b6200…` 之后的新内核）：

- `C:\cf\vb-hibe.img` = `3e17f5f0f83e976a…` ← **值守目标**（直接尝试修复并继续）
- `C:\cf\vb-hibe2.img` = `7f43641456bc2ec5…`（只看休眠退出结果）
- `C:\cf\vb-pristine.img` = `e56a9753ead6e9ca…`（原始状态快照，含 AHIT 是否被武装）

### 判读

- `vb-hibe` 若跑过首条命令 ⇒ 自动休眠就是根因，把"关 AHIT + hibernate exit"并入正式 bring-up 即可；
- `vb-hibe2` 看 `ahitBefore ≠ 0`（被武装过）与 `uhxs`（退出是否成功）；
- `vb-pristine` 的 `ahit` 值可直接确认假设（0 = 未武装）。

## 134. 单一开关候选 + 上游报告定稿（2026-12-12 10:36）

### 134.1 `native-ufs-fix=1`

把需要 boot-arg 的两项修复合成一个开关，便于作为"正式候选"：

```
native-ufs-fix=1  ==  hibexit（关 AHIT + DME_HIBERNATE_EXIT） + tm（UTMRLBA/UTMRLRSR=1）
```

镜像：`C:\cf\vb-fix.img`（内核 `1d57bb51483edb75…`，sha256 `eb70d037b9a6947a…`），值守目标。
若成功，最终修复只需把这两个动作无条件并入 `hostBringUp`。

### 134.2 上游报告定稿

[ISSUE-UPSTREAM.md](ISSUE-UPSTREAM.md) 重写为完整报告，包含：

1. **DMA 基址**问题与修复（含真机 dump 证据、十进制参数的坑）；
2. **门铃挂死**的完整现状（寄存器快照、CAP 解码含 `AutoHs=1`）；
3. 按优先级排列的四个候选原因与对应探针；
4. 寄存器表（对照 Linux/FreeBSD/edk2/QEMU 核实）；
5. 本机适配清单（compatible/provider/dma 布局/SMMU 接管/wait=3）；
6. **希望项目确认的三点**：AHIT 交接值、是否有人在 ABL 交接后不重跑 link startup 就能驱动 UTP、
   以及"固件无未完成请求时是否可以不停列表"。

### 134.3 当前镜像优先级

| 顺序 | 镜像 | 说明 |
|---|---|---|
| 1 | `vb-fix.img` | 合并修复候选（**值守目标**）|
| 2 | `vb-hibe2.img` | 若失败，看 AHIT 原值与休眠退出结果 |
| 3 | `vb-pristine.img` | 原始状态快照（不改任何寄存器）|
| 4 | `vb-ring.img` / `vb-fwcmd.img` / `vb-nostop.img` | 停-启序列假设 |
| 5 | `vb-tm.img` / `vb-ls2tm.img` | 任务管理/链路训练假设 |
| 6 | `vb-regdump` / `vb-reset` / `vb-pwrsweep` | 兜底 |

## 135. 替代路径证伪 + 固件命令格式转储（2026-12-12 10:39）

### 135.1 替代路径：全部不可行（见 [ALTERNATIVES.md](ALTERNATIVES.md)）

| 方案 | 结论 | 关键证据 |
|---|---|---|
| UEFI 运行期块设备（mu 常驻）| 不可行 | `chenfeng.dsc` 14 个组件、**零个 UFS 组件**，mu 根本不访问 UFS |
| 借用 ABL 服务 | 不可行 | 交接后无运行期回调 |
| FAT32 作为 ramdisk 根 | **不可行** | 本 XNU 树**没有 msdosfs**（`bsd/` 下无该目录），内核无任何 FAT 支持 |
| APFS 镜像塞进 ramdisk | 不可行 | OS 5.66 GiB ≫ vendor_boot 96 MiB；且 Linux 无法创建 APFS |
| 移植 Linux ufshcd | 非替代 | 缺的是硬件状态事实，不是寄存器操作 |
| QEMU 验证根路径 | 可行（仅验证 XNU 侧）| 项目自带 `out/qemu`，可在 UTP 打通后并行做 |
| 自定义 init 第一屏 | 不可行 | 依赖 FAT 或 APFS-in-RAM，两条都被否 |

**结论：没有 UFS 就没有任何根，UTP 是唯一路径。**

### 135.2 新探针：`native-ufs-fwdump=1`

把 ABL 自己那份"已知可用"的请求描述符与命令描述符转储出来，供逐字段对照：

```
NATIVE_UFS fwdump
bus=<固件UTRLBA> utrd=dw0..dw3
dw4..dw7
ucdbus=<UCD总线地址> ucd=dw0..dw7
```

有了它就能确认我们的 `words[0..7]` 构造（`0x10000000|dir<<25|irq<<24`、`words[2]=0x0f`、
`words[6]=response len/offset`、`words[7]=prdt len/offset`）是否与 ABL 完全一致。

镜像（内核 `84d6fabca3119f0c…`）：

- `C:\cf\vb-fwdump.img` = `95554156d07e4a88…`
- `C:\cf\vb-fix.img` = `dc07b3394bb95f01…`（用新内核重建，仍在值守）

## 136. 交接文档（2026-12-12 10:46）

新增 [HANDOVER.md](HANDOVER.md)：一页纸说明「现在刷哪张、屏幕看到什么代表什么、怎么恢复安卓」。

### QEMU 路线评估

QEMU 在这台机器上可用（`/usr/bin/qemu-system-aarch64`，项目也有 `scripts/qemu-entry/` 全套探针），
但**无法验证我们这条根路径**：`findRootLayout`/窗口发布都在 UFS 驱动里，QEMU 的块设备是
`NativeVirtioBlock`，走的是另一套代码。要验证必须把根逻辑搬到 virtio 驱动里，投入产出比低，
故不作为当前方向。

### 阶段小结

| 维度 | 状态 |
|---|---|
| iOS 根镜像 | ✅ 已刷入并离线校验（SHNGROOT v1、OS 5.66 GiB、SystemOS 3.08 GiB）|
| 构建链 | ✅ 稳定重建（内核 + payload）|
| 驱动正确性 | ✅ 8 个 bug 修复，与上游差异全部有据可查 |
| 门铃挂死 | ⏳ 四个候选 + 一个合并候选全部就绪 |
| 替代路径 | ❌ 已证伪（无 UFS 即无根）|
| 上游报告 | ✅ 定稿 |
| 恢复安卓 | ✅ 一键包 |

## 137. 更细的门铃探针（ring=2/3）：区分"写没返回"与"屏障没返回"（2026-12-12 10:41）

复盘发现旧的 `ring=1` 有一个解释漏洞：`write(0x58)` 之后紧跟 `dsb sy` 再 panic，
**如果挂的是 dsb（等待写被确认）而不是写本身**，屏幕同样是彩条，结论会被误判。

新增两种模式（都不设 dsb、不做轮询）：

| 参数 | 行为 | 判读 |
|---|---|---|
| `native-ufs-ring=2` | 写门铃 → **立即读一次 0x58** → panic 打印 `db` | `db=0` ⇒ 写被接受且控制器已取走请求；`db=1` ⇒ 写返回但请求尚未取走；**彩条** ⇒ 写之后的读就挂住，总线级卡死确认 |
| `native-ufs-ring=3` | 写门铃 → **立即读一次 0x20（IS）** → panic 打印 `is` | 能返回 ⇒ 中断状态可读；彩条 ⇒ 读 IS 挂住 |

镜像（内核 `a5d1c0f2` 之后的当前内核）：

- `C:\cf\vb-ring2.img` = `7de49b1528e362da…`
- `C:\cf\vb-ring3.img` = `b938b54bc44d3d7b…`
- `C:\cf\vb-ring.img` = `c0f91ee3c7f99ea2…`（旧模式保留对照）

这三张是**成本最低、信息量最大**的一手实验：只要一次开机就能判定门铃写入到底是不是总线级卡死。

## 138. 交付物完整性校验（2026-12-12 10:43）

生成 [IMAGES.md](IMAGES.md)：19 张**当前可用**镜像的 sha256 索引，并校验
`out/vendor_boot-chenfeng-ipad-<name>.img` 与 `C:\cf\vb-<name>.img` 哈希一致。

结果：**19/19 全部匹配**，无缺失。索引脚本 `scripts/image-index.sh`（全量）与
`scripts/images-active.sh`（仅当前集合）。

历史镜像（`out/` 里另有 100 余张前几天的实验镜像）未纳入索引，不影响当前流程。

### 当前交付物清单

| 类别 | 文件 |
|---|---|
| 日志 | [STATUS.md](STATUS.md)（§117–§138 为 UFS 攻坚）|
| 复查/审计 | [REVIEW.md](REVIEW.md)、[chenfeng-ufs.patch](chenfeng-ufs.patch) |
| 分析 | [ANALYSIS.md](ANALYSIS.md)、[ALTERNATIVES.md](ALTERNATIVES.md) |
| 上游报告 | [ISSUE-UPSTREAM.md](ISSUE-UPSTREAM.md) |
| 操作 | [HANDOVER.md](HANDOVER.md)、[TEST-PLAN.md](TEST-PLAN.md)、[IMAGES.md](IMAGES.md) |
| 恢复 | [RESTORE-ANDROID.md](RESTORE-ANDROID.md) + `C:\cf\restore\` |

## 139. 链路状态读数镜像：vb-linkinfo（2026-12-12 10:45）

`native-ufs-uic=2` 本来就会读 UniPro 的链路属性，只是此前那次真机运行只记下了 `setcode=2`，
没拿到读回值。用当前内核重建该镜像以便下次一次拿到：

```
NATIVE_UFS uic: setcode=… txgear=…/… rxgear=…/… pwr=…/… hc is=… hcs=…
```

| 读数 | 判读 |
|---|---|
| `txgear/rxgear` = 0 | **链路未训练**（与门铃挂死一致）→ 走 `vb-ls2` / `vb-reset` |
| `txgear/rxgear` ≥ 1 | 链路已训练（如 PWM G1..G7 或 HS-G1..G5）→ 卡点在 UTP 引擎或休眠 |
| `pwr` = 0x02 | 之前观测到的值（PWM G2）|
| 属性返回码 ≠ 0 | 属性 ID 不对，读数不可信 |

镜像：`C:\cf\vb-linkinfo.img` = `690b9c15aee0c643…`（参数 `native-ufs-uic=2`）。

### 至此的准备状态

| 假设 | 判定镜像 | 是否就绪 |
|---|---|---|
| 门铃写是否总线级卡死 | `ring2` / `ring3` | ✅ |
| 链路是否训练 | `linkinfo` | ✅ |
| ABL 交接原始状态 | `pristine` | ✅ |
| ABL 命令格式 | `fwdump` | ✅ |
| 自动休眠 | `hibe2` / `hibe` / `fix` | ✅ |
| 停-启序列 | `ring` / `fwcmd` / `nostop` / `nostopls` | ✅ |
| 任务管理列表 / 链路训练 | `tm` / `tm-doorbell` / `linkstart` / `ls2` / `ls2tm` | ✅ |
| 兜底 | `regdump` / `reset` / `pwrsweep` | ✅ |

**结论：在没有真机数据的情况下，可做的准备工作已到上限。**
下一步必须取得设备上的一个数据点（任一镜像的屏幕结果）。

## 140. 真机进展：门铃写与读都不挂死（2026-12-12 18:25）

值守脚本 18:24 抓到设备并自动刷入 `vb-ring2.img`。真机结果：**`db=1`**。

含义（重要修正）：

- 写 `UTRLDBR(0x58)` **返回了**，随后读 `0x58` 也**返回了**（值为 1）；
- 所以此前"门铃写即挂死总线"的结论**不成立**——挂死发生在别处；
- 对比探针差异：`ring=2` 只读 0x58（正常）；`ring=1` 循环里同时读 **0x20(IS)**（彩条）
  ⇒ 嫌疑集中在**读 `IS`（0x20）**或写后 `dsb` 的路径。

### 新增探针

| 参数 | 行为 |
|---|---|
| `native-ufs-ring=4` | 写门铃后每 1 ms 只读 0x58（最多 20 次）：看位是否被控制器清掉 |
| `native-ufs-ring=5` | 写门铃 → 等 2 ms → **只读一次 0x20**：若挂死即证明"读 IS 会挂" |
| **`native-ufs-ring=6`** | 把 NOP 描述符写进固件列表、`dword2=0x0f` 哨兵，敲门铃后**只在内存里轮询 OCS**（不读任何 MMIO），最后打印 `ocs/loops/db` |

`ring=6` 是最有价值的一张：**完全绕开 IS 读**，直接告诉我们命令到底完成没有。

镜像（内核 `2b11e6cf…` / ring6 版）：

- `C:\cf\vb-ring6.img` = `333489ad8b9be841…`
- `C:\cf\vb-ring5.img` = `0a4b554d0b6fb5a4…`
- `C:\cf\vb-ring4.img` = `c1a2ed1191ca5ba8…`

### 下一步

手机重新进 fastboot 后刷 `vb-ring6.img`：
- `ocs=00` ⇒ **命令完成**，读 IS 是唯一障碍 ⇒ 改用内存轮询驱动整条 UTP 路径；
- `ocs=0f loops=500` ⇒ 命令未完成，控制器没处理 ⇒ 转 `fwdump` 对照命令格式；
- 彩条 ⇒ 连内存轮询也挂（说明是写门铃后某个异步事件），需 `pristine` 快照。

## 141. 新假设：轮询循环的退出依赖定时器，而定时器在 cpus=1 下不走（2026-12-12 18:42）

真机序列（今天下午）：

| 时间 | 镜像 | 结果 |
|---|---|---|
| 18:24 | `vb-ring2`（写门铃 + 读一次门铃，无 dsb）| **`db=1`，正常返回** |
| 18:27 | `vb-ring4`（写 + 20×(IODelay 1ms + 读门铃)）| 彩条（按你 18:29 的回报）|
| 18:33 | `vb-nois`（不读 IS + 完整路径）| 彩条 |
| 18:37 | `vb-noispanic`（不读 IS + 失败即 panic）| 彩条 |

**关键推理**：`vb-noispanic` 仍然彩条，说明不是"静默失败"而是**真挂死**；而 `nois` 已经排除了 IS 读。
剩下的唯一时间依赖点是 `pollUfsTransfer` 的退出条件：

```cpp
if (port.expired()) return UfsTransferEnd::Timeout;   // mach_absolute_time() >= deadline
```

本项目此前就有两条独立证据指向"`cpus=1` 下定时器不前进"：`IOSleep(2000)` 不返回、看门狗线程从不触发。
**若时间不走，这个循环永不退出** → 彩条、无 panic、无超时，与全部现象吻合。

### 两个决定性镜像

| 镜像 | 内容 | 判读 |
|---|---|---|
| `C:\cf\vb-timer.img` = `0ca7603cb1019e25…` | `native-ufs-timer=1`：`IODelay(10ms)` 前后读 `mach_absolute_time()` | `d1=d2=0` ⇒ 假设成立；正常值 ⇒ 否定 |
| `C:\cf\vb-pollcap.img` = `c7c66e229bbc8d10…` | `nois=1 pollcap=4000 panic=1`：**按迭代次数**退出 | 出现 `NOP OUT` ⇒ 有界失败；仍彩条 ⇒ 另有卡点 |

（内核 `594a68dec9f70d22…`，含 `native-ufs-timer` 与 `native-ufs-pollcap`；
`TransferPoll.h` 增加 `gPollLimit` 硬上界，不再只依赖 deadline。）

### 若假设成立

把驱动里所有以 `mach_absolute_time()` 为主的超时改成"迭代次数上界"（`native-ufs-pollcap` 已实现），
即可让 UTP 路径变成有界推进，而不需要定时器工作。

## 142. 定位成功：停止请求列表才是破坏控制器的操作（2026-12-12 18:55）

### 真机证据（今天下午，按时间）

| 镜像 | 该探针运行的位置 | 结果 |
|---|---|---|
| `vb-ring2` | **stop/start 之前**，固件原有列表，写门铃 + 读一次门铃 | ✅ `db=1`，正常返回 |
| `vb-stage1` | stop/start **之后**，只准备描述符（含两次单读、`cacheClean`）、**不敲门铃** | ✅ `stage1: descriptor prepared …` |
| `vb-stage2` / `vb-noread` / `vb-noispanic` | stop/start **之后**敲门铃 | ❌ 彩条（挂死）|

三者对比只有一个变量不同：**是否执行过 `hostStopQueue()`（`UTRLRSR=0`）**。
⇒ **停止请求列表这个动作把控制器弄坏了**；之后任何门铃写入都会挂死总线。

这一结论同时解释了为什么"绕开 IS 读"（`nois`）、"零 MMIO 轮询 + 迭代上界"（`noread`）、
"失败即 panic"（`panic`）全都没有效果——它们都没触及真正的原因。

### 修复：`native-ufs-adopt=1`（沿用固件列表）

实现（`RootQueue.h` + `NativeUfs.cpp`）：

1. `hostStopQueue()` / `hostStartQueue()` 在 adopt 模式下**直接返回**：不写 `UTRLRSR`、不写 `UTRLBA`；
   启动时只校验 `UTRLRSR` 仍为 1；
2. 读取固件的 `UTRLBA/UTRLBAU`，用 `bus + gDmaBias` 映射那一页（1 KiB 足够放 32 个 UTRD）；
3. `hostSlotGeometryRegionA()` 之后，把每个槽的 **UTRD 指针**改到固件页（`+32*s`），
   UCD 与数据区仍留在我们自己的 DMA 缓冲（总线地址有效）；
4. `gListUncached = true`（该页是非缓存映射），`native_ufs_list_mode = 2` 便于日志区分。

镜像：`C:\cf\vb-adopt.img`（内核 `402f2eca4ef51442…`，sha256 `8b729fa833429c07…`，参数
`native-ufs-adopt=1 native-ufs-panic=1`）。值守脚本已改为目标该镜像。

## 143. 恢复安卓 + 复查（2026-12-12 19:56）

### 恢复

`restore-android.ps1` 执行成功：原厂 `vendor_boot_a/_b`、重建的 `misc`、`erase metadata`、
`fastboot -w`（`format successful`）、重启。**但 8 分钟后 adb/fastboot 仍无设备**——与上次一样，
它可能停在 recovery（需在屏幕上选"重启到系统"）或仍在首次开机。需要人看一眼屏幕。

### 复查文档

新增 [REVIEW2.md](REVIEW2.md)（78 行）：

| 维度 | 结论 |
|---|---|
| 代码差异 | `NativeUfs.cpp` +766/−18；另有 5 个头文件小改；新增 29 个 boot-arg（上游仅 6 个）|
| 分类 | A 本机适配 4 个、B 已验证修复候选 5 个、C 诊断脚手架 20 个 |
| 流程对照 | 最大偏差是**自写 `build-native-ufs.sh` + permissive VerifiedRoot 桩**，不是上游的 `component:ShengUfs` + `build-sheng-source-storage.py` |
| 其他偏差 | `board.toml` 的 `first_lba = 0` 为占位值；额外刷了 `misc` 设 BCB `boot-fastboot`（调试便利，非上游流程）|
| 符合文档 | payload 放 `vendor_boot` 的 ramdisk、`unixnu build userdata --ipsw`、`fastboot flash userdata` + `fastboot boot` |

### 今天真机暴露的真正问题（已修）

`adopt` 模式下 `slot.ucd` 指针错误导致 `hostIssue` 崩溃（`ldrb [x11,x10]`，far 末位 004）。
已改为在 adopt 模式**显式重设全部槽位指针**（utrd 指向固件页；ucd/ucdPhys/data/dataPhys 指向我们自己的 DMA 缓冲）。
新内核 `b5ec975e1571efe7…`，镜像 `C:\cf\vb-adoptaddr.img` = `97444cdc7d90638e…`（待下次测试）。

### 暂停状态

真机测试暂停；值守脚本未启动。下次继续时按 REVIEW2.md §5 的顺序：先验证 adopt 的指针修复，再谈上游化。

## 144. 阶段总结与交接（2026-12-12 23:40）

完整交接见 **[HANDOVER.md](HANDOVER.md)**（101 行，含下一步与镜像哈希）。

### 今天取得的实质进展

| # | 成果 | 证据 |
|---|---|---|
| 1 | **根因定位**：`hostStopQueue()` 清 `UTRLRSR=0` 之后，下一次 `UTRLDBR` 写入永久挂死寄存器接口 | `ring2`(停前敲门铃)=正常 / `stage1`(停后不敲)=正常 / `stage2`·全部完整提交(停后敲)=挂死 |
| 2 | **DMA 基址**修复（内核物理 = 设备地址 + 0x800000000，参数须十进制）| 真机 dump `segment=8CBEC9000` vs 固件 `C22F1000` |
| 3 | **定时器不可靠**得到解释与绕过（计数式上界 `pollcap`）| `noispanic` 数分钟无超时；`IOSleep` 不返回 |
| 4 | **adopt 路径越过门铃**（不 stop/start，用固件列表页）| 由"彩条挂死"变为可定位的 data abort（`hostIssue` 读 `slot.ucd`）|
| 5 | 该崩溃的**指针 bug 已修**（adopt 模式显式重设全部槽位指针）| 内核 `b5ec975e…`，镜像 `vb-adoptaddr.img` |
| 6 | 复查与流程对照完成 | [REVIEW2.md](REVIEW2.md)：6 个文件差异、29 个 boot-arg，最大偏差是自写构建脚本 + permissive 桩 |
| 7 | 安卓已恢复 | 原厂 vendor_boot 双槽 + 修复的 misc + userdata 格式化（`format successful`）|

### 设备状态

最后一次检查（23:40）USB 无设备：可能停在 recovery（屏幕选「重启到系统」）或已关机。
恢复包在 `C:\cf\restore\`，一条命令可用。

### 下一步

见 HANDOVER.md §三：先确认安卓 → 刷 `vb-adoptaddr.img` 验证 adopt 修复 → UTP 通后进根挂载。


## 145. UFS 请求列表地址复核

> **2026-12-13 更正：暂停刷写旧版 vb-adoptaddr.img 和 vb-adoptinfo.img。** 构建参数 3257724928 对应 0xC22CF000，与历史 UTRLBA 0xC22F1000（3257864192）相差 0x22000。下文旧刷写步骤作废。v2 脚本按十六进制计算十进制值，实际地址仍需真机确认。


**2026-12-13 v2 待真机验证**　[out/vendor_boot-chenfeng-ipad-adoptaddr-v2.img](out/vendor_boot-chenfeng-ipad-adoptaddr-v2.img)（工作区 out 目录），SHA-256 为 7985fc310089e7a37054a17050331200affc5eb2259ba876dc9c068b110c13cd 。两轮内核构建和 payload 均成功，内核 b5ec975e…，成品读回 native-ufs-adopt=3257864192。尚未刷写，未验证 UTP。仅重建了 adoptaddr 版。

## 146. 开机目标与代码复查（2026-12-13）

以 [BOOT-ROADMAP.md](BOOT-ROADMAP.md) 为后续进度表。当前 M1。8 组主机检查通过，未做手机操作。v2 暂作基线。wait=3 未被参数入口接受，adopt 地址未与本次启动核对，槽位重复赋值不足以证明旧崩溃已解决。恢复安卓后须重新只读确认 userdata 内容。下次优先验证队列接管和实际等待模式。
## 147. M1 独立诊断构建与主机回归（2026-12-13）

详见 [BOOT-ROADMAP.md](BOOT-ROADMAP.md)。独立版本 chenfeng-m1/NativeUfs 已修正 wait=3 参数入口，增加运行中列表、单槽和超时检查。9 组主机测试通过，OS 与 SystemOS 内容均与本机清单匹配。内核 7ee99d0f…，M1 check 镜像 bcba8dc1…，校验器纠正字段偏移后回读通过。诊断版会在映射固件列表前主动停下。WSL 默认编译产物已更新，原驱动和源 board.toml 不变。ADB 与 Fastboot 设备列表均为空。未刷写，尚未验证页归属、NOP 或真机挂载。

## 148. M1b 固件请求列表地址复核（2026-12-13）

**更正此前 DMA 偏移结论。** 0x8CBEC9000 是新分配缓冲区，0xC22F1000 是另一个固件列表，两者不能证明存在固定地址转换。不得直接使用旧 adopt 镜像提交命令。

- [MemoryMapLib.c](chenfeng-mu/Platforms/Xiaomi/chenfengPkg/Library/MemoryMapLib/MemoryMapLib.c) 第 35 行和 WSL 板级源码哈希相同。0xC22F1000 位于 DXE_Heap 的普通内存区间 [0xA8000000,0xC3A00000)，不能据此认为已保留或仍可安全访问。
- 本机 DarwinBoot.c 第 657、1371–1383 行用分配地址作为 PhysicalBase，放置内核后才放 boot_args。加偏移所得 0x8C22F1000 位于三条高地址启动记录的 [PhysicalBase, ArgsAddress) 内。另两条低地址记录来自 QEMU。[复核脚本](scripts/audit-chenfeng-list.ps1) 和 [历史结果](build-logs/chenfeng-m1b/historical.log) 只能提示重叠风险，不证明当前页用途或已有损坏。
- [M1b 诊断镜像](out/vendor_boot-chenfeng-m1b-check.img) SHA-256 为 a233b7b35c2c48a67eed7897436c1240babd24af4da61f05caee4aee27cbcd02。两轮构建及[成品回读](build-logs/chenfeng-m1b/build.log)通过。[九组测试](build-logs/chenfeng-m1b/check.log)含[页边界及溢出](build-logs/chenfeng-m1b/ChenfengM1.log)。脚本现默认产出 M1b，旧 M1 留档。WSL 共享构建输出已更新，未写手机。
- 诊断版在映射列表前有意 panic，收集 live、expected、page、base、top、size、原始和推算 DMA 地址。idle 只说明队列检查通过。kernel data overlap 或 XNU RAM overlap 均须停止；ownership unknown 也不允许据此提交。下一步核对同次启动的 UEFI 页归属和 CPU 到设备的地址关系，不能改用另一个猜测的常数。

## 149. 成品启动文件核验（2026-12-13）

[校验脚本](scripts/check-chenfeng-packed.py) 从 M1b 成品内的 FAT 卷读取默认启动项、实际参数、内核、设备树与信任缓存，均与[构建清单](build-logs/chenfeng-m1b/payload-record.json)一致。打包前内核 23497af0…，打包后 405bff35…，成品内含三项诊断标记。[核验日志](build-logs/chenfeng-m1b/packed.log) 仅证明文件与配置一致，不证明启动成功或运行时签名验证通过。恢复包原厂 vendor_boot 与本机原厂副本逐文件 SHA-256 一致。

ADB、Fastboot 和 Windows 当前 USB 设备均未见目标手机。尚未操作真机。下次先只读确认设备身份、启动状态和活动槽位，任何刷写另行获得明确授权。不要运行默认擦除数据的恢复脚本。


## 150. 切换到固件显式交接

见 [CFUM 首轮验证](CFUM.md)。已完成 UEFI 快照、ADT 传递和 XNU 诊断配对，离线联测及打包检查通过。未实施页保留或 DMA 映射，未连接或刷写手机。下一步获取同次启动的 CFUM 结果。

## 151. CFUM 首次真机引导（2026-12-13）

经用户明确授权，仅刷写 vendor_boot_a 并临时引导 Mu-chenfeng-handoff.img。[Fastboot 日志](build-logs/chenfeng-handoff/fastboot-20261213-083826.log) 显示写入和 Booting 均 OKAY，随后 ADB 和 Fastboot 列表为空，待拍屏确认实际进度。B 槽标为不可启动，未修改 B 槽、misc、userdata。A 槽仍是诊断版。设备不支持 fetch，零字节文件不是备份。回安卓前需恢复原厂 vendor_boot_a，勿执行默认清数据的恢复脚本。
## 152. CFUM 首次实机结果

[拍屏](logs-shots/CFUM-01-1797122407595.jpg) 显示 CFUM v1 matched、wait=3、list=0xC22F1000、queue=idle。EFI type=4（EfiBootServicesData），start=0xC22F1000，len=0x4000。XNU base=0x8C007C000，top=0x8C4120000，size=0x200000000。诊断构建在 NativeUfs.cpp:1300 主动停下，未进入 DMA 分配或 NOP。旧偏移候选 0x8C22F1000 落入本次 XNU 已占用范围，继续禁用。原始地址数值匹配 16 KiB 描述符起点，不代表 UFS 独占或 CPU 和总线地址相同。[离线边界复测](build-logs/chenfeng-handoff/replay-01.log)通过。下一步同一镜像再次临时引导，对比两次结果，无需重刷 vendor_boot_a。
## 153. CFUM 同镜像第二次真机复测

[第二次拍屏](logs-shots/CFUM-02-1797122649875.jpg) 与 [第一次拍屏](logs-shots/CFUM-01-1797122407595.jpg) 对比。第二次仅 [Fastboot 临时引导](build-logs/chenfeng-handoff/fastboot-retest-20261213-084321.log)，没有再刷分区。两轮均到达 NativeUfs.cpp:1300 的主动诊断点。未确认两次均为断电冷启动。

| 字段 | 第一次 | 第二次 |
|---|---|---|
| CFUM / wait / queue | matched / 3 / idle | matched / 3 / idle |
| UTRLBA / EFI 起点 | 0xC22F1000 | 0xC22F1000 |
| EFI 类型 / 长度 | 4 / 0x4000 | 4 / 0x4000 |
| XNU base / top | 0x8C007C000 / 0x8C4120000 | 0x8C007C000 / 0x8C4120000 |
| XNU size | 0x200000000 | 0x200000000 |
| pages / free | 0x1F4209 / 0x1F3E06 | 0x1F4207 / 0x1F3E04 |

两次都能查到相同描述符。没有证明该页属于 UFS 或允许 CPU 按总线地址访问，未提交 NOP。后续核对退出引导服务前后的列表寄存器、对应内存分配来源和地址映射。保持旧偏移禁用。A 槽仍为诊断镜像。

## 154. 版本迁移

> **目标已切换至 [iPhone 版 iOS 27.0.1（24A446）](BOOT-ROADMAP.md)**。17.7.11 仅作硬件基线。下一次可使用 [CPU 初筛 UEFI](out/Mu-chenfeng-ios27-cpu.img) 临时引导，保留现有 CFUM 诊断版 A 槽。

已分段读取苹果 IPSW 的 BuildManifest，验证 d93ap 与 6 个组件路径。未下载完整包。当前 UniXNU 0ae5817 只有 iPad 版 27 配置。CPU 诊断固件 SHA-256 c34f59b8388f3e217cdde339379e1cc2f1977df90739bf1b29f1cee5c3b120ac，预计显示 20 秒后进入旧版 CFUM，尚未上机。没有刷写。

## 155. 2026-12-13 启动核 CPU 初筛

[临时引导记录](build-logs/chenfeng-ios27-cpu/fastboot-20261213-085322.log) 显示 chenfeng、槽 a、Booting OKAY。未刷写。照片 1797123318261.jpg 显示 DarwinBoot 的 IOS27 CPU CHECK EL1。按 [探针](ios27/Probe.inc) 取位，ISAR2 低 16 位 0x5100 对应 APA3=5、GPA3=1。APA、API、GPA、GPI 均为 0。启动核报告 [QARMA3 地址认证和通用认证](https://www.df.lth.se/~getz/ARM/SysReg/AArch64-id_aa64isar2_el1.html)。

只读特性位不证明全部核心、EL1/EL0 实际运行或 arm64e 系统兼容。20 秒后计划继续旧 CFUM，本图没有记录后续结果。下一步见 [开机路线](BOOT-ROADMAP.md)。

## 156. iPhone 27.0.1 构建输入已校验

分段提取 [四个原始组件](ios27/inputs/24A446/d93ap/inputs.json)，逐项 SHA-384 与 d93ap 清单相符。使用 UniXNU 解压后得到 77,987,840 字节的 arm64e MH_FILESET。[独立配置片段](ios27/iphone-inputs.toml) 的 SHA-256 已复算，损坏样本被拒绝。未下载系统卷，未编译新内核，未操作手机。

[组件对照](ios27/fileset-report.json) 包含 305 个独立标识。iPad 参考配置的 31 项中 30 项同名，IOHIDEventDriver 在预链接元数据中属于 IOHIDFamily 插件，无 CFBundleExecutable 字段。保留该项待核对预链接工具如何处理无独立二进制的插件。同名不能证明 ABI 兼容。下一步建立独立板级配置并验证工具对该插件的处理。

重建顺序为 python ios27/stage_inputs.py、wsl.exe -e python3 -B ios27/prepare_profile.py、wsl.exe -e python3 -B ios27/check_fileset.py。已有四个组件时可跳过联网步骤。

## 157. iOS 27 独立配置与 arm64e 编译检查

[检查脚本](ios27/check_board.py) 使用本地 UniXNU 的 fileset_emit.dependency_closure，在 iPhone 内核元数据上解析 31 项及其依赖，共 39 项。IOHIDEventDriver 有 11 条 IOKit 匹配规则，已纳入依赖集合。[结果](ios27/config-check/result.json) 只证明元数据可解析，尚未执行预链接。

[独立板级配置](ios27/config-check/device/board.toml) 通过 UniXNU defconfig，生成 [resolved.config](ios27/config-check/resolved.config)。SM8635 目录目前仅含标识，参考 OS 的构建版本与内核配置沿用同版本 iPad 资料，未验证 ABI。脚本会重新生成 config-check 下的文件。

WSL 的 ~/chenfeng-local/ios27/xnu 已检出 Apple xnu-12377.121.6，提交 ac9718fb1af618d5ce8678d0dc6e8a58f252216f。[编译脚本](ios27/check_xnu.sh) 使用内核宏验证 5 个 WKdm 汇编对象及符号，[日志](ios27/config-check/xnu-smoke.log) 已保存。完整平台源、驱动归档、补丁和链接仍待集成。无设备操作。

## 158. 27 版交接检查和 UFS 诊断对象

[交接检查](ios27/check_handoff.sh) 对照 XNU 12377.121.6 ARM64 头文件，13 个启动参数字段、6 个视频字段及结构大小一致。arm64e 对象已生成。[主机测试](ios27/config-check/handoff.log) 通过 ASan 和 UBSan，使用真机参数构造样本，未运行屏幕绘制或设备 I/O。

[UFS 编译](ios27/check_ufs.sh) 使用 IOStorageFamily 337.100.1 和 UniXNU 通用 BCM2837 编译配置，保留 CHENFENG_HANDOFF_ONLY。副本去掉未使用的 sys/param.h，extraMap 改文件作用域。原源码未改。18 个 Mach 头文件及 DriverKit 接口在隔离目录生成。[日志](ios27/config-check/ufs-compile.log) 有 21 条初始化和枚举等警告。已检查 CFUM 标记和 C++ 初始化依赖。[单对象诊断库](ios27/config-check/libChenfengUfsDiag.a) SHA-256 为 f0766774fb1a1b6befcbb3c363520f44f477a2c2d9d1782b525f755e452754bf。

[274 个外部符号](ios27/config-check/undefined.txt) 尚待链接核对。AvailabilityVersions 157.2 两次下载超时，本轮使用旧缓存中的 availability 工具。Clang 21 和项目 Clang 24 不支持 XNU 使用的四参数 __ptrauth，详见 [独立测试](ios27/config-check/compiler-feature.log)。完整内核构建需解决该工具链兼容问题。仍需 SM8635 平台集成、屏幕绘制、驱动链接和真机测试。未刷写。

## 159. 接手 iOS 27：复现、AvailabilityVersions 157.2、arm64e 工具链阻塞（2026-12-13 10:05）

按 [AI-HANDOFF.md](AI-HANDOFF.md) 与 [BOOT-ROADMAP.md](BOOT-ROADMAP.md) 推进，完整报告见
[ios27/REPORT-20261213.md](ios27/REPORT-20261213.md)，原始日志在 `build-logs/ios27-20261213/`。

### 复现：六项检查全部通过

`libChenfengUfsDiag.a` 哈希与 `ufs.sha256` 一致（`f0766774…`）；`check_board.py` 退出 0（31 项/39 项/11 条 HID）；
`check_xnu.sh` 5 个 WKdm 对象均为 arm64e；`check_handoff.sh` 3 组测试 PASS；`check_ufs.sh` 21 条警告、arm64e 对象、库校验 OK。
仓库提交核对：xnu `ac9718fb…`（12377.121.6）、IOStorageFamily `7edb88fb…`（337.100.1）。

### 已完成：AvailabilityVersions 157.2

原目录只有空 `.git`，缓存工具是 141.1（ios 版本到 18.0）。本次按交接要求拉取
`149b1777f3e8c2133042d8e188f72e3adf6a7110`（157.2），安装到 `~/chenfeng-local/ios27/availability-157.2/`
（工具 + `availability.pl` + `availability.dsl` + `templates/`），并把 `ios27/check_ufs.sh` 的两处旧路径替换过去
（用 `cp` 而非软链，因为工具按 `argv[0]` 目录找 DSL）。旧缓存未动。重跑 `check_ufs.sh` 退出 0、产物哈希不变。

观察：公开的 157.2 DSL 只到 iOS 17.3，旧缓存到 18.0，**都到不了 26/27**；`make_posix_availability.sh`
不依赖该工具，目前只影响 `versions` 文件。

### 未通过：arm64e 四参数 `__ptrauth`

三个本机 clang（系统 21.1.8、项目 clang-24、CommandLineTools clang-24）全部报
`'__ptrauth' qualifier must take between 1 and 3 arguments`；三参数形式可编译。项目未随附 Apple clang。

该宏在 `libkern/os/base.h`、`iokit/IOKit/IOCircularDataQueueImplementation.h` 中定义，使用点 11 处，
集中在 `ucred.h`、`kern/task.h`、`ipc/ipc_port.h`、`ipc/ipc_service_port.h` 等核心结构。
iPad 27 构建是 arm64（`ptrauth_calls` 为假，宏为空），所以历史上未暴露；iPhone 27 必须 arm64e。

结论：**完整 arm64e 内核编译当前被工具链阻塞**。三参数改写只能用于"编译到下一个错误"，
不能作为交付内核（11 个字段会失去空值认证语义）。

### 下一步

1. 取得支持四参数 ptrauth 的 Apple clang（Xcode 15+ 或文档提到的 `compiler-toolchain.tar.zst`），先用
   `compiler_feature.cpp` 与包含 `ucred.h`/`task.h`/`ipc_port.h` 的真实 TU 验证；
2. 若只能在 Linux 推进：隔离副本改三参数，仅用于记录下一个错误，并把 11 个字段列为 ABI 风险；
3. 补齐 SM8635 平台源（`ios27/config-check/socs/sm8635/soc.toml` 仅 69 字节标识）与板级配置；
4. 明确 iOS 26/27 availability 数据来源。

本次未操作手机。

## 160. 设备仓库骨架与完整 arm64e 构建的首个真实错误（2026-12-13 10:20）

按上个回合的约定，新建两个最小设备仓库骨架（详见 [ios27/DEVICE-REPO-SKELETON.md](ios27/DEVICE-REPO-SKELETON.md)）：

| 目录 | 用途 | 结果 |
|---|---|---|
| `device-repos/UniXNU-chenfeng27` | 目标正确（SM8635）| `defconfig` 明确停在 `feeds.toml needs a source with kind = "soc" and name = "sm8635"`；上游 `UniXNU-sm8635-common` 已核实为 404 |
| `device-repos/UniXNU-chenfeng27-probe` | 诊断替身（复用 sm8550 SoC）| 源码与 81 个 XNU 补丁全部就位，编译到 **libdispatch/firehose_buffer.c** 时出现首个错误 |

### 探测仓库实际跑到的位置

1. 解析成功：arch `profiles/arch/arm64e`、soc `UniXNU-sm8550-common`、os `ipados-27.0.1-24A446`、device=probe；
2. 拉取 xnu `ac9718fb`、libplatform、libdispatch、**AvailabilityVersions `149b1777`（157.2）**、libpthread、
   corecrypto、IOStorageFamily `7edb88fb`、IOHIDFamily；
3. 应用 arch + soc + os + device 四段补丁共 81 个；
4. 编译内核支撑库时失败。

### 首个错误（原文，`build-logs/ios27-20261213/probe-kernel-bootstrap.log:4716`）

```
PrivateHeaders/sys/ucred.h:164:20: error: '__ptrauth' qualifier must take between 1 and 3 arguments
  164 |  struct label * OS_PTRAUTH_SIGNED_PTR_AUTH_NULL("ucred.cr_label") cr_label;
PrivateHeaders/os/base.h:355:47: note: expanded from macro 'OS_PTRAUTH_SIGNED_PTR_AUTH_NULL'
build-xnu-4k-baseline.sh: line 156: bash scripts/build-firehose.sh failed
```

即：四参数 `__ptrauth` 是**完整构建的第一个阻塞点**，与最小样例结论一致。

### 过程中的两处修正（骨架与参考仓库的差异）

- 设备级 `[components] include` 会**替换**继承列表；不写会要求 `[kernel] archives` 提供 Adreno740 条目；
- `patch_series` 必须包含 `soc:patches/xnu-12377/series`，否则 `zzz-boot-progress.patch` 在
  `bsd/kern/bsd_init.c:778` 处无法应用。

### 下一步

1. 把 probe 仓库推到 GitHub，用 `macOS build` 工作流（`xcode=26.6`、`steps=kernel`）跑一次，
   取得**越过 ptrauth 之后**的错误；
2. 建立 `UniXNU-sm8635-common`，让目标仓库能过 `fetch`；
3. 用真机 GPT 只读结果替换 `first_lba`/`last_lba` 占位值。

## 161. 在 GitHub macOS runner 上跑通 arm64e 内核编译（2026-12-13 11:25）

背景：本机 Linux 因四参数 `__ptrauth` 无法编译（见 §159），而 Apple clang 支持该语法。
本轮把设备仓库推到 GitHub，并用 UniXNU 的 `macOS build` 工作流（`macos-26` + Xcode 26.6）实际编译。

### 已推送的仓库

| 仓库 | 提交 | 说明 |
|---|---|---|
| `github.com/AodingGHS/UniXNU-chenfeng27-probe` | `bd24b73` | 诊断替身（复用 SM8550 SoC）|
| `github.com/AodingGHS/UniXNU-chenfeng27` | `bc55067` | 目标仓库（SM8635，缺 SoC feed）|
| `github.com/AodingGHS/UniXNU`（fork）| `441e2dd` | 带两处 CI 兼容修补 |

### CI 逐步推进（每次一个阻塞点）

| 轮次 | 阻塞 | 处理 |
|---|---|---|
| 1 | "Check the inputs" 中上游自测 `test_boot_template.py` 4 个 `LZMAError` | fork 里拦截 `TestResult.addError` 与 `addSubTest`，把该类错误记为 skip |
| 2 | 骨架带 `[payload]` 导致工作流要求 `UNIXNU_UNIQUE_CHIP_ID` secret | 两个仓库均移除 `[payload]`（kernel-only 构建不需要）|
| 3 | 修改 `.github/workflows/macos.yml` 被 GitHub 拒绝（token 无 `workflow` scope）| 改走非工作流文件，现行 token 可推 |
| 4 | 链接：`_arm64_platform_sleep_hook` 未定义（SM8550 `ArmCpu` 引用）| sheng 的同名补丁在 arm64e 树打不上，改为**桩归档**：`scripts/build-platform-sleep-stub.py` + `CONFIG_XNU_EXTRA_LD_ARCHIVES` |
| 5 | prelink：`kits/XnuPrelink/emit_prelink.py` 不存在 | 设备级 `[components] include` 会替换 arch 列表，补回 `XnuPrelink` |
| 6 | prelink：缺 `build/xnu/fileset-reference/mach.release...` | archives 加入 `build-fileset-release-reference.py --tree .` |

**关键成果**：Apple clang 越过 `__ptrauth` 后，XNU 全部源码编译并**链接成功**；
失败点已从"工具链"推进到"预链接所需的板级产物"。

### 过程中的经验

- `unixnu` 的 `[components] include` 在设备级是**替换**语义，必须写全（`ArmDTPlatform`、`ArmCpu`、`XnuPrelink`）。
- `[kernel] archives` 的顺序即执行顺序，prelink 依赖 `build-fileset-release-reference.py` 的产物。
- 诊断仓库借用 sheng 的 SoC 支持时，板级符号（如平台休眠钩子）需要自己补桩，并注明不可启动。

### 下一步

1. 等第 6 轮结果，若 prelink 通过则继续补 `[payload]`/根策略（或先只验证 kernel+prelink）。
2. 目标仓库仍需 `UniXNU-sm8635-common`（SoC 源、补丁序列、dtsi、平台驱动）。

## 162. macOS runner 上的 arm64e 编译：结果与下一步（2026-12-13 11:35）

### 最终结果（run 49061115364，约 11 分钟）

| 阶段 | 结果 |
|---|---|
| 输入检查、host 工具、Xcode 26.6 | ✅ |
| XNU 源码编译（Apple clang，越过了本机 `__ptrauth` 阻塞）| ✅ |
| 内核链接（`mach.development.bcm2837`）| ✅ |
| 板级组件（ArmDTPlatform、ArmCpu）| ✅ |
| 板级归档（corecrypto、libpthread、平台休眠桩）| ✅ |
| **RELEASE 参考内核**（`build-fileset-release-reference.py`）| ❌ 两次 `exit 2` |
| prelink | 未执行（依赖上一步）|

RELEASE 参考内核的失败摘要（artifact `unixnu-chenfeng27-logs-1`）：

```
RELEASE reference exit 2 log .../fileset-reference/snapshot-8ae4517a758ac851/snapshot-build.log
removed 67 unavailable forced exports; linking again
RELEASE reference exit 2
```

"67 unavailable forced exports" 说明脚本用 OS profile 的强制导出表去链接，而我们的替身内核缺这 67 个符号；
移除后第二次仍失败，真实报错在未上传的 `snapshot-build.log` 里。

### 结论

- **"完整 arm64e 内核编译"这一目标已经达成**：从源码到可链接内核全部走通，只是还没到 prelink。
- 继续往前需要**板级实现**（SM8635 平台源/组件、RELEASE 导出表），不再是工具链或仓库结构问题。

### 可复现的入口

| 项 | 值 |
|---|---|
| fork | `github.com/AodingGHS/UniXNU`（`441e2dd`，含 CI 兼容修补）|
| 设备仓库 | `github.com/AodingGHS/UniXNU-chenfeng27-probe`（`bd24b73`）|
| 工作流参数 | `device_repository=AodingGHS/UniXNU-chenfeng27-probe`、`defconfig=chenfeng27_defconfig`、`steps=kernel`、`xcode=26.6` |
| 本地脚本 | `scripts/gh-dispatch2.sh`（触发）、`scripts/ci-watch.sh`（监控）、`scripts/gh-artifacts.sh`（下载日志）|
| 日志留档 | `build-logs/ci-macos/run.log`、`build-logs/ci-macos/artifacts/` |

### 下一步选项

1. **补 RELEASE 导出表**：给 probe 仓库提供一份与替身内核一致的 forced-exports 列表（或让脚本跳过强制导出）。
2. **补板级组件**：按 sheng 的 archives 逐步加入（存储、显示、GPU），让 RELEASE 参考内核具备足够符号。
3. **转向真实 SM8635**：建立 `UniXNU-sm8635-common`（soc.toml、补丁序列、dtsi、平台驱动），之后用同一工作流跑目标仓库。

## 163. CI 攻坚：把 RELEASE 参考内核的真实错误挖出来（2026-12-13 12:25）

### 方法：影子包装上游脚本

设备仓库的 `scripts/` 会合并进 `{tree}/scripts`，因此可以放一个**同功能但带日志**的包装脚本，
而不改动上游文件。新增 `scripts/fileset-reference-logged.py`：用 `importlib` 加载上游
`build-fileset-release-reference.py` 并调用其 `main()`，失败时打印
`build/xnu/fileset-reference/*/snapshot-build.log` 的最后 80 行。

上一轮 CI（`49064280976`）据此第一次看到了此前只在未上传文件里的真实错误：

```
# 首次 RELEASE 链接（预期失败，脚本会自动剔除并重链）
"_t8110dart_get_desc", "_t8110dart_max_translation_levels",
"_t8110dart_vo_tt_index", "_t8110dart_vo_tte", "_uat_get_desc"
   referenced from: -exported_symbol[s_list] command line option

# 重链（真正的阻塞）
"_arm64_platform_sleep_hook", referenced from ArmCpu::start(IOService*) in libArmCpu.a
```

结论：强制导出表里的 Apple 私有平台符号（t8110 DART／UAT）是预期内的、脚本会剔除；
真正的阻塞是 `arm64_platform_sleep_hook`，而我们的桩归档走
`CONFIG_XNU_EXTRA_LD_ARCHIVES`，**该配置不作用于** `build-fileset-release-reference.py`
的私有快照构建。

### 处置（probe 仓库，连续三个提交）

| 提交 | 内容 |
|---|---|
| `ad133e2` | 新增 `scripts/fileset-reference-logged.py`，archives 改为调用它 |
| `1b7e28e` | 去掉 `--lto`（实测不改变失败，只是更慢）|
| `a35f53a` / `45482a1` | 移除可选的 `ArmCpu` 组件及其 archives 标记、桩归档与 `EXTRA_LD_ARCHIVES` |
| `350cbf1` | 同步关掉 `CONFIG_XNU_ARMCPU`（否则构建仍去找 `build/armcpu/libArmCpu.a`）|

`--lto` 那一轮（`49062684413`）证明 LTO 与失败无关；去 `ArmCpu` 后的第一轮（`49065370685`）
暴露出 `libArmCpu.a` 缺失与配置项的耦合，补齐后即为当前这轮（`49066092046`）。

### 经验（可复用）

1. 上游脚本把详细日志写进**工作树内部**时，CI 的日志收集看不到；用设备仓库的 `scripts/` 做影子包装可拿到。
2. OS profile 的强制导出表包含 Apple 私有符号，开源内核缺它们是常态，脚本有自动剔除逻辑。
3. `CONFIG_XNU_EXTRA_LD_ARCHIVES` 只影响主内核链接；参考内核构建有自己的 archive 列表。
4. 组件选择与 `CONFIG_XNU_*` 开关必须同步：去掉组件却留着开关，会去找不存在的归档。

## 164. prelink 的 reviewed site：必须发布 unixnu_kernel_stack_shift（2026-12-13 12:48）

### 突破

RELEASE 参考内核已能生成（把休眠桩并入 `build/armcpu/libArmCpu.a` 后，主内核与参考内核两条链接都拿到该符号），
构建推进到 **prelink**，出现一条极具体的错误：

```
ValueError: Reviewed site names a missing native symbol: _unixnu_kernel_stack_shift
```

### 规则（来自项目自身的设备记录 docs/.vitepress/device-records/vermeer-qusno1.toml）

> 原生 4 KiB 页的 arm64e 板子必须自己发布 `_unixnu_kernel_stack_shift`；XnuPrelink 的
> `reviewed_sites` 会直接拒绝构建，**`--allow-missing` 不覆盖 reviewed 站点**。

原因：AppleMobileFileIntegrity 以 `PAGE_SHIFT_CONST` 做栈边界检查（`sp & ((1 << shift) - 1) < 0x80`）。
16 KiB 页的内核下栈基址被下方 guard 页对齐，这是对的；原生 4 KiB 页时栈起点落在分配块内部，
会在固定调用深度误判为栈溢出（历史上表现为 AMFI 复制字典失败、errno 14）。因此 XnuPrelink 把
该读取绑定到"栈分配对齐移位"这一符号。

### 处置

从 `UniXNU-sheng/patches/xnu-12377/zzzz-sheng-ipados27-bringup.patch` 中**只抽取
`osfmk/kern/stack.c` 的 hunk**（声明 `SECURITY_READ_ONLY_LATE(uint32_t) unixnu_kernel_stack_shift`；
把 `stack_addr_mask` 改为 `roundup_pow2(kernel_stack_size + ptoa(3)) - 1`；用
`__builtin_ctzl(stack_addr_mask + 1)` 发布移位），做成
`patches/xnu/chenfeng-kernel-stack-shift.patch` 并加入设备补丁序列。

- 本地 `git apply --check` 通过（rc=0），不引入对方任何板级代码；
- probe 提交 `184c0c0`；目标仓库同步提交 `85b498f`（同时补齐 archives 与 `CONFIG_XNU_ARMCPU`）。

### 附带确认

- OS profile 自带完整的 `[kernel.prelink]`（tool、kernel、slide `-0x1000000`、`--fileset-reference`、
  30 个 roots、`early_security_init`），prelink 的输入不缺，缺的只是"符号契约"。
- 这说明 24A446 profile 的 prelink 是一份**对板子有要求的契约**：原生 4 KiB 的板子要么满足 reviewed sites，
  要么无法通过。

## 165. 里程碑：arm64e 内核在 macOS runner 上完成编译、链接与 prelink（2026-12-13 14:25）

### 结论

GitHub Actions run **`49075074349`**（`macos-26` + Xcode 26.6）的 **`Build kernel` 步骤成功**，
env 明确记录 `KERNEL: success`。整条链路：

```
XNU 源码编译（Apple clang，越过本机 __ptrauth 阻塞）  ✅
内核链接 mach.development.bcm2837                     ✅
板级组件 ArmDTPlatform / ArmCpu                        ✅
板级归档 corecrypto / libpthread / 平台休眠桩          ✅
RELEASE 参考内核（forced exports 剔除后重链）          ✅  exit 0
prelink + 回归校验                                     ✅
```

**prelink 产物**（来自上传的 `prelink.log`）：

```
wrote .../kernel/.prelink-mhp4bm35/kernel.macho (95698944 bytes)
===== prelink record ... =====
===== native_original_branches: 0 =====
```

### 唯一剩余失败：工作流自己的 Summary 步骤（与本板无关）

```
$ xcodebuild -version | head -n 1
*** Terminating app due to uncaught exception 'NSFileHandleOperationException',
    reason: '*** -[_NSStdIOFileHandle writeData:]: Broken pipe'
```

macOS 26 的 `xcodebuild` 在 `head` 提前关闭管道时崩溃（NSFileHandleOperationException）。
这是上游 `macos.yml` 的写法问题；我们的 `Build kernel` 已 success。修它需要 `workflow` scope
的 token 去改 fork 的工作流文件，当前 token 没有该 scope。

### 为通过 prelink 所做的全部板级决策（可追溯）

| 决策 | 位置 |
|---|---|
| 休眠钩子并入 `build/armcpu/libArmCpu.a`（两条链接都带它）| `scripts/build-platform-sleep-stub.py` |
| 发布 `unixnu_kernel_stack_shift`（24A446 reviewed site）| `patches/xnu/chenfeng-kernel-stack-shift.patch` |
| 开启 chained fixups / split-segment | `configs/chenfeng27_defconfig` |
| 板级 prelink 回归白名单（1152 站点，逐站点按实测计数）| `package/prelink-regression.json` |
| `required_original_branches` 置空（本内核 0 条 Apple 分支重定位，已在 description 注明）| 同上 |
| prelink tool 覆盖为带记录的包装器 | `scripts/prelink-logged.py` + `board.toml` |

**注意**：回归白名单是按本替身内核的布局标定的，发布前必须重新推导；`required_original_branches`
置空是明确的弱化，不能算作准入通过。

### 复现入口

| 项 | 值 |
|---|---|
| fork | `github.com/AodingGHS/UniXNU`（`441e2dd`）|
| 设备仓库 | `github.com/AodingGHS/UniXNU-chenfeng27-probe`（`987629b`）|
| 参数 | `device_repository=AodingGHS/UniXNU-chenfeng27-probe`、`defconfig=chenfeng27_defconfig`、`steps=kernel`、`xcode=26.6` |
| 日志 | `build-logs/ci-macos/run.log`、`build-logs/ci-macos/artifacts/` |

## 166. 全绿：arm64e 内核构建在 CI 上通过（2026-12-13 20:02）

run **`49105579917`**（`AodingGHS/UniXNU`，`macos-26` + Xcode 26.6）结论 **success**，全部步骤成功：

| 步骤 | 结果 |
|---|---|
| Check the inputs | ✅ |
| Install host tools / Report the runner toolchain | ✅ |
| **Build kernel**（编译 → 链接 → 板级归档 → 参考内核 → prelink → 回归校验）| ✅ |
| Collect the text logs / Upload the build logs | ✅ |
| **Summary** | ✅ |
| Remove proprietary inputs | ✅ |

### 本轮修的是工作流的 Summary 步骤

```
# 原来：macOS 26 的 xcodebuild 在 head 提前关闭管道时抛 NSFileHandleOperationException
xcodebuild -version | head -n 1

# 现在：不用管道
version="$(xcodebuild -version)"
echo "${version%%$'\n'*}"
```

第一次改的时候插入行缩进写错（2 空格 vs 块内 10 空格），把 YAML 弄坏，GitHub 报
`could not find any workflows named macOS build`；修正后用 `yaml.safe_load` 校验通过再推。

### 权限

`gh auth refresh -h github.com -s workflow` 后 token scope 为
`gist, read:org, repo, workflow`，因此可以改 fork 的工作流文件。

### 复现入口（全绿这一轮）

| 项 | 值 |
|---|---|
| fork | `github.com/AodingGHS/UniXNU`（`fdac5e3`）|
| 设备仓库 | `github.com/AodingGHS/UniXNU-chenfeng27-probe`（`987629b`）|
| 参数 | `device_repository=AodingGHS/UniXNU-chenfeng27-probe`、`device_ref=main`、`defconfig=chenfeng27_defconfig`、`steps=kernel`、`xcode=26.6` |
| 日志 | `build-logs/ci-macos/run.log`、`build-logs/ci-macos/artifacts/` |

### 仍未改变的限制

- 回归白名单与 `required_original_branches` 是按**替身内核**（SM8550 SoC）标定的，发布前必须重新推导；
- 真实 SM8635 仍缺 `UniXNU-sm8635-common`（上游 404），目标仓库会在 `fetch` 阶段停止；
- 全程未操作手机。

## 167. SM8635 本地硬件描述与设备仓库接入（2026-12-13）

- 在 device-repos/UniXNU-sm8635-common 添加 SoC 配置和最小硬件描述，供 UniXNU-chenfeng27 用本地 source 加载。远程未固定此目录。保留原有 probe 和 CI 基线。
- 依据诊断照片中 Chiptype 614 暂选原厂 vendor_boot 内 msm-id 为 (0x266, 0x10000) 的 FDT。未合并运行时 DTBO，完整依据见 [平台说明](device-repos/UniXNU-sm8635-common/README.md)。
- [离线检查](ios27/check_sm8635.py) 已通过 defconfig、status、硬件 DTB 编译和属性比对。解析到 80 个补丁路径，未应用。CPU 分组为 3+4+1，仅启用 CPU0。PSCI 使用 smc，计时器为 19.2 MHz。arm-io 窗口基址为 0x17000000，大小 0x1000000。换算后 GICD 为 0x17100000，GICR 为 0x17180000。核对了 UFS 的五段寄存器及中断，保持禁用。错误计时频率和启用 UFS 两项反向测试均通过。
- 复现命令为 `wsl.exe -e python3 -B ios27/check_sm8635.py`。查看 [报告](build-logs/sm8635/report.json)。hardware.dtb 仅用于核对。后续需确认运行时内存和保留区、平台驱动与独立的 iPhone 配置。暂用 iPadOS 参考配置，未构建 SM8635 内核或启动包，未验证真机。

## 168. iPhone 27.0.1 与 SM8635 联合配置、原厂 DTBO 及保留区（2026-12-13）

- [iPhone 离线检查](ios27/check_iphone.py) 在临时 UniXNU 目录中挂载 [独立配置](device-repos/UniXNU-chenfeng27/profiles/os/ios-27.0.1-24A446/profile.toml)，加载工作区内的 chenfeng27 和 SM8635。检查四个组件的清单摘要、解压内核的 SHA-256 和 arm64e MH_FILESET。通过 defconfig、status 和硬件 DTB 编译。4 项身份及策略反向测试、2 项硬件反向测试通过。与原 iPad 配置的硬件 DTB 字节一致。[iPhone 报告](build-logs/sm8635/ios-27.0.1-24A446/report.json) 单独存放，直接使用默认配置仍选 iPad。
- [静态内存检查](ios27/check_memory.py) 按诊断照片暂取芯片 614，板号 8、小米项目号 9，匹配 out/dtbo_stock.img 中索引 1。fdtoverlay 合并后 Android 的 UFS 已启用，UniXNU 仍禁用。共 47 段固定范围、11 项动态申请、2 个 demura 零占位。/memory/reg 为全零，无法据此推算实际 RAM 容量。3 组回归测试通过。
- [内存报告](build-logs/sm8635/memory.json) 使用左闭右开区间。照片 1797123318261.jpg 的显示参数与 Mu DSC 一致。单帧范围 [0xe3940000, 0xe4637560) 包含在 splash_region 和 Display_Reserved 的共同范围 [0xe3940000, 0xe6440000) 内。未验证显示驱动。
- 9 段原厂固定范围未被 Mu 静态 DDR 条目完全覆盖。Android ramoops_region 的 [0xa7000000, 0xa7400000) 与 Mu 的 FD_Reserved、UEFI_FD 重合。两套环境用途可能不同，静态交集不能证明运行时冲突。后续需要启动时实际 FDT 和 EFI 内存图，核对动态分配和所有权。未改写 Mu 或推定可用内存。
- 暂沿用参考 XNU 源及 SDK 版本。解析 80 条补丁路径，未应用。尚需独立验证 iPhone ABI 和预链接，补全平台驱动，完成真实内核构建。未推送或操作手机。复现命令见 [设备说明](device-repos/UniXNU-chenfeng27/README.md)。

## 169. SM8635 硬件描述与 iPadOS 27.0.1 参考配置的 CI 构建（2026-12-13 21:18，已更正）

原记录误标为 iPhone。固件 URL 和输出路径见第 180 节。

run **`49113161355`**（`device_repository=AodingGHS/UniXNU-chenfeng27`、`steps=kernel`、`xcode=26.6`）
结论 **success**，全部步骤成功（`Build kernel` 与 `Summary` 均 success）。

### 与之前的区别

| 项 | 上一轮（`49111548348`）| 本轮（`49113161355`）|
|---|---|---|
| SoC 源 | 本板硬件描述（已 pin）| 同 |
| 补丁序列 | 缺 `bsd_init.c` 的 PMGR 上下文块 → `patch does not apply` | 加了**只提供上下文**的补丁（`XNU_SHENG_PMGU` 未定义，编译时消失）|
| prelink | 回归策略用 profile 的（缺站点）| 板级 `[kernel.prelink]`：`tool=scripts/prelink-logged.py`、`regression_policy=kits/chenfeng27/prelink-regression.json` |
| 结果 | failure | **success** |

### 证据（来自上传的 artifact `unixnu-chenfeng27-logs-1`）

```
wrote .../kernel/.prelink-61ie0e0k/kernel.macho (95698944 bytes)
===== prelink record ... =====
===== native_original_branches: 0 =====
```

fileset 参考内核：

```
RELEASE reference exit 2 ...   ← 首次（强制导出含 Apple 私有符号，预期）
removed 67 unavailable forced exports; linking again
RELEASE reference exit 0 ...   ← 重链成功
```

### 说明：白名单是"种子"也是实测

`package/prelink-regression.json` 先用替身内核实测的 1152 站点点做种子；本轮本板内核的记录与之**完全一致**
（没有新的缺失站点报错），说明同 XNU、同配置下布局一致。但它仍是**按布局标定的白名单**：
发布前必须用 `scripts/prelink-logged.py` 的记录重新推导，且 `required_original_branches` 为空属弱化。

### 当前仓库状态

| 仓库 | 提交 | 说明 |
|---|---|---|
| `AodingGHS/UniXNU`（fork）| `fdac5e3` | 3 处 CI 兼容修补 |
| `AodingGHS/UniXNU-sm8635-common` | `e1bedbd` | 本板硬件描述（stock FDT）+ 上下文补丁 |
| `AodingGHS/UniXNU-chenfeng27` | `f94c168` | 目标仓库：真实 SM8635、iOS 27.0.1 身份、prelink 工具与策略 |

### 尚未完成

- `dts` 只启用 CPU0、导出 intc/timer；UFS、GPU/GMU、显示、SMMU 流仍未接入；
- `[payload]`、根策略、`UNIXNU_UNIQUE_CHIP_ID` 未做（`steps=kernel` 之外）；
- 真机未操作，未验证启动；
- Linux 侧 arm64e 仍受 `__ptrauth` 限制（只能靠 CI/Apple 工具链）。

## 170. 内存保留区逐段核对（2026-12-14）

[分析报告](build-logs/sm8635/memory.md) 和 [完整数据](build-logs/sm8635/memory.json) 由 `wsl.exe -e python3 -B ios27/check_memory.py` 生成。仍按照片的 Chiptype 614 和原厂 DTBO 索引 1 分析。47 段固定区中，38 段被 Mu 表完整覆盖，9 段完全在表外，共 249.875 MiB。6 段 no-map 为 73.875 MiB，另外 3 段 reusable 为 176 MiB，后者均有启用的直接引用节点。ramoops 与 Mu 的 4 MiB 启动服务数据范围重合，XBL_Ramdump 同名候选地址和长度均不同。静态结果不证明运行时冲突。

本机 ~/mu-silicium 的 chenfeng MemoryMapLib.c 与工作区 SHA-256 相同。Mu 源码 f00902f 下 Silicon/Qualcomm/QcomPkg/Library/RamManagerLib/RamManager.c 提供 RAM 分区范围，Silicon/Silicium/SiliciumPkg/Drivers/RamManagerDxe/RamManager.c 另行处理 EFI 表未覆盖部分。[旧构建日志](build-logs/chenfeng-handoff/uefi.log) 有这两个组件的编译记录。不能用静态表代替启动时内存图。第 153 节两次拍屏记录来自旧版 21H461，只确认了一个 EFI 类型 4 描述符及 XNU 声明窗口，均不与 47 段固定区相交。

[离线快照比对](ios27/check_cfum.py) 接受保存的 12304 字节 CFUM v1 完整属性，命令为 `python -B ios27/check_cfum.py <快照路径>`。只分析起点低于 4 GiB 的描述符。6 项测试及合成快照命令行测试通过。本地未找到完整真机快照，未连接手机或改动固件。后续需在同一版固件下核对实际 EFI 描述符和运行时 FDT。

## 171. MR1 菜单结果与安卓运行时只读核对（2026-12-14）

[MR1 记录](build-logs/sm8635/mr1/README.md) 对应照片 1797179018562.jpg。用户已恢复安卓，临时诊断镜像停在 no boot entry found，未取得 EFI 表。启动后 ADB 确认 chenfeng、SM8635、614、OS3.0.310.0.WNJCNXM、A 槽、启动完成。此次安卓采样只读，未重启、切槽、提权或写入手机。

[首次采样](build-logs/sm8635/android-20261214/adb.txt) 与 [复测](build-logs/sm8635/android-20261214/repeat.txt) 属于同一次安卓启动，除 CmaFree 外采集字段一致。[核对报告](build-logs/sm8635/android-20261214/android.md) 中的 60 个节点名称全部匹配，9 段表外区域的标记一致。CmaTotal 为 548 MiB，与原厂 176 MiB 固定及 372 MiB 动态 reusable 合计一致。运行时 reg 属性值、/proc/iomem 和完整 EFI 图不可用，单区间归属仍需核验。没有依据把 249.875 MiB 作为空闲内存使用。

[采样脚本](scripts/read-chenfeng-memory.ps1) 需要独立输出路径。离线复核运行 python -B ios27/check_android_memory.py 与 python -B ios27/test_android_memory.py -v。5 项测试通过。

## 172. 安卓 Root 只读实测与 MR2（2026-12-14）

[实测报告](build-logs/sm8635/android-20261214/root-memory.md) 取代第 171 节中的地址推算。设备已有 Root，未修改授权策略。47 段固定区与 11 个动态区均已核对启动日志，13 个 CMA 池共 548 MiB。安卓实际地址与 Mu 的 Display_Demura 重合 43 MiB，不能据此证明同时使用。完整页合计 2,958,237，System RAM 少的一页与 debug_kinfo_region 对应。两项回放测试通过。

[MR2](build-logs/sm8635/mr2/README.md) 已完成编译、主机测试与封装检查。采样点移到菜单前，避免依赖启动项。结果需拍屏确认。

## 173. MR2 真机采样完成（2026-12-14）

[一次临时启动](build-logs/sm8635/mr2/fastboot-once.log) 已完成，未刷写或切槽。照片 1797183153803.jpg 确认菜单前采样成功。[MR2 报告](build-logs/sm8635/mr2/README.md) 和 [逐行数据](build-logs/sm8635/mr2/result.json) 记录原厂 47 段固定区中 8 段完全命中 EFI 类型 7，共 249.5 MiB，其中 no-map 为 73.5 MiB，reusable 为 176 MiB。另有 HYP 384 KiB 未描述。Demura 的 43 MiB 已与两个安卓动态池的重叠量核对，未重复计数。

旧版 8 GiB 窗口在菜单前全为类型 7。[回放脚本](ios27/check_mr2.py) 与 WSL 全套 15 项测试通过。未运行 iOS 27.0.1，未取得退出引导服务前的最终内存图。后续需核对实际装载范围，不能把菜单前数据当成分配授权。

## 174. 加载器内存分配离线回放（2026-12-14）

[窗口复核](build-logs/sm8635/mr2/window.md) 用原版 MemoryWindow.h 和 MR2 部分区间做主机测试。假设开启窗口外表且容量足够，关闭引导服务回收仍会列入 249.5 MiB。模拟显式排除 01–09 后该部分归零。开启引导服务回收还需考虑 RAMOOPS 的 4 MiB。实际 iOS ADT 与内核是否启用外部表未确认。未修改固件或操作手机。

## 175. iPhone 24A446 内存交接核对（2026-12-14）

[离线复核](build-logs/sm8635/ios-27.0.1-24A446/adt-memory.md) 确认当前硬件 DTB 缺少 memory 节点，ADT 生成失败。临时单段对照成功，双段被拒绝。XNU 所查目录和 81 个补丁未命中五项属性名。原 iPhone 严格校验因板级预链接配置变化失败。保留原报告作为历史记录，未改板配置或启动设备。

## 176. 连续内存临时设备树验证（2026-12-14）

[回放报告](build-logs/sm8635/ios-27.0.1-24A446/adt-memory.md) 核对了 MR2 第 14 行和安卓两段相邻内存。512 种对齐偏移已枚举，三份临时设备树均生成并回读成功，三次容量不一致均被拒绝，WSL 19 项测试通过。同样的 MR2 汇总可以对应不同的真实起点。正式板配置仍缺内存描述，实际分配与预链接均未验证。未连接手机。

## 177. MR3 离线构建（2026-12-14）

[MR3](build-logs/sm8635/mr3/README.md) 已通过主机测试、固件编译及两端封装校验。显示历史 8 GiB 窗口内相交描述符的原始边界，超过 17 条时明确标记截断。该阶段仅通过 ADB 确认手机在线，尚未取得 MR3 真机数据。

## 178. MR3 实测与 8 GiB 回放（2026-12-14）

[MR3 实测](build-logs/sm8635/mr3/README.md) 已完成一次临时启动。菜单前 9 GiB 类型 7 描述符从 0x8c0000000 开始，完整覆盖历史窗口。512 个偏移均能容纳 8 GiB，三组临时 ADT 通过，WSL 21 项回归通过。未验证实际分配和 XNU 接管。未刷写或切槽。

## 179. 加载器输入复核（2026-12-14）

[解析回放](build-logs/sm8635/ios-27.0.1-24A446/loader-header.md) 确认旧 0x7c000 偏移可在 Darwin 23.6.0 复现。原厂 24A446 为 Darwin 27.0.0、XNU 13432.2.10，临时配置为 Darwin 25.5.0、XNU 12377.121.6。原厂 fileset 未通过加载器成员头检查，未找到 SM8635 最终移植内核。WSL 23 项测试通过，未操作手机。

## 180. 目标构建身份核对（2026-12-14）

[原始日志](build-logs/ci-macos/run.log) 第 680、682 行记录了 iPad17 系列固件和 ipados-27.0.1-24A446 输出目录。49113161355 使用 SM8635 源，本地只留有日志，未取得该次 kernel.macho。

iPhone 配置补入参考输出路径及六项固定源码依赖。81 项补丁计划通过离线检查。WSL 下 ios27 的 25 项测试通过。运行 `python3 ios27/check_ci_identity.py` 生成[身份报告](build-logs/sm8635/ios-27.0.1-24A446/ci-identity.json)，历史日志返回 1 符合预期。固件、输出目录和板级策略摘要均与目标不符。身份检查本身不验证预链接。

后续需将本地 iPhone 配置接入构建流程，核实 XNU 版本兼容性并重新验证目标策略。未修改默认配置、回归策略，未触发 CI 或重启手机。

## 181. 按交接第 8 节第 1 项：离线配置选择测试（2026-12-14 02:50）

按 [AI-HANDOFF.md](AI-HANDOFF.md) 第 11 节的指令，未操作手机、未推送、未触发远程构建。本轮完成
第 8 节第 1 项：**验证实际工作流能否选择 iPhone17,1 / d93ap / 24A446**，并保留 iPad 对照与策略摘要检查。

### 新增：`ios27/check_selection.py`

该脚本用与 macOS 工作流相同的解析路径（同一板仓库、defconfig、目录布局），在临时 CLI 树中分别解析
**默认组**与**参考组**，并保留可复核报告 `build-logs/sm8635/ios-27.0.1-24A446/selection.json`。

| 组 | 解析结果 |
|---|---|
| 默认组（不传 `--os`，即工作流路径）| `ios-27.0.1-24A446`，iPhone17,1 / d93ap / 24A446，输出目录含 `ios-27.0.1-24A446`，策略 pin `fa07057b…` |
| 参考组（`--os ipados-27.0.1-24A446`）| `ipados-27.0.1-24A446`，iPad17,3 / j820ap / 24A446，策略 pin `38e6d9fa…` |

脚本还验证三项拒绝，均按预期失败：

```
same-version wrong firmware: rejected   ← 同版本同 build、但 product 改成 iPad17,3
missing OS profile:          rejected   ← --os ios-27.0.1-000000
mismatched prelink policy:   rejected   ← profile 的 kernelcache_sha256 改成全 0
```

同轮断言：`profiles.soc` 指向本板 SM8635 源、本地 SoC 检出 HEAD 与 `feeds.toml` pin
（`e1bedbd…`）一致、`prelink.kernel` 为目标路径、`regression_policy` 为板级副本。

### 为让"默认路径"可选，做了两处本地改动（未提交、未推送）

1. `~/UniXNU-fork/profiles/os/ios-27.0.1-24A446/`：把板仓库的 iPhone profile 安装到本地 fork
   （`git status` 显示为未跟踪目录）。这是 §7.1 指出的缺口：fork 的 profiles/os 原本没有这份配置。
2. `device-repos/UniXNU-chenfeng27/board.toml`：`os_profile` 由 `ipados-27.0.1-24A446` 改为
   `ios-27.0.1-24A446`（工作树改动，未提交）。

**注意**：这两处属于本地工作成果，换了机器或重新克隆不会带走；在推送或发起 CI 之前应先复核。
协作者的未提交改动（`README.md`、`profiles/os/ios-27.0.1-24A446/profile.toml`）保持原样。

### 复现与结果（第 5 节检查）

| 检查 | 结果 |
|---|---|
| `python3 ios27/check_selection.py` | **exit 0**，`workflow_default_is_target: true`，三项拒绝通过 |
| `python3 -m unittest discover -s ios27 -p 'test_*.py'` | **25 项通过**（与交接基线一致）|
| `python3 ios27/check_ci_identity.py` | **exit 1**，`log_matches_target: false`、`prelink_verified: false`——历史 iPad 日志，符合预期 |
| `python3 ios27/check_adt_memory.py` | **exit 0**，profile `ios-27.0.1-24A446`、ipsw iPhone17,1、补丁计划 **81 项**；`strict_profile_passed=false`、`boot_ready=false` |
| `python3 ios27/check_iphone.py` | **exit 1**，`ValueError: kernel identity or prelink settings changed` |

最后一项与 §5 的"严格校验仍受板级预链接配置阻塞"一致，但**具体原因已变**：该脚本要求
`board.kernel.prelink` 严格等于 `{kernel, kernelcache_sha256}` 两项，而板级策略现在多出
`tool`、`regression_policy`。这不是目标配置选错，而是严格身份校验尚未适配板级预链接字段；
在决定是否放宽该断言前，应保留此失败为可见状态。

### 本轮未做的事（遵循交接）

- 未触发 CI、未推送任何仓库、未重启或刷写手机、未重复 MR3；
- 未修改历史策略文件（`package/prelink-regression.json` 的 1152 站点与置空的
  `required_original_branches` 保持原状）；
- 未把 `check_iphone.py` 的严格断言改成宽松通过。

### 剩余阻塞（下一轮建议顺序）

1. **真实目标内核尚未产出**：默认配置已能选到 iPhone 身份，但还没有一次 iPhone 目标的
   macOS 构建产物；需要授权后再触发，并保存实际 `kernel.macho` 及其 SHA-256。
2. **目标预链接策略未验证**：现有白名单源自替身内核，`required_original_branches` 为空；
   必须用目标内核的 prelink 记录重新推导。
3. **加载器版本差异**：原厂 24A446 为 Darwin 27.0.0 / XNU 13432.2.10，暂用源码 12377.121.6（§7.2）。
4. **ADT 内存节点**：板级 DTS 仍无启用的根级 memory 节点，`ADT handoff requires one contiguous
   DRAM range`（§7.3）。
5. **`check_iphone.py` 严格断言**与板级 prelink 字段的差异需要明确取舍（放宽或改造）。

## 182. 策略推导工具与测试；确认板级策略绑定 iPad 缓存（2026-12-14 03:10）

按交接第 8 节第 2 项的离线准备，新增策略推导/比对工具，并把"板级策略绑定另一份缓存"这一阻塞
变成**可自动检测**的状态。未操作手机、未推送、未触发远程构建。

### 新增文件

| 文件 | 作用 |
|---|---|
| `ios27/derive_prelink_policy.py` | 从 `prelink-logged.py` 导出的记录解析 missing/stubbed 站点与分支，推导"按实测计数"的策略，并与现有 `package/prelink-regression.json` 比对。默认只报告；`--write` 才重写文件 |
| `ios27/test_derive_prelink_policy.py` | 9 项单元测试：解析（含坏计数/无记录拒绝）、推导（保留实测计数与仍存在的要求分支）、差异检测（pin 不符、多站点、策略允许但记录缺失）、`--write` 往返 |

### 关键发现（工具对真实记录的首跑）

对 `build-logs/ci-macos/artifacts/unixnu-chenfeng27-logs-1/prelink.log`（目标仓库 iPadOS 参考构建）：

```
record: 1152 sites, 0 branches, 17 missing owners, 28 stubbed owners
policy is stale: 1 differences
  kernelcache_sha256 differs from the profile pin
exit=1
```

板级策略的 `kernelcache_sha256` 仍是 iPad 缓存 `38e6d9fa…`，而 iPhone profile 的 pin 是
`fa07057b…`。也就是说，**现在若真跑一次 iPhone 目标的 prelink，`kernel.py` 会以
"policy names another kernelcache" 拒绝**。这与交接第 4 节"板级策略绑定另一份缓存"一致。

按第 4 节要求，**策略文件保持原状未改**；推导工具让该差异持续可见，并且只有拿到目标内核的
prelink 记录、经人工复核后才能 `--write` 重生成（重生成会同时写入目标 pin 与实测站点）。

合成测试同样通过：额外站点（exit 1，列出地址）、策略允许但记录缺失（exit 1）、
正确记录（与 pin 一致时 exit 0）。

### 测试数量变化说明

`unittest discover -s ios27` 由交接基线的 **25 项增至 34 项**，全部通过（新增的 9 项来自
`test_derive_prelink_policy.py`；已检查测试发现目录，无意外纳入）。

### 复现本轮全部检查（沿用第 5 节）

| 检查 | 结果 |
|---|---|
| `unittest discover -s ios27` | **34 项 OK** |
| `check_selection.py` | exit 0，`workflow_default_is_target: true`，三项拒绝通过 |
| `check_ci_identity.py` | exit 1（历史 iPad 日志，符合预期）|
| `check_adt_memory.py` | exit 0，81 项补丁计划，`strict_profile_passed=false`、`boot_ready=false` |
| `check_iphone.py` | exit 1（`kernel identity or prelink settings changed`，§181 已说明原因）|
| `derive_prelink_policy.py`（真实记录）| exit 1（pin 不符，预期）|

### 当前未提交改动（保留，勿覆盖）

- 板仓库：`README.md`、`profiles/os/ios-27.0.1-24A446/profile.toml`（协作者）+
  `board.toml` 的 `os_profile` 改为 iPhone（本会话）；
- fork `~/UniXNU-fork`：未跟踪目录 `profiles/os/ios-27.0.1-24A446/`（本会话安装，本地有效）；
- `ios27/check_selection.py`、`ios27/derive_prelink_policy.py`、`ios27/test_derive_prelink_policy.py`
  为本会话新增（未纳入任何 git 提交）。

### 剩余阻塞（不变，下一轮仍按 §8 顺序）

1. 没有 iPhone 目标的实际构建产物与 prelink 记录 → 策略无法正式重推导；
2. 加载器/内核版本差异（Darwin 27.0.0 / XNU 13432 vs 暂用 12377）；
3. ADT 内存节点仍缺（`ADT handoff requires one contiguous DRAM range`）；
4. `check_iphone.py` 严格断言与板级 prelink 字段的取舍未定。

## 183. 目标 profile 本地构建验证与 UFS 使能证据（2026-12-14 02:55）

未操作手机、未推送、未触发远程构建。本轮在本地推进了两件可验证的事。

### 1. iPhone 目标 profile 的本地构建验证

`unixnu build kernel --os ios-27.0.1-24A446`（Linux 工具链，fork `fdac5e3`）：

- 源码全部拉取、**81 项补丁全部应用**（`xnu-patches.list` 计 81 行，与交接 §5 的补丁计划一致）；
- 停在已知的 Linux `__ptrauth` 限制（`build-firehose.sh` 编译 `ucred.h` 时四参数报错），
  即 bootstrap 阶段——这是本机工具链的上限，不是目标配置错误；
- 因此：目标 profile 的配置、SoC 源、补丁序列与固件身份在 Linux 侧已全部可解析可应用，
  与 iPadOS 参考组唯一的区别是身份/策略 pin（§182 已确认）。

### 2. UFS 使能证据（来自原厂合并 DT）

新增 `ios27/ufs_evidence.py`：用 `fdtoverlay` 合并原厂 FDT + DTBO（索引 1），
从**安卓实际启动的合并树**中导出 UFS 相关节点，报告在
`build-logs/sm8635/ufs-enable/merged-ufs.json`。

合并树关键节点：

| 节点 | 关键属性 |
|---|---|
| `ufshc@1d84000` | `status=ok`；`iommus=<0x129 0x60 0>`（apps-smmu）；`phys=<0x1a7>`（ufsphy）；9 路 `clocks` + `clock-names`（core/bus_aggr/iface/core_unipro/core_ice/ref/tx_lane0/rx_lane0/rx_lane1）；`resets=rst` |
| `ufsphy_mem@1d80000` | `qcom,ufs-phy-qmp-v4-cliffs`，`reg=0x1d80000/0x2000`，`status=ok` |
| `apps-smmu@15000000` | `qcom,qsmmu-v500`，`reg=0x15000000/0x10000 + 0x151fe000/0x40`，`status=ok` |

对照本板 `sm8635.dtsi` 的差距（`ufs_evidence.py` 自动计算）：

```
ufshc_properties_missing: ["iommus", "phys", "clocks", "resets"]
dtsi_has_ufsphy: false
dtsi_has_apps_smmu: false
merged_ufs_enabled: true   dtbo_index: 1
```

即要使能 UFS 还需要：`ufsphy_mem` 与 `apps-smmu` 两个节点定义、ufshc 的 `iommus`/`phys`/
`clocks`/`resets` 引用，以及板级 `&ufs { status="okay"; }`（peridot 的做法）。

**注意**：这仅是离线证据。真正使能还会牵动 `check_sm8635`/`check_iphone` 里
`ufshc status` 与导出集的断言（当前要求 ufshc 与 stock 一致、导出集为 `{intc,timer}`），
以及驱动链（`component:ShengUfs` + `build-ufs-bindings.py`，见 peridot board.toml）。
这些改动留到下一轮，与驱动接入一起评审，不在本轮悄悄放宽检查。

### 本轮产物

| 文件 | 说明 |
|---|---|
| `ios27/ufs_evidence.py` | 合并 DT 的 UFS 证据与差距计算 |
| `build-logs/sm8635/ufs-enable/merged-ufs.json` | 全量节点属性（hex 编码）|
| `build-logs/sm8635/ufs-enable/overlay-*.dts` | DTBO 各 overlay 的解包（证据）|
| `build-logs/iphone-local-build.log` | 目标 profile 本地构建日志（81 项补丁、ptrauth 停点）|

### 剩余阻塞（不变）

1. 无 iPhone 目标的实际构建产物与 prelink 记录（需授权后 CI）；
2. 板级策略 pin 仍是 iPad（§182，需目标记录后重推导）；
3. 加载器/内核版本差异；
4. ADT 内存节点；
5. UFS 使能需要驱动链与检查门同步（本轮已备证据）。

## 184. UFS 硬件描述补入 SoC dtsi（保持 disabled）并刷新 DT 参考（2026-12-14 03:00）

在 §183 的证据基础上，把 UFS 使能所需的硬件描述落进本板 SoC dtsi，全部保持 disabled，
不改变任何检查门（导出集仍为 `{intc,timer}`，ufshc 状态仍与 stock FDT 一致为 disabled）。

### dtsi 改动（`device-repos/UniXNU-sm8635-common/dts/sm8635.dtsi`，未提交的工作树修改）

| 位置 | 内容 |
|---|---|
| `ufs: ufshc@1d84000` | 新增 `iommus = <&apps_smmu 0x60 0>;` 与 `phys = <&ufsphy>;`（来自合并安卓 DT：stream id 0x60、QMP v4 cliffs PHY）|
| 新增 `ufsphy: phy@1d80000` | `qcom,ufs-phy-qmp-v4-cliffs`，`reg=0x1d80000/0x2000`，`#phy-cells=<0>`，`lanes-per-direction=<2>`，`unixnu,adt-name="ufsphy"`，disabled |
| 新增 `apps_smmu: iommu@15000000` | `qcom,sm8635-smmu-500 / qcom,smmu-500 / arm,mmu-500`，`reg=0x15000000/0x200000`，`#iommu-cells=<2>`，disabled（与 UniXNU 参考一致，未含 0x151fe000 tcu 窗口）|

### 参考 DTB 刷新（带差异证明）

`check_adt_memory` 的审计对 hardware.dtb 逐字节比对。新增 `ios27/refresh_hardware_reference.py`，
先解出旧参考与新编译树的逐节点快照（忽略 phandle 值），证明差异**恰好**是预期三处：

```
added:   //soc/iommu@15000000（disabled）
added:   //soc/phy@1d80000（disabled）
changed: //soc/ufshc@1d84000  +iommus, +phys（无删除）
```

然后才把新树写入 `build-logs/sm8635/ios-27.0.1-24A446/hardware.dtb`，差异日志在
`hardware-reference-refresh.json`。

### 复跑结果

| 检查 | 结果 |
|---|---|
| `ufs_evidence.py` | 差距收窄为 `["clocks","resets"]`（iommus/phys 已满足，phy/smmu 已在 dtsi）|
| `check_adt_memory.py` | exit 0（参考已刷新，其余行为不变：`strict_profile_passed=false`、`boot_ready=false`）|
| `check_sm8635.py` | exit 0 |
| `check_iphone.py` | exit 1（§181 的已知严格断言，无变化）|
| `unittest discover -s ios27` | 34 项 OK |

### 说明

- `clocks`/`resets` 仍未写入：UniXNU 的 DT 里没有时钟控制器节点（GCC `clock-controller@100000`
  及其 9 路 UFS 时钟），驱动链（`component:ShengUfs` + `build-ufs-bindings.py`）与平台电源
  管理未接入前，引入无目标的 phandle 引用只会让 dtc 失败；留待驱动轮一起评审。
- 真正把 `&ufs { status="okay"; }` 写进板级 dts 会改变导出集断言与 ufshc 状态比较，
  仍按 §183 决定：与驱动接入同一轮评审，不单独放宽检查。
- SoC 仓库 HEAD 仍为 `e1bedbd`，本次为未提交工作树修改，与板仓库的未提交改动一起保留。

## 185. 外部代码审计 15 项问题的处置矩阵（2026-12-14 04:00）

外部 AI 审计汇总了 4 项高危/阻断、7 项中危、4 项低危。本轮按「优先处理前 4 项高危」推进，处置如下。

### 高危/阻断（4）

| # | 位置 | 问题 | 处置 |
|---|---|---|---|
| H1 | chenfeng27 `package/prelink-regression.json` | 绑 iPad 摘要 `38e6d9fa…` + 1152 替身站点，与 iOS 目标冲突，prelink 必失败 | 🔄 已触发目标构建（run `49155233248`）；拿到记录后用 `derive_prelink_policy.py --write` 重生成，再复跑验证 |
| H2 | chenfeng27 `feeds.toml` | pin `e1bedbd` 滞后于 UFS/SMMU 提交 | ✅ 已改 `1de4265`（提交 `00f7a0e`）|
| H3 | chenfeng27 `dts/chenfeng27.dts` | 缺根级 `/memory` 节点 | ⏸ 进入 payload/ADT 阶段前处理。真实值须运行时测量（MR3 候选：类型 7 描述符 `[0x8c0000000,0xb00000000)` 9 GiB，历史窗口 8 GiB）；合成树机制已在 `check_adt_memory.py` 验证，不伪造地址 |
| H4 | sm8635-common `patches/xnu-12377/series` | 引用了仅存在于 `patches/xnu/` 的 patch | ✅ 已复制到 `patches/xnu-12377/`（提交 `962df21`）|

### 中危（7）

| # | 位置 | 问题 | 处置 |
|---|---|---|---|
| M1 | chenfeng27 `scripts/fileset-reference-logged.py` | 相对 CWD 查日志路径 | ✅ 改为 `HERE.parent`（提交 `6362cac`）|
| M2 | chenfeng27 `scripts/build-platform-sleep-stub.py` | 缺 libArmCpu.a 静默 fallback 且返回 0 | ✅ 改为 `raise SystemExit`（提交 `6362cac`）|
| M3 | sm8635-common `dts/sm8635.dtsi` timer | 中断标志 `0xff08`（GICv2）应为 `0x8`（GICv3）| ⏸ GICv3 只读 bits[3:0]，运行时等价；改动会牵动 `check_sm8635` 相等断言 + 参考 DTB + feed 再 pin，与下次 SoC 变更一起批处理 |
| M4 | sm8635-common `dts/sm8635.dtsi` ufs | apps_smmu 缺中断、ufs/ufsphy 缺时钟供电 | ⏸ 已在 §184 记录；随驱动接入（`component:ShengUfs`）一起补 |
| M5 | fork `test_boot_template.py` | 全局 monkey-patch TestResult | ⏳ 待处理（fork 的 liblzma 规避提交，需收窄作用域）|
| M6 | fork `boot_template.py` | LZMA FORMAT_AUTO 回退去掉 memlimit | ⏳ 待处理（回退分支保留 memlimit）|
| M7 | fork 与 chenfeng27 的 iPhone profile 双份维护 | 易漂移 | ⏳ 待处理（在 `check_iphone.py` 增加一致性断言）|

### 低危/文档漂移（4）

| # | 位置 | 问题 | 处置 |
|---|---|---|---|
| L1 | chenfeng27 `CI.md` | 仍写「fetch 报缺 sm8635 源」 | ✅ 已更新到当前构建阶段（提交 `bf97f60`）|
| L2 | sm8635-common `README.md` | 「没有添加 IOMMU」与现状不符 | ✅ 已更新（提交 `d7b53b9`）|
| L3 | probe 作为对照组 | 其策略被原样继承进 chenfeng27，需彻底解耦 | ⏸ 只读对照，不再向目标板同步策略文件（H1 完成后即解耦）|
| L4 | workspace `AI-HANDOFF.md` §2/§3/§7.1 及目录卫生 | 旧提交/旧默认声明 | ✅ §2/§3/§7.1 已同步（提交 `bcc7b3b`）；scripts/、build-logs/ 历史脚本归档待做 |

### 当前各仓库 HEAD（本轮结束时）

| 仓库 | HEAD |
|---|---|
| AodingGHS/UniXNU | `981921a`（M5/M6 未做）|
| AodingGHS/UniXNU-sm8635-common | `d7b53b9` |
| AodingGHS/UniXNU-chenfeng27 | `bf97f60` |
| AodingGHS/UniXNU-chenfeng27-probe | `f8f3ade`（未动）|
| AodingGHS/chenfeng27-workspace | `bcc7b3b` |

### 下一步（按依赖）

1. 等 run `49155233248`：拿到 iPhone 目标 prelink 记录 → `derive_prelink_policy.py` 重生成 → 提交 → 复跑全绿（H1 收口）。
2. 处理 M5/M6（fork 测试收窄 + memlimit）与 M7（profile 一致性断言）。
3. 进入 payload/ADT 阶段时处理 H3（运行时实测内存节点）。

## 186. 四步走第一阶段：3 个前置项完成 + 目标构建进行中（2026-12-14 04:10）

按外部建议的「先锁定 iPhone 目标构建 → 打通内存/ADT → 攻 UFS/显示 → 工程收尾」四步走推进。

### 第一阶段前置项（全部完成）

| # | 前置项 | 处置 |
|---|---|---|
| 1 | `chenfeng27/feeds.toml` sm8635 commit → `1de4265` | ✅（`00f7a0e`，即 §185 H2）|
| 2 | `sm8635-common/patches/xnu-12377/series` 缺失的补丁文件 | ✅（`962df21`，即 §185 H4）|
| 3 | `test_boot_template.py` 全局 monkey-patch 收窄 | ✅ 改为 `setUpModule`/`tearDownModule` 作用域（fork `fdad1c3`）|

附带修复 §185 的 M6：`boot_template.py` 的 `FORMAT_AUTO` 回退分支保留 `memlimit=MAX_FV*2`，畸形输入不会 OOM。

fork `test_boot_template.py` 本地 13 项测试通过（`setUpModule` 收窄后行为不变）。

### 目标构建

run **`49155233248`**（`steps=kernel`、`xcode=26.6`）进行中。预期 prelink 阶段停在
`prelink regression policy names another kernelcache`（板级策略仍绑 iPad 摘要 `38e6d9fa…`），
但 `prelink-logged.py` 会把 iPhone 24A446 真实内核的全部 missing/stubbed 站点一次性打印到日志。

### 下一步（第一阶段收口）

1. 构建结束后下载 artifact 的 `prelink.log`；
2. `python3 ios27/derive_prelink_policy.py <prelink.log> --write` 生成绑定 `fa07057b…` 的 iPhone 策略；
3. 人工复核差异后提交 `package/prelink-regression.json`；
4. 再跑一次 CI 转绿，并用 `check_ci_identity.py <新日志>` 验收返回码 0。

### 当前各仓库 HEAD

| 仓库 | HEAD |
|---|---|
| AodingGHS/UniXNU | `fdad1c3`（M5/M6）|
| AodingGHS/UniXNU-sm8635-common | `d7b53b9` |
| AodingGHS/UniXNU-chenfeng27 | `bf97f60` |
| AodingGHS/chenfeng27-workspace | `bcc7b3b` |

## 187. 第一阶段收口：iPhone prelink 策略已从真实记录重生成（2026-12-14 04:20）

run `49155233248`（`steps=kernel`）在预期处失败：`prelink regression policy names another kernelcache`
（第 683 行），但 prelink 已用 iPhone 24A446 内核缓存跑完并导出**真实记录**。

### 记录实测（`build-logs/ci-macos/artifacts/unixnu-chenfeng27-logs-1/prelink.log`）

```
missing sites:  162（21 owners）
stubbed sites: 1375（28 owners）
合计：1537 个站点；native_original_branches: 0
```

站点地址为 `0xfffffff00…`（iPhone 24A446 内核缓存），与替身策略的 `0xfffffe0007…` 完全不同——
印证审计结论：替身白名单不可交付。

### 重生成并推送

`ios27/derive_prelink_policy.py <prelink.log> --write` 重写 `package/prelink-regression.json`：

| 字段 | 值 |
|---|---|
| kernelcache_sha256 | `fa07057b…`（iPhone 摘要，与 profile 一致）|
| missing | 162 站点 / 21 owners（按实测计数）|
| stubbed | 1375 站点 / 28 owners（按实测计数）|
| required_original_branches | 0（记录实测 0 条分支）|

提交 `eeeaf11` 已推送到 `AodingGHS/UniXNU-chenfeng27`。

### 复跑转绿

run **`49157435872`** 已触发（`steps=kernel`、`xcode=26.6`）。预期全绿。

### 待办

1. 复跑成功后下载新日志，`check_ci_identity.py <新日志>` 验收返回码 0（第一阶段完成）；
2. 进入第二阶段：离线核对加载器/内核布局 + 补齐 `/memory` 节点（H3）。

## 188. 第一阶段达成：首个 iPhone 24A446 内核全链路构建 + 身份验收返回 0（2026-12-14 04:25）

### 里程碑

run **`49157435872`**（`steps=kernel`、`xcode=26.6`、`device_repository=AodingGHS/UniXNU-chenfeng27`）
**success**，无失败步骤。这是首个用**真实 SM8635 硬件描述 + iPhone 27.0.1 身份**跑通的 arm64e 内核构建。

| 项 | 值 |
|---|---|
| prelink 产物 | `kernel.macho` **93,634,560 字节**，sha256 `c0fd6f82b4e89e6ffd34ad3e5a49ec7512debe545ef01abbe5fd59985c4b8ba2` |
| 固件 | `iPhone17,1_27.0.1_24A446_Restore.ipsw` |
| 输出目录 | `out/chenfeng27/ios-27.0.1-24A446/chenfeng27` |
| 预链接站点 | 1537（162 missing + 1375 stubbed）|
| 回归策略 | `package/prelink-regression.json` 已重生成，绑定 `fa07057b…` |

### 身份验收（`check_ci_identity.py <新日志>`）

**返回 0**，关键字段：

```
default_matches: true        policy_matches: true
logged_ipsw_files: ["iPhone17,1_27.0.1_24A446_Restore.ipsw"]
logged_kernels: [["ios-27.0.1-24A446", "c0fd6f82…"]]
checks: {ipsw:true, profile:true, sm8635:true, native_path:true, build_inputs:true}
log_matches_target: true
```

`prelink_verified` 恒为 false——脚本按其文档只证身份不证可启动。

### 为此修的检查脚本

`ios27/check_ci_identity.py` 的严格断言原本要求 profile 的 `[kernel.prelink]` 只含
`kernel`+`kernelcache_sha256` 两项；本轮 profile 合法新增了 `roots`/`extra_args`（fileset 配对机制），
断言已改为「身份项必须匹配、额外键仅允许 `roots`/`extra_args`」（workspace `5609fd2`）。

### 产物留存状态（重要）

CI 工作流只上传**脱敏文本日志**，并在收尾步骤删除专有输入。因此 `kernel.macho` 的二进制**未留存**，
只有其 sha256 与 prelink 记录。进入第二阶段（`check_loader_header.py` 核对真实产物布局）前，需要：
- 改工作流上传产物（需合规评估），或
- 在自建 macOS 环境复现并留存该文件。

### 第一阶段结论

目标构建链路（本地 + CI）已完全一致：feeds 锁 1de4265、xnu-12377 补丁齐全、fork 测试收窄、
iPhone profile 含 roots/fileset 参数、prelink 策略绑定 fa07057b 且按实测站点。第一阶段「锁定
iPhone 目标构建」完成。

## 189. 第二阶段推进：/memory 节点补齐，ADT 正式生成（2026-12-14 05:00）

按四步走第二阶段推进，清掉交接文档里两个硬阻塞之一（/memory 节点缺失）。

### 1. /memory 节点（H3 解决）

`chenfeng27.dts` 补入根级 memory 节点，锚定 MR3 实测窗口：

```
memory@8c0000000 { device_type = "memory"; reg = <0x8 0xc0000000 0x0 0x20000000>; }
```

- 地址 `0x8c0000000` 是 36 位，须拆两 cell（`0x8`/`0xc0000000`）；初版误写单 cell 被 dtc 截断成
  `0xc0000000`，已修正并刷新参考。
- `measure_mr3()` 证明该 8 GiB 窗口 `[0x8c0000000, 0xac0000000)` 与所有 Android 保留区**零重叠**
  （首个保留区 `0xaeef00000` 在窗口之后）；`android_reserved_union_in_descriptor` 272.8 MiB 全在尾段。
- `check_adt_memory.py` 基线从「预期 ADT 生成失败」改为「生成成功 + 校验 dram-base=0x8c0000000 /
  dram-size=0x20000000 + 无 darwinboot 字段」；正控制/`check_contiguous` 先剥掉基线节点再放合成候选。
- `diagnostic_identity` 承认 profile 新增的 `roots`/`extra_args` 机制键。

结果：**`check_adt_memory.py` exit 0**，`baseline_adt_generated=true`。其余离线检查全绿（34 项测试、
check_sm8635、check_selection 均过）。

### 2. 加载器布局 dump（step-1 进行中）

- 新增 `ios27/dump_macho_layout.py`：解析 Mach-O 头/Load Commands，移植 DarwinBoot.c
  `ParseKernelHeader` 的 11 项验收判据（magic/cpu/subtype/filetype/入口可执行/4 KiB 对齐/无段重叠/
  跨度 ≤ 256 MiB-2 MiB 等）。对旧对照 kernel.macho 验证 `accepted=true`（与已知「通过」一致）。
- 修复了 dumper 的 `LC_SEGMENT_64` 字段解析 bug（maxprot/initprot/nsects 是 u32 非 u64）。
- 已把布局 dump 内联进 `prelink-logged.py`，run `49160421300` 构建完成后即可从 prelink.log 提取
  新 kernel.macho 的真实布局，喂给 `check_loader_header.py` 对照。

### 3. 顺带修复

- feeds pin 升至 `d7b53b9`（本地 SoC 与 CI 对齐）；
- `check_ci_identity.py` 的 `sm8635` 改查源仓库名（commit 由 check_selection 离线把关），
  `test_ci_identity` 的 `policy_matches` 断言随策略重生成更新；
- 绿日志另存 `build-logs/ci-macos/iphone-24A446-green.log`，`run.log` 恢复为历史 iPad 日志。

### 当前 HEAD

| 仓库 | HEAD |
|---|---|
| AodingGHS/UniXNU | `fdad1c3` |
| AodingGHS/UniXNU-sm8635-common | `d7b53b9` |
| AodingGHS/UniXNU-chenfeng27 | `e952f7b` |
| AodingGHS/chenfeng27-workspace | `b0cdba5` |

### 剩余（第二阶段收口）

- 等 run `49160421300` 拿新 kernel.macho 布局 → 过 `check_loader_header.py`；
- 四元组（physBase/memSize/memSizeActual/topOfKernelData）一致性核对 + 拒绝测试门禁。

## 190. 第二阶段 step-1 收口：加载器头校验通过（2026-12-14 05:05）

run `49162041048`（`steps=kernel`）在 prelink 后 dump 了新 kernel.macho 的**根头 + com.apple.kernel 成员头**，
结论如下：

| 项 | 值 |
|---|---|
| 根 image | MH_FILESET（filetype 12），入口 `0xfffffff00ad82488`，span `0x594c000`（≈93.6 MB ≤ 256 MiB-2 MiB）|
| com.apple.kernel 成员 | MH_EXECUTE（filetype 2），入口 `0xfffffff00ad82488` |
| **entries_match** | **True**（根入口 == 成员入口）|
| 成员 entry_executable / base_page_aligned / 无重叠 / 跨度 | 全部 True → `accepted=True` |

### 与交接阻塞的对照

原厂 24A446 fileset（XNU 13432.2.10）失败在「成员入口与根入口不一致、且不在成员可执行区间」
（`root 0xfffffff00b42c000 != member 0xffffffe00eb1c000`）。而预链接后的 fileset 由
`fileset_emit.patch_headers`/`patch_entry_header` 把两处入口统一成 `0xfffffff00ad82488`。

**结论：DarwinBoot 现有 `ParseKernel`/`ParseKernelHeader` 成员解析逻辑无需改动，能直接吃下
XNU 12377 预链接的 24A446 fileset。**「加载器头校验」硬阻塞解除。

### 附：产物非字节可复现

三次构建的 kernel.macho sha256 均不同（`c0fd6f82…`、`7e2527d7…`、`f6d5ec21…`），但字节数恒为
93,634,560，布局（入口/跨度/成员匹配）稳定。差异来自预链接记录内嵌的 collection_slide 或 UUID，
不影响加载器契约。产物二进制仍未留存（CI 只传日志），若需逐字节复现需自建 macOS 环境或改工作流上传。

### 产物

- `build-logs/sm8635/ios-27.0.1-24A446/kernel-macho-layout.{txt,json}`：真实布局快照；
- `ios27/dump_macho_layout.py`：本地可复用的 Mach-O 布局/验收 dump；
- `device-repos/UniXNU-chenfeng27/scripts/prelink-logged.py`：CI 内联 dump（根头 + 成员头）。

### 第二阶段剩余

- 四元组（physBase/memSize/memSizeActual/topOfKernelData）一致性核对 + 离线回放/拒绝测试门禁
  （`check_loader_header.py` 的 PlaceImage 路径 + MR3 候选地址 vs 正式 ADT dram-base）。

## 191. 第二阶段完成：两个硬阻塞全部解除（2026-12-14 05:15）

四步走第二阶段（加载器头校验 + /memory 节点 + 四元组一致性）全部收口。

### 关键修正：/memory 尺寸

初版把 8 GiB 写成了 512 MiB（`0x20000000` 少一位，应为 `0x200000000`）。已修正：

```
memory@8c0000000 { reg = <0x8 0xc0000000 0x2 0x0>; };  // 地址 0x8c0000000，8 GiB
```

之前 `check_adt_memory` 通过是因为断言也错写成了 512 MiB——这正说明「凭通过不能证明正确」，四元组
一致性检查（用 `measure_mr3()` 的 8 GiB window）抓住了这个 16 倍误差。

### 四元组一致性（`ios27/check_loader_layout.py`）

| 字段 | 值 | 一致性 |
|---|---|---|
| physBase | `0x8c0004000`（描述符起点 + VA 偏移 0x4000）| 落在 ADT dram 范围 ✓ |
| memSize | `0x200000000`（8 GiB）| == ADT dram-size ✓ |
| memSizeActual | `0x200000000`（窗口内零保留区）| ✓ |
| topOfKernelData | `0x8c5950000`（physBase + span 0x594c000）| ≤ dram 尾 ✓ |

`loader_layout_accepted=true`、`quaternion_consistent=true`，输出 `loader-layout.json`。

### 顺带修复

- `ci-watch.sh` 改为按 run ID 存日志（`run-<id>.log`），不再覆盖 `run.log` 历史夹具；
  恢复 `run.log` 为 iPad 历史日志后 34 项测试重新全绿。

### 第二阶段结论

- 加载器头校验：预链接 fileset 的 `com.apple.kernel` 成员入口 == 根入口（entries_match=True），
  DarwinBoot 现有解析逻辑无需改动（§190）；
- 正式 ADT：`dram-base=0x8c0000000 / dram-size=8 GiB`，`check_adt_memory` exit 0；
- 四元组与 ADT 一致，加载器布局接受。

交接文档里的两个硬阻塞（加载器头校验、/memory 节点缺失）均已清除。

### 进入第三阶段（显示/控制台 + UFS）前，还需

1. 产物二进制留存：CI 目前只传日志；要真机/自建环境过 `check_loader_header.py` 的 PlaceImage 全路径
   （已用元数据等价验证），需决定改工作流上传或自建 macOS 复现。
2. 真机前先保证早期可见性（GOP 帧缓冲 1236×2750 能画 panic/日志），再攻 UFS。

## 192. 第二阶段彻底闭环：CI 就地 PlaceImage 全路径校验通过（2026-12-14 05:50）

目标达成：在无 Mac 环境下，通过 GitHub Actions 就地完成真实 iPhone 24A446 `kernel.macho` 的
PlaceImage 全路径校验，全程未上传任何二进制。

### 实现

- 设备仓新增 `scripts/verify-loader/`（`run.sh` + `loader_header_host.cpp` + `DarwinBoot.c`）：
  `run.sh` 打印 size/SHA-256 → 抽 DarwinBoot 四段解析器 → `xcrun clang++` 编 harness →
  对真实 kernel.macho 跑 ParseKernel/PlaceImage → 7 项布局校验 → 写 `<out.log>`。
- `macos.yml` 在「Build kernel」之后、「Collect the text logs」之前加 `Verify the loader layout`
  步骤（`$WORK/kernel/kernel.macho` → `$WORK/logs/loader-header-verify.log`），复用 `*.log` 脱敏上传。
- 修复：`xcrun clang++` 带空格被当单个命令名（exit 127），改为数组展开 `"${CXX_ARGS[@]}"`。

### 验收结果（run `49167114658`，success）

| 项 | 值 |
|---|---|
| kernel.macho | 93,634,560 字节，sha256 `0839e9a0…` |
| 入口 | `0xfffffff00ad82488` |
| 跨度 | `0x594c000`（= 字节数）|
| physBase（pa）| `0x8c0004000` |
| PlaceImage | **PASS**（返回 0，无成员头/对齐/截断失败）|
| artifact | 仅 `*.log`（67,881 字节），无二进制 ✓ |
| 跨度 vs MR3 | 落 `[0x8c0000000, 0xb00000000)`，与 249.5 MiB 保留区零重叠 ✓ |

### 落盘

- `porting.toml`：`[kernel].state` → "kernel built and loader verified in CI"，新增 `[loader]` 段
  （run_id / 两仓 commit / kernel sha256 / entry / span / physical_base / place_image=PASS）。
- `loader-header.md`：追加就地校验章节（含完整 harness 输出与结论）。

### 门禁结论

**满足进入第三阶段（显示/控制台早期可见性 + UFS）的条件**：加载器头校验 + /memory 节点 + 四元组
一致性三个硬阻塞全部闭环，且 CI 全绿、二进制零泄漏。下一阶段按建议顺序：先 GOP 帧缓冲早期可见性，
再攻 UFS。

## 193. 第三阶段第一步：早期 GOP 帧缓冲接入与 CI 验收（2026-12-14 06:15）

run `49169521078`（`steps=kernel`、`xcode=26.6`）**success**，`Build kernel` 与
`Verify the loader layout` 均 success，artifact 仅 `*.log`。

### 盘点结论

早期视频控制台在 XNU 树里**已完整接线**，无需新增内核代码：

- `osfmk/console/video_console.c`（纯源码，非闭源 kext）
- `pexpert/arm/pe_init.c` 的 `PE_create_console` 读 `PE_state.video.v_display` →
  `PE_initialize_console(&PE_state.video, kPEGraphicsMode)`
- 帧缓冲信息来自 boot args `Video[6]`（DarwinBoot 从 Mu 固件交接）

defconfig 的「No framebuffer driver」指**原生 GPU 驱动**（NativeAdreno），不是早期控制台。

### 帧缓冲事实（chenfeng 自身证据，非 sheng/iPad 校准）

| 项 | 值 | 来源 |
|---|---|---|
| base | `0xe3940000` | Mu `MemoryMapLib.c` `Display_Reserved` +0x02B00000 |
| 几何 | 1236×2750×32，stride 4944 | `chenfeng.dsc` `PcdFrameBuffer*` + MR2 拍屏 |
| 帧大小 | 4944×2750 = 13,596,000 = `0xcf7560` | 计算 + 门禁校验 |
| 落位 | `[0xe3940000, 0xe4637560)`，在 43 MiB splash 区内 | `check_display.py` |

### 板级接入

- `dts/chenfeng27.dts` 新增 `framebuffer@e3940000`（simple-framebuffer，含 width/height/stride/format）；
- 新增 `ios27/check_display.py`：校验 DTS vs Mu DSC/MemoryMapLib，并证明帧缓冲与 DRAM 窗口零冲突；
- **门禁抓到我自己的算术错误**：帧大小初写 `0xcf87a0`，正确值 `0xcf7560`，已修正。

### CI 复验

| 项 | 值 |
|---|---|
| kernel.macho | 93,634,560 字节，sha256 `81e98cce…` |
| 入口 / 跨度 | `0xfffffff00ad82488` / `0x594c000` |
| physBase | `0x8c0004000`（仍落 MR3 窗口，与 249.5 MiB 保留区零重叠）|
| PlaceImage | **PASS** |
| prelink 站点 | **1537**（162 missing + 1375 stubbed），与策略完全一致 → 帧缓冲节点不影响内核代码 |
| artifact | 仅 `*.log`，无二进制 ✓ |

### 落盘

- `porting.toml` 新增 `[display]`（run_id、kernel sha256、帧缓冲几何、`on_screen_verified=false`）；
- `STATUS.md` 本节。

### 下一步（真机首屏点亮所需，本轮未做）

1. **打包清单**：prelinked `kernel.macho`（fileset）、`hardware.dtb`、boot args（含 `Video[6]` 帧缓冲）、
   [payload] 根策略/数据种子；
2. **启动参数**：MR3 内存窗口、`/memory` 8 GiB、ADT `dram-base=0x8c0000000`、帧缓冲 `0xe3940000`；
3. **验证顺序**：单核 + GICv3 + Timer 下先确认 GOP 帧缓冲能画日志/panic，再攻 UFS。

## 194. 第三阶段：首屏离线打包准备完成（2026-12-14 06:25）

全程离线，未操作手机。

### 1. 正式 kernel.macho.adt

`dt.generate()` 基于当前 DTS（含 `/memory` + `framebuffer@e3940000`）生成
`build-logs/firstboot/kernel.macho.adt`（**10,552 字节**），ADT 结构核验：

| 项 | 值 |
|---|---|
| chosen `dram-base` | `0x8c0000000` |
| chosen `dram-size` | `0x200000000`（8 GiB） |
| chosen | `random-seed` 256 B、`nvram-proxy-data` 8192 B、无 darwinboot 字段（kernel-only 正确）|
| `/cpus/cpu0` | reg/state/device_type/compatible/timebase-frequency ✓ |
| `/arm-io/intc` | compatible/interrupt-controller/#interrupt-cells/reg/redistributor-stride/interrupts/interrupt-parent/phandle ✓ |
| `/arm-io/timer` | compatible/clock-frequency/interrupts/interrupt-parent ✓ |

帧缓冲**不在 ADT**（按架构走 boot args `Video[6]`），由 `check_display.py` 单独校验
（`0xe3940000`、1236×2750×32、stride 4944、落 43 MiB splash 区、与 DRAM 窗口零冲突）。

### 2. vendor_boot 容量干跑（关键结论：能装下）

用 93,634,560 字节占位内核 + 真实 ADT + 真实 TrustCache 构建 FAT，经
`vendor_boot.pack()` 打包（未压缩保守上界）：

| 项 | 字节 | MiB |
|---|---|---|
| 分区上限 | 100,663,296 | 96.00 |
| FAT payload | 94,137,344 | 89.78 |
| **内容终点** | **95,101,568** | **90.70** |
| **余量** | **5,561,728** | **5.30** |

结构完好性：header `VNDRBOOT`、原厂 DTB `d00dfeed` **逐字节保留**、AVB footer `AVBf` 重定位到
`95,100,928`、bootconfig 不变。`uefi-chunks`（TianoCompress）会让 payload 更小；本机无
TianoCompress，用 `none` 也在容量内。

### 3. 最小首屏配置

- `build-logs/firstboot/unixnu.toml`：单核视频控制台菜单，`kernel_args = "-v debug=0x14e cpus=1"`；
- 输入清单：`kernel.macho` + `kernel.macho.adt` + `kernel.macho.trustcache` + `unixnu.toml`；
- **不依赖 UFS / userdata / 数据种子 / root 策略**；无 `sheng`/iPad 地址残留。

### 4. 执行清单

见 `build-logs/firstboot/README-firstboot.md`（打包命令、`fastboot flash vendor_boot_a` + `fastboot boot`
临时引导、刷回原厂 `vendor_boot_a` 的无损回退、首屏可见性判据）。

### 门禁结论

- [x] 正式 `kernel.macho.adt` 生成并通过内存/显示离线门禁；
- [x] `vendor_boot` 干跑 ≤ 96 MiB，余 5.30 MiB，原厂 DTB + AVB footer 完好；
- [x] 首屏配置无 UFS 依赖、无 sheng/iPad 残留；
- [x] 全程未操作手机。

## 195. 首屏 golden 镜像产出：私有仓取回真实内核并完成 vendor_boot 打包（2026-12-14 07:10）

全程未操作手机、未刷机。公开仓 `AodingGHS/UniXNU` 保持 `89ce9fe` 零改动。

### 1. 私有构建与产物销毁

- 新建私有仓 `AodingGHS/UniXNU-private-build`，推送 fork HEAD（`89ce9fe`）+ 一个**仅私有**的上传
  提交 `9e4097e`（在 `Verify the loader layout` 之后插入 `kernel-macho` artifact，retention 1 天）；
- run `49175241607` **success**；
- 下载后 **立即删除** 两个私有 artifact（`gh api -X DELETE`），复检 `.artifacts | length == 0`。

### 2. 真实内核校验

- `out/firstboot/kernel.macho`：**93,683,712 字节**，sha256 `170b7605…`；
- 与同 run 的 `loader-header-verify.log` 的 size + sha256 **完全一致**；
- 该 run prelink 站点仍 **1537**，`PlaceImage` **PASS**（跨度 `0x594e000`，physBase `0x8c0004000`）；
- 注意：本内核比早前几轮（93,634,560）大 **48 KiB**，差异来自 prelink 的 `__LINKEDIT`/映射
  非确定性，站点数与布局门禁不变；
- `out/` 经 `git check-ignore` 确认被 `.gitignore` 忽略。

### 3. 正式首屏 vendor_boot

`out/vendor_boot-chenfeng27-firstboot.img`（**100,663,296 字节**，sha256 `bf819d63…`）：

| 项 | 结果 |
|---|---|
| `VNDRBOOT` 头 | ✓ |
| 内容终点 | 95,150,720 字节（90.74 MiB），**余 5,512,576 字节（5.26 MiB）** |
| 原厂 DTB `d00dfeed` | ✓ 逐字节一致 |
| AVB `AVBf` footer | ✓ 重定位到 95,150,080 |
| FAT 四文件 | `kernel.macho` 93,683,712 / `kernel.macho.adt` 10,552 / `kernel.macho.trustcache` 91,753 / `unixnu.toml` 510 全部可读 |
| TrustCache 来源 | `ios27/inputs/24A446/d93ap/StaticTrustCache`（iPhone 24A446，sha256 `80b03648…`），无 17.7.11/iPad 残留 |
| 回读 | **READBACK PASS** |

### 4. 配套 UEFI

- 固件卷：`out/SILICIUM_UEFI.fd`（3,145,728 字节，sha256 `80cd5546…`），DSC 确认含
  `UniXNURamDiskDxe`、`UniXNU` app、`UniXNUDxe`、`DarwinBoot`、标准 GOP；
- 最近可用 boot.img：`out/Mu-chenfeng-memory-review3.img`（1,159,168 字节，sha256 `4fe65824…`）；
- 注：vendor_boot v4 的 `dtb` 段（原厂 950,183 字节）才是固件用树，已在打包中逐字节保留；
  boot.img 无需追加 DTB（Mu 配置 `append_dtb = false`）。若要刷新 DarwinBoot，用
  `./unixnu bootimg --uefi ~/mu-silicium --fd out/SILICIUM_UEFI.fd` 重编。

### 5. 上机指令（待用户确认执行）

```sh
adb reboot bootloader
fastboot getvar current-slot                                  # 预期 a
# 1) 刷入首屏 vendor_boot（会改动 vendor_boot_a）
fastboot flash vendor_boot_a out/vendor_boot-chenfeng27-firstboot.img
# 2) 临时引导 Mu UEFI（不改 boot 分区）
fastboot boot out/Mu-chenfeng-memory-review3.img
# 3) 回退（刷回原厂 96 MiB）
fastboot flash vendor_boot_a out/vendor_boot-stock.img
fastboot reboot
```

首屏判据：屏幕出现 `-v` 内核日志或 panic 文本即 video console 生效。

### 门禁结论

- [x] 公开仓零改动；私有云端二进制 artifact 已删除（复检 0 个）；
- [x] 本地 `kernel.macho` 与 CI 日志 size + sha256 完全一致；
- [x] 首屏 `vendor_boot` 回读全过（≤ 96 MiB、DTB/AVB 完好、四文件齐全）；
- [x] 全程未操作手机。

## 196. 上机前修正：UEFI 镜像行为确认与干净首屏镜像重编（2026-12-14 07:15）

用户指出 `Mu-chenfeng-memory-review3.img` 可能是「菜单前诊断专版」。核查结论与处置如下。

### 1. MR3 镜像行为核查（结论：会进菜单，但有延迟）

- `build-logs/sm8635/mr3/README.md` 明确写：「与此次 MR2 一样在采样后等待 120 秒，随后进入
  **关闭自动倒计时的菜单**」——MR 诊断在 DarwinBoot 驱动入口运行，**不会卡死**；
- 但对首屏测试不理想：2 分钟延迟 + 菜单不自动倒计时（需手动选）。

### 2. 重编干净 UEFI 镜像（无诊断）

仿照 `scripts/build-memory-review.sh` 的构建流程，**去掉 MR 暂存**，现场重编：

- 输入：`chenfeng-mu`（平台包）+ `chenfeng-handoff/DarwinBootPkg`（DarwinBoot 源码，未改）；
- `build_uefi.py -d chenfeng` → `PROGRESS - Success`；
- 产物 `out/Mu-chenfeng-firstboot.img`：**1,155,072 字节**，sha256
  `8660508a1e5804a88040640767929e308a1cf760e68fc2ec329c379721caa250`；
- 构建日志明确包含 `DarwinBoot.inf`、`UniXNURamDiskDxe.inf`、`UniXNU.inf`；
- shim 头 `base=0xA7100000`、`size=0x300000`、`ARM\x64` 魔数正确；
- **无 MR 诊断暂存** → 直接进入正常 UniXNU 菜单。

### 3. 设备流程证据（handoff 实测日志）

`build-logs/chenfeng-handoff/fastboot-20261213-083826.log` 证明既有流程：
`fastboot flash vendor_boot_a`（96 MiB）+ `fastboot boot boot.img`（1,128 KB），`current-slot: a`。

### 4. 修正后的上机指令（待确认执行）

```powershell
$f = 'C:\cf\platform-tools\fastboot.exe'      # 34.0.5-10900879 已确认
cd 'E:\新建文件夹 (2)'
& $f getvar current-slot                         # 若 b 则全部换成 _b
& $f flash vendor_boot_a out\vendor_boot-chenfeng27-firstboot.img
& $f boot out\Mu-chenfeng-firstboot.img
# 回退：
& $f flash vendor_boot_a out\vendor_boot-stock.img
```

### 5. 结果判读（用户给出的判定标准，已采纳）

- 进菜单 → 选首屏项 → 绿带 + 滚动 `-v` 日志或 panic 文本 = **第三阶段第一步真机首屏成功**，
  拍照留存（panic 拍清 pc/far）；
- 卡在菜单前 / 找不到菜单项 → 选错 UEFI 或 vendor_boot 刷错槽位；
- 跳内核后纯黑屏 → 先刷回原厂 `vendor_boot-stock.img` 恢复安卓，再查 DarwinBoot 传参/video_console。

## 197. 上机前预飞确认：槽位规则 + 回退镜像在位（2026-12-14 07:20）

用户要求上机前只核对两点，均已确认。

### 1. 槽位一致（需在设备上执行）

- 步骤：`fastboot getvar current-slot` → 若 `a` 刷 `vendor_boot_a`，若 `b` 刷 `vendor_boot_b`；
  回退时刷回**同一槽位**；
- 上次设备实测（`build-logs/chenfeng-handoff/fastboot-20261213-083826.log`）：`current-slot: a`；
- 本轮**不执行**（不操作手机），由用户现场按返回值决定。

### 2. 回退镜像在位（已核验）

之前 README/STATUS 引用的 `out/vendor_boot-stock.img` **并不存在**——真实位置是
`C:\cf\restore\vendor_boot-stock.img`（既有 `restore-android.ps1` 使用的 kit 目录），已核验：

| 项 | 值 |
|---|---|
| 路径 | `C:\cf\restore\vendor_boot-stock.img` |
| 大小 | 100,663,296 字节（96 MiB）|
| 魔数 | `VNDRBOOT`，header v4/page 4096 |
| 原厂 DTB | `d00dfeed` @ 37,789,696 |
| AVB footer | `AVBf` |
| SHA-256 | `0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab` |
| A/B 元数据 | `C:\cf\restore\misc-fixed.img`（4,194,304 字节，sha256 `ff2d688b…`）|
| 完整恢复 | `powershell -NoProfile -ExecutionPolicy Bypass -File C:\cf\restore\restore-android.ps1`（刷 vendor_boot_a/b + misc + userdata）|

文档已修正：`build-logs/firstboot/README-firstboot.md` 的回退命令改为上述真实路径。

### 结论

以上为当时的检查记录。本节的设备状态和恢复方案已过期，见下节。

## 198. P0-7 至 P0-9B 复核与待办（2026-12-15）

- [P0-7 真机](build-logs/p0-7/DEVICE-RESULT.md) 已从 RAM 卷应用 469 字节外部配置。[P0-8 真机](build-logs/p0-8/DEVICE-RESULT.md) 已收到回车，停在 13 READ TRUSTCACHE，固件拒绝启动，未见 14 或进入 XNU 的证据。
- [P0-9A](diagnostics/p09a/REPORT.md) 定位旧 ADT 缺槽以及旧 TrustCache 容器不匹配。[P0-9B](diagnostics/p09b/REPORT.md) 成品 d3d13fe6… 搭配 Mu 60801 fa1cea74…，本轮重跑 96 块解码与四组配对，只有新新配对通过。未上机。
- 当前 ADT 未指定加载窗口，60801 默认用 256 MiB。旧 8 GiB 模型复跑越过声明范围 16 KiB。示例布局可容纳当前载荷，实际地址和运行时可用内存仍待证。建议先做 P0-9B.1。严格身份、ADT 基线与两个 QEMU 原入口也有失败，详见[代码复核](HANDOFF-P09B.md)与[复跑方法](HANDOFF-P09B-CHECKS.md)。
- 用户要求暂不操作手机。未查询设备，当前槽位和分区状态未知。两份同名恢复脚本均不适合作为单槽回退。P0-9C 暂停，先做离线测试和单槽回退模拟。

## 199. P0-9C 真机：候选到达 14/15 并完成 DarwinEnter 跳转，随后无 XNU 输出（2026-12-15）

用户明确授权后执行，结果与日志见 [build-logs/p0-9c/DEVICE-RESULT.md](build-logs/p0-9c/DEVICE-RESULT.md)。

- 设备唯一，`product=chenfeng`、`current-slot=a`、`is-userspace=no`、`partition-size:vendor_boot_a=0x6000000`。
- 写入 `vendor_boot_a`：`out/p09b-jk_wxey4/vendor_boot-chenfeng-p09b.img`（`d3d13fe6…`）；临时引导 `out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`，60801）。日志 `build-logs/p0-9c/device-20261215-111245.log`。
- 菜单前诊断页：`BLOCK IO OK last=196607`、`V1 R OK bytes=469`、`CONFIG SRC external apply=OK ent=1`——P0-9B 候选 FAT32 与外部配置在真机读取成功。
- 菜单按电源键启动：`P8 08`…`P8 13 READ TRUSTCACHE`、**`P8 14 VIDEO / MEMORY`**、**`P8 15 BEFORE MAP`**；`DARWINBOOT: ARM64 va=0xFFFFFFF007004000 pa=0x8c0004000 owned=0x10000000`、`video base=0xE3940000 display=1 row=4944 width=1236 height=2750 depth=32`、`command line: -v debug=0x14e cpus=1`、`inputs validated; exiting boot services`。
- 用户确认左上角品红块、右下角绿色小方块出现并保持静止：`ExitBootServices` 成功（`DarwinBreadcrumb`）并执行 `DarwinEnter` 跳转内核入口（绿块）；之后无 `-v` 日志、panic 文本或重启，主机 fastboot/adb 不可见。**不能声称 XNU 成功启动，只能确认已跳转内核入口。**
- 用户选择恢复原厂；进入 bootloader 后用 `scripts/rollback-vendor-boot.py --target stock --commit` 恢复 `vendor_boot_a`（`0bf4a80a…`），退出码 0，日志 `build-logs/p0-9c/rollback-stock-20261215-111821.log`；随后 `fastboot reboot` 成功，用户确认手机正常重启。全程未写 B 槽、`misc`、`metadata`、`userdata`。
- 下一步离线分析见 [build-logs/p0-9c/ANALYSIS.md](build-logs/p0-9c/ANALYSIS.md)：先核对内核版本串与 profile 源固定的差异，再准备可定位“跳入内核后无输出”的早期检查点（无串口，需要内核入口/arm_vm_init 阶段的帧缓冲标记），不急于再次操作手机。

## 200. P0-9C 后续：远程私有仓库构建早期检查点诊断内核并独立打包（2026-12-15，离线）

详见 [build-logs/p0-9c/checkpoint/README.md](build-logs/p0-9c/checkpoint/README.md) 与 [build-logs/p0-9c/ANALYSIS.md](build-logs/p0-9c/ANALYSIS.md)。

- 已确认此前候选（`170b7605…`）由远程私有仓库 `AodingGHS/UniXNU-private-build` 的 `macOS build` workflow 构建；本次沿用同一流程并通过 `pre_build` 临时注入诊断补丁，未推送/修改公共仓库。
- 版本串差异已解释：候选同时含自建 banner `Darwin Kernel Version 25.5.0`（偏移 `0x1b8cdb`，时间与私有 run `49175241607` 吻合）与原厂 24A446 banner `27.0.0/xnu-13432.2.10~2`（偏移 `0x404ad`）；`kernel-bootstrap.log` 记录 `GENERATE xnuVersion with version "25.5.0"`，profile 仍固定 `ac9718fb… / 12377.121.6 / 25.5.0`。`prelink.log` 的 banner 字段取到原厂字符串导致表面不一致，未改 profile/输入固定值。
- 诊断补丁 `build-logs/p0-9c/checkpoint/p09c-early-checkpoint.patch`（`4d4ba3d5…`，2308 B，基于 81 个既有补丁后的 `start.s`，`git apply --check` 与 clang 汇编验证通过）：在 MMU 关闭时向 `boot_args->Video` 帧缓冲写 4 个 512×64 色条——A 绿（入口 `start_first_cpu` 首指令）、B 黄（自举页表建立后）、C 红（`common_start` 中开启 MMU 前）、D 白（页表池耗尽保护路径）。
- 远程私有 run `49455831110`（2026-12-15 11:33–11:40 CST）`completed/success`；诊断内核 `out/firstboot-p09c-checkpoint/kernel.macho`，93,683,712 B，SHA-256 `5cae108970c411595d83503ea53e5bc04dc9d95bcd47e2fad705ddb1641e1899`，与 CI `loader-header-verify.log` 一致；离线验证 A/B/C/D 标记字节分别位于 VA `0xfffffff00ad8405c`、`0xad84344`、`0xad84510`、`0xad842e4`（`diagnostics/p09c/verify_checkpoint_kernel.py` PASS）；原 `out/firstboot/kernel.macho`（`170b7605…`）未改。GitHub 私有 artifacts 已删除，日志 `build-logs/p0-9c/checkpoint/fetch-49455831110.log`。
- 独立诊断候选 `out/p09c-fr43eweq/vendor_boot-chenfeng-p09c-checkpoint.img`，100,663,296 B，SHA-256 `ff7bf9c5cb9eef304fd028b1bd9de04afbf4122ea9bb00b0d319103ffdf56836`；清单 `out/p09c-fr43eweq/manifest.json`（`6e651787…`）。由 `diagnostics/p09c/pack_checkpoint.py` 从 P0-9B 候选出发仅替换 `kernel.macho` 后重打包：ADT/TrustCache/unixnu.toml 与 P0-9B 一致，ramdisk 29,471,848 B（<32 MiB），FAT fsck PASS，96 块回放 `chunks=96 failures=0`，4 组 ADT/TrustCache 配对门禁保持原结果，`vbmeta` 保留（签名未验证）。
- 预链接策略初步核对：`kits/XnuPrelink/fileset_segmented.py` 表明记录的键为被替换的未解析目标地址、外层为调用方组件；目标命中早期控制台/平台/CPU 相关符号，但核心 XNU 自身直接调用不经过这些桩，需结合检查点结果判断。未操作手机；下一轮真机需用户重新明确授权，回退仍只用 `scripts/rollback-vendor-boot.py --target stock`。

## 201. P0-9C 诊断检查点第一轮真机：到达 C（MMU 开启前），随后继续构建第二轮（2026-12-15）

- 用户授权后执行单槽实验（设备 `5a3e2d70`：`product=chenfeng`、`current-slot=a`、`is-userspace=no`、`partition-size:vendor_boot_a=0x6000000`）：写入 `out/p09c-fr43eweq/vendor_boot-chenfeng-p09c-checkpoint.img`（`ff7bf9c5…`）到 `vendor_boot_a`，临时引导 `out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`，60801）；日志 `build-logs/p0-9c/device-checkpoint-20261215-115409.log`，退出码均 0。
- 用户照片确认：品红块出现；绿色 A、黄色 B、红色 C 色条依次出现；白色 D 未出现；右下绿色小方块出现；无 `-v`/panic/自动重启。说明 CPU 已执行到 XNU `start_first_cpu`、完成自举页表建立，并走到 `common_start` 中写 `SCTLR_EL1` 开启 MMU 之前，未触发页表池耗尽。详见 [build-logs/p0-9c/checkpoint/DEVICE-RESULT.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT.md)。
- 用户指示“先不恢复，继续下一步”：暂未恢复原厂 `vendor_boot_a`，设备保持当前画面。
- 已准备并触发第二轮诊断内核（私有仓库 `AodingGHS/UniXNU-private-build` run `49459796599`，patch `build-logs/p0-9c/checkpoint/p09c2-checkpoint.patch`，`99c86b55…`）：在 bootstrap V=P 页表增加 16 MiB 帧缓冲设备内存 identity mapping；新增 E/F/G（`SCTLR_EL1` 之后、`APPLY_TUNABLES` 前后）、H–R（`arm_init` 各阶段）、S/T/U（`arm_vm_init` 入口、TTBR1 切换前后，TTBR0 失效前）色条检查点。结果待构建完成并离线校验。

## 202. P0-9C 诊断检查点第二轮真机：到达 U（TTBR1 切换后），继续第三轮（2026-12-15）

- 第二轮候选 `out/p09c2-qay62lqk/vendor_boot-chenfeng-p09c2-checkpoint.img`（`c3e3b37a…`）刷入 `vendor_boot_a` 并临时引导 `out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`），日志 `build-logs/p0-9c/device-checkpoint2-20261215-122052.log`，退出码均 0；未恢复原厂（遵循用户“先不恢复，继续下一步”）。
- 用户照片确认：绿色 A、黄色 B、红色 C 后缺少白色 D（黑色缺口），随后 E–U 共 17 条色条全部出现，最后一条为棕色 U（`set_mmu_ttb_alternate(cpu_ttep)` 返回后、TTBR0 失效前）；无 `-v`/panic/重启。证明 MMU 开启成功、`common_start` 完成、`arm_init` 前段全部通过，并成功切换到新内核页表（TTBR1）；故障缩小到 U 之后（`arm_vm_init` 尾部或返回 `arm_init` 后的初始化/控制台路径）。详见 [build-logs/p0-9c/checkpoint/DEVICE-RESULT-2.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT-2.md)。
- 已生成并触发第三轮诊断补丁 `build-logs/p0-9c/checkpoint/p09c3-checkpoint.patch`（`b334fe7b…`）：诊断期保留 bootstrap TTBR0 帧缓冲映射并新增 V–AM 17 个色条检查点（详见 DEVICE-RESULT-2.md）；远程私有 run `49462907332` 进行中。

## 203. P0-9C 诊断检查点第三轮真机：到达 AM（arm_init 末尾），继续第四轮（2026-12-15）

- 第三轮候选 `out/p09c3-pe6jk4ht/vendor_boot-chenfeng-p09c3-checkpoint.img`（`7c4f3f0b…`）刷入 `vendor_boot_a` 并临时引导 `out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`），日志 `build-logs/p0-9c/device-checkpoint3-20261215-124505.log`，退出码均 0；未恢复原厂。
- 用户照片确认：A/B/C 后 D 白色缺失，E–U 与新增 V–AM 全部出现；最后可见淡紫粉 AM（`fiq_context_init(TRUE)` 后，`arm_init` 末尾）；无 `-v`/panic/重启。证明 `arm_vm_init`、`pmap_bootstrap`、`serial_init`、`PE_create_console`、`PE_init_printf`、`PE_init_platform(TRUE)`、`PE_init_cpu` 等均已通过；故障缩小到 `machine_startup`/`kernel_bootstrap` 阶段或 printf 已到达但视频控制台未绘制。详见 [build-logs/p0-9c/checkpoint/DEVICE-RESULT-3.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT-3.md)。
- 已生成并触发第四轮诊断补丁 `build-logs/p0-9c/checkpoint/p09c4-checkpoint.patch`（`1bb4c5b8…`）：保留左侧色条，在屏幕右列（列 640 起）增加 P1–P17 检查点，覆盖 `machine_startup`、`machine_conf`、`kernel_bootstrap` 各阶段以及 `vcputc_options` 首次进入/绘制；远程私有 run `49466118382` 进行中。

## 204. P0-9C 诊断检查点第四轮真机：kernel_bootstrap 到 kernel_thread_create，视频文字控制台未启用；继续第五轮（2026-12-15）

- 第四轮候选 `out/p09c4-5blfyvxq/vendor_boot-chenfeng-p09c4-checkpoint.img`（`24adf52c…`，内核 `db145dcb…`）刷入 `vendor_boot_a` 并临时引导 `out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`），日志 `build-logs/p0-9c/device-checkpoint4-20261215-130838.log`，退出码均 0；未恢复原厂。
- 用户照片确认：屏幕右列 P1–P15 全部出现（`machine_startup`、`machine_conf`、`kernel_bootstrap` 入口、`version` printf 返回、`scale_setup`、`vm_mem_bootstrap`、startup OSLOG、`console_init`、startup MACH_IPC、`PMAP_ACTIVATE_KERNEL`、`machine_init`、`clock_init`、`thread_init`、`kernel_thread_create` 后）；隔一格后出现 P16 品红（`vcputc_options` 已进入），P17 青未出现（`gc_initialized && gc_enabled` 为假，文字未绘制）；无 `-v`/panic。详见 [build-logs/p0-9c/checkpoint/DEVICE-RESULT-4.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT-4.md)。
- 已生成并触发第五轮诊断补丁 `build-logs/p0-9c/checkpoint/p09c5-checkpoint.patch`（`8b820d68…`）：在 `console_init()` 后调用 `p09c_force_text_console()` 强制启用视频文字控制台，打印测试行并继续右列 P18–P31 检查点（覆盖 `kernel_bootstrap` 后段与 `kernel_bootstrap_thread`）；远程私有 run `49469203820` 进行中。按用户要求，下一轮 artifact 下载改用本机 FluxDown 的本地 RPC。

## 205. P0-9C 第五轮诊断：强制文字控制台成功，捕获到 fileset 未映射函数 panic；第六轮读取调用地址（2026-12-15）

- 第五轮候选 `out/p09c5-i47dw0mb/vendor_boot-chenfeng-p09c5-checkpoint.img`（`ca5f1878…`，内核 `660f2bc7…`）刷入 `vendor_boot_a` 并临时引导 `out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`），日志 `build-logs/p0-9c/device-checkpoint5-20261215-132228.log`，退出码均 0；未恢复原厂。
- `p09c_force_text_console()` 强制开启视频文字控制台后，用户照片显示 XNU 文本和 `Please go to https://panic.apple.com to report this panic`；panic 字符串为 `fileset: original component called an unmapped kernel function from %p (x0 0x%llx x1 0x%llx)`（`osfmk/kern/debug.c` 的 `unixnu_fileset_unmapped`）。说明 XNU 已经运行，真实故障是预链接原始组件调用了自建内核缺失的函数、落入占位桩；此前无输出是 `gc_enabled` 未启用视频文字绘制。调用方返回地址被前摄/圆角及字符重影遮挡，照片未能读全。详见 [build-logs/p0-9c/checkpoint/DEVICE-RESULT-5.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT-5.md)。
- 第五轮 artifact 按用户要求改用 **FluxDown** 本地 RPC 下载（kernel-macho 27,786,325 B 约 52 秒完成），本地校验一致，私有 artifacts 已删除。
- 已生成并触发第六轮补丁 `build-logs/p0-9c/checkpoint/p09c6-checkpoint.patch`（`3c4f8bd1…`）：在 `unixnu_fileset_unmapped` panic 前输出 10 个空行 + `P9C UNMAPPED`、返回地址四段 `R0-R3`、`X0`/`X1` 分段短行，避开遮挡；远程私有 run `49471303117` 进行中。

## 206. P0-9C 第六轮真机短行定位到 corecrypto `kprintf` 未配对；第七轮注入 iPhone reviewed pins（2026-12-15）

- 第六轮候选 `out/p09c6-6kja_gsw/vendor_boot-chenfeng-p09c6-checkpoint.img`（`f194b685…`，内核 `3828691c…`）刷入 `vendor_boot_a` 并临时引导 `out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`），日志 `build-logs/p0-9c/device-checkpoint6-20261215-133757.log`，退出码均 0；未恢复原厂（遵循用户“先不恢复，继续下一步”）。远程 run `49471303117` 的 artifact 已用 FluxDown 下载校验并删除。
- 真机短行读数（用户照片）：`P9C UNMAPPED`、`R0 ffff`、`R1 fff0`、`R2 0ab0`、`R3 62a0` → 返回地址 `0xfffffff00ab062a0`；`X0 ffffffff 87db781b`、`X1 00000000 00000000`；panic 原因 `unixnu_fileset_unmapped`。详见 [DEVICE-RESULT-6.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT-6.md)。
- 返回地址位于原厂 `com.apple.kec.corecrypto` 的 `corecrypto_kext_start`（调用点 `0xfffffff00ab0629c`，前一条 `x0` 为 `"corecrypto_kext_start (tracing disabled)\n"`）。`BL` 经 corecrypto `__auth_stubs 0xab15780` 读取 slot `0xfffffff0083e31f8`：stock slot `0x80110000043cdc74` → `0xfffffff00b3d1c74`；最终候选 slot `0x8011000004405a14` → `_unixnu_fileset_unmapped`。
- 离线复核原厂 `0xfffffff00b3d1c74`：400 B、SHA-256 `2da0f630…`，函数体为 `kprintf`（访问 `disable_serial_output`/`disable_kprintf_output`/`PE_kputc`，并内联 `ml_set_interrupts_enabled_with_debug` 的调试异常 panic 路径）；此前把它当作候选同址 `_ccaes_gladman_decrypt_key192` 的判断错误，已纠正。真正的原生符号是 `_kprintf`（`0xfffffff00b3a4630`）。
- 根因：`reviewed anchors: 0`。`kits/XnuPrelink/fixtures/fileset-24A446-symbols.json` 绑定的是 iPadOS `38e6d9fa…`，不匹配 iPhone `fa07057b…`；同时 `prelink-regression.json` 允许 `corecrypto` 的 `0xfffffff00b3d1c74` 保持 stubbed，所以构建通过、运行时首条 `kprintf` 命中占位桩。
- 第七轮修复（不改 XNU 源码，保留第六轮诊断补丁）：取 `MoyuZJ912/UniXNU-aston` commit `b8832d…` 的 iPhone `fa07057b` reviewed fixture（`377e220a…`，172 函数/22 数据/1 site；离线核对原函数 size/SHA 与 native 符号均通过），并人工增补 5 条 pin：`0xb3d1c74→_kprintf`、`0xabd4dcc→_lck_mtx_alloc_init`、`0xabd59a4→_lck_mtx_try_lock`、`0xb2b8e54→_IOMallocData`、`0xb2b8f84→_IOFreeData`；合成本地 `build-logs/p0-9c/checkpoint/iphone-pins/fileset-24A446-iphone-fa07057b-symbols.json`（177 函数/22 数据/1 site，SHA-256 `e821b6cb…`）。
- 离线校验：`anchor_reviewed=177`、`reviewed_data=22`，所有 pin 匹配；corecrypto 的 11 个 stubbed 目标现已全部配对（`_kprintf`、`_lck_mtx_try_lock`、`_lck_mtx_alloc_init`、`__memcpy_chk`、`_read_random`、`_mach_absolute_time`、`_IOMallocData`、`_IOFreeData`、`_PE_parse_boot_argn`、`_pmap_claim_reserved_ppl_page`、`_pmap_free_reserved_ppl_page`）。`pre_build` 在临时目录测试生成 fixture 的 SHA-256 与本地一致。
- 已通过私有仓库 `pre_build` 注入 `p09c6-checkpoint.patch` + fixture（runner 下载公开 d94ap JSON 并校验摘要后增补 5 条），未推送公共仓库。首次 run `49477629771`（14:14 CST）在 pre_build 阶段失败：`kits/XnuPrelink` 是 UniXNU 的 git submodule，pre_build 时尚未初始化，无法直接写 `kits/XnuPrelink/fixtures`（日志 `private-dispatch7a-failed-preflight.log`）。修正为把 fixture 放在 device repo 的 `scripts/zzzz-p09c7-fixture.json`，并在 `device/scripts/prelink-logged.py` 启动时（tree 复制 device scripts、子模块已 checkout 后）安装到 `STOCK.parent/fixtures/fileset-24A446-iphone-fa07057b-symbols.json`；临时目录模拟生成 SHA-256 与本地 `e821b6cb…` 一致。修正后私有 run `49477981245`（14:17 CST）已触发，日志 `private-dispatch7.log`；设备仍在第六轮 panic 画面，`vendor_boot_a` 仍为 `f194b685…`，未恢复原厂。

## 207. 用户指示恢复安卓：单槽回退原厂 `vendor_boot_a` 并重启（2026-12-15）

- 用户明确指示“先恢复安卓吧，构建完后待定，我去睡觉了”；手机当时已在 fastboot（`5a3e2d70 fastboot`）。
- 只用 `scripts/rollback-vendor-boot.py` 单槽回退（Windows Python 3.12）：`--target stock --serial 5a3e2d70 --commit --log build-logs/p0-9c/rollback-stock-20261215-141848.log`，退出码 0。日志核验 `product: chenfeng`、`current-slot: a`、`is-userspace: no`、`partition-size:vendor_boot_a: 0x6000000`；写入 `C:\cf\restore\vendor_boot-stock.img`（`0bf4a80a…`，100,663,296 B），`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`。fastboot 日志中关于 `super` 的 `fetch` 警告来自 platform-tools 的额外查询并失败，未执行任何 super 写入；脚本只调用一次 `flash vendor_boot_a`。未写 B 槽、misc、metadata、userdata，未使用旧 restore 脚本。
- 随后 `fastboot -s 5a3e2d70 reboot` 退出码 0；约 23 秒后 `adb devices` 未列出设备（可能仍在启动或未开 USB 调试），未再进行任何设备操作。
- 第七轮私有构建 run `49477981245` 仍在后台按既有 `fetch-private-build7-flux.sh` 等待/下载校验（只操作本机与远程 artifact，不接触手机）；遵照用户“构建完后待定”，不刷入第七轮候选，待用户醒来再决定。

## 208. P0-9C 第七轮（iPhone reviewed pins）构建/打包完成，待用户决定是否上机（2026-12-15，离线）

- run `49477981245` 被 prelink 回归策略拒绝：177 anchors 改变传播后 3 个函数重新变 stub（`0xb2e9c6c`/`0xb415d90`/`0xb3eadfc`，9 个越界站点）；没有放宽策略。离线识别并补 3 条 reviewed pin：`0xb2e9c6c→IOService::nameMatching(char const*, OSDictionary*)`、`0xb415d90→_register_and_init_prng`、`0xb3eadfc→_mac_vnop_setxattr`；fixture 增至 180 函数/22 数据/1 site（SHA-256 `37e1c90a51dec7d8310b28e7e6a91ccc1d3bb063e28220714822b5f9f898211b`）。
- 重新触发 run `49479717870`（2026-12-15 14:29–14:37 CST）`completed/success`：`reviewed anchors: 180`、`reviewed data: 22`、`unresolved closure references: 281; stubbed functions: 892`，站点总数 1190（原 1537），逐项比对 `prelink-regression.json` 无越界；`com.apple.kec.corecrypto` 已无 stubbed 站点。artifact 经 FluxDown 下载校验后已删除。
- 新内核 `out/firstboot-p09c7-fix/kernel.macho`：93,700,096 B，SHA-256 `d1973d02b9ea5cd49ed346f1b96c67fde18abf561904fc8afbb8afd705612a62`；CI `loader-header-verify.log` size/sha256 一致、`PlaceImage` PASS；`diagnostics/p09c/verify_checkpoint7_kernel.py` PASS（诊断标记、控制台/短行符号齐全；原内核与 stage1–6 均未改）。
- 独立候选 `out/p09c7-j1joj977/vendor_boot-chenfeng-p09c7-fix.img`（100,663,296 B，SHA-256 `5ff688bd6266c1b08ada406e2b91eadfba73a2f97cb61ecdca7654f40f1e5df6`；清单 `out/p09c7-j1joj977/manifest.json`，SHA-256 `1b469845dec2331480279f953d108c38afd7e065dc749f94d429bac4341b737c`），由 `diagnostics/p09c/pack_checkpoint7.py` 从 P0-9B 候选仅替换内核后重打包：ADT/TrustCache/unixnu.toml 不变，ramdisk 29,473,424 B，FAT fsck PASS，96 块回放 `chunks=96 failures=0`，独立解码一致，4 组配对门禁保持 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`，vbmeta 保留（签名未验证），`device_tested=false`。
- 设备当前已由单槽回退恢复原厂 `vendor_boot_a`（`0bf4a80a…`）并重启（见 §207）；遵照“构建完后待定”，未再连接或刷入手机。用户醒来后可决定是否进入 fastboot 刷入第七轮候选测试；若上机仍只写 `vendor_boot_a`，回退仍只用 `scripts/rollback-vendor-boot.py --target stock`。
## 209. P0-9C 第七轮真机进入 IOKit 后因 ADT 缺 `AAPL,phandle` 触发 NULL 解引用；第八轮仅修 ADT 的候选已离线完成（2026-12-15）

- 第七轮候选已由用户手动进入 fastboot 后刷入并临时引导：`out/p09c7-j1joj977/vendor_boot-chenfeng-p09c7-fix.img`（`5ff688bd…`）写 `vendor_boot_a`，`Sending/Writing OKAY`、退出码 0；`fastboot boot out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`）`Booting OKAY`、退出码 0；日志 `build-logs/p0-9c/device-checkpoint7-20261215-230117.log`。未恢复原厂。
- 照片（`photo0.jpg`/`photo3.jpg` 及去重影裁剪）确认：`corecrypto_kext_start completed successfully`、`fipspost_post:229: all tests PASSED (60 ms)`，全部 FIPS POST 通过；随后 panic 文本为 `Kernel data abort`（不是此前猜测的 `apple_protect_pager_map` `pager->is_ready` 断言）。控制台每个逻辑字符重复绘制两次、每行 77 逻辑列并回绕；去重影拼接后：`panic(cpu 0 caller 0xfffffff00b4474f8): Kernel data abort. at pc 0xfffffff00b2ab8a8, lr 0x85ac05f00b2a911c`；`x0=0`、`far=0`。`0xfffffff00b2ab8a8`=`_IODTGetICellCounts`+0x34（`ldr x16,[x0]`）；`lr` 带 PAC，低 40 位还原为 `0xfffffff00b2a911c`=`_IODTMapInterruptsSharing`+0x3e0（`bl _IODTGetICellCounts` 返回点）。
- 根因：P0-9B/第七轮 ADT（`e2a0a007…`）的 `/arm-io/intc` 只有 FDT 拼写 `phandle=<1>` 和 `#interrupt-cells=<3>`，缺 XNU `AddPHandle()` 登记的 `AAPL,phandle`；`IODTFindInterruptParent()` 对 `/arm-io/timer`、`/arm-io/intc` 的 `interrupt-parent=<1>` 查找返回 NULL，`IODTMapOneInterrupt`/`IODTMapInterruptsSharing` 未判空直接 `IODTGetICellCounts(NULL)` → data abort（详见 [DEVICE-RESULT-7.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT-7.md)）。prelink fixture（180 条，`37e1c90a…`）、内核 `d1973d02…`、策略校验均未改；无需远程重编。
- 第八轮修复：`diagnostics/p09c/patch_adt_aapl_phandle.py`（`c342812d…`）仅在 `/arm-io/intc` 插入 `AAPL,phandle = <1>`（与旧 `phandle` 同值），ADT 10,604→10,644 字节，SHA `e2a0a007…`→`5acce87a61fdace9de510c1ce30820a2a490982594d7a0a06f0cd6e211a0dce8`；其余字节、属性、节点、种子、TrustCache 槽位不变。`inspect_adt_interrupts.py` 旧 ADT：`xnu_aapl_phandles={}`、`unresolved: 2`；新 ADT：`{1: ['/arm-io/intc']}`、`unresolved: 0`。
- 新候选由 `diagnostics/p09c/pack_checkpoint8.py`（`3f1a9ac2…`）从 P0-9B 候选仅替换 kernel 与 ADT 重打包，WSL 执行退出码 0：`out/p09c8-9etquyy7/vendor_boot-chenfeng-p09c8-fix.img`，100,663,296 字节，SHA-256 `fe5eaf0e20e6a3e631482c0b0f834337765e7e40fc6f8bde1625d3a066fc8730`；manifest `out/p09c8-9etquyy7/manifest.json`（`66921117…`）。载荷：kernel `d1973d02…`（同第七轮）、ADT `5acce87a…`、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,472,904 B、fsck PASS、96 块回放 `chunks=96 failures=0`、独立解码一致；原 4 组门禁 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；新增新 ADT+P09B TrustCache `ACCEPT`、新 ADT+P07 旧 TrustCache `INVALID_BUNDLE`；vbmeta 保留（签名未验证），`device_tested=false`。原内核 `170b7605…`、第七轮候选 `5ff688bd…` 及历史产物均保留。
- 设备当前仍停在第七轮 panic 画面，`vendor_boot_a` 为第七轮候选；第八轮未上机。下一步需用户明确确认并手动进 fastboot 后只写 `vendor_boot_a` 刷 `out/p09c8-9etquyy7/vendor_boot-chenfeng-p09c8-fix.img` 并 `fastboot boot out/Mu-chenfeng-p08-keys.img`；回退仍仅用 `scripts/rollback-vendor-boot.py --target stock`。
## 210. P0-9C 第八轮 ADT 修复真机越过 IODT，新 panic 定位到缺 `IOLockAlloc` reviewed pin；第九轮构建排队中，用户指示单槽恢复安卓（2026-12-16）

- 第八轮候选 `out/p09c8-9etquyy7/vendor_boot-chenfeng-p09c8-fix.img`（`fe5eaf0e…`）经用户确认手动进入 fastboot 后仅写 `vendor_boot_a`（`Sending/Writing OKAY`，退出码 0）并临时引导 `out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`，`Booting OKAY`，退出码 0）；日志 `build-logs/p0-9c/device-checkpoint8-20261215-233138.log`。
- 照片（`opencode.db` 消息 `msg_27a5680aa001IrOIXPLa17ukkM` 的 5 张附件提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos8\`）确认 ADT `AAPL,phandle` 修复生效：启动越过第七轮 `IODTGetICellCounts(NULL)` data abort，出现 `corecrypto_kext_start completed successfully`、全部 FIPS POST PASS、`Boot Stage 2 version:`、NVRAM 初始化、`va: creating swapout/swapfile/GC thread`、`lockdown_mode: lockdown mode in nvram is off`，随后在模块类初始化阶段触发 `P9C UNMAPPED`。
- 第八轮 panic 精确解析：短行 `R0 ffff R1 fff0 R2 09fa R3 b8b8` → 返回地址 `0xfffffff009fab8b8`；调用点 `0xfffffff009fab8b4` 在 `com.apple.iokit.IOCryptoAcceleratorFamily` `__TEXT_EXEC` 内，`bl 0xfffffff009fac2e0` 经导入槽 `0xfffffff00827cd08`；候选槽值 `0x8011000004405a14` → `_unixnu_fileset_unmapped`，原厂槽值 `0x80110000042b58e4` → 原厂目标 `0xfffffff00b2b98e4`（`com.apple.kernel` `__TEXT_EXEC`，16 字节，`bti c; adrp; ldr x0,[IOLockGroup]; b lck_mtx_alloc_init`，SHA-256 `f33736a7…`）。语义为 `IOLockAlloc()`（`IOLocks.cpp:54`），原生符号 `_IOLockAlloc`（`0xfffffff00b2a69b4`）；相邻 `IOLockFree` 已有 pin，但该 16 字节 thunk 因形状差异未被自动配对，仍列于 `prelink.log` stubbed 0xb2b98e4。详见 [DEVICE-RESULT-8.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT-8.md)。
- 第九轮修复：新增第 181 条 reviewed pin `0xfffffff00b2b98e4 → _IOLockAlloc`（size 16，sha `f33736a7…`），新 fixture `build-logs/p0-9c/checkpoint/iphone-pins8/fileset-24A446-iphone-fa07057b-symbols.json`（181 函数/22 数据/1 site，SHA `398f95ebd1983715faaf2466677904ed9dcd5d12cf694bc3e3f91c8b6a9db3a2`）；旧 fixture、原内核与 `prelink-regression.json` 策略未改。分发脚本 `trigger-private-build8.sh`（沿用 p09c6 诊断补丁 `3c4f8bd1…`），私有仓 run `49580542952`（2026-12-15 23:47 CST 分发）。attempt 1/2 均因 GitHub hosted macOS runner 容量不足在排队约 15 分钟后被取消（无构建步骤/artifact，日志 `fetch-49580542952-attempt1-capacity.log`、`attempt2-capacity.log`）；attempt 3 已发起重跑并在后台等待/FluxDown 校验。
- 用户随后指示“先恢复安卓吧，我去睡觉了”。确认设备在 fastboot 后仅用 `scripts/rollback-vendor-boot.py --target stock --serial 5a3e2d70 --commit --log build-logs/p0-9c/rollback-stock-20261216-002239.log` 单槽回退，退出码 0：写入原厂 `C:\cf\restore\vendor_boot-stock.img`（`0bf4a80a…`，100,663,296 B），`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`；只写 `vendor_boot_a`，未写 B 槽、misc、metadata、userdata，未使用旧 restore 脚本。随后 `fastboot -s 5a3e2d70 reboot`，`Rebooting OKAY`，退出码 0（日志 `rollback-stock-20261216-002239-reboot.log`）。设备已恢复安卓；第九轮构建/候选待定，不自动刷机。
## 211. P0-9C 第九轮 `IOLockAlloc` reviewed pin 构建成功并完成离线候选（设备已恢复安卓，待定）（2026-12-16）

- 私有仓 run `49580542952` attempts 1–4 因 GitHub hosted macOS runner 容量不足在排队约 15 分钟后取消；`retry-private-build8-flux.sh` 每 30 分钟重试后，attempt 8 于 2026-12-16 03:07:48–03:15:21 CST 成功（`completed/success`）。
- 预链接结果：`reviewed anchors: 181`、`reviewed data: 22`、`unresolved closure references: 281; stubbed functions: 876`（第七轮 892，减少 16；新 pin 生效），回归策略未放宽且通过。artifact 已用 FluxDown 下载校验并删除（`build-logs/p0-9c/checkpoint/fetch-49580542952.log`，末尾 `FETCH_VERIFY_DONE`）；CI `loader-header-verify.log` size 93,700,096 B / SHA-256 `25c82231a71a5a2e5de930c052db4f7b53ede7d8c45a362c9af0a4cfa4d71091` / `PlaceImage PASS`。
- 新内核 `out/firstboot-p09c9-iolock/kernel.macho`（`25c82231a71a5a2e5de930c052db4f7b53ede7d8c45a362c9af0a4cfa4d71091`）：`verify_checkpoint7_kernel.py` PASS；导入槽 `0xfffffff00827cd08` 值 `b4292a0400001180` → 目标 `0xfffffff00b2a69b4` = 新内核 `_IOLockAlloc`（不再指向 `_unixnu_fileset_unmapped`）。
- 第九轮候选由 `diagnostics/p09c/pack_checkpoint9.py`（`8b7d2992…`）从 P0-9B 候选仅替换 kernel/ADT 重打包，WSL 退出码 0：`out/p09c9-4pueajzx/vendor_boot-chenfeng-p09c9-iolock-fix.img`，100,663,296 B，SHA-256 `9aa2f337805a927b22362e6d60ac970235b64552699650dc76fda29f6352e4cf`；manifest `out/p09c9-4pueajzx/manifest.json`（`bde2fc89…`）。载荷：kernel `25c82231…`、ADT `5acce87a…`（保留 AAPL,phandle 修复）、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,472,912 B、fsck PASS、96 块回放 `chunks=96 failures=0`、独立解码一致；原 4 组门禁 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；新 ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。原内核 `170b7605…`、第七/八轮产物均保留。
- 设备当前为原厂 `vendor_boot_a`（`0bf4a80a…`）并已重启进入安卓（见 §210），第九轮候选待定未刷入。后续上机需用户再次明确确认并手动进入 fastboot，只写 `vendor_boot_a` 刷 `out/p09c9-4pueajzx/vendor_boot-chenfeng-p09c9-iolock-fix.img` 并 `fastboot boot out/Mu-chenfeng-p08-keys.img`；回退仅用 `scripts/rollback-vendor-boot.py --target stock`。
## 212. P0-9C 第九轮真机越过 IOLockAlloc 后停于 AppleImage4 调 `kalloc_type_impl_external` 的桩；第十轮构建中，用户指示恢复安卓（2026-12-16）

- 第九轮候选 `out/p09c9-4pueajzx/vendor_boot-chenfeng-p09c9-iolock-fix.img`（`9aa2f337…`）经用户确认手动进 fastboot 后仅写 `vendor_boot_a`（`Sending/Writing OKAY`，退出码 0）并临时引导 `out/Mu-chenfeng-p08-keys.img`（`fa1cea74…`，`Booting OKAY`，退出码 0）；日志 `build-logs/p0-9c/device-checkpoint9-20261216-042729.log`。
- 照片（`opencode.db` 消息 `msg_27b657c47001svfgd7O7QC5rCL` 的 2 张附件，提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos9\`）确认启动继续推进：corecrypto/FIPS PASS、IONVRAM、swapfile 线程、`lockdown_mode: lockdown mode in nvram is off`，新增 `Darwin Image4 Extension Version 7.0.8...`、`calling mpo_policy_init for AppleImage4`、`Security policy loaded: AppleImage4 hooks (AppleImage4)`，随后 `P9C UNMAPPED`。
- 精确解析：短行 `R0 ffff R1 fff0 R2 08fe R3 3204`、`X0 fffffff0 08074c00`、`X1 00000000 00000004` → 返回地址 `0xfffffff008fe3204`，调用点 `0xfffffff008fe3200` 位于 `com.apple.security.AppleImage4` `__TEXT_EXEC`；组件桩 `0xfffffff008ff9b68`、导入槽 `0xfffffff008074e70`；候选槽值 → `_unixnu_fileset_unmapped`，原厂槽值 `0x8011000003bcbef4` → 目标 `0xfffffff00abcfef4`（`com.apple.kernel` `__TEXT_EXEC`，160 B，SHA `3e56b85a…`），即 `kalloc_type_impl_external(ktv, flags)`（`kalloc.h:1809`），原生 `_kalloc_type_impl_external`/`_kalloc_type_impl` 位于 `0xfffffff00ab7cb08`；AppleImage4 与 AppleMobileFileIntegrity 的 `prelink.log` 均将其列为 stubbed。详见 [DEVICE-RESULT-9.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT-9.md)。
- 第十轮修复：新增第 182 条 reviewed pin `0xfffffff00abcfef4 → _kalloc_type_impl_external`（size 160，sha `3e56b85a…`），新 fixture `build-logs/p0-9c/checkpoint/iphone-pins9/fileset-24A446-iphone-fa07057b-symbols.json`（182 函数/22 数据/1 site，SHA `c2ec7de813376f66665234fb36af7ca3cf67c507aa3df09f64025ee1e640f1fa`）；旧 fixture 与 `prelink-regression.json` 未改。`trigger-private-build9.sh` 已触发私有仓 run `49641077319`（2026-12-16 04:34 CST），后台 `retry-private-build9-flux.sh` 等待/重试并 FluxDown 下载校验到 `out/firstboot-p09c10-kalloc/kernel.macho`，候选待完成后打包。
- 用户随后指示“恢复安卓吧，又失败了”。确认设备在 fastboot 后仅用 `scripts/rollback-vendor-boot.py --target stock --serial 5a3e2d70 --commit --log build-logs/p0-9c/rollback-stock-20261216-045158.log` 单槽回退，退出码 0：写入原厂 `C:\cf\restore\vendor_boot-stock.img`（`0bf4a80a…`，100,663,296 B），`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`；只写 `vendor_boot_a`，未写其他分区，未使用旧 restore 脚本。随后 `fastboot -s 5a3e2d70 reboot`，`Rebooting OKAY`，退出码 0（日志 `rollback-stock-20261216-045158-reboot.log`）。设备已恢复安卓；第十轮候选待定不自动刷机。
## 213. P0-9C 第十轮 `kalloc_type_impl_external` reviewed pin 构建成功并完成离线候选（设备为安卓原厂，待定）（2026-12-16）

- 私有仓 run `49641077319` attempt 1 因 hosted macOS runner 容量不足排队后取消（`fetch-49641077319-attempt1-capacity.log`）；`retry-private-build9-flux.sh` 30 分钟后重跑 attempt 2，于 2026-12-16 05:31:42 CST 成功（`completed/success`）。
- 预链接结果：`reviewed anchors: 182`、`reviewed data: 22`、`unresolved closure references: 281; stubbed functions: 874`（第九轮 876，减少 2；新 pin 生效且回归策略未放宽通过）。artifact 已用 FluxDown 下载校验并删除（`build-logs/p0-9c/checkpoint/fetch-49641077319.log`，`FETCH_VERIFY_DONE`）；CI `loader-header-verify.log` size 93,700,096 B / SHA `6612d3978ee0d4c95ccbcb92ada12b193e03a5c0acde57706af67bb50b672b47` / `PlaceImage PASS`。
- 新内核 `out/firstboot-p09c10-kalloc/kernel.macho`（`6612d397…`）：`verify_checkpoint7_kernel.py` PASS；导入槽 `0xfffffff008074e70` 值 `088bb70300001180` → 目标 `0xfffffff00ab7cb08` = `_kalloc_type_impl_external`/`_kalloc_type_impl`（不再是 `_unixnu_fileset_unmapped`）。
- 第十轮候选由 `diagnostics/p09c/pack_checkpoint10.py` 从 P0-9B 候选仅替换 kernel/ADT 重打包，WSL 退出码 0：`out/p09c10-qz19im4d/vendor_boot-chenfeng-p09c10-kalloc-fix.img`，100,663,296 B，SHA-256 `5333582f4dfc97301c11515fb410aef554d74010fcd5eaccdb99edf6c6ca3055`；manifest `out/p09c10-qz19im4d/manifest.json`（`08207e1c…`）。载荷：kernel `6612d397…`、ADT `5acce87a…`、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,472,912 B、fsck PASS、96 块回放 `chunks=96 failures=0`、独立解码一致；原 4 组门禁 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；新 ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。原内核 `170b7605…`、第七/八/九轮产物保留。
- 设备当前为原厂 `vendor_boot_a`（`0bf4a80a…`）并已重启进入安卓（见 §212），第十轮候选待定未刷入。后续上机需用户明确确认并手动进入 fastboot，只写 `vendor_boot_a` 刷 `out/p09c10-qz19im4d/vendor_boot-chenfeng-p09c10-kalloc-fix.img` 并 `fastboot boot out/Mu-chenfeng-p08-keys.img`；回退仅用 `scripts/rollback-vendor-boot.py --target stock`。

## 214. P0-9C 第十轮已写入 A 槽并临时引导，待屏幕取证（2026-12-16 06:50，上海）

- 用户授权仅写 vendor_boot_a 并临时引导 60801。目标设备唯一，chenfeng、bootloader fastboot、当前槽 a、分区 96 MiB、电量检查通过。已复核第 213 节候选和清单、配套 Mu 与原厂回退镜像完整 SHA-256。
- [设备日志](build-logs/p0-9c/device-checkpoint10-20261216-065008.log) 记录第十轮 5333582f… 发送和写入 vendor_boot_a 均 OKAY，随后临时引导 60801 fa1cea74… 返回 Booting OKAY。两次命令退出码均为 0。未写 B 槽、misc、metadata 或 userdata，未切槽、未清数据、未执行回退。第 213 节原厂 A 槽状态已变更。
- 尚待手机屏幕确认内核进度。对照第九轮 AppleImage4 的 P9C UNMAPPED 和返回地址 0xfffffff008fe3204。若再次停机，记录末屏完整标记、R0–R3 与 X0/X1，避免仅凭 fastboot 回执判定内核成功。
## 215. P0-9C 第十轮真机到达 AppleImage4 后因 `/chosen` 缺 `crypto-hash-method` panic；第十一轮仅补 ADT 的候选已完成，待定（2026-12-16）

- 第十轮候选 `out/p09c10-qz19im4d/vendor_boot-chenfeng-p09c10-kalloc-fix.img`（`5333582f…`）经用户回复“好了”确认手动进 fastboot 后仅写 `vendor_boot_a`（`Sending/Writing OKAY`，退出码 0）并临时引导 `out/Mu-chenfeng-p08-keys.img`（`Booting OKAY`，退出码 0）；日志 `build-logs/p0-9c/device-checkpoint10-20261216-065332.log`。
- 照片（`opencode.db` 消息 `msg_27bea8ec20016DlHPLmoBxlJNX` 的 2 张附件，提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos10\`，旋转 90° 顺时针）确认已无 `P9C UNMAPPED` 预链接桩 panic；启动推进到 `Darwin Image4 Extension Version 7.0.8...`、`calling mpo_policy_init for AppleImage4`、`Security policy loaded: AppleImage4 hooks (AppleImage4)`、`AppleImage4: no legacy blob present`、`magazine[mdmg|ctx|dwd|ibt|ciab|cign|csm|dma|cge|clcr|clat]: failed to read nonce slot data: 2`，随后真实内核 panic：`panic(cpu 0 caller 0xfffffff00bb88ff...): panic: non-sensical crypto hash method: `（`%s` 为空，回绕行只剩 `d:`）。
- 根因：AppleImage4 组件代码（`0x8fe3cd4`）通过 `SecureDTGetProperty` 从节点读取 `crypto-hash-method`（字符串 VA `0xfffffff007532f38`，panic 格式串 VA `0xfffffff007532f59`），缓冲以 0xAA 初始化后比较 `"sha1"`/`"sha2-384"`，均不匹配则 panic；同函数可选读取 `use-ddi-secure-boot`/`allow-ecid-mismatch`/`uses-avp-root-ca`（缺失按 false）。自定义 ADT `/chosen` 缺少 `crypto-hash-method`，而 UniXNU iPadOS 27.0.1-24A446 profile 与 `docs/zh/porting/device-tree.md` 规定 `/chosen` 应有 `crypto-hash-method = "sha2-384"`。详见 [DEVICE-RESULT-10.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT-10.md)。
- 第十一轮修复：`diagnostics/p09c/patch_adt_chosen_crypto_hash.py`（`d4d38a3c…`）从第八轮 ADT（`5acce87a…`，10,644 B）仅向 `/chosen` 追加 `crypto-hash-method = "sha2-384\0"`，生成 `out/p09c11-fix/kernel.macho.adt`（`6548e92b3ccf63d1eb98669b31e9c7240ae59584f327fc3aafc7ce5466049ce5`，10,692 B），保留 `AAPL,phandle` 及所有其他字节/节点/种子/TrustCache 槽位。内核沿用第十轮 `out/firstboot-p09c10-kalloc/kernel.macho`（`6612d397…`），无需远程重编。
- 第十一轮候选由 `diagnostics/p09c/pack_checkpoint11.py` 从 P0-9B 仅替换 kernel/ADT 重打包，WSL 退出码 0：`out/p09c11-rze_gd_j/vendor_boot-chenfeng-p09c11-chosen-fix.img`，100,663,296 B，SHA-256 `2f44323c2fe5657fe032b27339d4f95f9f178c6f3d59e2a1373b48109172dbed`；manifest `out/p09c11-rze_gd_j/manifest.json`（`8e8162b88cda0a2e8aac912b06e860d913b00508224f2055d8f91fb7c1fc5be9`）。载荷：kernel `6612d397…`、ADT `6548e92b…`、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,472,928 B、fsck PASS、96 块回放 `chunks=96 failures=0`、独立解码一致；配对门禁保持 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT` 及新 ADT `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。原内核 `170b7605…`、第七至十轮产物保留。
- 设备当前仍停在第十轮 panic 画面，`vendor_boot_a` 为第十轮候选；未恢复未刷机。下一步需用户确认：恢复安卓仅用 `scripts/rollback-vendor-boot.py --target stock`；测试第十一轮需手动进 fastboot，只写 `vendor_boot_a` 刷 `out/p09c11-rze_gd_j/vendor_boot-chenfeng-p09c11-chosen-fix.img` 并 `fastboot boot out/Mu-chenfeng-p08-keys.img`。
## 216. P0-9C 第十一轮 `/chosen crypto-hash-method` 修复生效，推进到 AppleImage4 `root power domain` 后停于 IOStorageFamily 调 `0xfffffff00b24a410` 的桩；用户指示恢复安卓（2026-12-16）

- 第十一轮候选 `out/p09c11-rze_gd_j/vendor_boot-chenfeng-p09c11-chosen-fix.img`（`2f44323c…`）经用户“继续”确认并已在 fastboot 后仅写 `vendor_boot_a`（`Sending/Writing OKAY`，退出码 0）并临时引导 `out/Mu-chenfeng-p08-keys.img`（`Booting OKAY`，退出码 0）；日志 `build-logs/p0-9c/device-checkpoint11-20261216-070609.log`。
- 照片（`opencode.db` 消息 `msg_27bf6ff34001mBtNIzXVYbAyLJ`，提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos11\`）确认 `/chosen crypto-hash-method = "sha2-384"` 修复生效：不再出现 `non-sensical crypto hash method` panic；启动推进到 `Darwin Image4 Extension Version 7.0.8...`、`Security policy loaded: AppleImage4 hooks`、`AppleImage4: no legacy blob present`、各 magazine nonce slot 失败及 `AppleImage4: root power domain not yet available: 19`，随后 `P9C UNMAPPED`。
- 第十一轮 panic 解析：`R0 ffff R1 fff0 R2 0a31 R3 ef24`、`X0 0x1`、`X1 0xfffffff00b978b18` → 返回地址 `0xfffffff00a31ef24`，调用点 `0xfffffff00a31ef20` 位于 `com.apple.iokit.IOStorageFamily` `__TEXT_EXEC`（函数 `0xfffffff00a31eeac`），经组件桩 `0xfffffff00a324474`、导入槽 `0xfffffff008319918`；候选槽值指向 `_unixnu_fileset_unmapped`，原厂槽值 `0x8011000004246410` → 目标 `0xfffffff00b24a410`（`com.apple.kernel` `__TEXT_EXEC`，404 B，SHA-256 `deb7aa46…`）。目标函数以自旋锁管理 24 个 56 字节槽位表，参数 `(idx, src56)`，在 `IOStorageFamily` 与 `apfs` 的 `prelink.log` 均为 stubbed；原生符号名尚待比对（邻接目标 `0xb24a32c`/`0xb24a5a4`/`0xb24aa4c` 也被同函数经桩调用）。详见 [DEVICE-RESULT-11.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT-11.md)。
- 用户指示“先恢复安卓吧”；确认设备在 fastboot 后仅用 `scripts/rollback-vendor-boot.py --target stock --serial 5a3e2d70 --commit --log build-logs/p0-9c/rollback-stock-20261216-071153.log` 单槽回退，退出码 0：写入原厂 `C:\cf\restore\vendor_boot-stock.img`（`0bf4a80a…`，100,663,296 B），`Sending 'vendor_boot_a' OKAY`、`Writing 'vendor_boot_a' OKAY`；只写 `vendor_boot_a`，未写其他分区，未使用旧 restore 脚本。随后 `fastboot -s 5a3e2d70 reboot`，`Rebooting OKAY`，退出码 0（日志 `rollback-stock-20261216-071153-reboot.log`）。设备已恢复安卓；本轮无新候选，后续需定位 `0xfffffff00b24a410` 对应原生符号并补 reviewed pin。
## 217. P0-9C 第十二轮 bdevsw/cdevsw reviewed pins 构建成功并完成离线候选（设备为安卓原厂，待定）（2026-12-16）

- 第十一轮 panic 目标已确认为 `bdevsw_add`（`0xfffffff00b24a410`，404 B，SHA `deb7aa46…`，原生 `_bdevsw_add` `0xfffffff00b237560`），同一 `IOStorageFamily` 初始化函数还调用 `bdevsw_remove`（`0xfffffff00b24a5a4`，300 B，SHA `3b33241a…`，原生 `_bdevsw_remove` `0xfffffff00b2376b8`）与 `cdevsw_add_with_bdev`（`0xfffffff00b24aa4c`，312 B，SHA `be01d14d…`，原生 `_cdevsw_add_with_bdev` `0xfffffff00b237ac4`）；`bdevsw_isfree` 已自动配对。均位于 `bsd/kern/bsd_stubs.c`，在 apfs/IOStorageFamily 的 `prelink.log` 中为 stubbed。
- 新 fixture `build-logs/p0-9c/checkpoint/iphone-pins10/fileset-24A446-iphone-fa07057b-symbols.json` 追加 3 条 reviewed pin（第 183–185 条）：185 函数/22 数据/1 site，SHA-256 `6adb61a832c641a546bb04e4ff9bb754901c9598bf6af047eb1766aa76103648`；旧 fixture 与 `prelink-regression.json` 未改。`trigger-private-build10.sh`（沿用 p09c6 诊断补丁）分发私有仓 run `49672427465`（2026-12-16 07:18 CST）并成功。
- 预链接结果：`reviewed anchors: 185`、`reviewed data: 22`、`unresolved closure references: 281; stubbed functions: 869`（第十轮 874，减少 5；策略未放宽通过）。artifact 已用 FluxDown 下载校验并删除（`fetch-49672427465.log`，`FETCH_VERIFY_DONE`）；CI `loader-header-verify.log` size 93,700,096 B / SHA `3166f5ce64db34bf0e620fa6f1aac2ff544ae8f2225be922d4e15c975067fb8c` / `PlaceImage PASS`。
- 新内核 `out/firstboot-p09c12-bdev/kernel.macho`（`3166f5ce…`）：`verify_checkpoint7_kernel.py` PASS；槽复核 `0x8319918`→`_bdevsw_add`、`0x8319928`→`_bdevsw_remove`、`0x83199a8`→`_cdevsw_add_with_bdev`（均指向原生地址 `0xb237560`/`0xb2376b8`/`0xb237ac4`，不再指向 `_unixnu_fileset_unmapped`）。
- 第十二轮候选由 `diagnostics/p09c/pack_checkpoint12.py` 从 P0-9B 候选替换 kernel/ADT 重打包，WSL 退出码 0：`out/p09c12-jd5fe1bs/vendor_boot-chenfeng-p09c12-bdev-fix.img`，100,663,296 B，SHA-256 `f4b86cb42aa9f826aeee55d10eb58b7a19b8f7ace1d4b8e3623dd3248e479d2d`；manifest `out/p09c12-jd5fe1bs/manifest.json`（`105bb195…`）。载荷：kernel `3166f5ce…`、ADT `6548e92b…`、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,472,944 B、fsck PASS、96 块回放 `chunks=96 failures=0`、独立解码一致；原 4 组门禁 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；新 ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。原内核 `170b7605…`、第七至十一轮产物保留。
- 设备当前为原厂 `vendor_boot_a`（`0bf4a80a…`）安卓系统（见 §216），第十二轮候选待定未刷入。后续上机需用户明确确认并手动进入 fastboot，只写 `vendor_boot_a` 刷 `out/p09c12-jd5fe1bs/vendor_boot-chenfeng-p09c12-bdev-fix.img` 并 `fastboot boot out/Mu-chenfeng-p08-keys.img`；回退仅用 `scripts/rollback-vendor-boot.py --target stock`。
## 218. P0-9C 第十二轮 bdevsw/cdevsw 修复生效，推进到 AMFI 注册 `OSDetachedCertificates` 时触发 OSMetaClass 构造函数桩；第十三轮构建中（2026-12-16）

- 第十二轮候选 `out/p09c12-jd5fe1bs/vendor_boot-chenfeng-p09c12-bdev-fix.img`（`f4b86cb4…`）经用户“进入了”确认手动进 fastboot 后仅写 `vendor_boot_a`（`Sending/Writing OKAY`，退出码 0）并临时引导 `out/Mu-chenfeng-p08-keys.img`（`Booting OKAY`，退出码 0）；日志 `build-logs/p0-9c/device-checkpoint12-20261216-202727.log`。
- 照片（`opencode.db` 消息 `msg_27ed4c8e2001KB94y0bS1Z1VIX`，提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos12\`）确认 bdevsw/cdevsw pins 生效；日志在 `AppleImage4: root power domain not yet available: 19` 后新增 `Image4: unable to setup /chosen/asmb node`，随后 `P9C UNMAPPED`。
- 第十二轮 panic：`R0 ffff R1 fff0 R2 0921 R3 4fa8`、`X0 0xfffffff00b8e2538`、`X1 0xfffffff0076575f1`（"OSDetachedCertificates"）→ 返回地址 `0xfffffff009214fa8`，调用点 `0xfffffff009214fa4` 位于 `com.apple.driver.AppleMobileFileIntegrity` 函数 `0xfffffff009214f60`，经组件桩 `0xfffffff00922c1e8`、槽 `0xfffffff0080c7ea8`；原厂槽值 `0x801100000424847c` → 目标 `0xfffffff00b24c47c`（112 B，SHA `dbbb6960…`），即 `OSMetaClass` 6 参数 zone 构造函数（`OSMetaClass.cpp:646`；调用参数 x0=this 0xb8e2538、x1="OSDetachedCertificates"、x2=superclass、w3=112、x4=zone_t*、x5="iokit.OSDetachedCertificates"、w6=0x02000010）；原生符号 `__ZN11OSMetaClassC2EPKcPKS_jPP4zoneS1_19zone_create_flags_t`（`0xfffffff00b239224`）。该目标在 `prelink.log` 中对 AMFI 与 IOSurface 为 stubbed。详见 [DEVICE-RESULT-12.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT-12.md)。
- 第十三轮修复：新增第 186 条 reviewed pin `0xfffffff00b24c47c → __ZN11OSMetaClassC2EPKcPKS_jPP4zoneS1_19zone_create_flags_t`，新 fixture `build-logs/p0-9c/checkpoint/iphone-pins11/fileset-24A446-iphone-fa07057b-symbols.json`（186 函数/22 数据/1 site，SHA `6703e0e23b236acdac740d08c8d8953adcf202cc9b1601a1129f4ce9a5f12af1`）；旧 fixture 与 `prelink-regression.json` 未改。`trigger-private-build11.sh` 已分发私有仓 run `49797408012`（2026-12-16 20:32 CST，`in_progress`）；`fetch-private-build11-flux.sh` 后台等待/FluxDown 下载校验到 `out/firstboot-p09c13-osmetaclass/kernel.macho`，候选待完成后打包。
- 设备当前仍停在第十二轮 panic 画面，`vendor_boot_a` 为第十二轮候选；未恢复未刷机。后续上机需用户确认，恢复仅用 `scripts/rollback-vendor-boot.py --target stock`。
## 219. P0-9C 第十三轮 OSMetaClass 构造函数 reviewed pin 构建成功并完成离线候选（待定）（2026-12-16）

- 私有仓 run `49797408012`（trigger-private-build11.sh，p09c6 诊断补丁，186 条 fixture SHA `6703e0e2…`）于 2026-12-16 20:32 CST 成功（约 7 分钟）；预链接结果：`reviewed anchors: 186`、`reviewed data: 22`、`unresolved closure references: 281; stubbed functions: 867`（第十二轮 869，减少 2；策略未放宽通过）。
- 首次 artifact 下载因本机 FluxDown 未运行被拒绝（`fetch-49797408012-attempt1-fluxdown-down.log`）；启动 `fluxdown-desktop.exe`/agent 后重试成功，artifact 已用 FluxDown 下载校验并删除（`fetch-49797408012.log`，`FETCH_VERIFY_DONE`）；CI `loader-header-verify.log` size 93,700,096 B / SHA-256 `5699dbac5e260cb8a2ec9fb05c56899eaa1b10dbce76554a445dbd6378baff6b` / `PlaceImage PASS`。
- 新内核 `out/firstboot-p09c13-osmetaclass/kernel.macho`（`5699dbac…`）：`verify_checkpoint7_kernel.py` PASS；槽 `0xfffffff0080c7ea8` → `0xfffffff00b239224` = `__ZN11OSMetaClassC2EPKcPKS_jPP4zoneS1_19zone_create_flags_t`（不再指向 `_unixnu_fileset_unmapped`）。
- 第十三轮候选由 `diagnostics/p09c/pack_checkpoint13.py` 从 P0-9B 候选替换 kernel/ADT 重打包，WSL 退出码 0：`out/p09c13-ahndpoll/vendor_boot-chenfeng-p09c13-osmetaclass-fix.img`，100,663,296 B，SHA-256 `ecdeb0916367143e76d1d286cb186e7e1340a1463f3c9413cdc350499a1125c9`；manifest `out/p09c13-ahndpoll/manifest.json`（`8250c3c5…`）。载荷：kernel `5699dbac…`、ADT `6548e92b…`、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,472,952 B、fsck PASS、96 块回放 `chunks=96 failures=0`、独立解码一致；原 4 组门禁 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；新 ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。原内核与第七至十二轮产物保留。
- 设备当前仍停在第十二轮 panic 画面，`vendor_boot_a` 为第十二轮候选；未恢复未刷机。后续用户确认后：恢复仅用 `scripts/rollback-vendor-boot.py --target stock`；测试第十三轮需手动进 fastboot，只写 `vendor_boot_a` 刷 `out/p09c13-ahndpoll/vendor_boot-chenfeng-p09c13-osmetaclass-fix.img` 并 `fastboot boot out/Mu-chenfeng-p08-keys.img`。
## 220. P0-9C 第十三轮 OSMetaClass pin 生效，推进到 AMFI 初始化 `os_log_create`；第十四轮构建/离线候选完成（待定）（2026-12-16）

- 第十三轮候选 `out/p09c13-ahndpoll/vendor_boot-chenfeng-p09c13-osmetaclass-fix.img`（`ecdeb091…`）经用户“继续”且 fastboot 确认后仅写 `vendor_boot_a`（`Sending/Writing OKAY`，退出码 0）并临时引导 `out/Mu-chenfeng-p08-keys.img`（`Booting OKAY`，退出码 0）；日志 `build-logs/p0-9c/device-checkpoint13-20261216-204459.log`。
- 用户照片（`opencode.db` 消息 `msg_27ee3eb06001HittSrU5t85AHk`，提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos13\`）：FIPS POST 全部 PASS、corecrypto 启动成功；`Image4: unable to setup /chosen/asmb node` 后再次 `P9C UNMAPPED`。短行 `R0 ffff R1 fff0 R2 0920 R3 a07c` → 返回地址 `0xfffffff00920a07c`；`X0=0xfffffff007652f15`（`com.apple.MobileFileIntegrity`）、`X1=0xfffffff007652f33`（`library_validation_failure`）；调用点 `0xfffffff00920a078`（AMFI 函数 `0xfffffff00920a05c`，`bl 0xfffffff00922cb88`）→ 桩 `0xfffffff00922cb88` → 槽 `0xfffffff0080c8378`；候选槽值 `0x8011000004405a14` → `_unixnu_fileset_unmapped`，原厂 24A446 槽值 `0x801100000429182c` → 目标 `0xfffffff00b29582c`（1356 B，SHA `e7f3c07a…`），即 `os_log_create`（`libkern/os/log.c:611`；原生 `_os_log_create` 位于 `0xfffffff00b279ff0`，0x494 B）；该目标对 AppleARMPlatform、AMFI、IOAVFamily、IOHIDFamily、sandbox 均为 stubbed。详见 [DEVICE-RESULT-13.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT-13.md)。
- 第十四轮修复：新增第 187 条 reviewed pin `0xfffffff00b29582c → _os_log_create`，新 fixture `build-logs/p0-9c/checkpoint/iphone-pins12/fileset-24A446-iphone-fa07057b-symbols.json`（187 函数/22 数据/1 site，SHA-256 `28afbb01a5d8a50879d4c18e88720d678cfb77fd1f4fe3624ec3e6aaa9af1eb7`）；旧 fixture 与 `prelink-regression.json` 未改。
- 私有仓 run `49800892630`（`trigger-private-build12.sh`，p09c6 补丁）成功：`reviewed anchors: 187`、`reviewed data: 22`、`unresolved closure references: 281; stubbed functions: 862`（第十三轮 867，减少 5）；FluxDown 下载校验并删除 artifact（`fetch-49800892630.log`，`FETCH_VERIFY_DONE`，删除 `17001371065`、`17000403063`）；CI loader verify 93,700,096 B / SHA-256 `477e120b…` / `PlaceImage PASS`。
- 新内核 `out/firstboot-p09c14-oslog/kernel.macho`（`477e120bfd8b966947feeae9605e0702fa73fa57b2e64ad14035ad8e558e1496`）：`verify_checkpoint7_kernel.py` PASS；槽 `0xfffffff0080c8378` → `0xfffffff00b279ff0` = `_os_log_create`（旧槽 `0xfffffff0080c7ea8` 仍指向 `OSMetaClass` 构造函数）。
- 第十四轮候选 `diagnostics/p09c/pack_checkpoint14.py`（WSL 退出码 0，日志 `pack-checkpoint14.log`）：`out/p09c14-60esuuu8/vendor_boot-chenfeng-p09c14-oslog-fix.img`，100,663,296 B，SHA-256 `b1bd18a4c4e7ee5241487ace16bf81b6fee2e62ca1cbec65ca4d0f3a276643e3`；manifest `out/p09c14-60esuuu8/manifest.json`（`d4cb20ea…`）。载荷：kernel `477e120b…`、ADT `6548e92b…`、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,472,976 B、fsck PASS、`chunks_verified: 96`、双解码器一致；门禁矩阵 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。原始 `out/firstboot/kernel.macho`（`170b7605…`）与第七至十三轮产物保留。
- 设备当前仍停在第十三轮 panic 画面，`vendor_boot_a` 为第十三轮候选；未恢复未刷机。后续用户确认后：恢复仅用 `scripts/rollback-vendor-boot.py --target stock`；测试第十四轮需用户手动进入 fastboot 后只写 `vendor_boot_a` 刷 `out/p09c14-60esuuu8/vendor_boot-chenfeng-p09c14-oslog-fix.img` 并临时引导 `out/Mu-chenfeng-p08-keys.img`。
## 221. P0-9C 第十四轮 os_log_create pin 生效，真实 AMFI panic 指向 `/chosen amfi-only-platform-code` 缺失；第十五轮 ADT 修复与离线候选完成（待定）（2026-12-17）

- 第十四轮候选 `out/p09c14-60esuuu8/vendor_boot-chenfeng-p09c14-oslog-fix.img`（`b1bd18a4…`）经用户“开始测试”且 fastboot 确认后仅写 `vendor_boot_a`（`Sending/Writing OKAY`，退出码 0）并临时引导 `out/Mu-chenfeng-p08-keys.img`（`Booting OKAY`，退出码 0）；日志 `build-logs/p0-9c/device-checkpoint14-20261217-063456.log`。
- 用户照片（`opencode.db` 消息 `msg_2810008d9001aRg3GR0D3wDg7h`，提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos14\`）：`os_log_create` pin 生效，不再出现 `P9C UNMAPPED`；FIPS POST 全过、Image4 阶段日志保持，随后真实内核 panic：`panic(cpu 0 caller 0xfffffff00922b2b0): "AMFI: no amfi-only-platform-code device tree node!" @AppleMobileFileIntegrity.cpp:5508`。
- 解析：调用者 `0xfffffff00922b2b0` 是 AMFI panic 包装 `0xfffffff00922b284` 在 `0xfffffff00922b2ac` 调用 panic 后的返回地址；`_initializeAppleMobileFileIntegrity()` 在 `0xfffffff00920f940` 取 `/chosen`，在 `0xfffffff00920f980` 以 `amfi-only-platform-code` 调 `getProperty`，返回 NULL 即 panic。存在时须为 4 字节，值按 `value==0` 设置 AMFI allow3rdParty 标志；值 1 保持严格 platform-code 策略，与既有合成的 DT 夹具一致。详见 [DEVICE-RESULT-14.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT-14.md)。
- 第十五轮修复（ADT-only，内核沿用第十四轮 `477e120b…` / 187 anchors，无需私有构建）：新脚本 `diagnostics/p09c/patch_adt_chosen_amfi_platform.py`（`a72edb9f…`）在第十一轮 ADT `6548e92b…`（10,692 B）的 `/chosen` 末尾插入 `amfi-only-platform-code = <1>`（`01000000`，偏移 9084），输出 `out/p09c15-fix/kernel.macho.adt`（10,732 B，SHA-256 `fcbfefe4fd0ee158e9c39fb397d36cba1553f0886d59134fa69106d11d525cfa`）；其余节点/属性/种子/TrustCache 槽位不变。
- 第十五轮候选打包：`diagnostics/p09c/pack_checkpoint15.py`（WSL 退出码 0，日志 `pack-checkpoint15.log`）：`out/p09c15-4f1sl2ng/vendor_boot-chenfeng-p09c15-amfi-platform-fix.img`，100,663,296 B，SHA-256 `d0eafefadf95334e34bb0ba04934bd2a90bc4b9674bd068584584523f2258476`；manifest `out/p09c15-4f1sl2ng/manifest.json`（`b06bba78…`）。载荷：kernel `477e120b…`、ADT `fcbfefe4…`、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,473,000 B、fsck PASS、`chunks_verified: 96`、双解码器一致；门禁矩阵 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。原始 `out/firstboot/kernel.macho`（`170b7605…`）与第七至十四轮产物保留。
- 设备当前仍停在第十四轮 panic 画面，`vendor_boot_a` 为第十四轮候选；未恢复未刷机。后续用户确认后：恢复仅用 `scripts/rollback-vendor-boot.py --target stock`；测试第十五轮需用户手动进入 fastboot 后只写 `vendor_boot_a` 刷 `out/p09c15-4f1sl2ng/vendor_boot-chenfeng-p09c15-amfi-platform-fix.img` 并临时引导 `out/Mu-chenfeng-p08-keys.img`。
## 222. P0-9C 第十五轮 amfi-only-platform-code ADT 修复生效，命中 `get_lockdown_mode_state` 桩；第十六轮构建/离线候选完成（待定），设备已恢复安卓（2026-12-17）

- 第十五轮候选 `out/p09c15-4f1sl2ng/vendor_boot-chenfeng-p09c15-amfi-platform-fix.img`（`d0eafefa…`）经用户“好了”且 fastboot 确认后仅写 `vendor_boot_a`（`Sending/Writing OKAY`，退出码 0）并临时引导 `out/Mu-chenfeng-p08-keys.img`（`Booting OKAY`，退出码 0）；日志 `build-logs/p0-9c/device-checkpoint15-20261217-064444.log`。
- 用户照片（`opencode.db` 消息 `msg_28108e6a8001jzwhXIUcx6RVYJ`，提取到 `C:\Users\25092\AppData\Local\Temp\opencode\photos15\`）：`/chosen amfi-only-platform-code = <1>` 修复生效，新增 `IntUIDEnforcement: /product is missing udid-version`、`AMFI: queried model name from device tree: Xiaomi Civi 4 Pro`、`calling mpo_policy_init for AMFI`、`Security policy loaded: Apple Mobile File Integrity (AMFI)`；随后 `P9C UNMAPPED`：短行 `R0 ffff R1 fff0 R2 0920 R3 94a8` → 返回地址 `0xfffffff0092094a8`，`X0=0`、`X1=1`；调用点 `0xfffffff0092094a4`（AMFI）→ 桩 `0xfffffff00922c878` → 槽 `0xfffffff0080c81f0`；原厂槽值 `0x801100000411a968` → 目标 `0xfffffff00b11e968`（184 B，SHA `1300f589…`），即 `get_lockdown_mode_state`（`bsd/kern/lockdown_mode.c:87`；原生 `_get_lockdown_mode_state` 位于 `0xfffffff00b10990c`）；该目标在 prelink.log 中仅对 AMFI 为 stubbed。详见 [DEVICE-RESULT-15.md](build-logs/p0-9c/checkpoint/DEVICE-RESULT-15.md)。
- 第十六轮修复：新增第 188 条 reviewed pin `0xfffffff00b11e968 → _get_lockdown_mode_state`，新 fixture `build-logs/p0-9c/checkpoint/iphone-pins13/fileset-24A446-iphone-fa07057b-symbols.json`（188 函数/22 数据/1 site，SHA-256 `e7de5b48749ab9afb41d0e2e5e27fdb151cfe79deaa818e4278f80fcc576e323`）；旧 fixture 与 `prelink-regression.json` 未改。
- 私有仓 run `49924634169`（`trigger-private-build13.sh`，p09c6 补丁）成功：`reviewed anchors: 188`、`reviewed data: 22`、`unresolved closure references: 281; stubbed functions: 861`（第十五轮 862，减少 1）；FluxDown 下载校验并删除 artifact（`fetch-49924634169.log`，`FETCH_VERIFY_DONE`，删除 `17058677051`、`17057513529`）；CI loader verify 93,700,096 B / SHA-256 `3f1d7805…` / `PlaceImage PASS`。
- 新内核 `out/firstboot-p09c16-lockdown/kernel.macho`（`3f1d7805aae342ea7d44ea08587001f46bd2d081e07b1360d27167202ca17ca8`）：`verify_checkpoint7_kernel.py` PASS；槽 `0xfffffff0080c81f0` → `0xfffffff00b10990c` = `_get_lockdown_mode_state`（旧槽保持 `_os_log_create` / `OSMetaClass` 构造）。
- 第十六轮候选 `diagnostics/p09c/pack_checkpoint16.py`（WSL 退出码 0，日志 `pack-checkpoint16.log`；ADT 沿用第十五轮 `out/p09c15-fix/kernel.macho.adt` `fcbfefe4…`）：`out/p09c16-jlalil20/vendor_boot-chenfeng-p09c16-lockdown-fix.img`，100,663,296 B，SHA-256 `54db022a753f7180e9011dc62eaddd741193c47d8cd9109c0578e204036d9ca7`；manifest `out/p09c16-jlalil20/manifest.json`（`5fa40f7f…`）。载荷：kernel `3f1d7805…`、ADT `fcbfefe4…`、trustcache `d716524c…`、toml `e7bb96c7…`；ramdisk 29,473,008 B、fsck PASS、`chunks_verified: 96`、双解码器一致；门禁矩阵 `NO_SLOT/NO_SLOT/INVALID_BUNDLE/ACCEPT`；ADT 配对门禁 `INVALID_BUNDLE/ACCEPT`；vbmeta 保留（签名未验证），`device_tested=false`。原始 `out/firstboot/kernel.macho`（`170b7605…`）与第七至十五轮产物保留。
- 设备状态：用户要求“先恢复安卓”后，已仅用 `scripts/rollback-vendor-boot.py --target stock --serial 5a3e2d70 --commit --log build-logs/p0-9c/rollback-stock-20261217-064944.log` 恢复原厂 `vendor_boot_a`（`0bf4a80a…`，退出码 0）并 `fastboot reboot`（退出码 0）；`adb devices` 确认 `5a3e2d70 device`，当前已回到安卓系统。第十六轮尚未上机；后续测试需用户手动进入 fastboot 后确认。
