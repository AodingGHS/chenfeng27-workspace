## 97. UFS 链接的真正卡点：`IOBlockStorageDevice` 符号（2026-12-11 03:11）

### 97.1 已确认的事实

- `libShengUfs.a` 本身是完整的：`llvm-nm` 显示 `NativeUfsBlock::configureVerification`（`T`）、`ufsReadWindow<...>`（`t`）都**有定义**；之前看到的「undefined」是链接器报的 *referenced from* 行（我的 grep 抓错了列）。
- 真正的未定义符号是 9 个 `__ZN20IOBlockStorageDevice...`（`gMetaClass`、vtable 槽位等）——它们属于 **IOStorageFamily**。
- `XNU_SOURCE_STORAGE` 在构建脚本里只用于**错误检查**（如「RAM_BLOCK 需要 SOURCE_STORAGE」），`prepare-storage-headers.py` 也只准备 19 个头文件（给驱动编译用），并不把 IOStorageFamily 实现编进内核。
- `build-link-stubs.py` 里没有 IOStorage 相关桩。
- 把 `com.apple.iokit.IOStorageFamily` 加进 prelink roots 也不解决：**预链接 kext 的符号是运行时解析的，不参与内核静态链接**。

### 97.2 两条出路

| 方案 | 说明 |
|---|---|
| **A. 把 NativeUfs 做成 kext bundle（运行时加载）** | 与 `AppleARMPlatform`/`ApplePMGR` 一样，驱动作为独立 kext 进入 payload、由 IOKit 在运行时加载；`IOBlockStorageDevice` 的符号由预链接的 IOStorageFamily 在运行时解析。这样就不需要静态链接符号。|
| **B. 把 IOStorageFamily 的实现编进内核** | 需要把 IOStorageFamily 的源码（`refer/IOStorageFamily`）加入内核编译并导出符号——工作量大，且与项目其它板子的做法不一致。|

推荐 A：现有 prelink 已经带 IOStorageFamily（`grep` 在 kernelcache 里能搜到），kext 运行时符号解析是 Apple 的常规机制；`-force_load` 静态链接只适合不依赖 IOStorageFamily 的驱动。

### 97.3 本轮结束时的状态

- defconfig：`CONFIG_XNU_NATIVE_UFS=y`、`CONFIG_XNU_SOURCE_STORAGE=y`（保留）；
- board.toml：archives 里有 `"build-native-ufs.sh"`、prelink roots 里有 `com.apple.iokit.IOStorageFamily`（保留，无害）；
- 内核构建目前 **rc=1**（链接缺 IOStorage 符号）；已有可用镜像 `vendor_boot-chenfeng-ipad-noroot.img`（`ea0ca795…`）+ `Mu-chenfeng-crumb2.img`（`26b8576f…`）。
- 下轮从方案 A 开始：把 `NativeUfs` 编成 kext（`build-arm-driver.py` 有 kext 产物模式可查），随 payload 走，用 IOKit 运行时加载。
