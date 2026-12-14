# 交接文档 · UniXNU chenfeng 移植 — P0-6 文件系统诊断受阻

> 写给接手的 AI/工程师。截至 2026-12-14 08:3x（CST）。所有结论都附证据路径，请先读证据再判断。

---

## 1. 项目与硬约束

- 目标：UniXNU（UEFI 启动管理器 + XNU 加载器）移植到 **iPhone 17,1 / iOS 27.0.1（24A446）arm64e 内核**，运行设备是 **小米 Civi 4 Pro（chenfeng，SM8635，Chiptype 614）**。
- 设备：已 root（SukiSU LKM），当前在 **fastboot**。`vendor_boot_a` 是 **stockbase** 镜像（`out/vendor_boot-chenfeng27-firstboot-stockbase.img`，ramdisk 27.7 MiB packed，ramdisk_addr=0x1000000）。`fastboot boot <Mu 镜像>` 走的是 Android boot img（shim+FV+dtb），**不刷写分区**。
- 原厂回退：`C:\cf\restore\vendor_boot-stock.img`（sha256 `0bf4a80a…`，addr 0x1000000）+ `C:\cf\restore\restore-android.ps1`。
- **用户硬约束（必须遵守）**：
  1. 不上传任何闭源二进制；CI 只允许 `*.log`。
  2. 不擅自连手机/刷写/重启（本轮用户已明确授权逐次 `fastboot boot`）。
  3. 不改原件：`out/firstboot/kernel.macho`（`170b7605…`）、`out/firstboot/ramdisk2.img`（`33c55224…`）、`out/vendor_boot.img`（`0bf4a80a…`）。
  4. **本轮明确要求：不改内核、不改压缩镜像、不改 vendor_boot**，只把文件系统诊断做细。
  5. 汇报要区分「通过」与「证明正确」。
- 环境：Windows 工作区 `E:\新建文件夹 (2)`；构建在 WSL。Mu 源码基线快照 `/home/sx/chenfeng-local/firstboot.G9qMloTC`（**只读参考，不要改**）。

---

## 2. 已经证明的事实（P0-1~P0-5，都有证据）

### 2.1 固件与镜像

- Mu 诊断固件构建流程：`build-logs/p0-4/build-diag3.sh`（关键：`export UNIXNU_REPO=<暂存目录>`，否则 `DeviceBuild.py` 会用 `~/UniXNU` 的旧 DarwinBoot；另外干净构建前要 `rm -rf mu/Build mu/Conf/.cache`，否则 AutoGen 缓存会指向旧路径）。
- 当前构建暂存区：**`/home/sx/chenfeng-local/p04diag`**（`mu/` + `package/` + `drivers/DarwinBoot/` 的副本）。改动只在 `package/UniXNUPkg/`。
- 镜像封装：Android boot img（`ANDROID!`），kernel-gz ≈1,145,310 B，dtb 9,762 B，解压后 shim(112 B)+FD(0x300000 @ 0xA7100000)。

### 2.2 P0-5 真机诊断（**关键成功**）

`out/Mu-chenfeng-p04-diag2.img`（sha256 `a0204738a54cf74cc0d1c65406080da48a1799ba992985b7d8ec476df1f97aa7`）在真机上显示 120 秒诊断页，照片：`build-logs/p0-4/` 下（用户提供 `1797207535705.jpg`，sha256 `fb75d79549ab0c0d0cfffb28427682f1157ba5692cb9182644d6d434563b54e8`），逐行原文与解读见 **`build-logs/p0-4/P0-5-RESULT.md`**。

屏上原文（文本控制台渲染）：

```
CHENFENG P0-4 DIAG
BUILD 20261214
----------------------------
ENTRY HOB   OK x0=0xb5f62000 n=8
FDT         OK 0xb5f62000 n=803844
CHOSEN      OK off=664
INITRD      OK 0xb6183000-0xb7ff1004 n=31965396
HEAD        OK 554e584e46415431          ← "UNXNFAT1"
FORMAT      OK PACKED log=94286848 ch=90 g=OK
DECOMPRESS  OK loc=0
ALLOC CACHE OK st=0
CHUNK 0     OK exp=1048576 act=1048576 dec=OK
BLOCK IO    OK last=184153
FILESYSTEM  FAIL vols=6 boot
CONFIG OPEN FAIL st=9223372036854775811   ← 0x8000000000000003 EFI_NOT_FOUND
TOML PARSE  -
CONFIG SRC  builtin apply=- ent=4
FIRST ERROR stage=14 id=0 st=9223372036854775811
----------------------------
P0-4 END
CONTINUE TO MENU IN 89 s - PRESS ANY KEY
```

**结论**：ABL→SEC→FDT/chosen→initrd(UNXNFAT1)→packed 解压→BlockIO 全链路真机打通；**首个失败环节 = 文件系统层**（BlockIo 发布了，但 6 个 SimpleFileSystem 卷里没有我们 ramdisk 的 FAT 卷 → 读不到 `\EFI\UniXNU\unixnu.toml` → 回退内置 4 条 action 菜单）。

### 2.3 已排除的原因

- 解压协议缺失：**排除**（运行时 `LocateProtocol loc=0` 成功；`DxeCore.map` 有 `UefiDecompress`）。
- packed 几何/解码：**排除**（`FORMAT OK ch=90 g=OK`、`CHUNK 0 OK`；P0-3 主机回放 90/90 块与原件逐字节一致）。
- ramdisk 没到：**排除**（HEAD=`UNXNFAT1`，长度 31,965,396 ≥ packed 29,060,032）。
- Fat/DiskIo/Partition 缺驱动：**基本排除**（`mu/Platforms/Xiaomi/chenfengPkg/Include/DXE.inc:41-43` 有 `DiskIoDxe`/`PartitionDxe`/`Fat.inf`，构建日志有对应 FFS 产物）。

---

## 3. 当前阻塞点（本轮要别人判断的问题）

### 3.1 现象

| 镜像 | 内容 | 真机结果 |
|---|---|---|
| `out/Mu-chenfeng-p04-diag2.img`（`a0204738…`） | P0-4 代码 + **文本控制台回退**（`Ui->Gop` 为空时用 `ConOut` 逐行打印） | **能出诊断页**（照片为证） |
| `out/Mu-chenfeng-p04-diag3.img`（`f55c8880…`） | diag2 + **FS 探测**（`LocateHandleBuffer(AllHandles)` 扫描 + 每句柄 `HandleProtocol(DevicePath)`）+ 结构体新增 6 字段 + 页面新增 `FS DETAIL` 行 | **不出页面** |
| `out/Mu-chenfeng-p04-diag4.img`（`26c62fb2…`） | diag3 的探测改成**只做 SimpleFileSystem 枚举 + 首节点分类**（与 ConfigLoad 里已有调用相同，安全子集），去掉全句柄扫描 | **不出页面** |
| `out/Mu-chenfeng-p04-diag5.img`（`cfaff88d…`） | diag4 再**完全删除探测**（函数/声明/调用都移除），只保留结构体新字段 + 页面 `FS DETAIL` 行（值恒 0） | **不出页面** |

所有镜像都用同一条 `fastboot boot` 引导，都返回 `Booting OKAY`，设备都没有回到 fastboot（说明固件在跑），但屏幕上没有诊断页（用户确认「没出」）。

### 3.2 最小失败差分

diag5 相对 diag2 只剩三处改动：

1. `package/UniXNUPkg/Include/Protocol/UniXNUDiag.h` 的 `UNIXNU_DIAG_TRACE` 末尾新增 6 个字段：
   `RamHandleFound/RamSfs/SfsTotal/SfsFromFv/SfsFromBlock/SfsUnknown`（UINT32）——**这不改变轨迹前半部分布局**（新增字段在 `FirstFailStage` 之后）。
2. `package/UniXNUPkg/Library/UniXNULib/DiagFormat.c` 新增一行 `FS DETAIL sfs=.. fv=.. blk=.. oth=..`（读上述字段）。
3. `package/UniXNUPkg/Library/UniXNULib/DiagRender.c` 增加 6 行字段合并（`Trace.X = ConfigTrace->X`）。

diag5 的 `UniXNUPkg/Library/UniXNULib/Config.c` **没有**探测函数（`grep UniXNUConfigDiagProbeFs` 为 0）。

### 3.3 已做过的排查

- 确认新代码确实编进镜像：`UniXNU.efi` 里能找到 `FS DETAIL` 字符串；`Main.obj` 引用 `UniXNUDiagRender`；驱动 `.map` 有 `gUniXNUDiagProtocolGuid`（证据：`build-logs/p0-4/app-symbols.log`、`build-logs/p0-6/*.log`）。
- `RAMDISK FS` 行在 diag4 已删除，diag5 的页面行数 = diag2 + 1 行（约 21 行，`UNIXNU_DIAG_LINES=22` 上限内）。
- 每次构建都 `rm -rf Build` + `Conf/.cache` 全量重编；`build rc=0`。
- P0-1 原件摘要每轮复检未变。
- 设备侧：`fastboot boot` 每次都 `OKAY`，boot 后既不在 fastboot 也不在 adb，说明 UEFI 在运行。

### 3.4 待判断的假设（供接手者评估）

1. **应用在到达渲染前挂死/异常**：diag5 只加了结构体字段与一行格式化，理论上不该影响执行流；但 UEFI 应用若在 `UniXNUConfigLoad` 之后的某处异常，屏上就只剩内置菜单/黑屏，与现象一致。**需要串口日志或 QEMU 才能看到 `UNIXNU:` 日志**。
2. **构建产物不一致**：diag2 的构建在 08:17，diag3~5 在 08:24~08:29；虽然同一脚本，但中间修改过 `Config.c`（先加探测、再删），可能存在**增量/缓存导致的 `UniXNU.efi` 与 `.map` 不一致**。可对比 diag2 镜像里的 `UniXNU.efi` 与 diag5 镜像里的 `UniXNU.efi`（解 gzip → 解析 FD/FV → 比较文件 GUID `9B665204-A133-47A2-9396-9E2B370A4E25`）。
3. **文本控制台行数/滚动**：diag2 页 20 行；diag5 21 行。若文本控制台的可见行数恰好 20（`QueryMode` 行数被固件限制），多出的一行可能触发滚动或清屏——但这不应导致整页消失，除非 `ConOut` 状态被破坏。**建议先验证：把 `FS DETAIL` 行临时删掉、其余不变，看是否恢复出页。**
4. **`UniXNUDiagFormat` 越界**：新增行让 `Count` 到 21，`Lines[22][56]` 仍在界内；但 `UniXNUDiagRender` 的栈上 `Lines` 数组是 22×56×2=2464 B，diag2 时相同。可把 `UNIXNU_DIAG_LINES` 改成 24 或把 `Lines` 改为静态再试。
5. **用户侧变量**：每次 `fastboot boot` 后设备可能停在上一轮菜单/黑屏；diag2 与 diag3~5 的测试环境（电量、温度、是否长按）未记录。**建议下次上机时同时观察：boot 后 1 秒、10 秒、60 秒各拍一张**，以区分「从未显示」与「显示后被覆盖/滚动掉」。

### 3.5 建议的下一步（按成本从低到高）

1. **回退验证**：把 `FS DETAIL` 行 + 6 个字段全部回滚（源码回到 diag2 状态），重新构建 → 若又能出页，确认是这三处改动之一；再逐步加回（字段→显示行）。
2. **串口日志**：如果 chenfeng 有可用的 UART/`ConOut` 串口（Mu 固件常有 `SerialIo`，`UniXNULog` 会写串口），抓 `UNIXNU:` 日志可一秒定位挂在哪。WSL 侧有 `Fastboot` 但无串口；需要硬件或 `dmesg`（不可用）。**这是最快的路径**。
3. **QEMU 复现**：用同一 FV 在 QEMU（aarch64）里跑，看诊断页与日志；Mu 的 `EmulatorPkg` 或自建引导环境不在本仓，需要另外搭。成本高但可完全离线。
4. **镜像内容对比**：解压 diag2/diag5 的 FD，提取 `UniXNU.efi`（GUID `9B665204-A133-47A2-9396-9E2B370A4E25`），比较大小/摘要/反汇编入口附近，确认构建是否真的一致。
5. **二分法上机**：每次只加一个改动（先只加 6 个字段不显示，再只加显示行），各拍一次；用户已授权逐次 `fastboot boot`，但每次要手动进出 fastboot。

---

## 4. 本轮之后要做的事（目标不变）

1. 定位并修复「diag2 能出页、diag5 不能」的回归。
2. 在那之上完成**文件系统细化诊断**：分清
   - `FS DETAIL sfs/fv/blk`：现有 6 卷来自 FV 还是块设备；
   - 我们的 ramdisk 卷是否出现在 SimpleFileSystem 里；
   - 若出现但读不到文件，记录 `UniXNUReadFile` 的路径与状态。
3. 拿到数据后再决定 P0-6 的修复方向（DiskIo/Fat 绑定 vs 文件路径 vs 卷内容）。
4. **不要**动内核、压缩镜像、vendor_boot（用户明确）。

---

## 5. 文件索引

| 路径 | 内容 |
|---|---|
| `build-logs/p0-4/REPORT.md` | P0-4 报告（实现、布局、离线验收、拍摄/判断分支表） |
| `build-logs/p0-4/P0-5-RESULT.md` | P0-5 真机结果（照片原文 + 解读 + 下一步） |
| `build-logs/p0-6/fs-refine.py` | diag3 的探测补丁（已回滚） |
| `build-logs/p0-6/safe-probe.py` | diag4 的安全探测补丁（已回滚） |
| `build-logs/p0-6/no-probe.py` | diag5 删除探测的脚本 |
| `build-logs/p0-4/source.diff` | P0-4 相对基线的源码差异 |
| `build-logs/p0-4/build-diag3.sh` | 构建脚本（关键：`UNIXNU_REPO` + 清 Build 缓存） |
| `build-logs/p0-4/host-test.sh` / `test_format.c` / `host-test.log` | 21 场景主机测试（格式化逻辑，PASS） |
| `/home/sx/chenfeng-local/p04diag` | 构建暂存区（源码副本，**改这里，不要改快照**） |
| `/home/sx/chenfeng-local/firstboot.G9qMloTC` | P0-3 基线快照（只读） |
| `out/Mu-chenfeng-p04-diag2.img` | **唯一确认能出诊断页的镜像**（`a0204738…`） |
| `out/Mu-chenfeng-p04-diag3/4/5.img` | 回归失败的三个镜像（`f55c8880…`/`26c62fb2…`/`cfaff88d…`） |
| `out/vendor_boot-chenfeng27-firstboot-stockbase.img` | 当前设备 vendor_boot_a（`6468f138…`，addr 0x1000000） |
| `C:\cf\restore\vendor_boot-stock.img` | 原厂回退（`0bf4a80a…`） |

---

## 6. 一句话给接手者

真机诊断页已在 **diag2** 上验证成功，并已证明「ramdisk 全链路 OK、首个失败在文件系统层」；
本轮只加「文件系统细化探测」后出现**出页回归**，最小差分已缩到「结构体 6 字段 + 一行显示」，
需要能看串口日志的环境或逐步回退上机来定位。**优先恢复 diag2 基准，再小步加回。**
