# Stockbase 上机结果与根因：固件缺少 Decompress 协议（2026-12-14 07:56）

## 上机结果

`vendor_boot-chenfeng27-firstboot-stockbase.img`（真原厂 stock，`ramdisk_addr=0x1000000`）
刷入 `vendor_boot_a` + `fastboot boot out/Mu-chenfeng-firstboot.img` 后：

- 设备未回 fastboot（固件在运行）；
- 屏幕仍是内置菜单 + **"no boot entry found"** 提示。

> **更正（用户指出）**：这条提示在之前 A/B/C 轮就已经存在，不是本轮新出现的。因此它**不是**
> 变化指标，只是"配置未加载"这一共同症状的更明确提示。四轮可见结果相同、机制原因不同（见下表）。

## 四轮的共同症状与不同原因

| 轮次 | ramdisk | 配置位置 | 可见结果 | 机制原因 |
|---|---|---|---|---|
| A | ~90 MB 裸 FAT | FAT 根目录（错） | 内置菜单 + no boot entry found | 配置路径错（`/EFI/UniXNU/unixnu.toml` 才生效） |
| B | ~90 MB 裸 FAT | `/EFI/UniXNU`（对） | 同上 | 90 MB 超出 ABL 的 vendor_ramdisk 区（§11.2 约 36 MiB）→ 装载失败 |
| C | 27.7 MB packed | `/EFI/UniXNU`（对） | 同上 | 固件缺 Decompress 协议 → packed 无法解码（本文根因） |
| stockbase | 27.7 MB packed | `/EFI/UniXNU`（对） | 同上 | 同 C；`ramdisk_addr` 差异无影响（ABL 忽略该字段） |

**教训：`no boot entry found` 只是"配置没读到"的统一表象，不能用来区分是哪一环断的。**

## "no boot entry found" 的含义（源码定位）

`UniXNUPkg/Library/UniXNULib/Config.c:1594-1602`：

```c
if (AddFallbackLoaders (Config, ImageHandle) == 0) {
  // Only the actions are left. Say so instead of showing a menu that looks complete.
  AsciiStrCpyS (Config->Notice, sizeof (Config->Notice), "no boot entry found");
}
```

即：**配置文件没有加载成功**（`Loaded = FALSE`），回退到内置 4 条 action 菜单，
且没有找到任何 fallback loader。所以"没有 boot entry"不是新故障，而是"配置仍未读到"的更明确提示。

## 根因（高置信、有源码与构建证据）

### 事实 1：ABL 忽略 vendor_boot 头里的 `ramdisk_addr`

`STATUS.md` §11.2 的设备屏幕 dump：
`linux,initrd-start = 0xB59C2000`、`linux,initrd-end = 0xB7FF49C0`（36 MiB），
而 stock 头里写的是 `0x1000000`。→ **实际装载地址由 ABL 自选，头字段是元数据**。
所以 C 轮 `0x2000000` 与 stockbase `0x1000000` 的差异**本来就不该有影响**——实测也确认无影响。

### 事实 2：固件里没有 Decompress 协议提供者

- `chenfeng.dsc` 的 `[Components]` 只有：ACPI、`UniXNU.inf`、`UniXNUDxe.inf`、
  `UniXNURamDiskDxe.inf`、`DarwinBoot.inf`、`Fat.inf`；
- `chenfeng.fdf` 同样只包含上述 UniXNU 模块；
- Mu 源码里只有**库**（`BaseUefiDecompressLib`、`LzmaCustomDecompressLib` 等），
  没有安装 `gEfiDecompressProtocolGuid` 的 DXE 驱动；
- 构建日志中 `DecompressDxe` 模块数 = 0。

### 事实 3：packed ramdisk 的解码依赖该协议，raw 不依赖

`UniXNURamDiskDxe.c`：

| 分支 | 行号 | 依赖 |
|---|---|---|
| RAW（历史成功路径） | `173`：`CopyMem (Buffer, mRamBase + Lba*512, BufferSize)` | 无 |
| PACKED（`UNXNFAT1`） | `252` 判定 magic → `263`：`gBS->LocateProtocol(&gEfiDecompressProtocolGuid, ...)` → 失败则 `return`，**不发布块设备** | 需要 Decompress 协议 |

**推理链**：

```
C / stockbase 轮：ramdisk = UNXNFAT1 packed
  → UniXNURamDiskDxe 走 packed 分支
  → LocateProtocol(gEfiDecompressProtocolGuid) 失败（固件没装）
  → return，无 BlockIo
  → FatDxe 无卷可挂
  → UniXNU 读不到 \EFI\UniXNU\unixnu.toml（Loaded=FALSE）
  → 内置菜单 + "no boot entry found"
```

**结论：只要固件缺 Decompress 协议，任何 packed（UNXNFAT1）ramdisk 都必然失败，
与 stock 基座、ramdisk 装载地址都无关。** C 轮和 stockbase 轮都栽在这一步。

### 事实 4：为什么历史 16 MiB 成功、而 94 MB 裸 FAT 失败

- 历史成功（`vendor_boot-chenfeng.img`）：ramdisk = **16 MiB 裸 FAT16** → 走 RAW 分支，不需要协议 → 成功；
- A/B 轮：ramdisk = **~90 MB 裸 FAT** → 也走 RAW 分支，但 B 轮（配置路径正确）仍失败。
  结合 §11.2：ABL 把 vendor_ramdisk 放在 `0xB59C2000`、原厂仅 36 MiB
  （`0xB59C2000..0xB7FF49C0`）——**ABL 的 ramdisk 区约 36–40 MiB，90 MB 装不下**，
  故 B 轮失败很可能是装载阶段而非 FAT/配置阶段（待 P0-3 专项确认）。

## 可行的修复方向

| 方案 | 做法 | 代价 | 评估 |
|---|---|---|---|
| **A（推荐）** | 给 Mu 固件加一个安装 `gEfiDecompressProtocolGuid` 的 DXE 驱动（用 Mu 自带的 `BaseUefiDecompressLib` 实现 `GetInfo`/`Decompress`），加进 DSC/FDF 后重编 boot.img | 一次固件重编（~30 s）+ 一个 ~120 行驱动 | packed 27.7 MiB 落在 ABL 区（0xB59C2000+27.7MiB ≈ 0xB7577BC0 < 0xB7FF49C0），能装下 |
| B | 验证 ABL 能装的 vendor_ramdisk 上限；若 ≥ 94 MB 则改用裸 FAT | 一次真机测容量 | §11.2 证据倾向于 ~36 MiB 上限，94 MB 大概率不行 |
| C | 缩小裸 FAT：把 kernel 放进 FAT 前压缩、由 DarwinBoot 解压 | 需改 DarwinBoot | 改动大，不建议 |

## 下一步建议（供任务排期）

1. **P0-3 应改题**：原计划"压缩镜像完整解压验证"的前提（固件能解压）不成立，
   建议改为"给 Mu 加 Decompress 驱动并离线验证 packed 可被解码"（方案 A）；
2. 或先做一次**容量探针**：用历史成功的 16 MiB FAT 基线逐级放大（16→32→48→64→80→94 MiB 的空 FAT），
   确定 ABL 的 vendor_ramdisk 上限（方案 B 的前置数据）。
3. 在拿到新固件前，**不要再用 packed 镜像上机**——它在这版固件上必然失败，只会重复同一个结果。

## 证据文件

| 文件 | 内容 |
|---|---|
| `build-logs/stockbase/pack-verify.log` | stockbase 镜像打包 + 回读 PASS（镜像本身没问题） |
| `build-logs/stockbase/final.log` | 与 C 轮的单字节差异证明（只有 ramdisk_addr） |
| `build-logs/stockbase/no-boot-entry.log` | "no boot entry found" 的源码定位 |
| `build-logs/stockbase/decompress-proof.log` | DSC/FDF 无 DecompressDxe + driver raw/packed 分支源码行号 |
| `build-logs/stockbase/decompress-check.log` / `decompress-driver-search.log` | Mu 中只有解压库、无驱动 |
