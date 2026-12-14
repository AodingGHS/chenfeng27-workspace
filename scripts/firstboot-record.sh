#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/firstboot-record.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0

mkdir -p "$W/out/firstboot"

# ---- minimal first-screen boot menu config ----
cat > "$W/out/firstboot/unixnu.toml" <<'EOF'
# Minimal first-screen configuration (single core, video console, no UFS/UART).
# The video console (osfmk/console/video_console.c + PE_create_console) renders to the Mu GOP
# framebuffer handed over in boot args Video[6]; no serial port is assumed.
version = 1

[boot]
timeout = 30
default = "first-screen"

[ui]
title = "CHENFENG"
logo = true
layout = "auto"

[[entry]]
id = "first-screen"
title = "Boot kernel.macho (cpu0, video console, panic screen)"
type = "kernel"
kernel_args = "-v debug=0x14e cpus=1"
EOF

# ---- first-screen checklist ----
cat > "$W/out/firstboot/README-firstboot.md" <<'EOF'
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
fastboot flash vendor_boot_a out/vendor_boot-stock.img   # 原厂 96 MiB 镜像
fastboot reboot
```

`vendor_boot_a-stock.img` 必须来自本机同版本 ROM（`OS3.0.310.0.WNJCNXM`），不要用其它机型/版本。

## 6. 首屏可见性判据

- 屏幕出现内核 `-v` 日志或 panic 文本（video console 走 Mu GOP 帧缓冲）；
- 若全黑：先确认 Mu 固件已初始化 GOP（显示菜单能出图），再查 `PE_state.video` 是否被填充。
EOF

echo "=== firstboot config files ==="
ls -l "$W/out/firstboot"

# ---- porting.toml: firstboot section ----
python3 - "$W/device-repos/UniXNU-chenfeng27/porting.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if '[firstboot]' not in t:
    t = t.rstrip('\n') + '''

[firstboot]
state = "packaging dry-run complete (no device operation)"
adt_bytes = 10552
kernel_bytes_placeholder = 93634560
fat_payload_bytes = 94137344
vendor_boot_content_end = 95101568
vendor_boot_partition = 100663296
capacity_margin = 5561728
stock_dtb_preserved = true
avb_footer_preserved = true
kernel_args = "-v debug=0x14e cpus=1"
depends_on_ufs = false
depends_on_userdata = false
EOF
    p.write_text(t)
    print('porting.toml [firstboot] added')
else:
    print('porting.toml [firstboot] already present')
PY

# ---- STATUS section 194 ----
python3 - <<'PY'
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
| chosen `dram-size` | `0x200000000`（8 GiB）|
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
PY

# ---- commit + push ----
cd "$W/device-repos/UniXNU-chenfeng27"
git add porting.toml
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: record the first-screen packaging dry-run and capacity margin"
git push origin main 2>&1 | tail -1
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"

cd "$W"
git add STATUS.md out/firstboot/unixnu.toml out/firstboot/README-firstboot.md \
        out/firstboot/kernel.macho.adt 2>/dev/null || git add STATUS.md out/firstboot/unixnu.toml out/firstboot/README-firstboot.md
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "phase3: first-screen packaging preparation (ADT, vendor_boot capacity, boot checklist)"
git push origin main 2>&1 | tail -1
echo "workspace main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "FIRSTBOOT_RECORD_DONE"
