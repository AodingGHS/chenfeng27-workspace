#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-142.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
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

镜像：`C:\\cf\\vb-adopt.img`（内核 `402f2eca4ef51442…`，sha256 `8b729fa833429c07…`，参数
`native-ufs-adopt=1 native-ufs-panic=1`）。值守脚本已改为目标该镜像。
"""
if '## 142.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 142 appended')
else:
    print('STATUS 142 already present')
PY
grep -c '## 142' "$W/STATUS.md"
echo "STATUS_142_DONE"
