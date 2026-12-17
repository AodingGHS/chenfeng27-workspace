# P0-9A · Chenfeng 60801 配对验证

2026-12-14，主仓 b92690b。两次独立运行均通过 9 项断言。建议后续使用第一组独立候选，第二组仅作复现证据。未改写内核、压缩镜像、vendor_boot 和固件，未操作手机或上传二进制。

## 结论

对 P0-7 最终镜像解压、核验、提取。使用 60801 的 AdtNode、ValidTrustCaches 及读到文件后的实际配对分支。旧 ADT 缺槽位，会先触发拒绝。仅补槽位后，原始 IM4P 仍被拒绝。两个输入一起更新才通过。状态标签由主机程序在原分支返回后归类。

| ADT | TrustCache | 两次实测 |
|---|---|---|
| 原 | 原 | NO_SLOT |
| 原 | 新 | NO_SLOT |
| 新 | 原 | INVALID_BUNDLE |
| 新 | 新 | ACCEPT |

额外 5 例包括槽位前后两个 64 位字段分别非零、ADT 截断、集合截断，以及 FAT 回读。前四个被拒绝，最后一个通过。每轮先跑 [P0-8 检查](../p08/check.sh)，再构建 [C 适配程序](gate.c)，开启 UBSan 和边界检查。首次开发时发现主机 ScanMem8 与 memchr 参数顺序不同，修正后再独立运行两次。原有 P0-8 编译仍提示文件执行位差异和 NULL 重定义。

## 输入与输出

- 原始镜像、压缩区、解压 FAT、全部四文件对照 [P0-7 清单](../p08/p07.json)。Mu 60801 另核对 fa1cea74…，测试后复核输入。实际内核为 CI 预链接产物 170b7605…，不等同于 IPSW 解压的原始内核。24A446/d93ap 的 KernelCache 与 StaticTrustCache 按本地 inputs.json 核对。未验证运行时完整信任链。
- 使用 UniXNU 的 bundle-ipsw-trust.py 生成 91,736 字节集合，SHA-256 为 d716524c9b09ac7f90aeef97b48f36509c51b3c58ef27d289b90475e12b932d7。内部 91,728 字节模块与原始输入中的模块逐字节相同，v2 共 3,821 条。固定偏移比较仅用于该样本的回归检查。
- 以 chenfeng27、ios-27.0.1-24A446、原 hardware.dtb 和 trust=True 生成 ADT。10,552 → 10,604 字节，/chosen/memory-map/TrustCache 的值位于偏移 9128，16 字节全零。忽略随机种子并移除新增属性、还原计数后与原 ADT 逐字节一致。两次生成的 ADT 差异仅限偏移 344 起的 256 字节随机种子。两份清单除候选 ADT 摘要外完全一致。
- 只向临时解压副本写入两项候选，fsck.fat -n 通过，512 字节扇区、每簇 2 扇区、97,526 簇。回读 EFI 目录核验四个完整摘要并再次运行 C 检查。内核和配置完全未变。临时 FAT 不保留。
- [首轮清单](../../out/p09a-0hh8dkb6/manifest.json) · [复跑清单](../../out/p09a-wopx27a2/manifest.json)。各自目录中仅另含 kernel.macho.adt 和 kernel.macho.trustcache，均在 Git 忽略范围。首轮 ADT 摘要 e2a0a0077a9ccf2baa76cc1143cbfbd4271f2e89fc2068e82e5a90dd1ed7f9e4。

## 复跑与后续

在本机 WSL 仓库根目录执行 `python3 -B diagnostics/p09a/check.py`。依赖 Python 3.11+、GCC、mtools、dosfstools、[P0-8 环境](../p08/README.md)、本机 ~/UniXNU-fork 的 9e4097e4、板级配置及私有输入。每次输出到新的 out/p09a-*。P0-8 检查会保留其临时源码树。

本轮只验证文件成功读入后的 ADT 与集合配对，未模拟 UEFI 文件协议、完整 Boot、GPU addon、vroot 或内存分配。仅完成 P0-9B 中临时文件系统回读部分。后续如允许制作独立新压缩包和 vendor_boot 候选，应从最终候选再次反解并核对清单，保留全部旧件。真机先以出现 14 VIDEO / MEMORY 为验收目标，进入 XNU 需另取证。不要调用默认清除数据的 restore-android.ps1。
