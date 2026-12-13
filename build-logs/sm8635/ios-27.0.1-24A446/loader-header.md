# 24A446 加载器输入复核

2026-12-14。未找到 SM8635 的 iOS 27.0.1 最终预链接内核。原厂文件与旧移植产物只作对照。没有据此写入板级物理地址。

| 输入 | 版本 | 2 MiB 内偏移 | 原加载器检查 | MR3 候选起点 |
|---|---|---|---|---|
| d93ap 原厂 MH_FILESET | Darwin 27.0.0 / XNU 13432.2.10 | 外层 0x4000 | 成员检查失败 | 不生成 |
| build-logs/run/kernel.macho | Darwin 23.6.0 | 0x7c000 | 通过 | 0x8c007c000 |
| out/kernel.macho | Darwin 23.6.0 | 0x1c8000 | 通过 | 0x8c01c8000 |

[目标配置](../../../device-repos/UniXNU-chenfeng27/profiles/os/ios-27.0.1-24A446/profile.toml) 明确用临时版本 Darwin 25.5.0 / XNU 12377.121.6。原厂版本字符串与之不同。不能凭版本号断定移植不可能，也不能把原厂文件直接当作目标产物。旧 CI 使用替身配置。

## 检查结果

原厂文件 SHA-256 与 iphone-inputs.toml 一致。外层头解析通过，com.apple.kernel 的入口与外层入口不同，且不在成员的文件支持的可执行区间内。[DarwinBoot.c](../../../chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c) 在成员头第 206 行返回错误，外层第 264 行拒绝。未修改任何校验，未运行内核。

两份旧 ADT 的 dram-base 均为 0x80000000，dram-size 和 darwinboot-memory-size 均为 8 GiB。按 [MR3](../mr3/README.md) 描述符起点推算，两份历史内核的候选地址不同。dram-base 与候选物理基址是不同来源的字段，差异本身不证明启动错误。回放使用对应 ADT 文件长度，其他可选载荷长度均设零，不能推断完整镜像占用。

## 复现

运行 `wsl.exe -e python3 -B ios27/check_loader_header.py`。[脚本](../../../ios27/check_loader_header.py) 从本地加载器抽取 ParseKernelHeader、ParseKernel 和 PlaceImage，用 [主机适配代码](../../../ios27/loader_header_host.cpp) 在临时目录编译，错误码替换为源码行号，仅用于定位。计算起点使用加载器的对齐公式，未调用 EFI 分配。详见 [逐文件数据](loader-header.json)。

WSL 23 项测试通过，包含预期拒绝原厂文件及两份旧对照的检查。下一次应对实际 SM8635 预链接产物及配套 ADT 重做解析，记录真实加载器申请结果和最终内存图。
