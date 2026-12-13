#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-107.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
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
"""
text = status.read_text(encoding='utf-8')
if '## 107. probe=10 卡死定位' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 107')
else:
    print('already present')
PY
echo "STATUS_107_DONE"
