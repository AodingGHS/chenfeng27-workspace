# P0-1 · chenfeng 三次首屏测试镜像追溯报告

**采样时间**：2026-12-14T07:32:27+08:00（CST / UTC+08:00）
**范围**：纯离线核对。未连接手机，未运行 adb/fastboot/刷写/恢复，未重打包、未改源码、未触发 CI、未上传。
**位置**：`build-logs/p0-1/`（本报告、`manifest.json`、`verify.py` 及取证脚本与日志）
**原始文件**：全部只读；`verify.py` 仅以只读方式打开目标文件。

---

## 0. 结论先行：能否确定实际使用的镜像组合

**不能完全确定。** 三轮的「计划打包」有打包日志与摘要实证；但「主机实际发送」与「设备实际加载」两个环节**没有任何持久化证据**：

- 本轮 fastboot 输出只存在于交互式命令行回显，未落盘到工作区（`build-logs/p0-1/device-evidence.log` 记录了检索过程：2026-12-14 07:05–07:30 窗口内不存在任何 fastboot 日志文件；只有 2026-12-13 的旧日志）。
- 设备侧没有屏幕照片、串口日志或固件 DEBUG 输出（固件 DEBUG 走串口，该机无可访问 UART）。

**可以确定的部分**（有文件级证据）：

| 判断 | 依据 |
|---|---|
| Mu UEFI 只构建过一次（2026-12-14 07:11:22 结束），此后未被覆盖 | `build-logs/chenfeng-firstboot/build.log:1834,1837`；`out/Mu-chenfeng-firstboot.img` mtime 07:11:23 |
| 三轮共用同一输出文件名 `out/vendor_boot-chenfeng27-firstboot.img`，被覆盖三次 | 三份打包日志的第 19/16/9 行都写同一路径 |
| 当前磁盘上的 vendor_boot = **C 轮**（`51a1764e…`） | `build-logs/firstboot-package3.log:19` + 本轮实测 |
| A、B 两轮的文件内容已不可恢复（被覆盖），只剩日志摘要 | 同上 |
| `C:\cf\uefi.img`、`C:\cf\vb-firstboot.img` 是 **2026-12-11 的旧副本**，不是本轮测试文件 | 见 §2；分别等于 `out/Mu-chenfeng-crumb2.img`、`out/vendor_boot-chenfeng-ipad-firstboot.img` |

**缺证最小集合**：每轮一条可核对的发送记录（时间戳 + 实际发送文件路径 + 发送前 SHA-256 + 槽位），以及设备侧的一次可归属的证据（照片或固件日志）。

---

## 1. A/B/C 三轮对账表

「计划打包」= 打包日志/构建日志记录的产物摘要；「主机实际发送」= 主机侧 fastboot 输出；
「设备实际加载」= 能证明固件确实读取了该镜像的证据。后两栏本轮**全部未知**。

### A 轮

| 项 | 内容 | 证据 |
|---|---|---|
| 计划 vendor_boot | `out/vendor_boot-chenfeng27-firstboot.img`，100,663,296 B，SHA-256 `bf819d6388e2cb1e386d5ef4fe8df2a3442737196d9288cceb3ccf16771f84ae` | `build-logs/firstboot-package.log:19`（wrote）+ `build-logs/firstboot-final.log:7`（sha256） |
| 内部 FAT | `out/firstboot/ramdisk.img`，94,187,008 B，`917f24d5…`；布局=**FAT 根目录**；配置 `unixnu.toml` 510 B，`type = "kernel"`（解析器只接受 efi/linux/xnu/action → 非法） | `build-logs/firstboot-package.log:15,41,42`；`build-logs/p0-1/fat-inspect.log`（本轮只读回读） |
| 计划 UEFI | `out/Mu-chenfeng-firstboot.img`，1,155,072 B，`8660508a…` | `build-logs/chenfeng-firstboot/build.log:1839` |
| 主机实际发送 | **未知**（无持久化 fastboot 输出） | 缺失 |
| 设备实际加载 | **未知** | 缺失 |

### B 轮

| 项 | 内容 | 证据 |
|---|---|---|
| 计划 vendor_boot | 同一路径，100,663,296 B，SHA-256 `04039b68e12c893d313e7bc511258c3b4a9fbb2be7fc3c16013b5279a969f050` | `build-logs/firstboot-package2.log:18` |
| 内部 FAT | `out/firstboot/ramdisk2.img`，94,286,848 B，`33c55224…`；布局=**/EFI/UniXNU/**；配置 469 B，`type = "xnu"`，`path = "kernel.macho"` | `build-logs/firstboot-package2.log:1,9,16`；`build-logs/p0-1/fat-inspect.log` |
| 计划 UEFI | 同上 `8660508a…` | `build-logs/chenfeng-firstboot/build.log:1839` |
| 主机实际发送 | **未知** | 缺失 |
| 设备实际加载 | **未知** | 缺失 |

### C 轮

| 项 | 内容 | 证据 |
|---|---|---|
| 计划 vendor_boot | 同一路径，100,663,296 B，SHA-256 `51a1764e63ef86c7230ffd178b0731177263f788d6607d7ff349fdf648525a3d` | `build-logs/firstboot-package3.log:19` |
| 内部 ramdisk | `UNXNFAT1` packed，物理 29,060,032 B / 逻辑 94,286,848 B / 90 块；逻辑尺寸与 B 的 FAT 相同 → 内容即 B 的 `/EFI/UniXNU/` 布局 | `build-logs/firstboot-package3.log:5,14`；`fat-inspect.log`（packed 头只读校验，未解压——完整回读属 P0-3） |
| 计划 UEFI | 同上 `8660508a…` | `build-logs/chenfeng-firstboot/build.log:1839` |
| 主机实际发送 | **未知** | 缺失 |
| 设备实际加载 | **未知** | 缺失 |

> 注：三份打包日志的「sha256」行都是对**同一路径**当时的写入结果计算，因此 A/B 的摘要只能证明「当时写入了这些字节」，不能证明「发送到设备的就是这些字节」。

---

## 2. 本轮实测摘要（2026-12-14 07:32:27 采样，`build-logs/p0-1/sample.log`）

| 文件 | 字节 | SHA-256 | 状态 |
|---|---:|---|---|
| `out/Mu-chenfeng-firstboot.img` | 1,155,072 | `8660508a…caa250` | 匹配 |
| `out/vendor_boot-chenfeng27-firstboot.img` | 100,663,296 | `51a1764e…2525a3d` | 匹配 = C 轮 |
| `C:\cf\uefi.img` | 1,155,072 | `26b8576f…4e45a352` | 匹配；= `out/Mu-chenfeng-crumb2.img`（2026-12-11 00:48） |
| `C:\cf\vb-firstboot.img` | 100,663,296 | `924ad979…b6e12a7c39` | 匹配；= `out/vendor_boot-chenfeng-ipad-firstboot.img`（2026-12-11 16:13） |
| `C:\cf\restore\vendor_boot-stock.img` | 100,663,296 | `0bf4a80a…0acecfdab` | 匹配（原厂回退） |
| `out/firstboot/kernel.macho` | 93,683,712 | `170b7605…96cccc8b5` | 匹配 |
| `out/firstboot/ramdisk2.img` | 94,286,848 | `33c55224…db1835940` | 匹配（B 的 FAT） |
| `out/firstboot/ramdisk.img` | 94,187,008 | `917f24d5…426c1d9e` | 匹配（A 的 FAT，仅证据） |
| `out/firstboot/espsrc/EFI/UniXNU/unixnu.toml` | 469 | `e7bb96c7…8d1858` | 匹配（B 的配置） |
| `build-logs/firstboot/kernel.macho.adt` | 10,552 | `b1108217…393a100e` | 匹配 |
| `ios27/inputs/24A446/d93ap/StaticTrustCache` | 91,753 | `80b03648…c0536e4` | 匹配 |

### `C:\cf\` 两份「另存文件」的真实身份（按内容认定，不按文件名）

- `C:\cf\uefi.img`（`26b8576f…`）= `out/Mu-chenfeng-crumb2.img`：2026-12-11 00:48 的旧 UEFI，
  **不是**本轮干净 UEFI（`8660508a…`）；该 boot.img 解压后 shim 头 base=`0xA7100000`、size=`0x300000`。
- `C:\cf\vb-firstboot.img`（`924ad979…`）= `out/vendor_boot-chenfeng-ipad-firstboot.img`：2026-12-11 16:13 的
  **iPad 时代首启镜像**；ramdisk 为 64 MiB 裸 FAT，配置在 `/EFI/UniXNU/unixnu.toml`，
  条目 `type = "xnu"`、`path = "Payloads/kernel.macho"`，args 是 17.7.11 时代的 `offline-legacy-*` 长列表。
  **它不是历史 CHENFENG-TEST 基线**（基线复刻属 P0-2）。

---

## 3. 混用判定

| 问题 | 判定 |
|---|---|
| 三轮之间 Mu UEFI 是否混用？ | **很可能没有**：只构建一次（07:11:22 结束）、文件 mtime 07:11:23、无第二次构建记录。但「发送」未留痕，只能算高置信推断，不能算实证。 |
| 三轮之间 vendor_boot 是否混用/错位？ | **无法判定**：同一路径被覆盖三次，A/B 内容已消失；当前文件与 C 计划值一致。存在「某轮实际刷了上一轮残留文件」的可能，且现有证据无法排除。 |
| 是否用了 `C:\cf\` 的旧文件？ | **没有证据表明用过**：两份旧文件是 12-11 产物、位于 C: 盘，而本轮命令使用工作区 `out\` 路径；但这同样依赖会话回显，没有独立日志佐证。 |
| 设备实际加载了哪一版？ | **未知**。三轮都只观测到内置默认菜单，而该菜单由「找不到配置文件」触发，无法反推是哪份 ramdisk（甚至无法证明 ramdisk 被读取）。 |

**结论**：不能确认实际使用的镜像组合。缺证环节 = 三轮的「主机发送」与「设备加载」。

---

## 4. 未决问题 / 值得追查

1. **发送与加载无留痕**：建议此后每次刷写前先 `verify.py` 输出摘要并落盘，刷写后立刻把 fastboot 完整输出
   追加到同一日志（时间戳 + 槽位 + 文件路径 + SHA-256）。
2. **默认菜单只能证明「没找到配置」**：不能区分「ramdisk 未挂载」与「配置读取/解析失败」，
   也不能证明 DarwinBoot 是否缺失。这一点与 `DEBUG-SUMMARY.md` 的假设一致，仍需 P0-2/P0-3 验证。
3. **Mu 构建日志有一处可疑记录**：`build-logs/chenfeng-firstboot/build.log:1638`
   `make: [.../DarwinBoot.efi] Error 1 (ignored)` —— 虽然随后 `1838` 行仍产出 `DarwinBoot.efi`
   （`b3d99f69…`）且 FV 打包成功，但建议在 P0-2 基线构建时对照正常构建的记录，确认不是被忽略的真实错误。
4. **`STATUS.md` §11 的结论**（「ABL 只认 vendor_boot 的 ramdisk」）是既有认知，与
   `UniXNURamDiskDxe` 读 DTB `/chosen` `linux,initrd-start/end` 的机制一致；P0-2 复刻基线时
   应把「ramdisk 是否真的被挂载」作为第一个可观测断点。
5. **照片缺失**：三轮均无屏幕照片留存，无法做「照片 ↔ 镜像」对应。

---

## 5. 下一次测试前应核对的唯一候选文件对

（预期值固定于 `manifest.json` 与 `verify.py`，不随当前文件重新生成）

| 角色 | 路径 | 字节 | SHA-256 |
|---|---|---:|---|
| Mu UEFI | `out/Mu-chenfeng-firstboot.img` | 1,155,072 | `8660508a1e5804a88040640767929e308a1cf760e68fc2ec329c379721caa250` |
| vendor_boot | `out/vendor_boot-chenfeng27-firstboot.img` | 100,663,296 | `51a1764e63ef86c7230ffd178b0731177263f788d6607d7ff349fdf648525a3d` |

> 若 P0-2 复刻 64 MiB 基线后重建 vendor_boot，必须**先**把新的预期摘要写进 `manifest.json`/`verify.py`
> 再上机；绝不能刷完再补预期值。

---

## 6. 复跑命令与用例结果

```bash
cd "/mnt/e/新建文件夹 (2)"
python3 build-logs/p0-1/verify.py              # 正常核对 → PASS，exit 0
python3 build-logs/p0-1/verify.py --json       # 机器可读
python3 build-logs/p0-1/verify.py --root DIR --only uefi-clean   # 临时目录单条核对
```

实测用例（`build-logs/p0-1/verify-test.log`，临时目录内操作，原件哈希前后一致）：

| 用例 | 期望 | 实测 |
|---|---|---|
| 工作区正常核对 | exit 0 | **exit 0**；vendor_boot 判定为 **C 轮** |
| 临时副本翻转 1 字节 | exit 1，digest-mismatch | **exit 1** |
| 临时副本截断 1 字节 | exit 1，size-mismatch | **exit 1** |
| 临时副本删除 | exit 1，missing | **exit 1** |
| 恢复临时副本 | exit 0 | **exit 0** |
| 原件未被修改 | `8660508a…` 不变 | **不变** |

---

## 7. 交付物清单

| 文件 | 说明 |
|---|---|
| `build-logs/p0-1/REPORT.md` | 本报告 |
| `build-logs/p0-1/manifest.json` | 12 个文件的预期/实测摘要、大小、ramdisk 格式、核对状态、三轮记录 |
| `build-logs/p0-1/verify.py` | 只读校验器（预期值硬编码固定；支持 `--json`/`--root`/`--only`；不一致/缺失返回非零） |
| `build-logs/p0-1/sample.log` | 本轮只读采样（含时间戳/时区） |
| `build-logs/p0-1/fat-inspect.log` | A/B FAT 只读回读 + C packed 头校验 |
| `build-logs/p0-1/cf-identify.log` | `C:\cf\` 两份旧文件的内容身份认定 |
| `build-logs/p0-1/citations.log` | 打包/构建日志行号引用 |
| `build-logs/p0-1/device-evidence.log` | 设备操作证据检索结果（结论：缺失） |
| `build-logs/p0-1/verify-test.log` | 校验器成功/失败用例实测 |
| `build-logs/p0-1/*.sh` | 本轮全部取证脚本（只读） |
