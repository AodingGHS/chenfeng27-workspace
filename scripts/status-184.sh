#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-184.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 184. UFS 硬件描述补入 SoC dtsi（保持 disabled）并刷新 DT 参考（2026-12-14 03:00）

在 §183 的证据基础上，把 UFS 使能所需的硬件描述落进本板 SoC dtsi，全部保持 disabled，
不改变任何检查门（导出集仍为 `{intc,timer}`，ufshc 状态仍与 stock FDT 一致为 disabled）。

### dtsi 改动（`device-repos/UniXNU-sm8635-common/dts/sm8635.dtsi`，未提交的工作树修改）

| 位置 | 内容 |
|---|---|
| `ufs: ufshc@1d84000` | 新增 `iommus = <&apps_smmu 0x60 0>;` 与 `phys = <&ufsphy>;`（来自合并安卓 DT：stream id 0x60、QMP v4 cliffs PHY）|
| 新增 `ufsphy: phy@1d80000` | `qcom,ufs-phy-qmp-v4-cliffs`，`reg=0x1d80000/0x2000`，`#phy-cells=<0>`，`lanes-per-direction=<2>`，`unixnu,adt-name="ufsphy"`，disabled |
| 新增 `apps_smmu: iommu@15000000` | `qcom,sm8635-smmu-500 / qcom,smmu-500 / arm,mmu-500`，`reg=0x15000000/0x200000`，`#iommu-cells=<2>`，disabled（与 UniXNU 参考一致，未含 0x151fe000 tcu 窗口）|

### 参考 DTB 刷新（带差异证明）

`check_adt_memory` 的审计对 hardware.dtb 逐字节比对。新增 `ios27/refresh_hardware_reference.py`，
先解出旧参考与新编译树的逐节点快照（忽略 phandle 值），证明差异**恰好**是预期三处：

```
added:   //soc/iommu@15000000（disabled）
added:   //soc/phy@1d80000（disabled）
changed: //soc/ufshc@1d84000  +iommus, +phys（无删除）
```

然后才把新树写入 `build-logs/sm8635/ios-27.0.1-24A446/hardware.dtb`，差异日志在
`hardware-reference-refresh.json`。

### 复跑结果

| 检查 | 结果 |
|---|---|
| `ufs_evidence.py` | 差距收窄为 `["clocks","resets"]`（iommus/phys 已满足，phy/smmu 已在 dtsi）|
| `check_adt_memory.py` | exit 0（参考已刷新，其余行为不变：`strict_profile_passed=false`、`boot_ready=false`）|
| `check_sm8635.py` | exit 0 |
| `check_iphone.py` | exit 1（§181 的已知严格断言，无变化）|
| `unittest discover -s ios27` | 34 项 OK |

### 说明

- `clocks`/`resets` 仍未写入：UniXNU 的 DT 里没有时钟控制器节点（GCC `clock-controller@100000`
  及其 9 路 UFS 时钟），驱动链（`component:ShengUfs` + `build-ufs-bindings.py`）与平台电源
  管理未接入前，引入无目标的 phandle 引用只会让 dtc 失败；留待驱动轮一起评审。
- 真正把 `&ufs { status="okay"; }` 写进板级 dts 会改变导出集断言与 ufshc 状态比较，
  仍按 §183 决定：与驱动接入同一轮评审，不单独放宽检查。
- SoC 仓库 HEAD 仍为 `e1bedbd`，本次为未提交工作树修改，与板仓库的未提交改动一起保留。
'''
if '## 184.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 184 appended')
else:
    print('STATUS 184 already present')
PY
grep -c '^## 184' "$W/STATUS.md"
echo "STATUS_184_DONE"
