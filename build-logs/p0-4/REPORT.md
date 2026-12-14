# P0-4 · UniXNU 菜单前 GOP 诊断镜像（Mu-chenfeng-p04-diag.img）

**构建时间**：2026-12-14T08:12:46+08:00（CST / UTC+08:00）
**范围**：仅本地离线。未连接手机，未调用 adb/fastboot，未刷写/重启/联网/上传/CI。
**位置**：`build-logs/p0-4/`

---

## 0. 首段结论

| 项 | 结果 |
|---|---|
| 诊断镜像 | **`out/Mu-chenfeng-p04-diag.img`**，1,159,168 B，sha256 `81a9a2445fe00bb9d7e8d73db1ba4a928d555a42ad44c1f6685f2b092bf5a14b` |
| 主机模拟（21 场景） | **PASS**（`host-test.log`） |
| 驱动/应用进入最终 FV | **是**（FFS: `75CA63AD…` 驱动、`9B665204…` 应用等；构建日志逐一列出） |
| 镜像封装 | `ANDROID!` / kernel-gz 1,145,310 B / dtb 9,762 B / shim `0xA7100000+0x300000` |
| P0-1 原件 | **未变**（四个摘要复检一致） |
| 真机运行 | **未运行**，本任务不声称已在设备验证 |

**图片可回答的问题**：下一次真机测试拍一张屏，直接看到从 EntryArg HOB 到配置解析的每一步状态
（OK / FAIL / SKIP / - / ?），并给出**首个失败阶段 + 原始 EFI_STATUS**。

---

## 1. 实现（仅改独立 staging 副本）

基线：**本轮构建快照** `/home/sx/chenfeng-local/firstboot.G9qMloTC`（P0-3 已核对该目录）。
staging：`/home/sx/chenfeng-local/p04diag`（源码 + package + drivers 的完整独立副本，未改快照）。
构建环境变量 `UNIXNU_REPO=<staging>`（`DeviceBuild.py` 用它定位 package/DarwinBoot；
首次未设置时误用 `~/UniXNU` 的旧 DarwinBoot，清理 Build 缓存后修正）。

### 1.1 新增

| 文件 | 作用 |
|---|---|
| `Include/Protocol/UniXNUDiag.h` | 跨模块只读诊断接口：`UNIXNU_DIAG_TRACE` + `UNIXNU_DIAG_PROTOCOL` + `gUniXNUDiagProtocolGuid` + 阶段枚举 |
| `Library/UniXNULib/DiagFormat.c` | 纯格式化（无 GOP/BS/EDK 库调用），轨迹 → ASCII 行；可主机测试 |
| `Library/UniXNULib/DiagRender.c` | 取驱动协议 → 合并配置半边 → 格式化 → 显示 120 秒 |

### 1.2 修改

| 文件 | 改动 |
|---|---|
| `Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c` | 入口最先安装诊断协议（即使早期失败也能被应用看到）；在**原执行路径**记录 HOB / FDT / chosen / initrd / 首 16 字节 / 格式 / 几何 / LocateProtocol / 缓存 / GetInfo / scratch / 首块解压 / BlockIO；覆盖所有提前返回；只记录**一次**首错（阶段+id+原始状态），不重复调用、不改原流程 |
| `Library/UniXNULib/Config.c` | `UniXNUConfigLoad` / `TryVolume` 实际路径记录：卷数、启动卷、每卷读取结果（首错不被后续成功覆盖）、TOML 解析、ApplyRoot、条目数、来源（external/builtin） |
| `Library/UniXNULib/Internal.h` | 声明三处新接口 |
| `Library/UniXNULib/Ui.c` | 新增 `UniXNUUiShowDiagPage`：全屏高对比、按 FAIL/OK 着色、底部倒计时、**120 秒**内任意键提前结束 |
| `Library/UniXNULib/Main.c` | `UniXNUUiInit` 后、菜单倒计时前调用诊断页；**`Countdown = FALSE`**（诊断版永不自动启动，超时只留手动菜单） |
| `UniXNULib.inf` / `UniXNUPkg.dec` / `UniXNURamDiskDxe.inf` | 新源文件、新协议 GUID 的声明与消费/生产 |

**未改**：vendor_boot、压缩算法、加载器、内核、原有检查、内存布局；未新增解压驱动。
（`DxeCore.map` 复检 5 处 `UefiDecompress/gEfiDecompressProtocolGuid` 仍在——核心未动。）

---

## 2. 诊断页布局（文字样例，来自主机测试 full-success 场景）

```
CHENFENG P0-4 DIAG
BUILD 20261214
----------------------------
ENTRY HOB   OK x0=0xb57c1000 n=8
FDT         OK 0xb57c1000 n=17412
CHOSEN      OK off=664
INITRD      OK 0xb59c2000-0xb7577bc0 n=29060032
HEAD        OK 554e584e46415431
FORMAT      OK PACKED log=94286848 ch=90 g=OK
DECOMPRESS  OK loc=0
ALLOC CACHE OK st=0
CHUNK 0     OK exp=1048576 act=1048576 dec=OK
BLOCK IO    OK last=184153
FILESYSTEM  OK vols=1 boot
CONFIG OPEN OK n=469
TOML PARSE  OK
CONFIG SRC  external apply=OK ent=1
FIRST ERROR none
----------------------------
P0-4 END
```

- `HEAD` 为 initrd 首 8 字节 hex：`554e584e46415431` = `UNXNFAT1`；若看到 `0x02214c18…`（原厂 36 MiB ramdisk）
  说明 ABL 没换 ramdisk。
- 状态：`OK` / `FAIL` / `SKIP`（分支不适用，如 RAW 免解压）/ `-`（未执行）/ `?`（未知）。
- `FIRST ERROR` 给出首个失败阶段序号、id（块号/卷号）与原始 EFI_STATUS 十进制。

---

## 3. 离线验收

| 检查 | 命令/日志 | 结果 |
|---|---|---|
| 格式化 21 场景（无记录/HOB/initrd/RAW/协议失败/OOM/首块/后续块/无卷/无文件/解析失败/多卷先败后成/全成功） | `bash host-test.sh`（`host-test.log`） | **PASS, 0 failures** |
| 驱动与 FV | `finalize.log` | FFS `75CA63AD…`(驱动)/`9B665204…`(应用)/`1B64AF87…`(DarwinBoot)/`29B950CF…` 均在；构建日志列出全部模块 |
| 镜像封装 | `finalize.log` | `ANDROID!`、shim `0xA7100000+0x300000`、kernel-gz+dtb 尺寸自洽 |
| 编译器真实退出码 | `build-diag3.log` | `build rc=0`（脚本保留 `$?`，未用管道掩盖） |
| P0-1 原件 | `finalize.log` | 四个摘要与 P0-1/P0-2 记录一致 |

---

## 4. 下一轮（P0-5）拍摄与判断分支

**拍摄内容**：整幅诊断屏（含顶部 `BUILD` 与底部 `P0-4 END`），见 END 前所有行。若自动进入菜单，
菜单出现前的那一屏就是诊断页（120 秒或按键才离开）。

| 屏上首个异常 | 判断 | 下一步 |
|---|---|---|
| `NO TRACE` | 驱动没有发布诊断（没被调度或极早退出） | 查 FV/DSC 与 DXE 调度顺序，而非配置 |
| `ENTRY HOB FAIL` | SEC 没发布 EntryArg HOB | 查 SEC 交接（`add-sec-entryarg` 补丁是否在本固件） |
| `FDT FAIL` | x0 不是有效 FDT | 查 ABL/SEC 的 DTB 指针 |
| `CHOSEN FAIL` | DTB 无 `/chosen` | 查 ABL 传入的 DTB |
| `INITRD FAIL` | `/chosen` 无 initrd 或空 | ABL 没有把我们的 vendor_ramdisk 写进 `/chosen` |
| `FORMAT … RAW` + `DECOMPRESS SKIP` | 拿到的是旧 RAW 镜像 | 刷的是不是本轮 packed vendor_boot |
| `FORMAT FAIL g=FAIL` | UNXNFAT1 几何不合法 | 打包逻辑（P0-3 已证离线正确 → 可能被截断/覆盖） |
| `DECOMPRESS FAIL loc=<非0>` | 运行时 LocateProtocol 失败 | 协议安装（核心）或调用时机 |
| `ALLOC CACHE FAIL` | 1 MiB 缓存分配失败 | 内存压力 |
| `CHUNK 0 FAIL exp/act/dec=` | GetInfo 长度不符或首块解压失败 | 块数据/解码（对比 P0-3 的期望值） |
| `BLOCK IO FAIL st=` | BlockIO 安装失败 | 驱动逻辑 |
| `FILESYSTEM FAIL vols=N` | 有卷但目标卷未关联 | BlockIo→Fat 链接（启动卷/其他卷） |
| `CONFIG OPEN FAIL st=/vst=` | 卷在但读不到 `\EFI\UniXNU\unixnu.toml` | 路径/文件存在性 |
| `TOML PARSE FAIL st= line=` | 读到但语法/语义错误 | TOML 内容与解析器 |
| `CONFIG SRC builtin` | 回退内置配置 | 结合上一行定位是读还是解析 |
| 全部 `OK` 且 `CONFIG SRC external` | 配置读到 | 菜单应显示我们的条目 → 进入 XNU 启动问题（P1-1） |

---

## 5. 剩余未知（本轮不能证明的）

1. 诊断页在**真机 GOP** 上的实际显示效果（分辨率/缩放/字体）——只能真机确认；
2. 运行时各步骤的真实返回值（正是本轮要拍的东西）；
3. `UniXNUUiShowDiagPage` 的 120 秒是否够用（如不够，下一轮加大秒数）；
4. 驱动诊断协议是否会被 DXE 卸载/覆盖（协议常驻，但未真机验证）；
5. 应用若在 `UniXNUUiInit` 前失败（如无 GOP），诊断页不会出现——此时仍只有内置菜单；
   下一轮若拍到无诊断页，应先用串口或截图确认应用是否运行。

---

## 6. 复现

```bash
# 1) staging 已存在；重新集成（可选）
python3 build-logs/p0-4/integrate.py
python3 build-logs/p0-4/setup.py

# 2) 构建（必须带 UNIXNU_REPO；首次干净构建要清 Build 缓存）
bash build-logs/p0-4/build-diag3.sh

# 3) 主机测试
bash build-logs/p0-4/host-test.sh

# 4) 输出 + 校验
bash build-logs/p0-4/finalize.sh
```

---

## 7. 交付物

| 文件 | 说明 |
|---|---|
| `out/Mu-chenfeng-p04-diag.img` | **诊断镜像**（1,159,168 B，sha256 `81a9a244…`） |
| `build-logs/p0-4/manifest.json` | 镜像摘要、源码清单、FV 模块、测试与原件核对 |
| `build-logs/p0-4/source.diff` | 相对快照的完整源码差异（8 文件修改 + 3 文件新增） |
| `build-logs/p0-4/Diag.c` / `Diag.c`→staging `DiagFormat.c` | 格式化实现 |
| `build-logs/p0-4/test_format.c` / `host-test.log` | 21 场景主机测试 |
| `build-logs/p0-4/UniXNURamDiskDxe.c` | 驱动完整实现（含诊断） |
| `build-logs/p0-4/build-diag3.log` / `finalize.log` | 构建与封装核对日志 |
| `build-logs/p0-4/*.sh` / `*.py` | 全部离线脚本 |
