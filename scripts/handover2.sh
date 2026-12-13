#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/handover2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import hashlib, pathlib

cf = pathlib.Path('/mnt/c/cf')

def sha(name):
    p = cf / name
    if not p.exists():
        return '（缺失）'
    h = hashlib.sha256()
    with p.open('rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()

doc = f"""# 交接文档（2026-12-12 23:40）

## 一、现在到哪一步了

**一句话**：iOS 根镜像、构建链、恢复包、上游报告全部就绪；UFS 的根因已经找到并复现，
修复路径（`native-ufs-adopt`）已在真机上**越过门铃挂死**，只剩一个已修好的指针 bug 等待验证。

设备当前状态：已恢复安卓（原厂 vendor_boot 双槽 + 修复的 misc + userdata 格式化），
但最后一次检查（23:40）USB 无设备——可能停在 recovery（需在屏幕选「重启到系统」）或已关机。

## 二、今天的关键结论

### 1. 根因：停止请求列表会破坏控制器（真机三次探针锁定）

| 探针 | 相对 stop/start | 敲门铃 | 结果 |
|---|---|---|---|
| `ring2` | **之前**（固件原列表）| 是 | ✅ `db=1`，写和读都正常返回 |
| `stage1` | 之后，只准备描述符 | 否 | ✅ `descriptor prepared …` |
| `stage2` / 全部完整提交 | 之后 | 是 | ❌ 彩条挂死（无 panic）|

⇒ `hostStopQueue()` 清 `UTRLRSR(0x60)=0` 之后，**下一次 `UTRLDBR(0x58)` 写入会永久挂死寄存器接口**；
之后连 `IODelay`（读时间基准）都不返回。

### 2. DMA 地址：内核物理地址 = 设备地址 + DRAM 基址

真机 dump：内核报 `segment=0x8CBEC9000`，而固件列表在 `0xC22F1000`，差 `0x800000000`。
修复：`native-ufs-dma-bias`（**必须十进制** `34359738368`，`PE_parse_boot_argn` 不解析 64 位十六进制），
并补到队列缓冲、`hostContiguous()`、`hostDmaAddress()` 三处。

### 3. 定时器不可靠

`pollUfsTransfer` 的退出依赖 `mach_absolute_time()`；`cpus=1` 下时间基准不可靠
（`IOSleep(2000)` 不返回、看门狗线程从不触发）。已加 `native-ufs-pollcap`（默认 1,000,000 次迭代硬上界）。

### 4. `adopt` 路径已越过门铃，剩一个已修 bug

`native-ufs-adopt=<总线地址>`：完全不 stop/start，把 UTRD 写进固件已发布的列表页。
真机上它**不再挂死**，改为在 `hostIssue` 读 `slot.ucd` 处崩溃（`ldrb [x11,x10]`，far 末位 004）。
原因：我只覆盖了 `utrd` 指针，UCD/数据指针没同步重设。
**已修**：adopt 模式显式重设全部槽位指针（utrd 指固件页；ucd/ucdPhys/data/dataPhys 指自己的 DMA 缓冲）。

## 三、下一步（按顺序）

1. **确认安卓**：若屏幕在 recovery，选「重启到系统」；若黑屏，长按电源 10 秒再开机。
2. **验证 adopt 修复**：刷 `C:\\cf\\vb-adoptaddr.img`（内核 `b5ec975e…`）→ `fastboot boot C:\\cf\\uefi.img`。
   - 出现 `root layout failed: …` / `root manifest rejected: …` ⇒ **UTP 通了**，进入读根阶段；
   - 出现新的 data abort ⇒ 把 pc 告诉我（我有 `scripts/sym.py` + `scripts/disasm.py` 可直接符号化）；
   - 彩条 ⇒ 换 `vb-fwcmd.img`（同思路、走驱动完整提交）。
3. **UTP 通了之后**：根镜像已离线验证（SHNGROOT v1、OS 5.66 GiB @0x100000、SystemOS 3.08 GiB），
   应能通过 GPT/manifest 阶段；再卡就按 `findRootLayout` 的阶段名定位。
4. **长期**：按 REVIEW2.md §5 回到上游流程（`component:ShengUfs` + `build-sheng-source-storage.py`），
   去掉 permissive VerifiedRoot 桩；补真实 `first_lba`。

## 四、可刷镜像

| 镜像 | sha256 | 用途 |
|---|---|---|
| `vb-adoptaddr.img` | `{sha('vb-adoptaddr.img')}` | **下一步首选**：adopt + nois + panic，含指针修复 |
| `vb-adoptinfo.img` | `{sha('vb-adoptinfo.img')}` | adopt 模式指针快照（若需再确认指针）|
| `vb-fwcmd.img` | `{sha('vb-fwcmd.img')}` | 固件列表 + 驱动完整 `hostNop` |
| `vb-ring6.img` | `{sha('vb-ring6.img')}` | 固件列表 + 内存 OCS 轮询（最小验证）|
| `vb-nostop.img` | `{sha('vb-nostop.img')}` | 不 stop、但改 UTRLBA |
| `vb-pristine.img` | `{sha('vb-pristine.img')}` | 任何写之前的原始寄存器快照 |
| `vb-timer.img` | `{sha('vb-timer.img')}` | 直接测定时器是否前进 |

刷法：
```powershell
$fb = "C:\\cf\\platform-tools\\fastboot.exe"
& $fb flash vendor_boot_a C:\\cf\\vb-adoptaddr.img
& $fb boot C:\\cf\\uefi.img
```
（`misc-fastboot.img` 已刷过一次，BCB 设为 `boot-fastboot`，所以关机重启会自动回 fastboot；
恢复安卓用 `C:\\cf\\restore\\restore-android.ps1`。）

## 五、代码现状（详见 REVIEW2.md）

| 类别 | 数量 | 说明 |
|---|---|---|
| A 本机适配 | 4 | `dma`、`dma-bias`、`wait=3`、`pollcap` |
| B 修复候选 | 5 | `adopt`、`nois`、`noread`、`nostop`、`panic` |
| C 诊断脚手架 | 20 | `pristine/fwdump/regdump/timer/info/report/ring/stage/fwcmd/tm/hibexit/linkstart/uic/reset/pwr-sweep/smmu-dump/smmu-skip/doorbell/irqtest/dma-dump` |

与上游最大流程偏差：**自写 `build-native-ufs.sh` + permissive VerifiedRoot 桩**，
不是上游的 `component:ShengUfs` + `build-sheng-source-storage.py`。

## 六、文件索引

| 文件 | 内容 |
|---|---|
| [STATUS.md](STATUS.md) | 全程日志（§117–§143 是 UFS 攻坚，§142 是根因）|
| [REVIEW2.md](REVIEW2.md) | 代码差异 + 与 GitHub 流程对照 |
| [REVIEW.md](REVIEW.md) | 早前一轮复查/审计 |
| [ANALYSIS.md](ANALYSIS.md) | 各阶段证据链 |
| [ALTERNATIVES.md](ALTERNATIVES.md) | 替代路径逐项证伪（无 msdosfs、APFS 太大等）|
| [ISSUE-UPSTREAM.md](ISSUE-UPSTREAM.md) | 可直接提给 UniXNU 的报告（含根因）|
| [TEST-PLAN.md](TEST-PLAN.md) | 实验顺序与判读表 |
| [IMAGES.md](IMAGES.md) | 镜像哈希索引 |
| [RESTORE-ANDROID.md](RESTORE-ANDROID.md) | 恢复安卓说明 |
| `C:\\cf\\restore\\` | 恢复包（原厂 vendor_boot + misc-fixed + 脚本 + platform-tools）|
| `scripts/sym.py`、`scripts/disasm.py` | panic pc 符号化与反汇编 |
| `scripts/crop-panic2.py` | 拍屏照片转正/放大（读寄存器用）|
"""
pathlib.Path('/mnt/e/新建文件夹 (2)/HANDOVER.md').write_text(doc, encoding='utf-8')
print('HANDOVER.md:', len(doc.splitlines()), 'lines')
PY
echo "HANDOVER2_DONE"
