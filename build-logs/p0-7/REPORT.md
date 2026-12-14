# P0-7 · FAT32 候选镜像

2026-12-14 离线验证通过。未连接手机。所用基线见 [60603 实测](../p0-6c/DEVICE-RESULT.md)。保持 60603 不动，仅重建 FAT 及其打包容器。

- [候选文件](../../out/vendor_boot-chenfeng-p07-fat96.img) 共 100663296 字节。SHA-256 为 2cb62ec6708dbcdafeb48e287eff9cd077ee3ed8e7db27d4427f82eee983db11。Windows 独立复核相同。
- 原厂镜像加上一版 ramdisk 能逐字节重现 stockbase。新卷 96 MiB，512 字节每扇区，每簇 2 扇区，97526 簇中使用 91593 簇。通过 65525 簇下限。UNXNFAT1 为 29272960 字节，比 stockbase 多 212928 字节，比原厂 ramdisk 少 8512548 字节。仅为尺寸比较，不能推定实际可用内存边界。
- 最终候选重新解析后校验全部 96 个索引，使用 P0-3 主机回放和 TianoCompress 两路解压。逐字节比较通过，fsck.fat -n 通过，四文件回读摘要不变。见 [日志](pack.log) 和 [完整清单](manifest.json)。
- 与原厂分区同长度，DTB、bootconfig、ramdisk 地址及 vbmeta 内容相同。AVBf 指向新偏移 30236672 的 AVB0，长度 640。未重新签名，未证明 AVB 校验通过。
- WSL 项目根目录运行 python3 -Bu build-logs/p0-7/pack.py。已有目标若不一致则报错，重新格式化会生成新的卷序列号，故不保证跨次构建哈希一致。保留本次候选及清单。

## 真机验收已完成

配置读取、解析和应用已通过，详见 [真机结果](DEVICE-RESULT.md)。下文保留原验收方案，不重复刷写。

先确认设备、槽位、原厂回退镜像和候选摘要。写入 vendor_boot_a 属持久变更，可能妨碍 Android 正常启动。另行授权后再进行，单次临时引导 60603，保持槽位不变。现场记录 BUILD 60603、BLOCK IO last=196607、R 或 C 行 OK bytes=469、SELECT、TOML、APPLY 与外部来源，拍摄菜单。不要选择内核。若仍 RAM=?，查目标控制器连接与 DiskIo/SFS 绑定。测试后恢复原厂 vendor_boot_a 也需要相应授权。
