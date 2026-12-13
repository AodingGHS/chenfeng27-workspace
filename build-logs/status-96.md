## 96. UFS 启用链路打通到「归档进链接」，当前卡在驱动的 verified-root 依赖（2026-12-11 02:55）

### 96.1 打通的部分

| 环节 | 关键 |
|---|---|
| 配置 | `unixnu defconfig chenfeng_defconfig` 生成 `out/chenfeng/.config`；`CONFIG_XNU_NATIVE_UFS=y` 已写入 defconfig，但**必须重新 defconfig** 才会生效（之前一直用旧配置，`XNU_NATIVE_UFS` 根本没传）|
| 归档 | `[kernel] archives` → `"build-native-ufs.sh"`（新脚本 `~/UniXNU/scripts/build-native-ufs.sh`：跑 `build-arm-driver.py NativeUfs`，再把 `build/native-ufs/libNativeUfs.a` 复制成 `build/sheng-ufs/libShengUfs.a`）|
| 链接 | `build-xnu-4k-baseline.sh` 的 `-Wl,-force_load,build/sheng-ufs/libShengUfs.a` 已生效（链接错误里能看到 `libShengUfs.a(NativeUfs.o)`）|
| personality | `patches/xnu/native-aes-personality.patch` 已含 `XNU_NATIVE_UFS` 两条 personality，树里 `KernelConfigTables.cpp:95` 在位 |

### 96.2 当前错误

```
Undefined symbols:
  __ZN14NativeUfsBlock21configureVerificationEv      in libShengUfs.a(NativeUfs.o)
  __ZN12_GLOBAL__N_113ufsReadWindowI...                 in libShengUfs.a(NativeUfs.o)
```

驱动源码里这些**调用点都被 `#if defined(NATIVE_VERIFIED_BLOCK) && NATIVE_VERIFIED_BLOCK` 包着**，说明编译时该宏被定义了，但对应定义（`configureVerification` 的实现、`ufsReadWindow` 模板实例）没有编进来——即归档的编译宏集与源码假设不一致。

- `build-arm-driver.py` 里 `--verified-root` 只允许 `NativeVirtioBlock`（`Verified block mode requires the concrete read-only block transport`），所以不能简单地给 NativeUfs 打开它；
- 下一步二选一：
  1. 查清 `build-arm-driver.py` 编译 NativeUfs 时到底带了哪些 `-D`（`compile.log`/`compile-command.json` 在 `build/native-ufs/` 里），把 `NATIVE_VERIFIED_BLOCK`/`NATIVE_UFS_SOURCE_API` 对齐；
  2. 或在本地驱动里彻底去掉 verified-root 依赖（调用点无条件走 `return true`，并删掉相关声明），先让 UFS 跑起来、不发布 root 验证。
