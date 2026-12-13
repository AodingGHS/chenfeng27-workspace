## 63. 第三次真机结果：CPU 校验过了，MMU 之后没字（2026-12-10 23:48）

### 63.1 照片

- 图 1：UniXNU 菜单 + DarwinBoot 日志（`inputs validated; exiting boot services`）——交接前的正常画面
- 图 2：色带，从右往左读是
  - 品红（DarwinBoot 的 512×64，行 0–63）
  - 绿 A（行 64–127）
  - 黄 B（行 128–191）
  - 红 C（行 192–255）
  - 蓝（整屏宽，payload stage-1 cave，行 ~172–344）
  - **品红（整屏宽，payload stage-2 cave，行 ~344–516）** ← 这次新出现的
- **没有任何 panic 文字**

### 63.2 判读

1. **stage-2 品红带出现 = 执行到了 `msr SCTLR_EL1, x0` 那一刻**（stage-2 cave 就挂在那条指令上，先画带子再执行 msr 并跳回）。上一版（pool34）没有这条带子。
2. **没有 `AppleARMCPU` 的 panic 文字** → 62 节补齐的 CPU 属性**起作用了**，CPU 配置校验这一关过了。
3. 于是现在的状态是「MMU 开了、CPU 校验过了、屏上只有色块、没有文字」。两种可能：
   - 内核还在往下跑，只是还没有任何控制台输出（我们的探针 panic 屏只在 panic 时画字）；
   - 内核在「panic 屏画不出来」的窗口里挂了 —— 探针的渲染器要读 `vinfo.v_baseaddr`，而 `vinfo` 是 `pe_init` 之后才有效的；如果死在 MMU 打开后、`pe_init` 之前（比如从 `common_start` `ret` 到 `arm_init` 的那一步、或者 `arm_init` 早期），panic 渲染器拿到的基址是 0，写 0 再触发一次异常 → 屏幕就只剩旧色块、一个字也不出。

这两种情况在照片上完全一样，所以下一步要用**能观察到的信号**（SMC 复位）来夹这一段。

### 63.3 顺手发现：panic 屏和 stage-3 复位探针不能同时用

想直接做「MMU 打开 10 秒后 SMC 复位」的存活探针（`board.toml` 的 `entry_probe_reset_delay`），payload 打包失败：

```
panic screen is 0x9fd bytes at 0xfffffff007434620, the padding ends at 0xfffffff007434ff0
```

原因：探针的代码洞按 `ENTRY_VA + 0x78/0xD8/0x138/0x198` 依次排，panic 屏紧跟在最后一个被用到的洞后面（`+0x60`）。不用复位探针时 panic 洞在 `ENTRY+0x198`，可用 0x9D0 字节，panic 屏 0x9FD 刚好挤得下（差 0x2D）；一开 stage-3，panic 洞挪到 `ENTRY+0x1F8`，可用只剩 0x970 → 差 0x8D，装不下。

**结论**：做复位探针的那几版要把 `panic_screen` 关掉；做 panic 文字的那几版不要开 stage-3。

### 63.4 下一步（待确认后执行）

先用复位探针回答「MMU 之后还活着吗、活到哪」：

1. `[payload]` 里 `panic_screen = false`、`entry_probe_reset_delay = 10` → MMU 打开 10 秒后 SMC 复位。
   - 设备 10 秒后自己回到 ABL 菜单 = 过了 MMU 那一瞬，后面才死；
   - 一直停着 = 就在 `msr SCTLR_EL1` 之后几步内没了（那时 `vinfo` 还没起来，所以也没字）。
2. 如果第 1 步证明「过了 MMU」，再用 `entry_probe_reset_after = <符号>`（默认在 `_arm_init` 里找调用点）把复位点往 `arm_init` 里推，一格一格夹到具体函数。

**待用户确认**：设备现在是「一直停在彩条」还是「过几秒自动回 ABL」？中间有没有一闪而过的文字？
