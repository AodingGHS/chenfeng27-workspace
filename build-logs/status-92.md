## 92. 路线 C（UFS）：硬件盘点完成（2026-12-11 02:26）

### 92.1 参考实现

- `~/ref-UniXNU-odin/package/ufs/`（ShengUfs 家族的 NativeUfs：控制器/DMA/命令完成/GPT 窗口/根卷发布/SMMU 接管/GCC 时钟）已复制到 `~/chenfeng-local/drivers/ShengUfs/`；
- `build-arm-driver.py` 里已经有 `NativeUfs` 的构建配方（`if component in (..., 'NativeUfs')`）；
- 它的匹配逻辑：`IOProviderClass = IOPlatformDevice`，在 probe 里检查 `compatible` 是否含 `qcom,sm8550-ufshc`。

### 92.2 真机硬件清单（从 stock vendor_boot 的 DTB 提取）

`out/vendor_boot.img` → FDT（偏移 `0x240a000`，总长 475367 字节）→ `/soc/ufshc@1d84000`：

| 项 | 值 |
|---|---|
| compatible | `qcom,ufshc` |
| reg | `1d84000 3000`, `1d88000 8000`, `1d90000 9000`, `1da5000 2000`, `1da4000 10` |
| interrupts | `<0 109 4>`（GIC SPI 109，高电平）|
| clocks | 9 个：`core_clk`、`bus_aggr_clk`、`iface_clk`、`core_clk_unipro`、`core_clk_ice`、`ref_clk`、`tx_lane0_sync_clk`、`rx_lane0_sync_clk`、`rx_lane1_sync_clk` |
| `/soc/ufsphy_mem@1d80000` | `reg = 1d80000 2000`，`status = disabled` |

**重要**：控制器与 PHY 基址和 SM8550 参考实现一致（`0x1d84000` / `0x1d80000`），`compatible` 是通用的 `qcom,ufshc`。

### 92.3 下一步（按顺序）

1. **匹配字符串**：把 `NativeUfs.cpp` 里 `qcom,sm8550-ufshc` 的匹配改成 `qcom,ufshc`（或列表匹配）；
2. **ADT 节点**：在 `arm-io` 下加 `ufshc`（`compatible = "qcom,ufshc"`，`reg` 五段、`interrupts` SPI 109）+ `ufsphy_mem`，让驱动能 `IOPlatformDevice` 匹配到；
3. **时钟/复位**：SM8635 的 GCC 时钟 ID 与 SM8550 是否一致需要核对（`GccUfs.h` 里是常量表）——先按 SM8550 试，失败再看 GCC；
4. **构建**：把 `NativeUfs` 加进板子的组件选择，`build-arm-driver.py` 出 `NativeUfs.kext`，随 payload 进 vendor_boot；
5. **验证里程碑**（指南顺序）：寄存器可读 → DMA → 命令完成 → 已知块读 → 根卷挂载 → 持久化。

### 92.4 注意

`NativeUfs` 的 root publication 依赖它自己对 GPT/窗口的解析（`RootLayout.h`/`RootPublication.h`），而 XNU 侧还需要 `rd=` 或 `root-matching` 指定根卷——等它真能发布 `IOMedia` 再谈。
