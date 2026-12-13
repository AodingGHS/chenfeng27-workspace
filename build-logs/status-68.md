## 68. 放弃 fastboot 往返，回到内核：用「调用点前复位」切分窗口（2026-12-11 00:49）

### 68.1 fastboot 那条线结论

`misc` 的 BCB 已经完全按 A/B 规范写好（`slot_suffix = _a`、偏移 0 / 4096 / 6144 三处 `bootonce-bootloader`、回读全部 `[Success]`），复位后仍然回 ABL 菜单 → **这个 ABL 不认 `bootonce-bootloader`**。按用户意见先搁置（不再浪费闪机次数），把 misc 相关代码从 DarwinBoot 里**全部移除**，boot 镜像回到「品红面包屑 + 正常跳转」的干净状态。

产物：`out/Mu-chenfeng-crumb2.img`，`26b8576f2a2138dc…`（1,155,072 B）。

（`misc` 里现在留着 `slot_suffix = _a` 和那几条命令，ABL 会在启动时自行清掉/忽略，不影响后续。）

### 68.2 回到死点：`PE_init_platform` 之后、`ml_parse_cpu_topology` 之前

已知：
- s4pe：**复位点在 `bl _PE_init_platform` 返回之后** → 10 秒重启，说明 `PE_init_platform` 正常返回；
- s4ml：**复位点在 `bl _ml_parse_cpu_topology` 返回之后** → 不重启，说明死在这之前或里面。

这一版用探针的 `--reset-before`（**在调用点复位、不真正调用**）把窗口一刀切开：

```
entry_probe_reset_after = "_ml_parse_cpu_topology"
entry_probe_reset_before = true
```

产物：`out/vendor_boot-chenfeng-ipad-pre-ml.img`，`32c2606865b8ecde…`。

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-ml.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 |
|---|---|
| 色块出现后**几乎立刻**复位（1–2 秒内，不是 10 秒）| 走到了 `ml_parse_cpu_topology` 的**调用点** → 死点在**函数内部** → 就是 62 节那批 CPU 属性（下一步按属性二分：先把 `cluster-type` 改回 4 字节试）|
| 只有色块、**一直不重启** | 死在**调用点之前**：`boot_progress_init` / `wfe_timeout_configure` / `wfe_timeout_init` / DEBUG 的 `/chosen` 块 / `PAGE_SHIFT` 这一段 → 下一步用 `entry_probe_reset_after = "_wfe_timeout_init"` 再切 |
