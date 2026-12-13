# 首屏点亮执行清单（离线准备完成，未操作手机）

## 1. 输入清单（DarwinBoot / 早期控制台最小集）

| 文件 | 来源 | 必需 |
|---|---|---|
| `kernel.macho` | CI prelink 产物（93,634,560 字节，fileset）| 是 |
| `kernel.macho.adt` | `dt.generate()` 生成（本目录，10,552 字节）| 是 |
| `kernel.macho.trustcache` | 原厂 `StaticTrustCache`（91,753 字节）| 是 |
| `unixnu.toml` | 本目录（最小菜单，`kernel_args = "-v debug=0x14e cpus=1"`）| 是 |
| 数据种子 / root 策略 / userdata | — | **否**（首屏不需要）|
| UFS / GPU / 网络驱动 | — | **否** |

## 2. vendor_boot 容量（干跑实测）

- 分区上限：`100,663,296` 字节（96 MiB）
- FAT payload（kernel + ADT + trustcache，未压缩保守上界）：`94,137,344` 字节（89.78 MiB）
- 打包后内容终点：`95,101,568` 字节（90.70 MiB）
- **余量：5,561,728 字节（5.30 MiB）**
- 原厂 DTB `d00dfeed` 逐字节保留；AVB footer `AVBf` 重定位到 `95,100,928`。
- 若启用 `ramdisk_compression = "uefi-chunks"`（TianoCompress）只会更小；CI/本地若无
  TianoCompress，用 `none` 也在容量内。

## 2.5 上机前预飞检查（2026-12-14 07:20 确认）

1. **槽位**：先 `fastboot getvar current-slot`，返回值 a 就刷 `vendor_boot_a`，b 就刷 `vendor_boot_b`；
   上次实测（2026-12-13 handoff）为 `a`。回退时刷回**同一槽位**。
2. **回退镜像在位**：`C:\cf\restore\vendor_boot-stock.img` 已核验存在且结构正确
   （96 MiB、`VNDRBOOT`、原厂 DTB `d00dfeed`、`AVBf` footer、sha256 `0bf4a80a…`）；
   `C:\cf\restore\misc-fixed.img`（A/B 元数据，sha256 `ff2d688b…`）同样在位。
3. **UEFI 镜像**：`out/Mu-chenfeng-firstboot.img`（1,155,072 字节，sha256 `8660508a…`，无诊断暂存）。

## 3. 打包命令（拿到真实 kernel.macho 后）

```sh
# 1) FAT payload
truncate -s 94137344 ramdisk.img
mkfs.fat -F 32 -s 8 -n UNIXNU ramdisk.img
mcopy -i ramdisk.img kernel.macho          ::kernel.macho
mcopy -i ramdisk.img kernel.macho.adt      ::kernel.macho.adt
mcopy -i ramdisk.img kernel.macho.trustcache ::kernel.macho.trustcache
mcopy -i ramdisk.img unixnu.toml           ::unixnu.toml

# 2) vendor_boot（保留原厂 DTB / AVB footer）
python3 - <<'PY'
from pathlib import Path
import sys; sys.path.insert(0, 'UniXNU/scripts')
from unixnu import vendor_boot
parts = vendor_boot.parse(Path('vendor_boot_a-stock.img').read_bytes())
image, report = vendor_boot.pack(parts, Path('ramdisk.img').read_bytes())
Path('vendor_boot_a-firstscreen.img').write_bytes(image)
print(len(image), report['ramdisk_address'])
PY
```

## 4. 只读 / 临时引导

```sh
adb reboot bootloader
fastboot getvar current-slot           # 预期 a
fastboot flash vendor_boot_a vendor_boot_a-firstscreen.img
fastboot reboot
# 若内核 panic/黑屏且需要再试，可先 fastboot boot 临时镜像（不改分区）：
# fastboot boot vendor_boot_a-firstscreen.img
```

## 5. 无损回退

```sh
adb reboot bootloader
fastboot flash vendor_boot_a C:\cf\restore\vendor_boot-stock.img   # 原厂 96 MiB 镜像
fastboot reboot
```

回退镜像实测位置：`C:\cf\restore\vendor_boot-stock.img`（100,663,296 字节，sha256 `0bf4a80a…`，
`VNDRBOOT` + 原厂 DTB `d00dfeed` + `AVBf` 完好）。完整恢复用
`powershell -File C:\cf\restore\restore-android.ps1`（vendor_boot_a/b + misc + userdata）。

## 6. 首屏可见性判据

- 屏幕出现内核 `-v` 日志或 panic 文本（video console 走 Mu GOP 帧缓冲）；
- 若全黑：先确认 Mu 固件已初始化 GOP（显示菜单能出图），再查 `PE_state.video` 是否被填充。
