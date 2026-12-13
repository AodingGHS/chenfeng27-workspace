## 88. 内存盘做根：payload.img 是 FAT32，缺的只是 ADT 里一条 `memory-map`（2026-12-11 02:12）

### 88.1 发现

- `out/chenfeng/payload/payload.img`（64 MiB，vendor_boot 的 ramdisk，`--ramdisk-addr 0x2000000`）是 **FAT32** 文件系统（引导扇区 `55AA`、`FAT32`、OEM `MTOO4049`），里面是 `EFI/UniXNU/Payloads/…`；
- DarwinBoot 把它作为 `DARWIN_INPUT_INITRD` 交给内核；
- XNU 的 msdos(FAT) 文件系统是内置的，`rd=md0` 可以把它当根卷挂载。

也就是说：**只要 ADT 的 `/chosen/memory-map` 里有一对 `RAMDisk = (0x2000000, 0x4000000)`，内核就会建出 `/dev/md0`，`rd=md0` 就能把这个 FAT32 镜像挂成根** —— 这是通往用户态的最后一小步。

### 88.2 生成器现状与尝试

- `make-chenfeng-adt.py` 的 `--data-ramdisk` 只会在「提供了 scratch data 镜像」时才被 payload.py 加上（`if data:`），我们这里没有该镜像，所以刚才那版没生成占位符；
- 直接在生成器里插入 `memory_map = node(...)` 的尝试放错了位置（`chosen = node('chosen', [` 在表达式内部），报语法错误，已全部回退。

### 88.3 下一步（二选一）

1. 给生成器加一个**正规的 CLI 选项**（例如 `--boot-ramdisk-base/--boot-ramdisk-size`），在 `chosen` 节点的 children 里加 `node('memory-map', [('RAMDisk', struct.pack('<QQ', base, size))])`；
2. 或者构建后**后处理 ADT 二进制**，往 `/chosen` 下插一个 `memory-map` 子节点。

然后 `rd=md0` 启动，观察是否挂上根卷（挂上之后 `load_init_program()` 会因为 FAT32 里没有 `/sbin/launchd` 而报错/panic —— 那正是「内核到用户态」的下一步）。
