# 小米 Civi 4 Pro 固件内存交接首轮验证

2026-12-13 · SM8635 · 21H461 · M1.1 · [两次真机交接结果一致，见 §153](STATUS.md)，未提交 UFS 命令

## 当前唯一配对

| 角色 | 文件 | SHA-256 |
|---|---|---|
| 含 DarwinBoot 的 UEFI | [Mu-chenfeng-handoff.img](out/Mu-chenfeng-handoff.img) | `c4db225e29a00c1caaedc3e8a5cee22b50db1d067463409d808c0e0f5202a6b1` |
| 诊断内核与设备树 | [vendor_boot-chenfeng-handoff-check.img](out/vendor_boot-chenfeng-handoff-check.img) | `4f12d7bdf41eb5e702896e1f717e9e3f5853785de47e20a0a479b8f760e8da25` |

旧 C 盘 UEFI 不填交接表，M1b 及此前版本也不读取此表。不要混用。此轮无需部署 userdata，已授权并完成一次 A 槽诊断刷写。先核对设备身份、活动槽位、备份与恢复方案。旧恢复脚本默认清数据。

## 交接内容

1. [ADT 生成器](chenfeng-handoff/make-chenfeng-adt.py) 预留 /chosen/chenfeng-ufs-map。初始全零，长度 12,304 字节。
2. [DarwinBoot](chenfeng-handoff/DarwinBootPkg/Driver/DarwinBoot.c) 在每次 GetMemoryMap 成功后、退出引导服务之前重写[快照](chenfeng-handoff/DarwinBootPkg/Driver/ChenfengMap.h)。不申请新页、不修改内存类型。独立版本去除了原有 fastboot 文件触发的 misc 写入逻辑。
3. CFUM v1 小端表头含魔数、版本、记录数和步长，均为 32 位。最多 512 条起点低于 4 GiB 的描述符，每条依次为 64 位物理起点、64 位长度、32 位 EFI 类型和 32 位保留零值。空间不足或输入错误时不发布有效表头。
4. [NativeUfs](chenfeng-m1/NativeUfs/NativeUfs.cpp) 在 DMA 分配前读取实时 UTRLBA，并[查表](chenfeng-m1/NativeUfs/ChenfengMap.h)。诊断内核只报告同一数值落在哪段 EFI 物理地址内。没有证明总线地址等于 CPU 物理地址。无猜测偏移，不接管列表，不提交 NOP，不从目标地址读取数据。

## 判读

预期主动 panic。保存完整屏幕，包括 CFUM、list、queue、EFI type/start/len、XNU base/top/size。已记录两次 Fastboot 引导，未确认断电冷启动。

| 显示 | 下一步 |
|---|---|
| matched | 已找到唯一数值匹配。即使 queue 为 idle，也不能直接写入。核查固件分配来源、页保留、别名及真实 DMA 映射。 |
| EFI type=7 | 对应普通可分配内存，不能假定固件页仍归 UFS。 |
| missing ADT handoff / invalid snapshot | 检查两张镜像是否匹配，区分字段缺失、空表、格式错误或容量不足。 |
| no descriptor / ambiguous descriptor / list outside scope | 不采用固定地址回退。检查 UEFI 描述符范围、地址域与对齐。 |
| 无画面或非预期异常 | 保存最后画面及 PC/FAR，优先查引导与读取控制器阶段。 |

下一阶段是显式保留可证明归属的 DMA 缓冲区，验证同一缓冲区的 CPU 地址与设备地址。只有这些条件成立，才考虑单槽只读 NOP 和 LUN 读取。当前还未验证根签名、APFS 或用户空间。

## 复核入口

- [独立 UEFI 构建](scripts/build-chenfeng-handoff-uefi.sh) 与 [编译日志](build-logs/chenfeng-handoff/uefi.log)
- [内核构建](scripts/build-chenfeng-handoff-kernel.sh) 与 [封装校验](build-logs/chenfeng-handoff/verification.log)。首次校验器出现语法错误，修复后对同一产物独立重新校验通过。XNU 共享构建目录已更新。
- [成品 FAT、内核、ADT 和信任缓存检查](build-logs/chenfeng-handoff/packed.log)
- [合成内存图联测](chenfeng-handoff/test-map.cpp) 和 [结果](build-logs/chenfeng-handoff/test.log)。使用 GCC ASan/UBSan 编译实际写表和读表函数，未执行真实 ExitBootServices 或设备 MMIO。
