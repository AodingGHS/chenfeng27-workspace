# P0-6C 逐卷配置诊断 · 60603

2026-12-14。离线完成，未操作手机。真机另行授权。输出为 out/Mu-chenfeng-p06c-volumes.img，1,159,168 B，SHA-256 为 a87766e458a1c28f4e5d34161a9ae05947600128988eaff78c3ab6766b5e5d5a。

## 证据与结论

60602 的照片显示 G k=1、剩余 117 秒、首块和 Block IO 成功、vols=6 boot、builtin。k=1 说明清掉过一个键，不能据此判定 diag3–5 的历史原因。照片中的十进制 9223372036854775811 对应 0x8000000000000003（EFI_UNSUPPORTED）。Config.c 的 TryVolume 在 ReadStatus 为零时才保存读取错误，Self 先试，随后才枚举 SFS。该码可能仅来自 Self。旧页无法证明六个卷中缺失目标，也无法判定 FAT 驱动拒绝挂载。首张图中的早期日志未阻止后续进入应用。

## 变更

在独立 p06c.work 副本构建。source.diff 仅涉及 UniXNULib。Config.c 在原始读取前后打开及关闭应用内记录窗口，Volume.c 标注原调用阶段，保留 GetInfo 被上层转换前的返回码。原有枚举、退出条件、读取次数与连接流程不变。每次尝试额外查询该句柄的现有设备路径。DiagRender.c 仅对本地副本赋应用编号 60603，正常 20 行覆盖中段，缺协议时沿用短 NO TRACE 页。Ui.c 未改。驱动仍为 60602，跨模块 ABI 未改。未改内核、vendor_boot、原镜像。

## 拍照判读

拍完整页面，尤其 BUILD、ENUM 至 V+、BLOCK IO、SCAN、SELECT、TOML、CONFIG SRC。vol-test.log 前 20 行为模拟排版，具体卷号与错误均为人工注入，实际 BUILD 行还会追加 G/T 和 k。

- ENUM 为原 LocateHandleBuffer 的十六进制状态与返回数量，失败时 count 置零。SCAN 是实际扫描次数。Self 独立，V1–V6 按原顺序。星号表示与前面保留的句柄重复，仍执行读取。短横线表示未执行。超过六次时显示 OVERFLOW，V+ 只保留最后一次，无法回溯中间被覆盖的详情。SELECT 为原 TryVolume 返回真的卷，Self=0 表示启动句柄。
- R 表示首节点为 UniXNURamDiskDxe.c 第 53–56 行定义的硬件厂商节点且直接结束，C 表示相同前缀后还有节点，? 表示无法归属。RAM=seen 汇总所有尝试的 R/C。RAM=? 时只说明已尝试的路径没有匹配，下一步需在驱动安装 Block IO 时明确记录目标句柄，在应用中核对该句柄的 DiskIo、SFS 及子句柄关系。
- FAIL 后是失败阶段与完整 64 位十六进制值。NULL 为空句柄，SFS 获取协议，ROOT 打开卷，OPEN 打开配置路径，SIZE 和 INFO 是两次 GetInfo，POOL 和 DATA 是内存分配，DIR 是目录检查，READ 是读取。分配失败用 OUT_OF_RESOURCES 表示，目录检查用原函数返回码。OK 显示实际字节数。
- 若 R/C 行 OPEN 失败，优先核对实机卷目录和配置路径。ROOT 失败先查打开卷状态。READ 失败先查文件读取路径。读取成功后看 TOML 和 APPLY。APPLY 取自 ApplyRoot 返回时 Config->Error 是否非空，不能证明加载器可用。CONFIG SRC 是最终配置来源。

## 验证及复跑

在项目根目录 WSL 依次执行以下命令。依赖原 p06a1.work、原 Mu 虚拟环境和 p0-6a、p0-6a1 测试工具。build.sh 仅在暂存目录不存在时复制基线，已有输出不会被覆盖，若重建结果不同 cmp 会报错。复跑会刷新本目录日志。

```bash
bash build-logs/p0-6c/build.sh
bash build-logs/p0-6c/verify.sh
bash build-logs/p0-6c/vol-test.sh
(cd build-logs/p0-6c && sha256sum -c SHA256SUMS)
```

build.log 构建成功。verify-image.log 中两个镜像内模块均与各自编译输出 cmp 一致，驱动额外与 60602 提取件 cmp 一致。完整摘要见 SHA256SUMS。页面 26 项、基础格式化 15 项通过，含持续按键、无输入、10 秒保护、120 秒菜单回退。vol-test.sh 提取真实 TryVolume 和 OpenRoot 至 UniXNUReadFile，使用模拟文件系统、路径函数、格式化服务、解析和应用结果，手动驱动各次尝试。通过不同阶段错误、重复句柄、Self 失败后目标成功、解析及语义错误、100 次尝试末卷成功、子路径及未知归属、枚举错误显示测试。开启未定义行为和边界检查。主机测试不覆盖真实固件枚举、字形和时序，60603 尚未上机。
