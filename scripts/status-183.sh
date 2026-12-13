#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-183.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 183. 目标 profile 本地构建验证与 UFS 使能证据（2026-12-14 02:55）

未操作手机、未推送、未触发远程构建。本轮在本地推进了两件可验证的事。

### 1. iPhone 目标 profile 的本地构建验证

`unixnu build kernel --os ios-27.0.1-24A446`（Linux 工具链，fork `fdac5e3`）：

- 源码全部拉取、**81 项补丁全部应用**（`xnu-patches.list` 计 81 行，与交接 §5 的补丁计划一致）；
- 停在已知的 Linux `__ptrauth` 限制（`build-firehose.sh` 编译 `ucred.h` 时四参数报错），
  即 bootstrap 阶段——这是本机工具链的上限，不是目标配置错误；
- 因此：目标 profile 的配置、SoC 源、补丁序列与固件身份在 Linux 侧已全部可解析可应用，
  与 iPadOS 参考组唯一的区别是身份/策略 pin（§182 已确认）。

### 2. UFS 使能证据（来自原厂合并 DT）

新增 `ios27/ufs_evidence.py`：用 `fdtoverlay` 合并原厂 FDT + DTBO（索引 1），
从**安卓实际启动的合并树**中导出 UFS 相关节点，报告在
`build-logs/sm8635/ufs-enable/merged-ufs.json`。

合并树关键节点：

| 节点 | 关键属性 |
|---|---|
| `ufshc@1d84000` | `status=ok`；`iommus=<0x129 0x60 0>`（apps-smmu）；`phys=<0x1a7>`（ufsphy）；9 路 `clocks` + `clock-names`（core/bus_aggr/iface/core_unipro/core_ice/ref/tx_lane0/rx_lane0/rx_lane1）；`resets=rst` |
| `ufsphy_mem@1d80000` | `qcom,ufs-phy-qmp-v4-cliffs`，`reg=0x1d80000/0x2000`，`status=ok` |
| `apps-smmu@15000000` | `qcom,qsmmu-v500`，`reg=0x15000000/0x10000 + 0x151fe000/0x40`，`status=ok` |

对照本板 `sm8635.dtsi` 的差距（`ufs_evidence.py` 自动计算）：

```
ufshc_properties_missing: ["iommus", "phys", "clocks", "resets"]
dtsi_has_ufsphy: false
dtsi_has_apps_smmu: false
merged_ufs_enabled: true   dtbo_index: 1
```

即要使能 UFS 还需要：`ufsphy_mem` 与 `apps-smmu` 两个节点定义、ufshc 的 `iommus`/`phys`/
`clocks`/`resets` 引用，以及板级 `&ufs { status="okay"; }`（peridot 的做法）。

**注意**：这仅是离线证据。真正使能还会牵动 `check_sm8635`/`check_iphone` 里
`ufshc status` 与导出集的断言（当前要求 ufshc 与 stock 一致、导出集为 `{intc,timer}`），
以及驱动链（`component:ShengUfs` + `build-ufs-bindings.py`，见 peridot board.toml）。
这些改动留到下一轮，与驱动接入一起评审，不在本轮悄悄放宽检查。

### 本轮产物

| 文件 | 说明 |
|---|---|
| `ios27/ufs_evidence.py` | 合并 DT 的 UFS 证据与差距计算 |
| `build-logs/sm8635/ufs-enable/merged-ufs.json` | 全量节点属性（hex 编码）|
| `build-logs/sm8635/ufs-enable/overlay-*.dts` | DTBO 各 overlay 的解包（证据）|
| `build-logs/iphone-local-build.log` | 目标 profile 本地构建日志（81 项补丁、ptrauth 停点）|

### 剩余阻塞（不变）

1. 无 iPhone 目标的实际构建产物与 prelink 记录（需授权后 CI）；
2. 板级策略 pin 仍是 iPad（§182，需目标记录后重推导）；
3. 加载器/内核版本差异；
4. ADT 内存节点；
5. UFS 使能需要驱动链与检查门同步（本轮已备证据）。
'''
if '## 183.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 183 appended')
else:
    print('STATUS 183 already present')
PY
grep -c '^## 183' "$W/STATUS.md"
echo "STATUS_183_DONE"
