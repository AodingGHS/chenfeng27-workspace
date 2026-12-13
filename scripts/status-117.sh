#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-117.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
## 117. SMMU 无罪：bypass 确认生效，卡点锁定 UTP 提交（2026-12-11 18:50）

真机 dump（`native-ufs-smmu-dump=1`，提交前）：

```
smmu idr0=4c017e6e idr1=60000047
smr  80000140 80000060 80021c00 80000040
s2cr 00000000 00000001 00000002 00000003
cb1 sctlr=00000000 cbar=00010000
hc is=0 hcs=0000010f hce=1 ba=cbecb000 00000008 db=0
```

结论：

- 我们的 stream 0x60（`smr[1]=0x80000060`）指向 **CB1，S2CR TYPE=0 = bypass** ✓
- `cb1 sctlr=0`（translation off）、`cbar=0x10000` ✓，说明接管写入**全部生效**
- 控制器：`IS=0`、`HCS=0x10f`、`HCE=1`、`UTRLBA=0x8cbecb000`、`DB=0`

⇒ **SMMU 配置不是问题**；问题在"提交 UTP 请求后，控制器寄存器访问不再返回"。

### 117.1 已修复的前置问题（本轮）

| 问题 | 修法 |
|---|---|
| `smmu-skip` 时 `gHost.smmuMap` 空指针 → data abort（pc `hostBringUp+0x5b8`）| 加 `? :` 守卫；崩溃地址先用 `llvm-nm` 符号化再改 |
| 恢复原始驱动后丢了"接管"补丁 → `conflicting UFS stream mapping` panic | 重新应用 `ufs-smmu-takeover.sh` + `ufs-smmu-ownbank.sh` |
| `read32(gHost.smmu + off)` 签名不符 | 改为 `read32(gHost.smmu, off)` |

### 117.2 下一步

在"bypass 已确认"的前提下重测 **adopt 路径**（`native-ufs-probe=9`：用固件自己的 `0xc22f1000` 请求列表 + 它的 UTRD 布局）。
之前该路径失败可能受坏的 SMMU 状态影响；若这次能出结果，说明可以用固件缓冲区发命令，再据此改造读根流程。
"""
text = status.read_text(encoding='utf-8')
if '## 117. SMMU 无罪' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 117')
else:
    print('already present')
PY
echo "STATUS_117_DONE"
