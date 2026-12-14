import pathlib
import re

W = pathlib.Path('/mnt/e/新建文件夹 (2)')

# ---- porting.toml: replace the placeholder [firstboot] with the real values ----
pt = W / 'device-repos/UniXNU-chenfeng27/porting.toml'
t = pt.read_text()
new = '''[firstboot]
state = "golden image packaged and read back (no device operation)"
private_run_id = "49175241607"
private_repo = "AodingGHS/UniXNU-private-build"
private_commit = "9e4097e4e5b88fae1b818a27cfa5014da3ae4699"
kernel_bytes = 93683712
kernel_sha256 = "170b7605cc7b96889707363df0a7f98b1a9a781312a76ca6410d30596cccc8b5"
adt_bytes = 10552
trustcache_bytes = 91753
trustcache_sha256 = "80b0364868ad73891fa1b1478617aed59d781425e8397c7dd969914afc0536e4"
fat_payload_bytes = 94187008
vendor_boot_image = "out/vendor_boot-chenfeng27-firstboot.img"
vendor_boot_bytes = 100663296
vendor_boot_sha256 = "bf819d6388e2cb1e386d5ef4fe8df2a3442737196d9288cceb3ccf16771f84ae"
vendor_boot_content_end = 95150720
vendor_boot_partition = 100663296
capacity_margin = 5512576
stock_dtb_preserved = true
avb_footer_preserved = true
fat_files_verified = 4
kernel_args = "-v debug=0x14e cpus=1"
depends_on_ufs = false
depends_on_userdata = false
uefi_firmware_volume = "out/SILICIUM_UEFI.fd"
uefi_firmware_sha256 = "80cd55461fb7a114730ca482f78444bfd41779d2e7d585ea3ece861de1b88c7c"
uefi_components = ["UniXNURamDiskDxe", "UniXNU app", "UniXNUDxe", "DarwinBoot", "GraphicsOutput/GOP"]
'''
t = re.sub(r'\[firstboot\].*', new, t, flags=re.S)
pt.write_text(t)
print('porting.toml [firstboot] updated')

# ---- STATUS section 195 ----
sp = W / 'STATUS.md'
s = sp.read_text(encoding='utf-8')
add = '''
## 195. 首屏 golden 镜像产出：私有仓取回真实内核并完成 vendor_boot 打包（2026-12-14 07:10）

全程未操作手机、未刷机。公开仓 `AodingGHS/UniXNU` 保持 `89ce9fe` 零改动。

### 1. 私有构建与产物销毁

- 新建私有仓 `AodingGHS/UniXNU-private-build`，推送 fork HEAD（`89ce9fe`）+ 一个**仅私有**的上传
  提交 `9e4097e`（在 `Verify the loader layout` 之后插入 `kernel-macho` artifact，retention 1 天）；
- run `49175241607` **success**；
- 下载后 **立即删除** 两个私有 artifact（`gh api -X DELETE`），复检 `.artifacts | length == 0`。

### 2. 真实内核校验

- `out/firstboot/kernel.macho`：**93,683,712 字节**，sha256 `170b7605…`；
- 与同 run 的 `loader-header-verify.log` 的 size + sha256 **完全一致**；
- 该 run prelink 站点仍 **1537**，`PlaceImage` **PASS**（跨度 `0x594e000`，physBase `0x8c0004000`）；
- 注意：本内核比早前几轮（93,634,560）大 **48 KiB**，差异来自 prelink 的 `__LINKEDIT`/映射
  非确定性，站点数与布局门禁不变；
- `out/` 经 `git check-ignore` 确认被 `.gitignore` 忽略。

### 3. 正式首屏 vendor_boot

`out/vendor_boot-chenfeng27-firstboot.img`（**100,663,296 字节**，sha256 `bf819d63…`）：

| 项 | 结果 |
|---|---|
| `VNDRBOOT` 头 | ✓ |
| 内容终点 | 95,150,720 字节（90.74 MiB），**余 5,512,576 字节（5.26 MiB）** |
| 原厂 DTB `d00dfeed` | ✓ 逐字节一致 |
| AVB `AVBf` footer | ✓ 重定位到 95,150,080 |
| FAT 四文件 | `kernel.macho` 93,683,712 / `kernel.macho.adt` 10,552 / `kernel.macho.trustcache` 91,753 / `unixnu.toml` 510 全部可读 |
| TrustCache 来源 | `ios27/inputs/24A446/d93ap/StaticTrustCache`（iPhone 24A446，sha256 `80b03648…`），无 17.7.11/iPad 残留 |
| 回读 | **READBACK PASS** |

### 4. 配套 UEFI

- 固件卷：`out/SILICIUM_UEFI.fd`（3,145,728 字节，sha256 `80cd5546…`），DSC 确认含
  `UniXNURamDiskDxe`、`UniXNU` app、`UniXNUDxe`、`DarwinBoot`、标准 GOP；
- 最近可用 boot.img：`out/Mu-chenfeng-memory-review3.img`（1,159,168 字节，sha256 `4fe65824…`）；
- 注：vendor_boot v4 的 `dtb` 段（原厂 950,183 字节）才是固件用树，已在打包中逐字节保留；
  boot.img 无需追加 DTB（Mu 配置 `append_dtb = false`）。若要刷新 DarwinBoot，用
  `./unixnu bootimg --uefi ~/mu-silicium --fd out/SILICIUM_UEFI.fd` 重编。

### 5. 上机指令（待用户确认执行）

```sh
adb reboot bootloader
fastboot getvar current-slot                                  # 预期 a
# 1) 刷入首屏 vendor_boot（会改动 vendor_boot_a）
fastboot flash vendor_boot_a out/vendor_boot-chenfeng27-firstboot.img
# 2) 临时引导 Mu UEFI（不改 boot 分区）
fastboot boot out/Mu-chenfeng-memory-review3.img
# 3) 回退（刷回原厂 96 MiB）
fastboot flash vendor_boot_a out/vendor_boot-stock.img
fastboot reboot
```

首屏判据：屏幕出现 `-v` 内核日志或 panic 文本即 video console 生效。

### 门禁结论

- [x] 公开仓零改动；私有云端二进制 artifact 已删除（复检 0 个）；
- [x] 本地 `kernel.macho` 与 CI 日志 size + sha256 完全一致；
- [x] 首屏 `vendor_boot` 回读全过（≤ 96 MiB、DTB/AVB 完好、四文件齐全）；
- [x] 全程未操作手机。
'''
if '## 195.' not in s:
    sp.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 195 appended')
else:
    print('STATUS 195 already present')
