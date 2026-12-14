# P0-3 · 核实 Mu 解压协议与 UNXNFAT1 全量回读

待接手 · 2026-12-14 · 工作区 E:\新建文件夹 (2) · WSL /mnt/e/新建文件夹 (2)

**只做离线验证。** 仅在 build-logs/p0-3/ 新建工具、临时文件、日志和报告。无需操作手机。禁止调用 ADB、Fastboot、刷写、恢复、联网、上传、改动原件或重编固件。可以在任务目录编译主机测试程序。禁止新增协议提供者，本轮先查现有实现。

## 问题和证据

阅读 [P0-2](build-logs/p0-2/REPORT.md)、[stockbase 记录](build-logs/stockbase/ROOTCAUSE-Decompress.md) 和 [打包脚本](scripts/firstboot-package3.sh)。四轮都显示内置菜单和 no boot entry found，该提示不能区分卷、文件读取与解析问题。历史 /chosen 的 initrd 长度是一次观测，不能作为 ABL 容量上限。两种地址得到相同菜单也不能证明 ABL 忽略地址。

对“固件缺解压协议”已有反证。应以本轮实际快照为准，不能只搜索 DSC/FDF 独立驱动。由 [构建日志](build-logs/chenfeng-firstboot/build.log) 首行定位 WSL 目录 /home/sx/chenfeng-local/firstboot.G9qMloTC。下列路径均相对此目录。

- mu/Mu_Basecore/MdeModulePkg/Core/Dxe/DxeMain/DxeMain.c 第 512–518 行调用 CoreInstallMultipleProtocolInterfaces，传入 gEfiDecompressProtocolGuid 和 gEfiDecompress。
- mu/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/MdeModulePkg/Core/Dxe/DxeMain/OUTPUT/DxeCore.map 包含 UefiDecompressGetInfo、UefiDecompress 和协议 GUID。
- package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c 第 77–117、248–281、324 行起分别涉及块读取、协议查找与首块、入口 HOB。

## 输入及交接指纹

| 输入 | 采样结果 |
|---|---|
| out/Mu-chenfeng-firstboot.img | SHA-256 8660508a1e5804a88040640767929e308a1cf760e68fc2ec329c379721caa250 |
| out/vendor_boot-chenfeng27-firstboot.img | ramdisk_addr 0x2000000 |
| out/vendor_boot-chenfeng27-firstboot-stockbase.img | ramdisk_addr 0x1000000 |
| 两份镜像内嵌的 vendor ramdisk | 各 29,060,032 B，SHA-256 08fde453257e11e82952ea060cedefb8fd2d445be4cfdd0400b63ae4cea00983 |
| out/firstboot/ramdisk2.img | 94,286,848 B，SHA-256 33c552244791be6d279cb9498546f515b7feba2bcc4c6ba37715668db1835940 |

## 工作顺序与验收

1. 从本轮构建日志、链接映射、FV 清单或可提取的固件模块验证 DXE Core、解压库及 ramdisk 驱动关联。分别记录“源码有安装调用”“实际编入”“运行时 LocateProtocol 成功”三层证据。最后一层缺日志就标未知，禁止用二进制字符串缺失推断模块不存在。
2. 从两份最终 vendor_boot 头解析并校验边界，提取实际 ramdisk，复核长度、SHA-256 和逐字节一致性。校验 UNXNFAT1 表头、90 个索引、偏移、长度和末块。若两份内容相同可只解一份。不要只读打包前的中间文件。
3. 按驱动逻辑逐块验证 GetInfo、输出长度、临时空间和解压状态。优先使用该构建实际链接的 UEFI 解压实现做主机回放。可另用 TianoCompress 的 UEFI 模式交叉验证。若只能跑后者，标明仅验证打包工具往返，驱动兼容性仍待确认。记录首个异常块、期望与实测。负测只在副本进行，覆盖截断、索引越界和输出长度异常。
4. 将全部解压结果与原始 FAT 逐字节比较。只读打开还原卷，核对 /EFI/UniXNU/ 下 unixnu.toml、kernel.macho、kernel.macho.adt 和 kernel.macho.trustcache 的摘要、标题与路径，参考 [P0-1 清单](build-logs/p0-1/manifest.json)。区分宿主机 FAT 可读与固件挂载成功。
5. 若离线全部通过，给 P0-4 提交最小屏幕诊断字段建议，依序覆盖入口 HOB、FDT、initrd 范围与魔数、LocateProtocol 状态、缓存分配、首块读取、BlockIO 发布、文件系统枚举、配置读取与解析。若失败，先报告首个可复现的差异和最小修复建议。不要进入真机环节。

交付 build-logs/p0-3/REPORT.md、可复跑的校验工具、逐块结果及测试日志。报告开头说明协议证据等级、成功块数、完整 FAT 是否相同、下一步推荐。无法完成的项目注明原因。任何单项失败不得报告全通过。
