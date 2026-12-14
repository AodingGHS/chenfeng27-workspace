import pathlib

p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 194. 第三阶段：首屏离线打包准备完成（2026-12-14 06:25）

全程离线，未操作手机。

### 1. 正式 kernel.macho.adt

`dt.generate()` 基于当前 DTS（含 `/memory` + `framebuffer@e3940000`）生成
`out/firstboot/kernel.macho.adt`（**10,552 字节**），ADT 结构核验：

| 项 | 值 |
|---|---|
| chosen `dram-base` | `0x8c0000000` |
| chosen `dram-size` | `0x200000000`（8 GiB） |
| chosen | `random-seed` 256 B、`nvram-proxy-data` 8192 B、无 darwinboot 字段（kernel-only 正确）|
| `/cpus/cpu0` | reg/state/device_type/compatible/timebase-frequency ✓ |
| `/arm-io/intc` | compatible/interrupt-controller/#interrupt-cells/reg/redistributor-stride/interrupts/interrupt-parent/phandle ✓ |
| `/arm-io/timer` | compatible/clock-frequency/interrupts/interrupt-parent ✓ |

帧缓冲**不在 ADT**（按架构走 boot args `Video[6]`），由 `check_display.py` 单独校验
（`0xe3940000`、1236×2750×32、stride 4944、落 43 MiB splash 区、与 DRAM 窗口零冲突）。

### 2. vendor_boot 容量干跑（关键结论：能装下）

用 93,634,560 字节占位内核 + 真实 ADT + 真实 TrustCache 构建 FAT，经
`vendor_boot.pack()` 打包（未压缩保守上界）：

| 项 | 字节 | MiB |
|---|---|---|
| 分区上限 | 100,663,296 | 96.00 |
| FAT payload | 94,137,344 | 89.78 |
| **内容终点** | **95,101,568** | **90.70** |
| **余量** | **5,561,728** | **5.30** |

结构完好性：header `VNDRBOOT`、原厂 DTB `d00dfeed` **逐字节保留**、AVB footer `AVBf` 重定位到
`95,100,928`、bootconfig 不变。`uefi-chunks`（TianoCompress）会让 payload 更小；本机无
TianoCompress，用 `none` 也在容量内。

### 3. 最小首屏配置

- `out/firstboot/unixnu.toml`：单核视频控制台菜单，`kernel_args = "-v debug=0x14e cpus=1"`；
- 输入清单：`kernel.macho` + `kernel.macho.adt` + `kernel.macho.trustcache` + `unixnu.toml`；
- **不依赖 UFS / userdata / 数据种子 / root 策略**；无 `sheng`/iPad 地址残留。

### 4. 执行清单

见 `out/firstboot/README-firstboot.md`（打包命令、`fastboot flash vendor_boot_a` + `fastboot boot`
临时引导、刷回原厂 `vendor_boot_a` 的无损回退、首屏可见性判据）。

### 门禁结论

- [x] 正式 `kernel.macho.adt` 生成并通过内存/显示离线门禁；
- [x] `vendor_boot` 干跑 ≤ 96 MiB，余 5.30 MiB，原厂 DTB + AVB footer 完好；
- [x] 首屏配置无 UFS 依赖、无 sheng/iPad 残留；
- [x] 全程未操作手机。
'''
if '## 194.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 194 appended')
else:
    print('STATUS 194 already present')
