# P0-2 · 离线复核 16 MiB 成功菜单基线，设计单变量对照

待接手 · 2026-12-14 · Windows 工作区 `E:\新建文件夹 (2)`，WSL 同目录

## 目标与边界

定位 chenfeng 的自定义菜单为何回退到内置配置。先交付可复验的历史基线与对照方案。只在 `build-logs/p0-2/` 新建报告、清单和离线工具。禁止操作手机、调用 ADB/Fastboot、刷写、重启、恢复、联网、推送、执行构建脚本或改动原件。真机测试另行授权。不要把待测结果写成实测。

先读 [P0-1 报告](build-logs/p0-1/REPORT.md)、[STATUS 第 11.5、12 节](STATUS.md) 和 [首屏摘要](build-logs/DEBUG-SUMMARY.md)。三轮打包已知，实际发送及加载的组合未知。P0-1 的 verify.py 可核对当前 C 轮及旧副本，不含以下三件基线文件。

## 本次交接快照

| 文件 | 字节 | SHA-256 |
|---|---:|---|
| `out/Mu-chenfeng-diag.img` | 1155072 | `fd4ee9f6a74f47675fba20536bf290d89d852d94ba640459d1144598627fb207` |
| `out/vendor_boot-chenfeng.img` | 100663296 | `ad4309b8385076fd43df4f5d38edb0c5810915e24ffbb0af9e688ba38246d9f9` |
| `out/chenfeng-payload.img` | 16777216 | `61b951f06e39304c1030db510052b52323e2880c9bb8fe82437bac95bd00441c` |

上述是当前磁盘摘要。历史照片证明曾显示菜单，不能单凭文件名认定当时的字节完全相同。现存 vendor_boot 内嵌 FAT 与独立文件摘要一致。菜单预期为 CHENFENG-TEST 和 PAYLOAD OK - chenfeng ramdisk works，20 秒后默认 reset。不要使用 C 盘的旧 64 MiB 副本替代。

## 工作项

1. 编写只读校验器，从镜像头解析版本、页大小、ramdisk 范围并检查边界。与独立 FAT 逐字节核对，按 BPB 核实 FAT 类型，读回 /EFI/UniXNU/unixnu.toml 并解析标题、默认项、超时、动作。固定预期摘要，文件缺失、损坏或配置不符时返回非零。负测仅用临时副本。
2. 查找历史构建日志和照片索引，记录能绑定到成功那次运行的证据与缺口。对比历史 Mu 与 out/Mu-chenfeng-firstboot.img 的构建来源、设备树交接、ramdisk 驱动、DiskIo/FAT、配置路径和诊断输出。区分源码存在、编入固件及运行时执行三种证据。没有依据就写未知。
3. [当前构建日志](build-logs/chenfeng-firstboot/build.log) 第 1637–1638 行为复制 DEBUG/*.pdb 失败，最终 DarwinBoot.efi 文件与日志摘要一致。无需把这一条当作驱动编译失败。Config.c 在读取失败和 TOML 解析失败时均可回退，RunXnu 才查找加载协议。
4. 设计后续真机对照表，本轮不执行。T0 用历史 Mu 和历史 16 MiB vendor_boot。T1 仅替换为本轮干净 Mu，vendor_boot 摘要保持一致。两组都显示目标菜单后，才规划同尺寸、同配置的裸 FAT 与压缩对照。不要同时更换菜单类型、容量和编码。
5. 写明分支判断。T0 失败先查基线归属、实际加载和 initrd，T0 成功而 T1 失败优先查固件差异，两者均成功再查载荷。每轮记录文件路径与摘要、时间及槽位、发送回显、可归属的照片和配置来源。读到外部配置即可，不需要启动 XNU。

## 交付

在 build-logs/p0-2/ 提供 REPORT.md、manifest.json、verify.py 或 verify.ps1、测试日志。报告首段回答是否已有可用于对照的基线、还缺什么证据，附复跑命令、行号、预期菜单和分支表。报告中不要公开设备序列号。提交结果后停止，等待下一步安排。
