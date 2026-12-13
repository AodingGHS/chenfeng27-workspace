## 95. UFS 启用路径：找到开关，personality 已在树里（2026-12-11 02:47）

### 95.1 开关找到了

- **defconfig**：`configs/chenfeng_defconfig` 里原本是 `# CONFIG_XNU_NATIVE_UFS is not set`，改成 `CONFIG_XNU_NATIVE_UFS=y` 即可（注释里写着「native UFS / display / GPU personalities are switched on once the kernel entry is proven」）。
- **链接**：`scripts/build-xnu-4k-baseline.sh` 里
  ```sh
  if [ "${XNU_NATIVE_UFS:-0}" = 1 ]; then
    UFS_ARCHIVE=$ROOT/build/sheng-ufs/libShengUfs.a
    test -f "$UFS_ARCHIVE"
    KERNEL_EXTRA_ARCHIVES="$KERNEL_EXTRA_ARCHIVES -Wl,-force_load,$UFS_ARCHIVE"
  fi
  ```
  即 `[-force_load] build/sheng-ufs/libShengUfs.a`。
- **归档构建**：`[kernel] archives` 加 `build-arm-driver.py NativeUfs`，产物 `build/native-ufs/libNativeUfs.a` 由 `components.sync_outputs` 同步到 `build/sheng-ufs/libShengUfs.a`。
- **personality**：`patches/xnu/native-aes-personality.patch` **已经包含** `XNU_NATIVE_UFS` 的两条 personality（`IOClass = NativeUfs`、`IOProviderClass = IOPlatformDevice` / `IOPlatformExpertDevice`），树里 `iokit/KernelConfigTables.cpp:95` 已存在该块。

### 95.2 目前状态

- 全量重编 XNU（删掉 `build/xnu`）时链接报过 `Undefined symbols: _corecrypto_kext_start, _sheng_pmgr_run`——说明全量路径下其它归档的 `-force_load` 顺序/环境没跟上（增量路径靠旧对象掩盖了）；随后 pass2 又产出了新内核（`a5ed54a3…`），但内核里仍搜不到 `NativeUfs` 字符串。

### 95.3 下一步（按这个顺序查）

1. 确认 `unixnu build kernel` 传给 `build-xnu-4k-baseline.sh` 的环境里 `XNU_NATIVE_UFS=1`（`kernel.py::xnu_env()` 只转发 `XNU_*` 键；打印一下实际 env 或看 `build-xnu` 日志开头）；
2. 确认 `KernelConfigTables.cpo` 真的用 `-DXNU_NATIVE_UFS=1` 重编了（make 不跟踪 CFLAGS 变化 → 需要 `touch`/删除该 .o 或全量重编）；
3. 确认 `-Wl,-force_load,build/sheng-ufs/libShengUfs.a` 出现在链接命令行（`build-xnu` 的 `EXTRA_MAKE_ARGS`/`KERNEL_EXTRA_ARCHIVES` 日志里）；
4. 三者都对上之后，内核里应出现 `NativeUfs` personality，设备上 `arm-io/ufshc`（ADT 里已有）就会被匹配，进入寄存器/DMA 里程碑。

### 95.4 当前可用镜像

`out/vendor_boot-chenfeng-ipad-ufs3.img` = `a9a71ab917a5471f…`（内核不含 UFS，等同稳定版）；
设备稳定组合仍是 `vendor_boot-chenfeng-ipad-noroot.img`（`ea0ca795…`）+ `Mu-chenfeng-crumb2.img`（`26b8576f…`）。
