# Stockbase 重打结果与上机命令（2026-12-14 07:51）

## 结论

以**真原厂** `out/vendor_boot.img`（`ramdisk_addr = 0x1000000`）为 stock，重打出首屏镜像
`out/vendor_boot-chenfeng27-firstboot-stockbase.img`，完整回读校验 **PASS**。
它与失败的 C 轮镜像**只差 1 个字节**（header 的 `ramdisk_addr`），是严格的单变量实验。

## 1. 真原厂 stock 核对

| 项 | 值 |
|---|---|
| `out/vendor_boot.img` | 100,663,296 B，sha256 `0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab` |
| `C:\cf\restore\vendor_boot-stock.img` | **逐字节相同**（同摘要） |
| header | VNDRBOOT v4 / page 4096，`ramdisk_addr = 0x1000000`，ramdisk 37,785,508 B |

## 2. 新镜像

| 项 | 值 |
|---|---|
| 路径 | `out/vendor_boot-chenfeng27-firstboot-stockbase.img` |
| 大小 | 100,663,296 B（96 MiB 分区） |
| SHA-256 | `6468f13804c0e6fb673f5f7a55024ac77bb697793f3d28a0b8678294244616c6` |
| header | VNDRBOOT v4 / page 4096，**`ramdisk_addr = 0x1000000`** |
| ramdisk | `UNXNFAT1` packed 29,060,032 B（逻辑 94,286,848 B，90 块），即 B/C 轮同一份 FAT |
| 内容终点 | 30,019,789 B（余量 70,643,507 B） |
| 原厂 DTB | 950,183 B，magic `d00dfeed`，与 stock **逐字节一致** |
| AVB footer | `AVBf`，vbmeta 重定位到 30,023,680 |

### 回读校验（`pack-verify.log`，全部 OK）

```
[OK] header magic VNDRBOOT          [OK] ramdisk_addr == 0x1000000
[OK] header version/page v4/4096    [OK] ramdisk size == packed input 29060032
[OK] image == partition (96 MiB)    [OK] content end <= 96 MiB (margin 70643507)
[OK] DTB magic d00dfeed             [OK] stock DTB byte-identical
[OK] AVBf footer                    [OK] AVB vbmeta retargeted 30023680
[OK] packed decodes to the round-B FAT (33c55224)
[OK] FAT file readable: kernel.macho / kernel.macho.adt / kernel.macho.trustcache / unixnu.toml
READBACK: PASS
```

FAT 卷内四个文件：`kernel.macho` 93,683,712 B、`kernel.macho.adt` 10,552 B、
`kernel.macho.trustcache` 91,753 B、`unixnu.toml` 469 B（`type = "xnu"`, `path = "kernel.macho"`）。

## 3. 与 C 轮的差异（单变量证明）

```
sizes: 100663296 100663296
differing bytes: 1
  header ramdisk_addr: C=0x2000000  stockbase=0x1000000
```

DTB、table（含新 ramdisk 大小）、bootconfig、packed ramdisk **全部相同**。
因此若本轮出菜单而 C 轮不出，`ramdisk_addr` 的漂移就是根因。

## 4. 上机命令（待授权，本轮未执行）

```powershell
$f = 'C:\cf\platform-tools\fastboot.exe'        # 34.0.5
cd 'E:\新建文件夹 (2)'
& $f getvar current-slot                         # 若返回 b，把下面所有 _a 改成 _b
& $f flash vendor_boot_a out\vendor_boot-chenfeng27-firstboot-stockbase.img
& $f boot out\Mu-chenfeng-firstboot.img
# 回退（原厂 stock，与本次 --stock 同源）：
& $f flash vendor_boot_a C:\cf\restore\vendor_boot-stock.img
& $f reboot
```

预期：Mu 菜单显示 **CHENFENG** 标题与 **Boot kernel.macho (cpu0, video console)** 条目；
选中后应出现绿带 + `-v` 日志或 panic。

## 5. 判读

| 观察 | 结论 |
|---|---|
| 出现 CHENFENG 菜单 | `ramdisk_addr = 0x2000000` 漂移是此前失败的根因；下一步按 §P0-2 计划做同尺寸裸 FAT 对照 |
| 仍是内置菜单（Return to firmware/…） | 地址漂移不是唯一原因；回到 T0/T1 结论，检查固件/ABI 侧（DarwinBoot 变体、`/chosen` 注入） |
| 全黑 | 先回退原厂 vendor_boot，再查 GOP/固件入口 |

## 6. 产物与证据

| 文件 | 说明 |
|---|---|
| `out/vendor_boot-chenfeng27-firstboot-stockbase.img` | 新镜像 |
| `build-logs/stockbase/pack-verify.log` | 打包 + 完整回读 |
| `build-logs/stockbase/final.log` | 两份 stock 的 DTB/table/bootconfig 对比 + 单字节差异 |
| `build-logs/stockbase/rebuild.sh` / `pack-verify.sh` / `final.sh` | 本轮离线脚本（只读原件） |
