import pathlib
import re

W = pathlib.Path('/mnt/e/新建文件夹 (2)')

# ---- porting.toml: replace the uefi image fields with the clean build ----
pt = W / 'device-repos/UniXNU-chenfeng27/porting.toml'
t = pt.read_text()
t = t.replace('uefi_firmware_volume = "out/SILICIUM_UEFI.fd"',
              'uefi_boot_image = "out/Mu-chenfeng-firstboot.img"')
t = t.replace('uefi_firmware_sha256 = "80cd55461fb7a114730ca482f78444bfd41779d2e7d585ea3ece861de1b88c7c"',
              'uefi_boot_image_sha256 = "8660508a1e5804a88040640767929e308a1cf760e68fc2ec329c379721caa250"')
t = t.replace('uefi_components = ["UniXNURamDiskDxe", "UniXNU app", "UniXNUDxe", "DarwinBoot", "GraphicsOutput/GOP"]',
              'uefi_components = ["UniXNURamDiskDxe", "UniXNU app", "UniXNUDxe", "DarwinBoot", "GraphicsOutput/GOP"]\n'
              'uefi_build = "clean (no diagnostic staging); shim base 0xA7100000 size 0x300000"\n'
              'uefi_boot_flow = "flash vendor_boot_<slot> then fastboot boot the UEFI image"')
pt.write_text(t)
print('porting.toml uefi fields updated')

# ---- STATUS section 196 ----
sp = W / 'STATUS.md'
s = sp.read_text(encoding='utf-8')
add = '''
## 196. 上机前修正：UEFI 镜像行为确认与干净首屏镜像重编（2026-12-14 07:15）

用户指出 `Mu-chenfeng-memory-review3.img` 可能是「菜单前诊断专版」。核查结论与处置如下。

### 1. MR3 镜像行为核查（结论：会进菜单，但有延迟）

- `build-logs/sm8635/mr3/README.md` 明确写：「与此次 MR2 一样在采样后等待 120 秒，随后进入
  **关闭自动倒计时的菜单**」——MR 诊断在 DarwinBoot 驱动入口运行，**不会卡死**；
- 但对首屏测试不理想：2 分钟延迟 + 菜单不自动倒计时（需手动选）。

### 2. 重编干净 UEFI 镜像（无诊断）

仿照 `scripts/build-memory-review.sh` 的构建流程，**去掉 MR 暂存**，现场重编：

- 输入：`chenfeng-mu`（平台包）+ `chenfeng-handoff/DarwinBootPkg`（DarwinBoot 源码，未改）；
- `build_uefi.py -d chenfeng` → `PROGRESS - Success`；
- 产物 `out/Mu-chenfeng-firstboot.img`：**1,155,072 字节**，sha256
  `8660508a1e5804a88040640767929e308a1cf760e68fc2ec329c379721caa250`；
- 构建日志明确包含 `DarwinBoot.inf`、`UniXNURamDiskDxe.inf`、`UniXNU.inf`；
- shim 头 `base=0xA7100000`、`size=0x300000`、`ARM\\x64` 魔数正确；
- **无 MR 诊断暂存** → 直接进入正常 UniXNU 菜单。

### 3. 设备流程证据（handoff 实测日志）

`build-logs/chenfeng-handoff/fastboot-20261213-083826.log` 证明既有流程：
`fastboot flash vendor_boot_a`（96 MiB）+ `fastboot boot boot.img`（1,128 KB），`current-slot: a`。

### 4. 修正后的上机指令（待确认执行）

```powershell
$f = 'C:\\cf\\platform-tools\\fastboot.exe'      # 34.0.5-10900879 已确认
cd 'E:\\新建文件夹 (2)'
& $f getvar current-slot                         # 若 b 则全部换成 _b
& $f flash vendor_boot_a out\\vendor_boot-chenfeng27-firstboot.img
& $f boot out\\Mu-chenfeng-firstboot.img
# 回退：
& $f flash vendor_boot_a out\\vendor_boot-stock.img
```

### 5. 结果判读（用户给出的判定标准，已采纳）

- 进菜单 → 选首屏项 → 绿带 + 滚动 `-v` 日志或 panic 文本 = **第三阶段第一步真机首屏成功**，
  拍照留存（panic 拍清 pc/far）；
- 卡在菜单前 / 找不到菜单项 → 选错 UEFI 或 vendor_boot 刷错槽位；
- 跳内核后纯黑屏 → 先刷回原厂 `vendor_boot-stock.img` 恢复安卓，再查 DarwinBoot 传参/video_console。
'''
if '## 196.' not in s:
    sp.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 196 appended')
else:
    print('STATUS 196 already present')
