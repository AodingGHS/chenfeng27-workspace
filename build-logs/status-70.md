## 70. 「值全 0」的 ADT 能过 `ml_parse_cpu_topology`；再验证 AppleARMCPU（2026-12-11 00:53）

### 70.1 结论

`zeros` 版（9 个属性齐全、长度不变、值全部 0，`cluster-type` 用 4 字节 0）配上「`ml_parse_cpu_topology` 返回后 10 秒复位」的探针 → **彩条约 10 秒后重启**，说明：

> `ml_parse_cpu_topology()` **正常返回**了。之前卡死是**值**的问题，不是属性存在本身。

我们填的那组值里，和旧 ADT 相比变了四处：`cluster-type`（`'E'/'P'` 且长度 1 → 0 且长度 4）、`l2-cache-id`（簇号 → 0）、`l2-cache-size`（2 MiB → 0）、`l2-access-penalty`（0x1e → 0）。具体是哪一个还没定，但先用「零值」把内核走通。

⚠️ 注意：这一版探针在 `arm_init` 里就复位了，**还没走到 AppleARMCPU**（那是 kext 世界，晚得多）。所以「零值能不能过 AppleARMCPU」尚未验证。

### 70.2 这一版：零值 + panic 屏，让它继续跑

去掉复位探针、打开 panic 屏：

- 产物：`out/vendor_boot-chenfeng-ipad-zeros2.img`，`8a99ed79c1eb3a73…`
- 配 boot 镜像 `out/Mu-chenfeng-crumb2.img`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-zeros2.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 没有 panic 文字、色块停住或继续 | 零值过了 AppleARMCPU → 死点已推进到 kext 世界之后，继续看新停止点 |
| 又出现 `"CPU configuration in device tree is invalid" @AppleARMCPU.cpp:111` | AppleARMCPU 还要求某些值（很可能是 `cluster-type` 的 'E'/'P' 或非零的 `l2-cache-id/size`）→ 需要一组既让内核过、又让 AppleARMCPU 过的值；按属性逐个加回 |
| 出现别的 panic 文案 | 那条文案就是下一个线索 |
