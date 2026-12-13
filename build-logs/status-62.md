## 62. 把 AppleARMCPU 的校验逆向出来了：它要哪些属性、多长（2026-12-10 23:45）

### 62.1 第二次真机结果：还是同一条 panic

第 61 节那版（`adtmin`，把 CPU 节点改成 QEMU 那种最小形状）刷上去后，panic **一模一样**：

```
"CPU configuration in device tree is invalid" @AppleARMCPU.cpp:111
```

说明 AppleARMCPU 不是「看到 Apple 拓扑键才校验」，而是**无条件校验**。最小形状反而更糟（连 `cpu-id` 都去掉了）。

### 62.2 逆向：`_validateConfiguration()` 的检查清单

两条弯路之后换了个稳妥办法 —— 直接从 iPad 的 kernelcache 里把校验代码读出来：

1. 在 `out/ipsw/21H461/kernelcache.decompressed` 里找到 panic 格式串，定位到 `__PRELINK_TEXT` 里的字符串表（`0xFFFFFFF005289xxx`）；
2. 字符串表里紧挨着的有 `bool AppleARMCPU::_validateConfiguration()`、9 个属性名、以及一串 `*** Invalid cpus/%s property length: %d` 之类的错误串；
3. 写 ADRP+ADD 扫描器找引用点（注意：ADRP 的掩码不能把 Rd 的 5 位掩进去，否则只有 `adrp x0` 能匹配 —— 这个 bug 让前一轮扫描白跑）；
4. `llvm-objdump` 对 MH_FILESET 的 kernelcache 出不了指令，改用 `llvm-mc --disassemble` 直接反汇编字节，再按自己的地址表对位。

结论（每条都对应代码里的一次 `getLength()` + `cmp w0, #N`）：

| 属性（每个 cpu 节点）| 要求 |
|---|---|
| `reg` | 4 字节 |
| `reg-private` | **8 字节** |
| `l2-access-penalty` | 4 字节 |
| `cluster-type` | ≥1 字节，首字节 `'E'`(0x45) 或 `'P'`(0x50) |
| `l2-cache-id` | 4 字节 |
| `l3-cache-id` | 4 字节 |
| `l2-cache-size` | 4 字节 |
| `l3-cache-size` | 4 字节 |
| `no-aic-ipi-required` | 存在即可 |
| `cpu-id` | 4 字节（缺失时回退到 `reg`，也要 4 字节）|
| `interrupts` | **可选**，缺失时整段跳过 |

另外 `/cpus` 节点上必须有：

| 属性 | 要求 |
|---|---|
| `max_cpus` | 4 字节、非 0，且 ≥ 实际 CPU 个数 |

任何一条不满足，先打 `*** Invalid cpus/<name> property length`，最后统一 panic 成 `"CPU configuration in device tree is invalid" @AppleARMCPU.cpp:111`。这解释了为什么之前那套「Apple 风味」属性仍然过不了：**少了 5 个属性，而且 `reg-private` 长度不对**。

### 62.3 改动（只动 ADT）

`~/UniXNU-chenfeng/scripts/make-chenfeng-adt.py`：

- `/cpus` 加 `max_cpus = <8>`（4 字节）
- 每个 cpu 节点按上表补齐：`reg-private`(8) / `l2-access-penalty`(4) / `cluster-type`(1 字节) / `l2-cache-size`(4) / `l3-cache-size`(4) / `no-aic-ipi-required`(4) / `cpu-id`(4)，原有的 `reg` / `l2-cache-id` / `l3-cache-id` 保持 4 字节
- 值按 SM8635 填：`cluster-type` 按 `a520='E'`、`a720/x4='P'`；`l2-cache-id = 簇号(reg>>8)`；`l2-cache-size = 2 MiB`；`l2-access-penalty = 0x1e`；`no-aic-ipi-required = 1`；`l3-cache-* = 0`
- `interrupts` 不填（校验器会跳过）

用自写的 ADT 解析器核对过长度：`max_cpus` len=4 值 8；`reg-private` len=8；`cluster-type` len=1（cpu0='E'、cpu7='P'）；其余都是 4。

### 62.4 产物与刷机

| 文件 | sha256 |
|---|---|
| `out/vendor_boot-chenfeng-ipad-cpufull.img` | `df7435027aad1bac…` |
| payload 内核（不变）| `a6896d3e95001507…` |
| ADT | 20,952 字节 |

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-cpufull.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb.img"
```

### 62.5 判读

| 现象 | 结论 / 下一步 |
|---|---|
| 过了，换成新 panic / 新停止点 | 这一关清了，按新文案继续 |
| 还是这条 panic | 剩下的可疑项：`max_cpus` 也许该放在别的节点（根节点/arm-io），或者校验器还要求 `interrupts` —— 下一轮把这两个都试上 |
| 出现和 cache/PMGR 相关的新 panic | 属于「校验过了、开始真正管 CPU」的正常进展 |

### 62.6 方法备忘

- **不要再用「看起来像 Apple」的猜测去喂 Apple 的校验器**：这次两轮 flash 都是猜的，最后一小时的方法（字符串表 → 引用点 → `llvm-mc` 反汇编）才给出确定答案。
- `llvm-objdump` 不认 MH_FILESET 的 kernelcache；`llvm-mc --disassemble -triple=aarch64` 可以，配合自建地址表即可当反汇编器用。
- ADRP 的匹配掩码只能是 `0x9F000000 == 0x90000000`，把 `Rd` 一起掩进去会漏掉 31/32 的情况。
