#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-191.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 191. 第二阶段完成：两个硬阻塞全部解除（2026-12-14 05:15）

四步走第二阶段（加载器头校验 + /memory 节点 + 四元组一致性）全部收口。

### 关键修正：/memory 尺寸

初版把 8 GiB 写成了 512 MiB（`0x20000000` 少一位，应为 `0x200000000`）。已修正：

```
memory@8c0000000 { reg = <0x8 0xc0000000 0x2 0x0>; };  // 地址 0x8c0000000，8 GiB
```

之前 `check_adt_memory` 通过是因为断言也错写成了 512 MiB——这正说明「凭通过不能证明正确」，四元组
一致性检查（用 `measure_mr3()` 的 8 GiB window）抓住了这个 16 倍误差。

### 四元组一致性（`ios27/check_loader_layout.py`）

| 字段 | 值 | 一致性 |
|---|---|---|
| physBase | `0x8c0004000`（描述符起点 + VA 偏移 0x4000）| 落在 ADT dram 范围 ✓ |
| memSize | `0x200000000`（8 GiB）| == ADT dram-size ✓ |
| memSizeActual | `0x200000000`（窗口内零保留区）| ✓ |
| topOfKernelData | `0x8c5950000`（physBase + span 0x594c000）| ≤ dram 尾 ✓ |

`loader_layout_accepted=true`、`quaternion_consistent=true`，输出 `loader-layout.json`。

### 顺带修复

- `ci-watch.sh` 改为按 run ID 存日志（`run-<id>.log`），不再覆盖 `run.log` 历史夹具；
  恢复 `run.log` 为 iPad 历史日志后 34 项测试重新全绿。

### 第二阶段结论

- 加载器头校验：预链接 fileset 的 `com.apple.kernel` 成员入口 == 根入口（entries_match=True），
  DarwinBoot 现有解析逻辑无需改动（§190）；
- 正式 ADT：`dram-base=0x8c0000000 / dram-size=8 GiB`，`check_adt_memory` exit 0；
- 四元组与 ADT 一致，加载器布局接受。

交接文档里的两个硬阻塞（加载器头校验、/memory 节点缺失）均已清除。

### 进入第三阶段（显示/控制台 + UFS）前，还需

1. 产物二进制留存：CI 目前只传日志；要真机/自建环境过 `check_loader_header.py` 的 PlaceImage 全路径
   （已用元数据等价验证），需决定改工作流上传或自建 macOS 复现。
2. 真机前先保证早期可见性（GOP 帧缓冲 1236×2750 能画 panic/日志），再攻 UFS。
'''
if '## 191.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 191 appended')
else:
    print('STATUS 191 already present')
PY
grep -c '^## 191' "$W/STATUS.md"
echo "STATUS_191_DONE"
