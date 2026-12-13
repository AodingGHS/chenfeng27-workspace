## 69. 死点在 `ml_parse_cpu_topology()` 内部：先摘掉「值」这个变量（2026-12-11 00:51）

### 69.1 确认

`pre-ml` 探针（`--reset-before`，在 `ml_parse_cpu_topology` 调用点复位、不调用它）真机结果：色块出现后 **1–2 秒内复位** → 内核确实走到了这个调用点。结合 s4pe（`PE_init_platform` 返回后 10 秒复位）和 s4ml（`ml_parse_cpu_topology` 返回后不重启）：

> 死点在 `ml_parse_cpu_topology()` **函数内部**，且与 62 节新加的 CPU 属性直接相关（旧 ADT 能过、新 ADT 过不去）。

### 69.2 下一步：属性「齐全但值全 0」

AppleARMCPU 的校验器只比**长度**（62 节逆向出来的那张表），不看值；而内核的 `ml_parse_cpu_topology()` 只读值。所以做一个对照：

- 9 个属性全部保留、长度不变（AppleARMCPU 仍应通过）；
- 但值全部置 0：`cluster-type` 改成 4 字节的 0（= `CLUSTER_TYPE_SMP`）、`l2-cache-id/l3-cache-id/l2-cache-size/l3-cache-size/l2-access-penalty` 全 0；
- `reg` / `cpu-id` / `max_cpus` 保持原样（`reg` 是 affinity，`cpu-id` 要唯一）。

产物：`out/vendor_boot-chenfeng-ipad-zeros.img`，`8c093dc1bbc2649a…`（配 10 秒复位探针：`--reset-after _ml_parse_cpu_topology`）。

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-zeros.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 彩条约 **10 秒后**重启 | `ml_parse_cpu_topology` 返回了 → **是「值」搞坏的**（最可能是 `cluster-type` 变成 E/P 改变了簇拓扑）→ 保留 0 值或只把 cluster-type 留 0，其余再逐个加回 |
| 只有彩条、不重启 | 是「属性存在」这件事本身触发的 → 下一个对照：先去掉 `/cpus` 上的 `max_cpus`（唯一不在 CPU 节点上的那个）|
