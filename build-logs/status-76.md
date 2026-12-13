## 76. IPI 桩之后「不 panic 但停住」→ 定位停在哪（2026-12-11 01:35）

### 76.1 现象

`noipi` 版（单核 IPI 直接返回）实机：**没有 panic，但屏幕停在彩条**。

两种可能：

1. 某个调用者**依赖 IPI 推进**（例如等待别的 CPU 响应/唤醒），桩返回后它就一直等；
2. 或者根本不是 IPI 的问题，而是再往后某处（kext 匹配、root device）等死了 —— 反正没有 panic 就没有文案。

### 76.2 用探针切一刀：`bsd_init` 之前复位

`bsd_init()` 在 `kernel_bootstrap_thread()` 里被调用（`osfmk/kern/startup.c:818`）。用 `--reset-before` 在调用点复位：

```
entry_probe_reset_after = "_bsd_init"
entry_probe_reset_in    = "_kernel_bootstrap_thread"
entry_probe_reset_before = true
```

（第一次写成 `--in _kernel_bootstrap` 时 patch 报 `0 call(s)` —— 因为调用点在 `_kernel_bootstrap_thread` 里，已修正。）

产物：`out/vendor_boot-chenfeng-ipad-pre-bsd.img`，`23401156cfb12b06…`（零值 ADT + `cpus=1` + 复位探针）。

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pre-bsd.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 彩条后**很快**复位（1–3 秒）| 走到了 `bsd_init` → 停住发生在 bsd_init 内部（root device / APFS / launchd 那一层），IPI 不是拦路石 |
| 一直停在彩条、不复位 | 停住发生在 `bsd_init` **之前**（kext 匹配 / IOKit 启动阶段）→ 下一步把复位点往前挪：`PE_lockdown_iokit`、`PE_init_iokit`、`load_static_trust_cache` 逐个切 |
