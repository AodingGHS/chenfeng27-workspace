## 65. `PE_init_platform` 返回了；关于「重启到 fastboot」（2026-12-10 23:58）

### 65.1 s4pe 结果：10 秒重启 = `PE_init_platform` 返回

stage-4 的 cave 是「`bl callee` → 等 10 秒 → SMC 复位」，只要看到 10 秒后重启，就说明 **callee 返回了**。这次是 `_PE_init_platform`，所以：

- `PE_init_platform(FALSE, args)`（`arm_init.c:372`）**正常返回** → 平台专家起步了；
- 也就意味着 `arm_init` 入口那段（`arm_slide_rebase_and_sign_image` 的整份 kernel collection 重定位/签名、`wfe_timeout_init`、`pmap_clear_user_ttb`、`cpu_data_init`）**全部走通**。

死点因此缩到 `PE_init_platform` 之后：`boot_progress_init()` → DEBUG 的 `/chosen` 查找（`SecureDTLookupEntry`）→ `PAGE_SHIFT_CONST` 选择 → `ml_parse_cpu_topology()` → `thread_bootstrap()` → `cpu_bootstrap()` → `rtclock_early_init()` → `kernel_startup_bootstrap()` → … → `machine_startup()`。

### 65.2 下一格：`_ml_parse_cpu_topology`

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-s4ml.img"   # a49f47d8…
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb.img"
```

| 现象 | 结论 |
|---|---|
| 彩条约 10 秒后重启 | 过了 CPU 拓扑解析，死点在它之后（thread/cpu bootstrap、rtclock、kernel_startup_bootstrap 一线）|
| 不重启 | 死在 `PE_init_platform` 与 `ml_parse_cpu_topology` 之间：`boot_progress_init()`、DEBUG 的 `/chosen` 查找、`PAGE_SHIFT_CONST` 选择这一段 |

注意 `ml_parse_cpu_topology()` 正好是**读我们新 ADT 的 CPU 节点**的地方（`machine_routines.c:1135` 一带），62 节那批新属性第一次被内核自己解析，值得盯。

### 65.3 「重启到 fastboot」能不能做

SMC 复位（`0x84000009`）只是 SoC 复位，起来还是 ABL 菜单。`reboot bootloader` 真正做的事是**复位前把 `misc` 分区头部写成 `bootonce-bootloader`**，ABL 启动时读到这个命令就进 fastboot。

我们现在的问题：

- 内核里没有可写的存储（UFS 还没挂根），做不到；
- 但 **DarwinBoot（UEFI）有磁盘访问**（它本来就从 UFS 读 vendor_boot/payload）。在跳内核之前往 `misc` 分区写 32 字节的 bootloader message（`command = "bootonce-bootloader\0"`），之后**任何复位**（探针复位、真实 fault 复位）都会落在 fastboot。

代价：要重建 boot 镜像（UEFI，`stuart` 几分钟），并在 `DarwinBoot.c` 里加一段「找 misc 分区 → 写命令」的代码。风险可控（misc 是 scratch 分区，写错顶多回 ABL 菜单）。

**要不要做**：如果继续一格一格夹下去还要十几次闪机，这个改造值得；如果接下来几格就能定位到具体函数，可以先用 ABL 菜单顶一顶。
