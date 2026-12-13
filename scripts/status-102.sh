#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-102.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$LOG" <<'EOS'
EOS
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
## 102. 校验 payload 里真正的 ADT（2026-12-11 03:37）

用 `mcopy` 从 `payload.img`（FAT32）里取出 `EFI/UniXNU/Payloads/kernel.macho.adt`（20952 字节），按 Apple ADT 格式（`<II` 属性数/子节点数；每个属性 `<32sI` + 数据 + 4 字节对齐）遍历，结果：

```
/device-tree (7 props)  compatible: D22AP
  /chosen (17 props)
    /memory-map (1 props)
    /manifest-properties (1 props)
  /cpus (1 props)
    /cpu0..cpu7   (各 17 props)   compatible: arm,cortex-a520 / a720 / x4
  /arm-io (5 props)  compatible: chenfeng-io
    /intc     compatible: arm,gic-v3
    /ufshc    compatible: qcom,ufshc        reg = 0xD84000/0x3000（相对 arm-io，arm-io 基址 0x1000000）
    /ufsphy   compatible: qcom,ufs-phy-qmp-v4-cliffs   reg = 0xD80000/0x2000
    /disp0    ...
```

确认：

1. **`arm-io/ufshc` 节点确实存在**，`compatible = qcom,ufshc`——驱动修改后的匹配串能命中；
2. `ArmDTPlatform::createDeviceNubs()` 会把 arm-io 的**每个**子节点发布成 `IOPlatformDevice`（源码注释明确提到 UFS host/PHY），所以驱动拿得到 provider；
3. `reg` 是相对 arm-io 的偏移（基址 `0x1000000` + `0xD84000` = 物理 `0x1d84000`）——与 SM8550 驱动的硬编码常量一致；
4. CPU 节点属性齐全（17 项），值是我们清零后的版本。

也就是说：**从 ADT 到驱动匹配这条链路在离线下已全部校验通过**，剩下的只能靠真机 probe=10 的结果来推进。
"""
text = status.read_text(encoding='utf-8')
if '## 102. 校验 payload 里真正的 ADT' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 102')
else:
    print('already present')
PY
echo "STATUS_102_DONE"
