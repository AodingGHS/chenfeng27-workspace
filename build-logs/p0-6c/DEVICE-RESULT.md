# 60603 真机与 FAT32 核查

[单次启动日志](boot-20261214-090827.log)。照片 1797210550362.jpg 的 SHA-256 为 9A2C44A58C51C4B21039BB7135460A1D7909DAC12AF762E49035C11378EF41B1。

BUILD 60603 G k=1，剩余 109 秒。Self 获取 SFS 返回 EFI_UNSUPPORTED。枚举成功，V1 到 V6 全部在 OPEN 返回 EFI_NOT_FOUND，未发现匹配的 R/C 路径。首块解压与 Block IO 成功，last=184153。未选择外部配置，未解析 TOML，builtin 4 项。Main.c 在配置加载前已调用 UniXNUConnectAll，Inject.c 忽略各次 ConnectController 状态。

## 可复现的挂载障碍

scripts/firstboot-package2.sh 第 54 行强制 FAT32 每簇 8 扇区，并隐藏 mkfs.fat 警告。P0-3 回放一致的 ramdisk2.img 头部记录总扇区 184128，保留 32，两个 FAT 各 184，根目录区额外扇区为 0，数据簇 (184128 - 400) / 8 = 22966。

Mu_Basecore/FatPkg/EnhancedFatDxe/Init.c 第 374、393–395 行在 FAT32 分支拒绝小于 FAT_MAX_FAT16_CLUSTER 的卷，返回 EFI_VOLUME_CORRUPTED。FatFileSystem.h 第 31 行阈值 0xFFF5。extract-fat.py 从 60603 提取的 Fat.efi 与本轮编译输出 cmp 一致，SHA-256 d1e7b90bc1d2a8b67f3d6fc3a24f66664241a4057c65f33a73c62bf435e96b4f，反汇编 0x1a1c 载入 65525，0x1a24 为 b.lo。此为静态拒绝条件，照片未直接记录驱动返回值。

## 离线对照

在 WSL 项目根目录运行 python3 build-logs/p0-6c/geometry.py，见 [测试记录](geometry.log)。原大小改为每簇 2 扇区只有 91334 簇，完整内容需 91593 簇。96 MiB 每簇 2 扇区提供 97526 簇。临时卷四文件回读哈希逐项相同，fsck.fat -n 通过。临时卷自动清理。

下一轮独立打包 96 MiB FAT32、每簇 2 扇区，保留原四文件与 60603，重新检查 packed 容量、解压一致性、目标卷识别和配置读取。尚未生成新 vendor_boot 或再操作设备。若仍 RAM=?，记录目标 Block IO 句柄的连接结果、DiskIo 和 SFS。
