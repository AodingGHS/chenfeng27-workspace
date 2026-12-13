## 64. 自动重启 + stage-4 探针（2026-12-10 23:53）

### 64.1 用户反馈：自动重启了

刷 `rst10`（stage-3：MMU 打开 10 秒后 SMC 复位）后设备自己重启了。**关键是时间**：

- 彩条出现后**约 10 秒**才重启 → 就是 stage-3 探针打的复位，说明 **MMU 之后至少还活了 10 秒**，死点在更后面；
- 彩条出现后**几乎立刻**重启 → 不是探针，是真正的 fault 触发了 SoC 复位，死点就在 `msr SCTLR_EL1` 之后几步。

两种情况的后续动作完全不同，所以这一步必须看时间（或看它是不是每次都稳定 10 秒）。

### 64.2 已备好 stage-4：`PE_init_platform` 之后复位

`PE_init_platform` 是 `arm_init()` 里第 372 行的调用 —— 平台专家起步（`vinfo`/video console 就是在这附近才有）。用它当分界：

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-s4pe.img"   # 57009801…
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb.img"
```

构造：`panic_screen = false`（必须，否则 panic 屏和代码洞抢 0x60 字节装不下）、`entry_probe_reset_after = "_PE_init_platform"`、`entry_probe_reset_in = "_arm_init"`、`entry_probe_reset_delay = 10`。

**判读**：

| 现象 | 结论 |
|---|---|
| 彩条约 10 秒后重启 | 内核**走到了 `PE_init_platform` 并返回** → 平台专家起来了，死点在它之后（IOKit/bsd_init 方向）|
| 不重启 / 立刻重启 | 没到 `PE_init_platform`，死在 `arm_init` 的前半段（`arm_slide_rebase_and_sign_image`、`pmap_clear_user_ttb`、`cpu_init` 这些）|

### 64.3 探针用法备忘（今晚踩的两次坑）

1. `entry_probe_reset_after` 的符号名要带下划线（`_PE_init_platform`），因为它和 `llvm-nm` 的输出直接比对；写成 `PE_init_platform` 会报 `has 0 call(s) … not 1`。
2. `--reset-after` 找的是**函数体内的 `bl` 指令**；如果目标被内联或通过函数指针调用，就找不到，得换一个同层的符号（`cpu_init`、`serial_init`、`pmap_clear_user_ttb` 都是候选）。
