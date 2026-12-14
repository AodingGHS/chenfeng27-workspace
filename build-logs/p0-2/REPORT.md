# P0-2 · 16 MiB 成功菜单基线复核与 T0/T1 对照设计

**采样时间**：2026-12-14T07:44:31+08:00（CST / UTC+08:00）
**范围**：纯离线。未连接手机，未运行 adb/fastboot/刷写/重启/恢复，未联网，未执行构建脚本，未改动任何原件（`verify.py` 只读打开目标）。
**位置**：`build-logs/p0-2/`（本报告、`manifest.json`、`verify.py`、取证脚本与日志）

---

## 0. 结论先行：基线是否可用、还缺什么

**基线可用于对照。** `out/chenfeng-payload.img`（16 MiB，`61b951f0…`）与
`out/vendor_boot-chenfeng.img`（96 MiB，`ad4309b8…`）均与任务快照逐一吻合；vendor_boot 内嵌的
vendor_ramdisk 与独立 payload **逐字节相同**；payload 是 FAT16，`/EFI/UniXNU/unixnu.toml` 解析出的
菜单正是预期的 **CHENFENG-TEST / PAYLOAD OK - chenfeng ramdisk works / timeout 20 / 默认项 action
reset**。这是一份可复验、可上机的历史基线。

**缺的证据**（三条，均不影响"镜像本身可信"，只影响"当时设备上跑的就是这些字节"）：

1. **精确的 Dec 10 成功 Mu 固件字节已丢失**：现存 `out/Mu-chenfeng-diag.img`（`fd4ee9f6…`）是
   Dec 11 02:19 的"失败原因留在屏幕"调试重建版——它比成功晚约 16 小时，字节不等于当时版本。
2. **没有持久化的历史发送/加载记录**：当时 `fastboot flash/boot` 的输出没有落盘（与 P0-1 同类缺口）。
3. **历史菜单照片不在工作区**：`STATUS.md` §12 引用了两张照片（诊断块 + 菜单），但
   `logs-shots/` 里只有 Dec 10 20:50 之后的 panic 截图，没有 Dec 10 10:1x 的菜单照片；照片由用户持有。

因此：**基线镜像可信，但"哪一版固件在成功那次被设备加载"无法从磁盘独立复证**，只能用现存 diag 版本
作为最接近的近似（T0 的意义正是先验证这个近似）。

---

## 1. 基线镜像核验（只读）

### 1.1 三件文件与快照一致

| 文件 | 字节 | SHA-256 | mtime | 状态 |
|---|---:|---|---|---|
| `out/Mu-chenfeng-diag.img` | 1,155,072 | `fd4ee9f6a74f47675fba20536bf290d89d852d94ba640459d1144598627fb207` | 2026-12-11 02:19 | 匹配 |
| `out/vendor_boot-chenfeng.img` | 100,663,296 | `ad4309b8385076fd43df4f5d38edb0c5810915e24ffbb0af9e688ba38246d9f9` | 2026-12-10 10:04 | 匹配 |
| `out/chenfeng-payload.img` | 16,777,216 | `61b951f06e39304c1030db510052b52323e2880c9bb8fe82437bac95bd00441c` | 2026-12-10 09:28 | 匹配 |

### 1.2 vendor_boot 头（`inspect.log`）

```
magic VNDRBOOT, header v4, page 4096
ramdisk_size 16777216 (16 MiB), ramdisk_addr 0x1000000 (end 0x2000000)
dtb 950183, table 108/1, bootconfig 205
footer AVBf, vbmeta_offset 17739776
content_end 17,735,885  <=  partition 100,663,296
```

**内嵌 ramdisk 与独立 payload 逐字节相同**（`sha256 61b951f0…`，`embedded == standalone: True`）。

### 1.3 payload 的 FAT（自写只读 FAT16 解析器，`verify.py`）

```
bytes/sector 512, sectors/cluster 1, reserved 1, FATs 2, root_entries 512,
sectors/FAT 127, total_sectors 32768, clusters 32481  ->  FAT16
```

与 16 MiB 构建记录一致：`build-logs/payload-build16.log:1`（"16 MiB payload, FAT16"）、
`:5`（disk type FAT16）、`:16`（`out/chenfeng-payload.img` 16,777,216 B）。
> 注意：`build-logs/payload-verify.log:5,28` 记的是更早的 **8 MiB / FAT12** 版本（`chenfeng-payload.img`
> 8,388,608 B），不是现存这份 16 MiB FAT16；引用时不要混用。

### 1.4 `/EFI/UniXNU/unixnu.toml` 回读（451 字节）

```toml
version = 1
[boot]  timeout = 20  default = "payload-ok"
[ui]    title = "CHENFENG-TEST"  logo = true  layout = "auto"
[[entry]] id="payload-ok" title="PAYLOAD OK - chenfeng ramdisk works" type="action" action="reset"
```

与 `STATUS.md` §12 照片描述（标题 CHENFENG-TEST、条目 PAYLOAD OK - chenfeng ramdisk works、
`config: \EFI\UniXNU\unixnu.toml`）**完全吻合**。

> 陷阱：`CHENFENG-TEST` 在该文件里出现两次——一次在中文注释里、一次在真正的 `title =` 行。
> 负测若只改第一个会误以为"配置没坏"（本轮调试记录 `config-corrupt-debug*.log` 即此坑）。

---

## 2. 历史成功链的证据分级

| 环节 | 源码存在 | 编入固件 | 运行时执行 |
|---|---|---|---|
| SEC EntryArg HOB（`gSiliciumEntryArgHobGuid`） | ✅ `~/mu-silicium/Silicon/Silicium/SiliciumPkg/Sec/*` | ✅ Sec.inf 在两版构建日志中都编（`run/uefi-diag.log`、`chenfeng-firstboot/build.log`） | ✅ 历史：§11.2 屏幕 dump `x0 = 0xB57C1000` / FDT ok；当前：**未知** |
| `UniXNURamDiskDxe` | ✅ `~/UniXNU/package/UniXNUPkg/Driver/` | ✅ `run/uefi-diag.log:436`；`chenfeng-firstboot/build.log:1311` | ✅ 历史：initrd first 16 = `eb 3c 90 4d 54 4f 4f…`；当前：**未知** |
| DiskIoDxe / Fat / PartitionDxe | ✅ Mu 标准组件 | ✅ 两版构建日志均有 | ✅ 历史：菜单读到配置；当前：**未知** |
| UniXNU 应用（读配置/画菜单） | ✅ `UniXNUPkg/Application/UniXNU` | ✅ `run/uefi-diag.log:433`；`chenfeng-firstboot/build.log` | ✅ 历史：菜单显示；当前：**显示的是内置菜单（等于"未读到配置"）** |
| DarwinBoot 加载器 | ✅ 两版都在 | ✅ `run/uefi-diag.log`（DarwinBoot.inf）；`chenfeng-firstboot/build.log:1177` | 历史：Menu 显示即未启动 XNU；当前：**未知** |

历史运行时证据出处：`STATUS.md` §11.2（屏幕 dump：`linux,initrd-start 0xB59C2000`、`end 0xB7FF49C0`）、
§11.4（原厂 vendor_boot 实测：ramdisk_addr `0x1000000`、vendor_ramdisk 36 MiB、首 16 字节
`02 21 4c 18 72 7a 29 00…`）、§11.5（重建的 vendor_boot 首 16 字节 `eb 3c 90 4d 54 4f 4f…`）、
§12（两张照片：诊断块 + 菜单）。

---

## 3. 历史 Mu 与当前干净 Mu 的差异（`mu-compare.log` / `darwinboot-diff.log`）

| 项 | 历史 diag（`fd4ee9f6…`） | 当前干净（`8660508a…`） |
|---|---|---|
| Mu 源码 | `/home/sx/mu-silicium` | 同一份 `~/mu-silicium` 拷入临时仓 |
| `UniXNUPkg`（应用/RamDisk/lib） | `~/UniXNU/package` | `~/UniXNU/package`（复制，内容相同） |
| **DarwinBoot 源码** | `~/UniXNU/drivers/DarwinBoot/DarwinBootPkg`（原版 + `uefi-diag-build.sh` 的 CpuDeadLoop 补丁） | `<workspace>/chenfeng-handoff/DarwinBootPkg`（chenfeng 变体） |
| DarwinBoot.c 当前摘要 | `d038e9b4…` | `368b8605…`（差 185 行，10 个 hunk） |
| 关键代码差异 | — | 新增 `ChenfengMap.h` + ADT `chenfeng-ufs-map` 节点校验；**删除**整段 `reboot to fastboot`（写 misc）代码 |
| 诊断输出 | 保留 initrd dump；`boot refused` 后 `CpuDeadLoop` 停屏 | 无（静默） |
| 构建日志模块 | DarwinBoot/DiskIo/Fat/Partition/Sec/UniXNU/UniXNULib/UniXNURamDiskDxe | 同左（+ UniXNUDxe） |
| 构建时间 | 2026-12-11 02:19（`uefi-diag-build.log:7-8`） | 2026-12-14 07:11（`chenfeng-firstboot/build.log:1834,1837,1839`） |

**结论：两版固件的最大变量是 DarwinBoot 源码变体**；`UniXNUPkg` / SEC / DiskIo / FAT / RamDisk 相同。
T1 正是为隔离这一变量而设计。

---

## 4. 当前 C 轮 vendor_boot 的可疑差异（关键）

| 项 | 历史基线 `vendor_boot-chenfeng.img` | 真原厂 `out/vendor_boot.img` | 当前 C 轮 |
|---|---|---|---|
| SHA-256 | `ad4309b8…` | `0bf4a80a…`（= `C:\cf\restore\vendor_boot-stock.img`） | `51a1764e…` |
| ramdisk 大小 | 16 MiB | 36 MiB | 27.71 MiB（UNXNFAT1，逻辑 90 MiB） |
| **ramdisk 装载地址** | **`0x1000000`** | **`0x1000000`** | **`0x2000000`** |
| 装载终点 | `0x2000000` | `0x3408FA4` | `0x3BB6BC0` |
| 配置 | `/EFI/UniXNU/unixnu.toml`（FAT16，action 条目） | — | `/EFI/UniXNU`（FAT32，xnu 条目） |

**C 轮不是从真原厂 `out/vendor_boot.img` 打的**：它是从 `vendor_boot-chenfeng-handoff-check.img`
（ramdisk 64 MiB @ `0x2000000`）打的，因此 `ramdisk_addr` 变成了 `0x2000000`，与真原厂和历史基线
（均为 `0x1000000`）不同。这条差异**不在 T0/T1 的自变量里**，但它是后续（T0/T1 之后）必须单独验证的
候选根因——ABL 是否按头的 `vendor_ramdisk_addr` 装载、`0x2000000` 区域是否与别的数据冲突，目前**未知**。

---

## 5. T0 / T1 单变量对照（本轮不执行）

| 轮次 | Mu UEFI | vendor_boot | 自变量 | 预期 |
|---|---|---|---|---|
| **T0** | `out/Mu-chenfeng-diag.img`（`fd4ee9f6…`，1,155,072 B） | `out/vendor_boot-chenfeng.img`（`ad4309b8…`，100,663,296 B） | 基线本身 | 出现 **CHENFENG-TEST** 菜单 + **PAYLOAD OK - chenfeng ramdisk works**，20 秒后默认项 action reset |
| **T1** | `out/Mu-chenfeng-firstboot.img`（`8660508a…`，1,155,072 B） | **同上，摘要不变**（`ad4309b8…`） | 仅固件 | 若菜单仍出现 → 固件等价；若失败 → 固件差异（优先查 DarwinBoot 变体/诊断） |

**纪律**：两组都显示目标菜单之后，才规划"同尺寸、同配置的裸 FAT vs UNXNFAT1 压缩"对照；一次只动一个变量，
不要同时换菜单类型、容量和编码。

### 每轮必须记录

文件路径 + SHA-256（刷写前用 `verify.py` 落盘）、时间与槽位、`fastboot` 完整回显、可归属的照片、
配置来源（`/EFI/UniXNU/unixnu.toml` 的标题/默认项）。读到外部配置即达标，不需要启动 XNU。

---

## 6. 分支判断表

| 观察 | 判断 | 下一步 |
|---|---|---|
| **T0 失败**（历史 Mu + 历史 vendor_boot 也不出菜单） | 基线归属或加载链有问题 | ① 核对刷入槽位/分区与回显；② 确认 ABL 是否把 vendor_ramdisk 写进 `/chosen`（§11.2 同款诊断）；③ 复核 diag Mu 与当时成功版本的差异 |
| **T0 成功、T1 失败** | 固件差异是主因 | 对比两版 DarwinBoot（`diff -u` 已有：chenfeng-ufs-map / 删 reboot-to-fastboot）；优先用回历史 DarwinBoot 源重建干净 Mu |
| **T0、T1 均成功** | 固件等价；问题在载荷/装载参数 | 进入同尺寸/同配置的裸 FAT vs UNXNFAT1 对照；再单独验证 `ramdisk_addr 0x1000000 vs 0x2000000` 的影响（见 §4） |
| T0/T1 均失败且无屏幕变化 | 可能根本没进到 UniXNU（GOP/固件/刷写问题） | 先确认超时/画面、分区与槽位，再查固件入口（GOP 诊断属 P0-4） |

---

## 7. 复跑命令与测试结果

```bash
cd "/mnt/e/新建文件夹 (2)"
python3 build-logs/p0-2/verify.py                # 基线核对 → PASS，exit 0
python3 build-logs/p0-2/verify.py --json
python3 build-logs/p0-2/verify.py --root DIR     # 负测：临时目录
```

实测（`verify-test.log`，临时目录内操作，原件哈希前后一致）：

| 用例 | 期望 | 实测 |
|---|---|---|
| 真基线全量 | exit 0 | **exit 0**，12 项结构/配置检查全 OK |
| 临时 vendor_boot 翻转 1 个 ramdisk 字节 | exit 1 | **exit 1**（摘要 + 内嵌一致性失败） |
| 临时 payload 改坏真正的 `title =` 行 | exit 1 | **exit 1**（配置检查：`title='XXXXXXNG-TEST'`） |
| 临时 payload 缺失 | exit 1 | **exit 1** |
| 原件未被修改 | 三个摘要不变 | **不变** |

---

## 8. 交付物

| 文件 | 说明 |
|---|---|
| `build-logs/p0-2/REPORT.md` | 本报告 |
| `build-logs/p0-2/manifest.json` | 基线三件 + 真原厂 + C 轮 + 两版 Mu 对比 + T0/T1 计划 |
| `build-logs/p0-2/verify.py` | 只读校验器：固定预期摘要 + vendor_boot 头/边界 + 内嵌 FAT 逐字节 + 自写 FAT16 解析 + 配置字段 |
| `build-logs/p0-2/sample.log` | 三件文件采样（时间/时区/摘要） |
| `build-logs/p0-2/inspect.log` | vendor_boot 头 + BPB + mtools 交叉回读 |
| `build-logs/p0-2/history.log` | payload/Mu 历史构建记录 |
| `build-logs/p0-2/stock-compare.log` | 各 vendor_boot 的 ramdisk 地址/大小对比 |
| `build-logs/p0-2/mu-compare.log` / `darwinboot-diff.log` / `mu-evidence.log` | 两版 Mu 的源码/模块/差异 |
| `build-logs/p0-2/diag-log-check.log` | 历史 diag 构建日志的模块与 PACKAGES_PATH |
| `build-logs/p0-2/photo-index.log` | 照片索引检索（结论：菜单照片不在工作区） |
| `build-logs/p0-2/citations.log` | 行号级引用 |
| `build-logs/p0-2/verify-test.log` | 校验器正/负用例实测 |
| `build-logs/p0-2/*.sh` | 本轮取证脚本（全部只读） |
