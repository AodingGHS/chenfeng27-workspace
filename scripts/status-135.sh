#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-135.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = """
## 135. 替代路径证伪 + 固件命令格式转储（2026-12-12 10:39）

### 135.1 替代路径：全部不可行（见 [ALTERNATIVES.md](ALTERNATIVES.md)）

| 方案 | 结论 | 关键证据 |
|---|---|---|
| UEFI 运行期块设备（mu 常驻）| 不可行 | `chenfeng.dsc` 14 个组件、**零个 UFS 组件**，mu 根本不访问 UFS |
| 借用 ABL 服务 | 不可行 | 交接后无运行期回调 |
| FAT32 作为 ramdisk 根 | **不可行** | 本 XNU 树**没有 msdosfs**（`bsd/` 下无该目录），内核无任何 FAT 支持 |
| APFS 镜像塞进 ramdisk | 不可行 | OS 5.66 GiB ≫ vendor_boot 96 MiB；且 Linux 无法创建 APFS |
| 移植 Linux ufshcd | 非替代 | 缺的是硬件状态事实，不是寄存器操作 |
| QEMU 验证根路径 | 可行（仅验证 XNU 侧）| 项目自带 `out/qemu`，可在 UTP 打通后并行做 |
| 自定义 init 第一屏 | 不可行 | 依赖 FAT 或 APFS-in-RAM，两条都被否 |

**结论：没有 UFS 就没有任何根，UTP 是唯一路径。**

### 135.2 新探针：`native-ufs-fwdump=1`

把 ABL 自己那份"已知可用"的请求描述符与命令描述符转储出来，供逐字段对照：

```
NATIVE_UFS fwdump
bus=<固件UTRLBA> utrd=dw0..dw3
dw4..dw7
ucdbus=<UCD总线地址> ucd=dw0..dw7
```

有了它就能确认我们的 `words[0..7]` 构造（`0x10000000|dir<<25|irq<<24`、`words[2]=0x0f`、
`words[6]=response len/offset`、`words[7]=prdt len/offset`）是否与 ABL 完全一致。

镜像（内核 `84d6fabca3119f0c…`）：

- `C:\\cf\\vb-fwdump.img` = `95554156d07e4a88…`
- `C:\\cf\\vb-fix.img` = `dc07b3394bb95f01…`（用新内核重建，仍在值守）
"""
if '## 135.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 135 appended')
else:
    print('STATUS 135 already present')
PY
grep -c '## 135' "$W/STATUS.md"
echo "STATUS_135_DONE"
