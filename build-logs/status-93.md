## 93. 路线 C：UFS 驱动已能编译，但还没被链接进内核（2026-12-11 02:35）

### 93.1 已完成

| 项 | 状态 |
|---|---|
| 参考实现就位 | `~/chenfeng-local/drivers/NativeUfs/`（从 `ref-UniXNU-odin/package/ufs` 复制：`NativeUfs.cpp`、`RootCommands.h`、`RootPublication.h`、`RootLayout.h`、`SmmuTakeover.h`、`GccUfs.h` 等）|
| 匹配字符串 | `NativeUfs.cpp` 里的 compatible 匹配已改为接受 **`qcom,ufshc`**（真机 DTB 里的值）|
| ADT 节点 | 生成器**本来就有** `arm-io/ufshc`（`compatible = qcom,ufshc`、`reg = 1d84000/3000`）和 `arm-io/ufsphy`（`1d80000/2000`）|
| 编译 | `build-arm-driver.py NativeUfs` 成功：`build/native-ufs/NativeUfs.o`（512 KB）+ `libNativeUfs.a`（516 KB），`-Werror` 平台对象审计通过 |
| 硬件清单 | stock vendor_boot 的 DTB：`ufshc@1d84000`（reg 五段、`interrupts = <0 109 4>`、9 个时钟）、`ufsphy_mem@1d80000` |

### 93.2 卡点：链接

- `[kernel] archives` 里写 `"build-arm-driver.py NativeUfs"` 只会**编译出静态库**，不参与内核链接（成品内核里搜不到 `org.blu-sharky.NativeUfs` / `qcom,ufshc`）；
- 写 `"component:NativeUfs"` 则被当成外部命令执行（`FileNotFoundError`）——`component:` 这种写法要先在 `[kernel] embedded_components` 里登记映射（`kernel.py` 的 `add_component()` 要求组件「已选择」）；
- 已把 board.toml 里这条实验性条目**移除**，构建恢复原来的绿色状态。

### 93.3 下次接续（按顺序）

1. 查 `kernel.py` 的 `embedded_components` 语义，给 `NativeUfs` 登记一条（`{ NativeUfs = "build-arm-driver.py NativeUfs" }` 之类），再在 archives 里用 `component:NativeUfs` 把它排在内核归档位置；
2. 或者按「组件选择」的正规流程（SoC/OS profile 的 component 列表）把 `ShengUfs` 选上，让 archive recipe 自动出现在内核链接里；
3. 链接成功后再进硬件里程碑：寄存器可读 → DMA → 命令完成 → 已知块读 → 根卷发布 → 挂根。

### 93.4 设备状态

`out/vendor_boot-chenfeng-ipad-noroot.img`（`ea0ca795…`）+ `Mu-chenfeng-crumb2.img`（`26b8576f…`）仍是可启动到内核的稳定组合；`out/vendor_boot-chenfeng-ipad-ufs.img`（`e30e88e2…`）里的内核**不含** UFS 驱动（与之前等价）。
