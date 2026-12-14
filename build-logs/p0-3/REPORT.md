# P0-3 · 核实 Mu 解压协议与 UNXNFAT1 全量回读

**采样时间**：2026-12-14T08:00:26+08:00（CST / UTC+08:00）
**范围**：纯离线。未连接/操作手机，未调用 adb/fastboot/刷写/恢复，未联网、未上传、未改原件、未重编固件。
主机测试程序在 `build-logs/p0-3/` 内编译。
**位置**：`build-logs/p0-3/`

---

## 0. 首段结论

| 问题 | 结论 |
|---|---|
| 解压协议证据等级 | **源码有安装调用 ✅ + 实际编入 ✅（链接映射符号）+ 运行时 LocateProtocol **未知**（无固件 DEBUG 日志）** |
| 90 个压缩块 | **90/90 全部解码成功**（用该构建实际链接的 `BaseUefiDecompressLib` 主机回放）|
| 完整 FAT 是否相同 | **逐字节完全一致**（`33c55224…`，94,286,848 B）|
| 下一步 | **解压不是失败原因**；按决策表进入 **P0-4（GOP 屏幕诊断）** |

> 更正此前判断：`stockbase/ROOTCAUSE-Decompress.md` 中"固件缺 Decompress 驱动"的结论**作废**。
> DXE Core（`DxeMain.c:511-517`）自身安装 `gEfiDecompressProtocolGuid`，链接映射含
> `UefiDecompressGetInfo`/`UefiDecompress`/GUID。四轮失败原因不在解压实现。

---

## 1. 三层证据（DXE Core / 解压库 / ramdisk 驱动）

### 1.1 源码有安装调用 ✅

构建目录 `/home/sx/chenfeng-local/firstboot.G9qMloTC`（构建日志首行）下：

- `mu/Mu_Basecore/MdeModulePkg/Core/Dxe/DxeMain/DxeMain.c:511-517`：
  ```c
  // Publish the EFI, Tiano, and Custom Decompress protocols for use by other DXE components
  Status = CoreInstallMultipleProtocolInterfaces (
             &mDecompressHandle, &gEfiDecompressProtocolGuid, &gEfiDecompress, NULL);
  ASSERT_EFI_ERROR (Status);
  ```
- `package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c`：
  `173`（raw 读取）、`252`（UNXNFAT1 判定）、`263`（`LocateProtocol(&gEfiDecompressProtocolGuid)`）、
  `324`（入口 HOB）。

### 1.2 实际编入 ✅

- `mu/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/MdeModulePkg/Core/Dxe/DxeMain/OUTPUT/DxeCore.map`
  含：`DxeMainUefiDecompressGetInfo`、`DxeMainUefiDecompress`、`UefiDecompressGetInfo`、
  `UefiDecompress`、`gEfiDecompressProtocolGuid`；
- 同一目录存在 `DxeCore.efi`；
- `chenfeng.dsc [Components]` 含 `UniXNURamDiskDxe.inf`、`Fat.inf` 等；
  `chenfeng.fdf:110-114` 列 `UniXNU.inf / UniXNUDxe.inf / UniXNURamDiskDxe.inf / DarwinBoot.inf`；
- 本轮主机回放直接编译 **同一份** `BaseUefiDecompressLib.c`
  （sha256 `1eb6bcddb9ab4bafb1a0ed97ab84b5b1038350062ce883ac22876ebccf2c0bce`）。

### 1.3 运行时 LocateProtocol 成功 ❓未知

固件 DEBUG 输出走串口，本机无可访问 UART，没有运行日志。
**不能**用"DxeCore.efi 里没有某字符串"之类推断模块不存在——本报告不使用这种推断。

---

## 2. 从最终镜像提取并校验 ramdisk

从 **两份最终 vendor_boot**（不是打包前的中间文件）提取：

| 镜像 | header | ramdisk_addr | ramdisk | SHA-256 |
|---|---|---|---|---|
| `out/vendor_boot-chenfeng27-firstboot.img` | v4/4096 | `0x2000000` | 29,060,032 | `08fde453257e11e82952ea060cedefb8fd2d445be4cfdd0400b63ae4cea00983` |
| `out/vendor_boot-chenfeng27-firstboot-stockbase.img` | v4/4096 | `0x1000000` | 29,060,032 | 同上 |

- **两份 ramdisk 逐字节相同** → 只解一份；
- UNXNFAT1 表头：magic `UNXNFAT1`、logical `94,286,848`、chunk `1,048,576`、count `90`；
- 90 条索引（offset/length）：**90/90 合法**，无越界、无重叠，末块结束于
  `29,060,031`（文件总长 `29,060,032`，末尾 1 字节为对齐填充）。

---

## 3. 逐块 GetInfo + 解压（该构建实际链接的实现）

工具：`build-logs/p0-3/host_replay.c` + 该构建的 `BaseUefiDecompressLib.c`，编译命令见
`build-host.log`。对每块按驱动逻辑执行：取表项 → `UefiDecompressGetInfo`（校验输出长度
= `min(1 MiB, logical - i*1 MiB)`）→ 分配 scratch → `UefiDecompress` → 与参考 FAT 对应区间比较。

- **冒烟（TianoCompress 输出）**：1 块，解码后与源逐字节一致；
- **真实 90 块**：`full-replay.log` 中逐块 `OK (matched reference)`；
  `chunks=90 failures=0`，输出 `94,286,848` B；
- 末块 `expect=963584`（`94,286,848 - 89*1,048,576`），实际解码长度一致。

**首个异常块：无。**

### 交叉验证（TianoCompress UEFI 模式）

用 `TianoCompress -d --uefi` 对同 90 块逐块解压并拼接：
`90/90 chunks decoded, total 94,286,848 bytes`，与原始 FAT **相同**。
（注：该工具与固件实现是不同代码路径，双向一致进一步排除格式问题。）

---

## 4. 完整 FAT 比对与卷回读

| 检查 | 结果 |
|---|---|
| 解码结果 vs `out/firstboot/ramdisk2.img`（`33c55224…`）| **逐字节一致**（`cmp` 通过）|
| 解码结果 sha256 | `33c552244791be6d279cb9498546f515b7feba2bcc4c6ba37715668db1835940`（与原件相同）|
| `/EFI/UniXNU/kernel.macho` | 93,683,712 B，`170b7605…` ✅ |
| `/EFI/UniXNU/kernel.macho.adt` | 10,552 B，`b1108217…` ✅ |
| `/EFI/UniXNU/kernel.macho.trustcache` | 91,753 B，`80b03648…` ✅ |
| `/EFI/UniXNU/unixnu.toml` | 469 B，`e7bb96c7…` ✅（`type="xnu"`、`path="kernel.macho"`）|

**区分**：以上是**宿主机 FAT 可读**的证据；**固件挂载成功仍未知**（无运行时日志）。

---

## 5. 负测（仅副本，原件未改）

| 用例 | 结果 |
|---|---|
| 截断压缩流（去尾 100 B）| exit **1**，chunk 89 `GEOMETRY-FAIL` |
| 索引越界（chunk 5 offset 指向文件外）| exit **1**，failures=1 |
| 压缩数据损坏（chunk 3 前 16 字节翻转）| exit **1**，failures=1 |
| 输出长度异常（logical 减 1024）| exit **2**（参考长度不匹配，提前拒绝）|
| 真实流回归 | exit **0**（90 块全过）|

非零返回：**4/4**。

---

## 6. 结论与下一步

**解压实现、压缩格式、打包结果三者离线全部通过。** 因此真机失败的原因必须从
**运行时链路**里找，而不是解码：

1. `/chosen` initrd 是否真的指向我们的 ramdisk（ABL 侧）；
2. `UniXNURamDiskDxe` 运行时是否 `LocateProtocol` 成功、是否发布 BlockIO；
3. FatDxe 是否挂载、UniXNU 是否枚举到卷并读到 `\EFI\UniXNU\unixnu.toml`。

按任务决策表：**解压成功且 FAT 完全一致 → 进入 P0-4（GOP 屏幕诊断）**。

---

## 7. 提交给 P0-4 的最小屏幕诊断字段（建议）

按数据流顺序，每步一行，先保证"能看到哪一步断"：

| # | 字段 | 期望 | 说明 |
|---|---|---|---|
| 1 | `EntryArg HOB` | 存在，x0=非零 | `gSiliciumEntryArgHobGuid`；缺失说明 SEC 交接断 |
| 2 | `FDT` | 地址非零，magic `d00dfeed`，总长合理 | FDT 指针来自 HOB |
| 3 | `/chosen/linux,initrd-start/end` | 非零、end>start、区间在 DRAM 内 | ABL 注入的 initrd 必须是我们的 ramdisk |
| 4 | `initrd size + first16` | 大小==29,060,032；first16 以 `UNXNFAT1` 开头 | 若为 `0x02 0x21 0x4c 0x18…`（原厂 36 MiB ramdisk）说明 ABL 没换 |
| 5 | `LocateProtocol(Decompress)` | 0 | 失败则 packed 分支直接 return |
| 6 | `AllocatePool(1 MiB)` | 非 NULL | 缓存分配失败也会 return |
| 7 | `ReadPackedChunk(0)` | 0，解出 1 MiB | 首块解码失败即定位到协议/格式 |
| 8 | `BlockIO install` | 0，LastBlock = logical/512-1 | 发布失败说明 driver 逻辑问题 |
| 9 | `FS enumerate` | 找到 `\EFI\UniXNU\unixnu.toml` | 区分"卷没挂上"与"文件没读到" |
| 10 | `Config parse` | title=….，entries=N | 读到但解析失败也能与"没读到"区分 |

建议实现方式：在 `UniXNURamDiskDxe.c` 的 `PublishInitrd` 各关键点把状态写入一个固定物理地址的
小结构（或直接 `Print` 到 GOP 控制台），由 `UniXNU.inf` 启动时先把它渲染到屏幕左上角；
**不改成功路径逻辑，只加可开关的诊断输出**。

---

## 8. 交付物与复跑

| 文件 | 说明 |
|---|---|
| `build-logs/p0-3/REPORT.md` | 本报告 |
| `build-logs/p0-3/host_replay.c` | 主机回放工具（UNXNFAT1 表 + 该构建 UefiDecompressLib）|
| `build-logs/p0-3/build-host.sh` / `build-host.log` | 编译 + 冒烟（含库源码 sha256）|
| `build-logs/p0-3/full-replay.sh` / `full-replay.log` | 提取、90 块逐块、比对、卷回读、TianoCompress 交叉验证 |
| `build-logs/p0-3/negative-tests.sh` / `negative-tests.log` | 4 个负测 + 真实流回归 |
| `build-logs/p0-3/inventory.log` / `api-inspect.log` / `lib-internals.log` | 构建目录、API、库内部证据 |

复跑：

```bash
cd "/mnt/e/新建文件夹 (2)"
bash build-logs/p0-3/build-host.sh          # 编译 host_replay（链接该构建的 BaseUefiDecompressLib.c）
bash build-logs/p0-3/full-replay.sh         # 90 块全量回读 + 比对 + 卷回读
bash build-logs/p0-3/negative-tests.sh      # 4 个负测 + 真实流回归
```

（`full-replay.sh` / `negative-tests.sh` 使用 `build-logs/p0-3/tmp*` 临时目录并自动清理，不写原件。）
