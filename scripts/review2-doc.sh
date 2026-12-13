#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/review2-doc.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$W/REVIEW2.md" <<'EOS'
# 复查：本地 UFS 代码 vs GitHub 上游（2026-12-12 19:55）

上游：`UniXNU/ShengUfs` @ `8f7ea0f`（`components.toml` pin）。
本地：`~/chenfeng-local/drivers/NativeUfs`（构建时链接进 `build/sheng-ufs/libShengUfs.a`）。

## 1. 代码差异（按文件）

| 文件 | 增/删 | 性质 |
|---|---|---|
| `NativeUfs.cpp` | +766 / −18 | 诊断脚手架为主（见 §2）|
| `RootQueue.h` | +36 / −11 | `native-ufs-adopt` / `nostop` 支持 |
| `RootCommands.h` | +16 / −3 | `gNoIS` / `gNoRead`（轮询不读 IS / 不读 MMIO）|
| `TransferPoll.h` | +7 / −1 | `gPollLimit`：迭代次数硬上界（不依赖定时器）|
| `CompletionWait.h` | +5 / −1 | `kUfsWaitPoll`（纯 IODelay 轮询）|
| `SmmuTakeover.h` | +16 / −7 | `ownBank` 接管（固件已占 stream 0x60）|

## 2. 与上游的 boot-arg 对照

上游仅 6 个：`native-ufs-diagnostics`、`-probe`、`-root`、`-spin-us`、`-stats-delay`、`-wait`。

本地新增 29 个，按用途分类：

### A. 本机适配（建议保留，长期可上游化）

| 开关 | 作用 |
|---|---|
| `native-ufs-dma=1` | 早期启动无 pageout，从 1 槽布局起分配，避免大块连续分配永久阻塞 |
| `native-ufs-dma-bias=<十进制>` | 内核物理地址 = 设备地址 + DRAM 基址(0x800000000)，交给控制器前必须减去 |
| `native-ufs-wait=3` | 纯 `IODelay` 轮询（本机定时器不可靠）|
| `native-ufs-pollcap=<n>` | 迭代次数上界，默认 1,000,000，取代不可靠的 deadline |

### B. 已验证的修复候选（当前实验的核心）

| 开关 | 作用 | 状态 |
|---|---|---|
| `native-ufs-adopt=<总线地址或 1>` | **完全不 stop/start**，把 UTRD 写进固件已发布的列表页 | 已在真机上越过门铃挂死，但读 `slot.ucd` 时崩溃（待修）|
| `native-ufs-nois=1` | 轮询不读 `IS(0x20)` | 已验证可运行 |
| `native-ufs-noread=1` | 轮询完全不读 MMIO | 已验证可运行 |
| `native-ufs-nostop=1` | 不 stop，但仍改 UTRLBA | 未测 |
| `native-ufs-panic=1` | 任何 bring-up 失败立即 panic | 已验证 |

### C. 诊断脚手架（默认关闭，建议长期移出主线）

`native-ufs-pristine`、`-fwdump`、`-regdump`、`-timer`、`-info`、`-report`、`-ring=1..8`、`-stage=0..2`、`-fwcmd`、`-tm`、`-hibexit`、`-linkstart`、`-uic`、`-reset`、`-pwr-sweep`、`-smmu-dump`、`-smmu-skip`、`-doorbell`、`-irqtest`、`-dma-dump`、`-fix`。

合计 29 个中，A 类 4 个、B 类 5 个、C 类 20 个。

## 3. 与 GitHub 流程的对照

上游文档给出的流程（`docs/guide/boot.md`、`build-kernel.md`、`userdata.md`）：

| 步骤 | 上游要求 | 我们实际 | 偏差评估 |
|---|---|---|---|
| 固件 | `unixnu build firmware --uefi ../uefi-<device>`，含 `UniXNURamDiskDxe` + DiskIoDxe/FAT | 直接用现成 `uefi.img`（`Mu-chenfeng-crumb2.img`）| ⚠️ 未按文档自建，但已能引导 |
| 存储驱动 | `XNU_NATIVE_UFS` 链接 `build/sheng-ufs/libShengUfs.a`，由 `component:ShengUfs` + `build-sheng-source-storage.py` 生成 | **自写 `scripts/build-native-ufs.sh`**：编译驱动 + 改写 `IOBlockStorageDevice` 注册名 + **permissive VerifiedRoot 桩** | ❌ **最大偏差**：根签名校验被绕过 |
| 内核参数 | 无额外 `native-ufs-*` | 12+ 个诊断/修复开关 | ⚠️ 属实验阶段，正常 |
| userdata | `unixnu build userdata --ipsw`，`board.toml` 用真实 GPT 几何（`first_lba`/`last_lba`）| 用 `unixnu build userdata` 生成，但 `board.toml` 的 `first_lba = 0` 是**占位值** | ⚠️ 只影响报告与容量校验，镜像本身经离线校验正确 |
| 刷入 | `fastboot flash userdata …` → `fastboot boot boot.img` | 同左，额外刷了 `misc`（BCB `boot-fastboot`）和 `vendor_boot` | ⚠️ `misc` 是本次调试的便利 workaround，不属于上游流程 |
| payload 位置 | `boot.md` §Payload in vendor_boot：payload 放 `vendor_ramdisk`，`unixnu bootimg --ramdisk none` | 用 `unixnu vendor_boot --stock … --ramdisk payload.img --ramdisk-addr 0x2000000` | ✅ 与文档一致 |

## 4. 当前代码的真实问题（今天真机暴露）

1. **`adopt` 模式下 `slot.ucd` 指针错误**：崩溃在 `hostIssue`
   （`ldrb w10, [x11, x10]`，x11 = `slot.ucd`，far 末位 `004`）。
   我只覆盖了 `gSlotGeom[s].utrd`，UCD/数据指针没有同步重设，需要把
   `ucd = gHost.virt + ufsSlotUcdOffset(s)`、`ucdPhys = gHost.phys + ufsSlotUcdOffset(s)`
   在 adopt 模式下显式写回。
2. **`native-ufs-info` 探针**可直接打印这些指针，用来验证第 1 条。
3. 其余 A/B 类改动经真机验证可用。

## 5. 建议

1. 先修 §4 的指针问题，再跑一次 `adopt`（这是最接近成功的路径）。
2. 把 20 个 C 类诊断开关隔离到 `#if NATIVE_UFS_DIAG` 或独立文件，主线只保留 A/B 类。
3. 恢复上游流程：用 `component:ShengUfs` + `build-sheng-source-storage.py`，去掉 permissive 桩；
   在此之前所有"能读盘"的结论都只对调试桩成立。
4. `board.toml` 的 `first_lba` 用真机 GPT 值替换（`fastboot getvar partition-size:userdata`
   只能给大小，首 LBA 需要读 GPT 或由上游工具给出）。
EOS
echo "REVIEW2.md: $(wc -l < "$W/REVIEW2.md") lines"
echo "REVIEW2_DONE"
