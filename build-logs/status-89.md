## 89. 给内核一个根设备：`RAMDisk` = 启动 ramdisk（FAT32 的 payload.img）（2026-12-11 02:14）

### 89.1 机制

DarwinBoot（`DarwinBoot.c:1225-1229`）在把 ramdisk 复制到自己的窗口后，会往 ADT 的 `RAMDisk` 占位符写：

```c
WriteUnaligned64 (TreeAddress + RamdiskOffset,     RamdiskAddress);   /* 物理地址 */
WriteUnaligned64 (TreeAddress + RamdiskOffset + 8, RamdiskBytes);     /* 长度 */
```

而这个 ramdisk 就是 vendor_boot 里的 **`payload.img`（FAT32）**。于是内核里：

1. `IOFindBSDRoot()` 读 `/chosen/memory-map` 的 `RAMDisk` → `mdevadd()` → **`/dev/md0`**；
2. 启动参数 `rd=md0` → 根设备 = md0；
3. XNU 内置的 msdos(FAT) 文件系统挂载它 → `while (!service)` 等待结束。

### 89.2 改动

1. `scripts/unixnu/payload.py`：新增「`[payload.adt] boot_ramdisk = true` 时给 ADT 传 `--data-ramdisk`」的钩子（否则该 flag 只在提供 scratch data 镜像时才会传）；
2. `board.toml`（临时）：`packed_data_ramdisk = false`、`boot_ramdisk = true`、`rd=md0`、`cpus=1`、panic 屏开；
3. ADT 的 CPU 属性仍为零值。

产物：`out/vendor_boot-chenfeng-ipad-mdroot4.img`，`9c74cb5d37a77d4e…`
（ADT 生成命令里已出现 `--data-ramdisk`）

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-mdroot4.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

### 89.3 预期与后续

| 现象 | 含义 / 下一步 |
|---|---|
| 挂上了：出现 `IOSecureBSDRoot` 的 panic（如 root 卷验证失败）| 根卷挂载成功，接下来要处理根卷签名/验证（开发板可放宽）|
| 出现 `load_init_program` 相关 panic / 找不到 `/sbin/launchd` | 根卷挂载成功，**内核已到用户态门口**，缺的是用户态文件 |
| 又是彩条无变化 | 要么挂载失败，要么又是一个不可见的路径 → 继续用探针定位（`_IOSecureBSDRoot` / `_load_init_program`）|
| `md0 has not been configured` | loader 没填 `RAMDisk`（占位符不是全零 / 没传 ramdisk）→ 查 ADT 与 loader 日志 |
