#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-190.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 190. 第二阶段 step-1 收口：加载器头校验通过（2026-12-14 05:05）

run `49162041048`（`steps=kernel`）在 prelink 后 dump 了新 kernel.macho 的**根头 + com.apple.kernel 成员头**，
结论如下：

| 项 | 值 |
|---|---|
| 根 image | MH_FILESET（filetype 12），入口 `0xfffffff00ad82488`，span `0x594c000`（≈93.6 MB ≤ 256 MiB-2 MiB）|
| com.apple.kernel 成员 | MH_EXECUTE（filetype 2），入口 `0xfffffff00ad82488` |
| **entries_match** | **True**（根入口 == 成员入口）|
| 成员 entry_executable / base_page_aligned / 无重叠 / 跨度 | 全部 True → `accepted=True` |

### 与交接阻塞的对照

原厂 24A446 fileset（XNU 13432.2.10）失败在「成员入口与根入口不一致、且不在成员可执行区间」
（`root 0xfffffff00b42c000 != member 0xffffffe00eb1c000`）。而预链接后的 fileset 由
`fileset_emit.patch_headers`/`patch_entry_header` 把两处入口统一成 `0xfffffff00ad82488`。

**结论：DarwinBoot 现有 `ParseKernel`/`ParseKernelHeader` 成员解析逻辑无需改动，能直接吃下
XNU 12377 预链接的 24A446 fileset。**「加载器头校验」硬阻塞解除。

### 附：产物非字节可复现

三次构建的 kernel.macho sha256 均不同（`c0fd6f82…`、`7e2527d7…`、`f6d5ec21…`），但字节数恒为
93,634,560，布局（入口/跨度/成员匹配）稳定。差异来自预链接记录内嵌的 collection_slide 或 UUID，
不影响加载器契约。产物二进制仍未留存（CI 只传日志），若需逐字节复现需自建 macOS 环境或改工作流上传。

### 产物

- `build-logs/sm8635/ios-27.0.1-24A446/kernel-macho-layout.{txt,json}`：真实布局快照；
- `ios27/dump_macho_layout.py`：本地可复用的 Mach-O 布局/验收 dump；
- `device-repos/UniXNU-chenfeng27/scripts/prelink-logged.py`：CI 内联 dump（根头 + 成员头）。

### 第二阶段剩余

- 四元组（physBase/memSize/memSizeActual/topOfKernelData）一致性核对 + 离线回放/拒绝测试门禁
  （`check_loader_header.py` 的 PlaceImage 路径 + MR3 候选地址 vs 正式 ADT dram-base）。
'''
if '## 190.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 190 appended')
else:
    print('STATUS 190 already present')
PY
grep -c '^## 190' "$W/STATUS.md"
echo "STATUS_190_DONE"
