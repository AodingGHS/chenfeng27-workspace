# P0-9B 独立候选镜像

2026-12-14 · 主仓 b92690b · 离线检查通过 · 真机未验证

[本地成品](../../out/p09b-jk_wxey4/vendor_boot-chenfeng-p09b.img) · [摘要清单](../../out/p09b-jk_wxey4/manifest.json) · [打包程序](pack.py)

- 镜像 100,663,296 字节，SHA-256 为 d3d13fe632feccaa636abf757cf17bebfbd349319d6c1e36f48b4adafe7ebf66。
- 压缩区 29,357,232 字节，比 P0-7 增加 84,272 字节。96 个压缩块中仅索引 0 和 90 的压缩内容变化。成品压缩区与打包输入逐字节一致。
- 配套 Mu 为 out/Mu-chenfeng-p08-keys.img，摘要 fa1cea74…，本轮只读。未操作手机、上传二进制或改写原始镜像。

## 验证过程

1. 使用 C:/cf/restore/vendor_boot-stock.img 与 P0-7 的原 ramdisk 复现完整 P0-7，字节完全一致。仅在临时解压副本中替换 [P0-9A 首轮](../../out/p09a-0hh8dkb6/manifest.json) 的 ADT 和 TrustCache。请勿使用 out 根目录下同名旧 ADT。独立复核时按文件名查找曾选中旧文件，按输入完整路径复核六项摘要全部通过。打包程序始终绑定首轮目录和清单哈希。
2. 核对 v4 头、ramdisk 地址、表项、DTB、bootconfig、vbmeta、页对齐后的布局及分区长度。保留原厂 vbmeta 字节，未验证新内容的 AVB 签名有效性。不能据此认定设备会接受该镜像。
3. 初版检查错误要求压缩块紧邻。依据打包器和原件修正为检查每块的 8 字节对齐及零填充，包含最后一块。对原件和成品都检查长度、块头和文件末尾。
4. 从成品重新提取 ramdisk，经 BaseUefiDecompressLib 主机回放和 TianoCompress 解压。96 块与参考 FAT 全匹配，两份解压结果与临时 FAT 摘要一致。fsck.fat -n 通过，97,526 簇。EFI 下四文件摘要符合首轮清单，kernel.macho 与 unixnu.toml 与 P0-7 相同。
5. 60801 主机测试、源文件校验通过。以最终回读文件重跑原 C 分支，旧旧和旧新均 NO_SLOT，新旧 INVALID_BUNDLE，新新 ACCEPT。该测试覆盖成功读入后 ADT 与信任缓存的结构检查，未执行完整固件引导。

## 复跑及后续

本机 WSL 仓库根目录运行 `python3 -B diagnostics/p09b/pack.py`。依赖 P0-9A 原目录、P0-8 主机环境、指定 UniXNU-fork 版本及 TianoCompress。输出到新的 out/p09b-* 目录。复跑以各自清单为准，FAT 时间戳可能影响镜像摘要。P0-8 编译仍有文件模式和 NULL 重定义警告。

下一项 P0-9C 需要单独确认设备、当前槽和实际分区变更范围，先准备仅针对目标分区的回退方案。不要使用默认清数据并写双槽和 misc 的 restore-android.ps1。首个实机目标为 14 VIDEO / MEMORY；若停在 13，需要进一步区分文件读取和其他附加文件检查。
