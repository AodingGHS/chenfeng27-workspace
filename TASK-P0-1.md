# P0-1 · 追溯 chenfeng 三次首屏测试使用的镜像

**状态：待接手**　2026-12-14　工作区 `E:\新建文件夹 (2)`，Windows PowerShell + WSL

## 要回答的问题

小米 Civi 4 Pro（chenfeng，SM8635）启动 UniXNU 后只显示内置菜单。请查清 A、B、C 三轮分别计划使用、实际提交给设备、能证明已在设备运行的 Mu UEFI 与 vendor_boot 分别是哪一份。最后给出一份可重复使用的本地核对工具，下一轮开始前能发现文件被替换或选错。

**只做离线核对。** 不连接或操作手机，不运行 ADB、Fastboot、刷写及恢复脚本，不重打包、不改源码、不触发 CI、不上传。只在 `build-logs/p0-1/` 新建核对脚本和报告。原始镜像、日志和回退文件保持不变。若无法访问本机文件，说明缺少哪些证据，不能用下表充当复测结果。

## 已知线索

先读 [DEBUG-SUMMARY.md](build-logs/DEBUG-SUMMARY.md) 第 1–4 节。内置菜单说明外部配置未成功加载。文件读取失败和 TOML 解析失败都可能回退。菜单照片单独不能证明用了哪一版镜像，也不能证明 DarwinBoot 缺失。

| 轮次 | 文档记载的预期输入 | 核对线索 |
|---|---|---|
| A | 约 90 MiB 裸 FAT，配置在根目录，旧条目类型 kernel | [打包记录 A](build-logs/firstboot-package.log) |
| B | 约 90 MiB 裸 FAT，配置在 EFI/UniXNU，条目类型 xnu | [打包记录 B](build-logs/firstboot-package2.log) |
| C | UNXNFAT1 压缩，物理 29,060,032 字节，逻辑 94,286,848 字节 | [打包记录 C](build-logs/firstboot-package3.log) |

三轮可能复用了同一个输出文件名。别把现存 C 文件的摘要倒填到 A、B。另有一份 64 MiB 裸 FAT 在 C 盘，配置指向 `Payloads/kernel.macho`。不要凭文件名认定它就是历史 CHENFENG-TEST 基线。历史实验见 [STATUS.md](STATUS.md) 第 10–12 节，复刻基线属于 P0-2。

## 发单时的本地快照

下表前两项是 C 轮预期候选，第三、四项为另存文件，第五项仅作回退文件识别。两份 UEFI 等长，两份测试 vendor_boot 也等长，摘要分别不同。这项差异不能单独证明混用。

| 文件 | 字节 | SHA-256 |
|---|---:|---|
| `out/Mu-chenfeng-firstboot.img` | 1155072 | `8660508a1e5804a88040640767929e308a1cf760e68fc2ec329c379721caa250` |
| `out/vendor_boot-chenfeng27-firstboot.img` | 100663296 | `51a1764e63ef86c7230ffd178b0731177263f788d6607d7ff349fdf648525a3d` |
| `C:\cf\uefi.img` | 1155072 | `26b8576f2a2138dc2b8d733c50e46bb02c94558372980fbf6500a26d4655a352` |
| `C:\cf\vb-firstboot.img` | 100663296 | `924ad979c44271037e80ac166f663d4f92a0bb72fa9e2358744cdb80612a7c39` |
| `C:\cf\restore\vendor_boot-stock.img` | 100663296 | `0bf4a80a28ee09168bcc5b99d56c07d0372dd6e2a1167b55f88a4950acecfdab` |
| `out/firstboot/kernel.macho` | 93683712 | `170b7605cc7b96889707363df0a7f98b1a9a781312a76ca6410d30596cccc8b5` |
| `out/firstboot/ramdisk2.img` | 94286848 | `33c552244791be6d279cb9498546f515b7feba2bcc4c6ba37715668db1835940` |
| `out/firstboot/espsrc/EFI/UniXNU/unixnu.toml` | 469 | `e7bb96c7e8644535f267f7900645f4599ecf47de086445ca20931bf3b18d1858` |
| `build-logs/firstboot/kernel.macho.adt` | 10552 | `b1108217304cd0f68798cec5907fd0348c9b407368ca05f8450ed173393a100e` |
| `ios27/inputs/24A446/d93ap/StaticTrustCache` | 91753 | `80b0364868ad73891fa1b1478617aed59d781425e8397c7dd969914afc0536e4` |

## 核对步骤

1. 从工作区根目录解析绝对路径，重新计算长度和 SHA-256。区分匹配、变化、缺失、无法读取。记录采样时间与时区。使用 PowerShell 的 `Get-FileHash -LiteralPath … -Algorithm SHA256` 或等价的本地只读方法。
2. 分别读取两份 vendor_boot 的 VNDRBOOT 版本、页大小、ramdisk 大小和起始内容。区分裸 FAT 与 UNXNFAT1。对可直接读取的 FAT 记录配置路径、菜单标题、条目类型和内核相对路径。区分原始 FAT 与压缩后封装的证据，完整解压回读留给 P0-3。
3. 检查 [Mu 构建记录](build-logs/chenfeng-firstboot/build.log)、三轮打包记录、相关脚本和已有设备操作日志。仅阅读文本，不执行这些脚本。核对源路径、复制目标、时间、当时摘要、命令结果、槽位及照片对应关系。每条关键结论给出文件名和行号。隐去序列号等个人信息。
4. 每轮分开填写“计划打包”“主机实际发送”“设备实际加载”。当前文件哈希不能证明过去同一路径的内容，发送成功也不能证明固件已读取对应 ramdisk。证据断开时写“未知”，列出缺失的最小证据。
5. 给出下一次测试前应核对的唯一候选文件对及完整摘要。工具只做校验，禁止自动复制或发送。用临时测试数据证明任一摘要不匹配或文件缺失时返回非零退出码，原件不可改动。

## 交付与验收

- `build-logs/p0-1/REPORT.md` 包含 A/B/C 对照表、证据引用、能否确认混用、未决问题及下一步建议。
- `build-logs/p0-1/manifest.json` 保存预期摘要和实测摘要，标明路径、大小、ramdisk 格式及核对状态。
- `build-logs/p0-1/verify.py` 或 `verify.ps1` 包含只读校验逻辑。报告写明复跑命令、成功及失败用例结果。预期值必须独立固定，不能每次用当前文件重新生成预期值。
- 回传结论时先说能否确定实际使用的镜像组合。若证据不足，准确标出哪一轮、哪个环节缺证即可完成本任务。不要自行进入真机测试。
