# P0-5 · 真机诊断采样结果（2026-12-14 08:18）

**镜像**：`out/Mu-chenfeng-p04-diag2.img`（1,159,168 B，sha256 `a0204738a54cf74cc0d1c65406080da48a1799ba992985b7d8ec476df1f97aa7`）
**方式**：`fastboot boot`（未刷写任何分区），vendor_boot_a 为 stockbase（packed 27.7 MiB，addr 0x1000000）
**照片**：`1797207535705.jpg`（sha256 `fb75d79549ab0c0d0cfffb28427682f1157ba5692cb9182644d6d434563b54e8`）
**页面**：文本控制台回退生效（第一版仅 GOP 未显示，diag2 加文本回退后正常显示 120 秒）

## 屏上原始内容

```
CHENFENG P0-4 DIAG
BUILD 20261214
----------------------------
ENTRY HOB   OK x0=0xb5f62000 n=8
FDT         OK 0xb5f62000 n=803844
CHOSEN      OK off=664
INITRD      OK 0xb6183000-0xb7ff1004 n=31965396
HEAD        OK 554e584e46415431
FORMAT      OK PACKED log=94286848 ch=90 g=OK
DECOMPRESS  OK loc=0
ALLOC CACHE OK st=0
CHUNK 0     OK exp=1048576 act=1048576 dec=OK
BLOCK IO    OK last=184153
FILESYSTEM  FAIL vols=6 boot
CONFIG OPEN FAIL st=9223372036854775811 vst=0
TOML PARSE  -
CONFIG SRC  builtin apply=- ent=4
FIRST ERROR stage=14 id=0 st=9223372036854775811
----------------------------
P0-4 END
CONTINUE TO MENU IN 89 s - PRESS ANY KEY
```

## 解读

| 阶段 | 结果 | 说明 |
|---|---|---|
| ENTRY HOB | OK | SEC 交接通了：x0=0xb5f62000，8 字节 |
| FDT | OK | 0xb5f62000，803,844 B，头有效 |
| CHOSEN | OK | /chosen 在 off=664 |
| INITRD | OK | 0xb6183000–0xb7ff1004，31,965,396 B（比 packed 的 29,060,032 多出 ~2.9 MB 尾部，ABL 行为，不影响） |
| HEAD | OK | `554e584e46415431` = **`UNXNFAT1`** → ABL 确实把本轮的 packed ramdisk 写进了 `/chosen` |
| FORMAT | OK PACKED | 逻辑 94,286,848 B / 90 块 / 几何校验通过 |
| DECOMPRESS | OK loc=0 | 运行时 `LocateProtocol` **成功**（DxeCore 自带协议，P0-3 的判断正确） |
| ALLOC CACHE | OK st=0 | 1 MiB 缓存分配成功 |
| CHUNK 0 | OK | GetInfo 期望=实际=1,048,576，解压成功 |
| BLOCK IO | OK last=184153 | 只读块设备已发布（94,286,848/512−1） |
| **FILESYSTEM** | **FAIL vols=6 boot** | 枚举到 6 个 SimpleFileSystem 卷，但**我们 ramdisk 的 FAT 卷不在其中** |
| CONFIG OPEN | FAIL st=0x8000000000000003 | `EFI_NOT_FOUND`：卷上读不到 `\EFI\UniXNU\unixnu.toml` |
| CONFIG SRC | builtin ent=4 | 回退内置 4 条 action 菜单 |

## 结论

1. **ABL → SEC → FDT/chosen → initrd(UNXNFAT1) → packed 解码 → BlockIO 全链路已真机打通**。
2. **首个失败环节 = 文件系统层**：BlockIo 已发布，但 FAT 驱动没有在它上面产出 SimpleFileSystem 卷。
3. 因此 `no boot entry found` 的根因不是 ramdisk 没到、不是解压失败、不是协议缺失，而是 **ramdisk 的 FAT 未被挂载**。

## 下一步（P0-6 方向）

已确认 FatPkg/EnhancedFatDxe/Fat.inf、DiskIoDxe、PartitionDxe 都在固件的 FDF（`Include/DXE.inc:41-43`）且构建日志有 FFS 产物，
所以不是缺驱动。需要在下一版诊断里把这一层拆开看：

1. BlockIo 句柄上是否出现了 **DiskIo 子设备**（DiskIoDxe 是否 attach）；
2. 若 DiskIo 出现，**Fat 驱动对该句柄的 Supported/Start 返回什么**（记录每个句柄的绑定结果）；
3. 对比 6 个已存在卷的来源（FvSimpleFileSystem / 其他块设备），确认我们的卷到底是"没挂上"还是"挂上但被跳过"；
4. 同时记录 `UniXNUConnectAll` 的递归连接结果与 BlockIo 的 Media 字段。

不建议再改 ramdisk/压缩/内核；下一版只需在 `UniXNURamDiskDxe` 发布 BlockIo 之后增加一次**被动枚举**
（DiskIo 数量、SimpleFileSystem 数量、目标句柄状态），不动成功路径。
