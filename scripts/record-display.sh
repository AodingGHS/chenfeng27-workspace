#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/record-display.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0

# ---- porting.toml: add the display record ----
python3 - "$W/device-repos/UniXNU-chenfeng27/porting.toml" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if '[display]' not in t:
    t = t.rstrip('\n') + '''

[display]
state = "early GOP framebuffer described and validated"
run_id = "49169521078"
kernel_bytes = 93634560
kernel_sha256 = "81e98ccef0ccc6d921635e6b867ae30b85d117bb4f30f5b94ab38b93170740ca"
framebuffer_base = "0xe3940000"
framebuffer_size = "0xcf7560"
width = 1236
height = 2750
depth = 32
stride = 4944
gop_handoff = "boot_args.Video[6]"
early_console = "osfmk/console/video_console.c + PE_create_console (already wired)"
place_image = "PASS"
on_screen_verified = false
note = "Text/panic rendering capability is compiled in; on-screen output still needs a boot. No sheng/iPad address is used: 0xe3940000 is the chenfeng Mu Display_Reserved base."
'''
    p.write_text(t)
    print('porting.toml [display] added')
else:
    print('porting.toml [display] already present')
PY

# ---- STATUS section 193 ----
python3 - <<'PY'
import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/STATUS.md')
s = p.read_text(encoding='utf-8')
add = '''
## 193. 第三阶段第一步：早期 GOP 帧缓冲接入与 CI 验收（2026-12-14 06:15）

run `49169521078`（`steps=kernel`、`xcode=26.6`）**success**，`Build kernel` 与
`Verify the loader layout` 均 success，artifact 仅 `*.log`。

### 盘点结论

早期视频控制台在 XNU 树里**已完整接线**，无需新增内核代码：

- `osfmk/console/video_console.c`（纯源码，非闭源 kext）
- `pexpert/arm/pe_init.c` 的 `PE_create_console` 读 `PE_state.video.v_display` →
  `PE_initialize_console(&PE_state.video, kPEGraphicsMode)`
- 帧缓冲信息来自 boot args `Video[6]`（DarwinBoot 从 Mu 固件交接）

defconfig 的「No framebuffer driver」指**原生 GPU 驱动**（NativeAdreno），不是早期控制台。

### 帧缓冲事实（chenfeng 自身证据，非 sheng/iPad 校准）

| 项 | 值 | 来源 |
|---|---|---|
| base | `0xe3940000` | Mu `MemoryMapLib.c` `Display_Reserved` +0x02B00000 |
| 几何 | 1236×2750×32，stride 4944 | `chenfeng.dsc` `PcdFrameBuffer*` + MR2 拍屏 |
| 帧大小 | 4944×2750 = 13,596,000 = `0xcf7560` | 计算 + 门禁校验 |
| 落位 | `[0xe3940000, 0xe4637560)`，在 43 MiB splash 区内 | `check_display.py` |

### 板级接入

- `dts/chenfeng27.dts` 新增 `framebuffer@e3940000`（simple-framebuffer，含 width/height/stride/format）；
- 新增 `ios27/check_display.py`：校验 DTS vs Mu DSC/MemoryMapLib，并证明帧缓冲与 DRAM 窗口零冲突；
- **门禁抓到我自己的算术错误**：帧大小初写 `0xcf87a0`，正确值 `0xcf7560`，已修正。

### CI 复验

| 项 | 值 |
|---|---|
| kernel.macho | 93,634,560 字节，sha256 `81e98cce…` |
| 入口 / 跨度 | `0xfffffff00ad82488` / `0x594c000` |
| physBase | `0x8c0004000`（仍落 MR3 窗口，与 249.5 MiB 保留区零重叠）|
| PlaceImage | **PASS** |
| prelink 站点 | **1537**（162 missing + 1375 stubbed），与策略完全一致 → 帧缓冲节点不影响内核代码 |
| artifact | 仅 `*.log`，无二进制 ✓ |

### 落盘

- `porting.toml` 新增 `[display]`（run_id、kernel sha256、帧缓冲几何、`on_screen_verified=false`）；
- `STATUS.md` 本节。

### 下一步（真机首屏点亮所需，本轮未做）

1. **打包清单**：prelinked `kernel.macho`（fileset）、`hardware.dtb`、boot args（含 `Video[6]` 帧缓冲）、
   [payload] 根策略/数据种子；
2. **启动参数**：MR3 内存窗口、`/memory` 8 GiB、ADT `dram-base=0x8c0000000`、帧缓冲 `0xe3940000`；
3. **验证顺序**：单核 + GICv3 + Timer 下先确认 GOP 帧缓冲能画日志/panic，再攻 UFS。
'''
if '## 193.' not in s:
    p.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 193 appended')
else:
    print('STATUS 193 already present')
PY

# ---- commit + push ----
cd "$W/device-repos/UniXNU-chenfeng27"
git add porting.toml
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "chenfeng27: record the early GOP framebuffer validation (run 49169521078)"
git push origin main 2>&1 | tail -1
echo "device main: $(git ls-remote origin refs/heads/main | cut -f1)"

cd "$W"
git add STATUS.md build-logs/sm8635/ios-27.0.1-24A446/display.json \
        build-logs/ci-macos/artifacts/unixnu-chenfeng27-logs-1/loader-header-verify.log
git -c user.name="chenfeng27" -c user.email="chenfeng27@localhost" commit -q -m \
  "phase3: record the early GOP framebuffer acceptance (run 49169521078)"
git push origin main 2>&1 | tail -1
echo "workspace main: $(git ls-remote origin refs/heads/main | cut -f1)"
echo "RECORD_DISPLAY_DONE"
