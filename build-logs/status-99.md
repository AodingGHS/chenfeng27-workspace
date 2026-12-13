## 99. UFS 诊断版：`native-ufs-probe=10`（2026-12-11 03:29）

### 99.1 驱动自带的诊断开关

`NativeUfs::start()` 里按 `native-ufs-probe` 的值分派，其中 **`native-ufs-probe=10`** 是「只读检查」：

1. `hostBringUp()` 上控制器（映射寄存器、读 CAP、建请求队列…）；
2. `findRootLayout()` 读 **userdata 分区 GPT**；
3. 读 userdata 首块（检查 ext4 magic 和 manifest）；
4. **`panic(...)` 打印结果**：
   ```
   NATIVE_UFS root check
   userdata first=… last=…
   block0 magic … ext4magic=… ext4blocks=…
   manifest status=… windows=…
   ```

这是最适合当前阶段的探针：**能直接把「控制器能不能用、LUN 0 上有什么」打到屏上**。

### 99.2 需要的两处改动

- 驱动的 provider 判断原本只接受 `IOPlatformExpertDevice`；我们 ADT 的 `arm-io/ufshc` 给的是 `IOPlatformDevice` → 已在本地方案里放开（接受两者）；
- 启动参数加 `native-ufs-probe=10`（+ `cpus=1`）。

### 99.3 产物

| 文件 | sha256 | 说明 |
|---|---|---|
| `out/vendor_boot-chenfeng-ipad-ufsprobe10.img` | `cd09928e8b6fd5c3…` | 内核对 `a8922c71d95875f1…`，带 probe=10 |
| `out/vendor_boot-chenfeng-ipad-ufs4.img` | `de89b35dcc0e77e6…` | 干净版（驱动匹配但不动控制器）|

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-ufsprobe10.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

### 99.4 判读

| 现象 | 含义 / 下一步 |
|---|---|
| `NATIVE_UFS root check` + userdata/GPT 数值 | **控制器和存储都能读了**：UFS 移植跨过最大的一道坎，下一步接根卷验证（17.7.11 的签名策略）|
| `NATIVE_UFS root check: bring-up failed: …` | 控制器初始化卡在某步，按 `why` 文案继续（时钟/PHY/SMMU）|
| `NATIVE_UFS root check: <why>`（findRootLayout 失败）| 控制器通了但 GPT 解析不对，查 LUN/分区布局 |
| 仍是彩条 / 别的 panic | 驱动没被实例化（personality/匹配问题），回看 KernelConfigTables 与 ADT 的 `ufshc` 节点 |
