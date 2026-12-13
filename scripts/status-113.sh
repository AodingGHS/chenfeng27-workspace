#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-113.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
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
"""
text = status.read_text(encoding='utf-8')
if '## 113. 明早的三张镜像' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 113')
else:
    print('already present')
PY
echo "STATUS_113_DONE"
