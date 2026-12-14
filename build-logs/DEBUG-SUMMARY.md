# UniXNU chenfeng27 首屏启动问题 — 完整技术摘要（转交其他 AI）

日期：2026-12-14
设备：Xiaomi Civi 4 Pro（chenfeng，SM8635，Chiptype 614），已 root，bootloader 已解锁
目标：在 iPhone 17,1 / iOS 27.0.1（24A446）arm64e 内核上，于单核启动时通过 Mu UEFI 的 GOP 帧缓冲
输出早期 `-v` 日志 / panic（第三阶段第一步）。UFS 不在本轮范围。

---

## 1. 当前现象（唯一症状）

`fastboot flash vendor_boot_a <镜像>` + `fastboot boot <Mu UEFI>` 之后，屏幕出现：

```
Return to firmware
Restart
Power off
Tools
```

这是 UniXNU 应用（`UniXNUPkg/Library/UniXNULib/Config.c`）的 **`mBuiltinConfig` 内置默认菜单**。
源码注释明确：

> "Used when no configuration file is found. ... With no loader, the default is 'Return to firmware'"

**结论：UniXNU 应用已执行，但没有找到配置文件 `<ramdisk>/EFI/UniXNU/unixnu.toml`。**

另外：更早（本会话之前）同一设备上曾用 64 MiB FAT ramdisk 成功显示过自定义菜单
（标题 "CHENFENG-TEST"、条目 "PAYLOAD OK"），说明该链路在此设备上**可以**工作。

---

## 2. 已构建并离线验证的产物

| 文件 | 大小 | SHA-256 | 验证 |
|---|---|---|---|
| `out/firstboot/kernel.macho` | 93,683,712 | `170b7605cc7b96889707363df0a7f98b1a9a781312a76ca6410d30596cccc8b5` | 私有仓 CI run 49175241607；PlaceImage PASS；prelink 站点 1537；entry `0xfffffff00ad82488`；span `0x594e000`；physBase `0x8c0004000` |
| `build-logs/firstboot/kernel.macho.adt` | 10,552 | — | ADT 解析通过：chosen dram-base `0x8c0000000`、dram-size `0x200000000`(8 GiB)、random-seed 256B、nvram-proxy 8192B；`cpus/cpu0`、`arm-io/intc`、`arm-io/timer` 齐全 |
| `ios27/inputs/24A446/d93ap/StaticTrustCache` | 91,753 | `80b0364868ad73891fa1b1478617aed59d781425e8397c7dd969914afc0536e4` | 来自 iPhone 24A446 d93ap |
| `out/Mu-chenfeng-firstboot.img` | 1,155,072 | `8660508a1e5804a88040640767929e308a1cf760e68fc2ec329c379721caa250` | 本地重编的干净 Mu UEFI（未暂存任何 MR 诊断）。构建日志含 `DarwinBoot.inf`、`UniXNURamDiskDxe.inf`、`UniXNU.inf`。shim ARM64 头 base=0xA7100000 size=0x300000 |
| `out/vendor_boot-chenfeng27-firstboot.img` | 100,663,296 | `51a1764e63ef86c7230ffd178b0731177263f788d6607d7ff349fdf648525a3d` | `VNDRBOOT` v4/page 4096；ramdisk = `UNXNFAT1` packed 29,060,032 B（逻辑 94,286,848 B，90 块）；ramdisk addr `0x2000000`、end `0x3bb6bc0`；原厂 DTB 950,183 B（`d00dfeed`）逐字节保留；`AVBf` footer 重定位；stock bootconfig 保留 |

`unixnu.toml`（位于 FAT 的 `/EFI/UniXNU/`）：

```toml
version = 1

[boot]
timeout = 30
default = "first-screen"

[ui]
title = "CHENFENG"

[[entry]]
id = "first-screen"
title = "Boot kernel.macho (cpu0, video console)"
type = "xnu"
path = "kernel.macho"
args = "-v debug=0x14e cpus=1"
```

FAT 内容：`/EFI/UniXNU/{unixnu.toml, kernel.macho, kernel.macho.adt, kernel.macho.trustcache}`

---

## 3. 启动链架构（当前理解）

1. `fastboot boot boot.img`（= `Mu-chenfeng-firstboot.img`，BootShim + gzip(Mu 固件卷) + DTB）
2. ABL 加载并跳入 BootShim → Mu UEFI（SEC→DXE→BDS→`UniXNU.inf` 应用）
3. `UniXNURamDiskDxe` 从 **DTB `/chosen` 的 `linux,initrd-start` / `linux,initrd-end`** 取得 initrd 物理区间，
   发布为 BlockIo（只读、512B LBA）。**注意：不是直接读 vendor_boot 分区段。**
4. FatDxe 把该 BlockIo 挂成 SimpleFileSystem FAT 卷
5. `UniXNU.inf` 枚举 SimpleFileSystem 卷，读取 `\EFI\UniXNU\unixnu.toml`
6. 选中 `type = "xnu"` 条目 → `RunXnu()` → `gUniXNULoaderProtocolGuid`（DarwinBoot 驱动提供）
   → `Loader->Boot(Request)`，DarwinBoot 按 `<kernel path>.adt` / `<kernel path>.trustcache` 读取附件
7. DarwinBoot 解析 fileset、PlaceImage，跳 XNU → video_console 渲染

关键源码位置（本机 `/home/sx/UniXNU/package/UniXNUPkg/`）：
- `Library/UniXNULib/Config.c`：`UNIXNU_CONFIG_DIR = L"\\EFI\\UniXNU"`；类型仅 `efi|linux|xnu|action`；
  非 action 必须有 `path`；默认菜单 `mBuiltinConfig`
- `Library/UniXNULib/Boot.c`：`RunXnu()` 定位 loader 协议
- `Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c`：读 `/chosen` initrd；支持 RAW 与 `UNXNFAT1` packed
  （packed 需要 `gEfiDecompressProtocolGuid` + 1 MiB chunk 缓存）

---

## 4. 本轮已尝试（全部失败，均停在默认菜单）

| # | FAT 布局 | 配置 | ramdisk | 结果 |
|---|---|---|---|---|
| A | 根目录 | `type = "kernel"`（非法） | 裸 FAT 90 MiB | 默认菜单 |
| B | `/EFI/UniXNU/` | `type = "xnu"` + `path` | 裸 FAT 90 MiB | 默认菜单 |
| C | `/EFI/UniXNU/` | 同 B | `UNXNFAT1` packed 27.7 MiB | 默认菜单 |

C 的动机：ABL 装载窗口证据 ——

- 之前成功的 m1-check：64 MiB ramdisk，addr `0x2000000`，**end = `0x6000000`**（96 MiB 边界）；
- 裸 90 MiB：end = `0x79eb400`（越界）；
- 压缩后 27.7 MiB：end = `0x3bb6bc0`（界内）。仍失败。

---

## 5. 关键矛盾 / 待查点（按优先级）

1. **`/chosen` initrd 到底有没有被设置？**
   `UniXNURamDiskDxe` 只认 DTB 的 `linux,initrd-start/end`。若 ABL 在 `fastboot boot` 流程里
   没有把 vendor_boot 的 vendor ramdisk 注入 `/chosen`，则 BlockIo 根本不会发布 → 默认菜单。
   需要确认：ABL 是否只对「正常 boot」注入、而 `fastboot boot` 时不注入？或注入的地址/方法不同？

2. **`UNXNFAT1` packed 是否被这个固件里的 driver 支持？**
   driver 代码支持，但需要 `gEfiDecompressProtocolGuid` 存在 + `AllocatePool(1 MiB)` 成功。
   若 Decompress 协议缺失，会 debug 打印 `UNIXNURAMDISK: decompressor %r` 并 return。
   **本设备的 UEFI 调试输出走串口，屏幕看不到**，所以无法确认。

3. **默认菜单是「没配置」还是「没 loader」？**
   源码显示默认菜单在「找不到配置文件」时使用。但注释同时说「removable-media loaders
   found on other volumes are added in front of the action entries」——即它还会扫描其他
   卷上的 loader。需要确认：`Mu-chenfeng-firstboot.img` 的 FV 里 DarwinBoot 驱动是否真的
   被 dispatch（构建日志有 `DarwinBoot.inf`，但未验证 FV 内是否包含/加载成功）。

4. **FAT 卷是否挂上了？**
   若 RAMDISK 的 initrd 找到了但 FAT 驱动不识别（例如 packed 解码后 94,286,848 B 逻辑 FAT，
   超出 FatDxe 某些限制？），也看不到配置。

5. **是否有办法拿到 Mu 的 DEBUG 日志？**
   这是最大障碍：固件 DEBUG 走串口，设备没有可访问 UART。没有日志就只能靠黑盒推断。
   可考虑：Mu 的 ConSplitter/图形 console 是否能把 DEBUG 打到 GOP？或构建时把 DEBUG 输出
   到内存缓冲区后用第二个 UEFI 应用 dump？

---

## 6. 建议的下一步（供参考）

1. 先用 **纯 UEFI 应用**（不做内核）验证最小链路：FAT 里只放 `unixnu.toml`（`type = "action"` 单条），
   ramdisk 用 raw 64 MiB（复刻之前成功的 m1-check 尺寸/地址），确认菜单能出现 —— 建立基线。
2. 基线通过后，逐步替换变量：raw 64 MiB → raw 90 MiB → packed 27.7 MiB，定位是「尺寸/装载」
   还是「packed 解码」问题。
3. 单独立项验证 `type = "xnu"` 条目本身：先用一个最小内核（或同一 kernel.macho 配最简 ADT）
   看 RunXnu 是否被调用（可通过在 FAT 里放不同的 `unixnu.toml` 菜单标题来区分「配置读到了」与「没读到」）。
4. 若确认 `/chosen` initrd 未被注入：查 ABL 对 vendor_boot 的处理；可能需要让 UEFI 侧改用
   vendor_boot 段本身（或由 UniXNUDxe 从分区读取），而不是依赖 `/chosen`。
5. 长期方案：把 Mu 的 DEBUG 输出接到 GOP 帧缓冲（自举串口替代），否则每次都要盲试。

---

## 7. 相关文件位置

- 工作区：`E:\新建文件夹 (2)`（WSL `/mnt/e/新建文件夹 (2)`）
- 本摘要：`build-logs/DEBUG-SUMMARY.md`
- 构建日志：`build-logs/chenfeng-firstboot/build.log`（干净 UEFI 构建）
- vendor_boot 打包脚本：`scripts/firstboot-package3.sh`（packed ramdisk）
- FAT 内容源：`out/firstboot/espsrc/EFI/UniXNU/`
- Mu 源码：`/home/sx/UniXNU/package/UniXNUPkg/`、`/home/sx/mu-silicium/`
- 干净 UEFI 构建脚本：`scripts/build-firstboot-uefi.sh`
- 原厂回退：`C:\cf\restore\vendor_boot-stock.img` + `C:\cf\restore\restore-android.ps1`
