# P0-6 · 区分 ramdisk 挂载失败与配置读取失败

工作区 E:\新建文件夹 (2)。仅离线分析、独立副本编译和主机测试。所有新增文件放 build-logs/p0-6/，镜像可另存 out/Mu-chenfeng-p06-diag.img。不得覆盖已有文件，不接手机、不运行 ADB 或 Fastboot、不刷写、不触发远程构建。不得更改 vendor_boot、内核、解压算法或配置加载行为。

## P0-5 照片复核与更正

照片 1797207535705.jpg，P0-4 BUILD 20261214。UNXNFAT1、90 块、逻辑 94286848 B，协议查询和缓存分配成功，首块 1048576 B 解压成功，BlockIO last=184153。FILESYSTEM FAIL vols=6 boot，CONFIG OPEN FAIL st=9223372036854775811 vst=0，TOML PARSE 未执行，builtin ent=4，首错 stage=14 id=0。只证明首块成功。

[原记录](build-logs/p0-4/P0-5-RESULT.md) 的错误码和挂载结论需要更正。以 WSL ~/chenfeng-local/p04diag/package/UniXNUPkg/Library/UniXNULib/Config.c 为准，对照 [注入脚本](build-logs/p0-4/integrate.py)。

- 1559–1562 行只保留第一次读失败，id 硬编码为 0。0x8000000000000003 是 EFI_UNSUPPORTED。EFI_NOT_FOUND 的低位是 14。阶段编号 14 与状态码无关。
- 1618、1626 行标记尝试启动句柄，累计枚举循环尝试数。未记录六个句柄各自的结果。VolumeStatus 没有在此路径记录实际状态，vst=0 不能证明成功。
- 1635–1639 行根据 Loaded 设置 VolumeState。FILESYSTEM FAIL 表示未加载外部配置，不能证明目标 FAT 没挂载。启动句柄可能不提供文件系统，首错不一定属于 ramdisk。

## 实现与验收

1. 在 P0-4 独立副本中保留原诊断，通过原有诊断接口关联实际发布 BlockIO 的 EFI_HANDLE。记录发布后及配置扫描时两个时点的 BlockIO、DiskIO、SimpleFileSystem 状态。核对同句柄及子句柄的设备路径和协议关系，无法关联时标 UNKNOWN。不要只按容量判定，不要主动重连、重挂载或重试读取。
2. 在现有配置读取路径分开记录启动句柄和每次枚举的序号、是否目标、是否重复、获取文件系统、OpenVolume、打开实际配置路径、读取、字节数、TOML 和语义校验。独立保存枚举返回值、首错、目标卷结果及最终成功卷。没有调用的阶段标 SKIP。记录后续首次失败块及状态。
3. 若目标无文件系统，按实际调用记录 DiskIoDxe 和 FatDxe 的 Supported/Start 结果或明确未观测。若有文件系统，定位第一个目标卷上的文件操作失败。不要把无关句柄错误升级成最终失败。屏幕至少容纳本次启动句柄和六次扫描，显示完整状态码或可逆编码、构建 ID、溢出标记。保持仅手动菜单，不自动执行条目。
4. 主机测试覆盖启动句柄 UNSUPPORTED 后目标成功、目标未挂载、子卷成功、目标文件 NOT_FOUND、后续块读取失败、TOML 失败和枚举截断。复核封装与哈希，交付 REPORT.md、补丁、构建与测试日志、新镜像及拍屏说明。完成后停止，真机另行授权。
