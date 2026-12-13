## 101. 换成正确的 SM8550 版 UFS 驱动（2026-12-11 03:34）

### 101.1 发现：之前用的是 odin（SM8350）驱动

`~/chenfeng-local/drivers/NativeUfs/GccUfs.h` 开头自己写着：

> odin (SM8350) GCC registers used by UFS, substituted from the SM8550 transcription this file replaces.

对照真机 DT 即可看出不匹配：

| 项 | odin（SM8350）| sheng（SM8550）| chenfeng 真机 DT |
|---|---|---|---|
| UFS host | `0x1d84000` | `0x1d84000` | `1d84000 3000` ✓ |
| UFS PHY | `0x1d87000` | `0x1d80000` | `1d80000 2000` ✓（odin 的不对）|
| GCC AXI enable | `0x77010` | `0x77018` | — |
| GCC AHB enable | `0x77018` | `0x77024` | — |
| GDSCR | `0x77004` | `0x77004` | — |

### 101.2 解决：从 GitHub 拉 pin 住的 SM8550 驱动

- 网络可用（构建用的代理），`git ls-remote` 确认 `github.com/UniXNU/ShengUfs` 的 HEAD 正是 `components.toml` pin 的 **`8f7ea0f20ede…`**；
- 克隆到 `~/chenfeng-local/drivers/ShengUfs-src`，再复制成构建期望的目录名 `~/chenfeng-local/drivers/NativeUfs/`（odin 版备份在 `/tmp/NativeUfs-odin`）；
- 两处适配：
  1. compatible 匹配追加 `qcom,ufshc`（真机 DT 是通用名）；
  2. provider 判断追加 `IOPlatformDevice`（ADT 的 `arm-io/ufshc` 给的是这种）。

### 101.3 产物

| 文件 | sha256 |
|---|---|
| 内核 | `0c0b63968ebc8a045e898ef1…`（`NativeUfs` 字符串 199 处）|
| `out/vendor_boot-chenfeng-ipad-ufsprobe10.img` | `38789feb8661e7bea03c0f1a…`（`native-ufs-probe=10`）|

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-ufsprobe10.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

这次驱动用的是**与真机一致的 SM8550 常量**（GCC 门控、HC/PHY 基址），probe=10 的结果才有意义：

| 现象 | 含义 |
|---|---|
| `NATIVE_UFS root check` + userdata/GPT 数值 | 控制器 + 存储可读，UFS 主路径打通 |
| `bring-up failed: …` | 按 `why` 定位（时钟门/PHY/SMMU）|
| `no valid root manifest in userdata` | 控制器正常，但设备 userdata 里没有我们的根 manifest（预期；见 §100.3）|
