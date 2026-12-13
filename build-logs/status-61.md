## 61. 进 kext 世界了：停在 AppleARMCPU 的 CPU 配置校验（2026-12-10 23:3x，用户拍照）

### 61.1 照片内容

屏上（旋转 90°）：

- 品红（DarwinBoot）+ **绿 A + 黄 B + 红 C** + 整屏宽的蓝带（stage-1 cave）
- **白格 D 没有出现** → bootstrap 页表池没有再耗尽
- 出现了真正的 **panic 文本屏**（payload 的 `--panic-screen` 探针生效）：

```
"CPU configuration in device tree is invalid" @AppleARMCPU.cpp:111
TCR=0x0000000022a51a251
SCTLR=0x000000003454593d
Pages=0x000000001f422f
Free=0x0000000001f30b2c
```

（`SCTLR` 的 bit0 = 1，MMU 已经打开；`TCR` 已经有值。）

### 61.2 判读

1. **60 节的判断和修改是对的**：绿/黄/红三格都在 → 栈、bootstrap 页表、TCR/TTBR/MAIR 全部走完，`msr SCTLR_EL1` 已执行，内核开始跑 C 代码。
2. 现在停在 **`AppleARMCPU.cpp:111`** —— 这正是第 53.4 节预测的「iPad 实验线的第一个 kext 世界卡点」，如期而至。
3. 这条 panic 来自 prelink 进来的 Apple 二进制 `com.apple.driver.AppleARMPlatform`（`AppleARMCPU.cpp` 编在里面；`kernel.json` 的 extents 里这条字符串属于该模块的 `__TEXT`）。
4. 也就是说：**页表、MMU、`arm_init`、IOKit 启动、kext 加载都过了**，现在是 Apple 的 CPU 驱动在检查我们合成 ADT 里的 CPU 节点。

### 61.3 为什么 chenfeng ADT 过不了

`make-chenfeng-adt.py` 之前按「Apple 风味」给每个 CPU 节点写了一套拓扑键：

```
cpu-id, cluster-id, cluster-type, die-cluster-id, cluster-core-id, l2-cache-id, l3-cache-id
```

但值是 SM8635 的（8 核全在 `cluster-id = 0`，`l2-cache-id = index`，`reg` = affinity `0,0x100,…,0x700`）。AppleARMCPU 会拿 `reg` 里的簇号去和 `cluster-id`/`l2-cache-id` 交叉校验，对不上就 panic。

对照证据：QEMU 的 armvirt ADT 里 CPU 节点**没有**这些键（只有 `state`/`reg`/`device_type`/`compatible`/`timebase-frequency`），同一个 kext 在 QEMU 里就不校验、能过 —— 这也是第 40.2 节的旧经验。

### 61.4 改动（只动 ADT，不动内核）

`~/UniXNU-chenfeng/scripts/make-chenfeng-adt.py` 的 `cpu_nodes()` 改成 QEMU 形状（去掉上面 7 个 Apple 拓扑键，保留 `state`/`reg`/`device_type`/`compatible`/`timebase-frequency`）。

安全性：内核自己的拓扑解析 `ml_parse_cpu_topology()`（`machine_routines.c:1135`）对这些键都带兜底 —— `ml_readprop(child, "cluster-core-id", MPIDR_CPU_ID(cpu->phys_id))` 之类，缺键时按 affinity 推。

产物（内核没变，只是 payload 的 ADT 变了）：

| 文件 | sha256 |
|---|---|
| `out/vendor_boot-chenfeng-ipad-adtmin.img` | `a28a9613491cdc0b…` |
| payload 内核（不变）| `a6896d3e95001507…` |
| ADT | 17,040 字节，`cpu-id`/`cluster-id` 等键数量 = 0（`dtc` 核对）|

### 61.5 刷机与判读

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-adtmin.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 还是这条 `AppleARMCPU.cpp:111` | 说明 AppleARMCPU 是按 `device_type = cpu`（而不是 Apple 拓扑键）匹配的，那就必须给一套**自洽的** Apple 拓扑（例如 `cluster-id = reg >> 8`、`l2-cache-id = cluster-id`、`cluster-core-id = 0`），或者直接 patch 掉这条 panic 调用点 |
| 换成新的 panic / 停止点 | 说明这一关过了，按第 58/59 节的办法继续往前夹（新 panic 的文案就是最好的线索）|
| 白格 D 出现 | 页表池又不够（不太可能，34 页对 20 页）|
