## 98. UFS 驱动首次成功链接进内核（2026-12-11 03:25）

### 98.1 里程碑

```
pass1 rc=0   pass2 rc=0
kernel.macho  sha256 63e6cc074d10252a64fbcbd3d118c0db3b4e6d71abf71bd7a6efa9662ffcb300
vendor_boot-chenfeng-ipad-ufs4.img  de89b35dcc0e77e6977b131e152045122a4a1e877614f5f1ae1de7dff59e081d
strings kernel.macho | grep -c NativeUfs  ->  189
```

### 98.2 链接问题的完整解法

1. `CONFIG_XNU_NATIVE_UFS=y` + **重新跑 `unixnu defconfig`**（配置写到 `out/chenfeng/.config`）；
2. `[kernel] archives` 里的 `build-native-ufs.sh` 负责编出 `build/sheng-ufs/libShengUfs.a`（链接脚本按这个名字 `-force_load`）；
3. 该归档里除了 `NativeUfs.o`，还包含：
   - `refer/IOStorageFamily/IOBlockStorageDevice.cpp`（解析 9 个 `IOBlockStorageDevice::*` 符号）；
   - `kits/VerifiedRoot/src/verified_root.c`、`adapters/xnu_crypto.c`（解析 `vr_*`）；
   - 自动生成的 `verified_root_key.c`（占位 key + `boot_progress_poll` 桩）。
4. `.c` 源必须按 **C** 编译（`-xc`），否则符号被 C++ 改名/内部链接化——这是最后 4 个符号的根因。

### 98.3 已知限制

- 占位 key 意味着**根卷验证必然失败**，所以这一版预期不会发布根设备；先验证「驱动能加载、能碰控制器」。
- 设备仍是 `cpus=1` + 零值 CPU 属性 ADT。

### 98.4 测试

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-ufs4.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

观察：与之前相比是否有新的 panic / 行为变化（驱动 probe、控制器寄存器访问、UFS 初始化）。
