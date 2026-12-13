## 58. 内核侧面包屑 + 两遍构建出镜像（2026-12-10 23:07）

从第 57 节接着做：先定位 `struct Video` 和 `start.s` 真实入口，再把面包屑插进内核，两遍构建（PMGR 审计）后出镜像。

### 58.1 先把两件事钉死

**（1）`struct Video` 的真实定义与偏移**

定义链：`osfmk/pexpert/pexpert/boot.h` → `pexpert/machine/boot.h` → `pexpert/arm64/boot.h`：

```c
struct Boot_Video {
	unsigned long   v_baseAddr;     /* 0x00 */
	unsigned long   v_display;      /* 0x08 */
	unsigned long   v_rowBytes;     /* 0x10 */
	unsigned long   v_width;        /* 0x18 */
	unsigned long   v_height;       /* 0x20 */
	unsigned long   v_depth;        /* 0x28 */
};
typedef struct boot_args {
	uint16_t   Revision;            /* 0x000 */
	uint16_t   Version;             /* 0x002 */
	uint64_t   virtBase;            /* 0x008 */
	uint64_t   physBase;            /* 0x010 */
	uint64_t   memSize;             /* 0x018 */
	uint64_t   topOfKernelData;     /* 0x020 */
	Boot_Video Video;               /* 0x028，48 字节 */
	uint32_t   machineType;         /* 0x058 */
	void      *deviceTreeP;         /* 0x060 */
	uint32_t   deviceTreeLength;    /* 0x068 */
	char       CommandLine[1024];   /* 0x06C */
	uint64_t   bootFlags;           /* 0x470 */
	uint64_t   memSizeActual;
} boot_args;
```

**要点：arm64 上 `unsigned long` 是 8 字节**，所以 `Video` 是 6×u64、共 48 字节，和 i386/老版 XNU 里 6×u32 的 `Video` 完全不同。三处交叉验证一致：

| 验证方式 | 结果 |
|---|---|
| `pexpert/arm64/boot.h` 定义 | 6 × `unsigned long`（8 字节） |
| `DarwinBootPkg/Driver/Entry.S` 里的实际读取 | `[x0,#0x38]`=行字节、`[x0,#0x40]`=宽、`[x0,#0x48]`=高，与上表一致 |
| 生成的 `assym.s` | `BA_BOOT_FLAGS 1136` = 0x470，正好等于「0x028 + 48 + 4 + 4 + 8 + 4 + 1024 对齐」的排布 |

所以内核里取视频参数用：**base `0x028`、rowBytes `0x038`、depth `0x050`**。

**（2）`start.s` 的真实入口**

```
_start                 = 0xFFFFFFF007424488   140006f5  b start_first_cpu
start_first_cpu        = 0xFFFFFFF00742605C   冷启动初始化例程（真正干活的）
LowResetVectorBase     = 0xFFFFFFF007424000   与 _start 同一个 4K 页
LowExceptionVectorBase = 0xFFFFFFF007425000
```

`_start` 只有一条 4 字节的 `b start_first_cpu`；`reset_vector` 在 0x…7424400，之后约 2.9 KB 全是 0 填充（iBoot 用 `_start & ~0xfff` 算复位向量页，所以 `_start` 必须留在 `LowResetVectorBase` 那一页里）。

### 58.2 面包屑最终放在 `start_first_cpu` 开头，不是 `_start`

第一版按 57.4 直接插在 `LEXT(_start)` 后面。两遍构建都成功，但 **payload 打包失败**：

```
0xfffffff007424488 holds 0xaa0003e9, expected 0x140006f5: not the kernel these probes are for
```

原因在 payload 步骤的 `scripts/patch-xnu-entry-probe.py`，它要求：

1. 入口第一条指令必须是 `b start_first_cpu`（它把蓝色进度条挂在入口上，改成跳去自己的 cave）；
2. `_start` 之后那段 0 填充必须是空的，因为 stage1/2/3/4 的小代码洞（cave）就放在 `entry+0x78 / 0xD8 / 0x138 / 0x198`，panic 屏也在同一段填充里。

我们的面包屑同时踩了这两条。

最终方案：`_start` 保持原样不碰，面包屑放在 **`start_first_cpu` 的第一条指令**。它仍然是「入口例程的第一件事」，只比入口点晚一条跳转；而入口点本身由 payload 里已有的 stage-1 蓝色带（见 58.4）来证明。

`osfmk/arm64/start.s` 的改动：

```asm
LEXT(start_first_cpu)
	mov	x9, x0			// boot_args, physical
	ldr	x10, [x9, #0x28]	// Video.v_baseAddr
	cbz	x10, 1f
	ldr	x11, [x9, #0x50]	// Video.v_depth
	and	w11, w11, #0xff
	cmp	w11, #32
	b.ne	1f
	ldr	x12, [x9, #0x38]	// Video.v_rowBytes
	cmp	x12, #2048
	b.lo	1f
	mov	x13, #64		// 从第 64 行开始（品红块下面）
	mov	x14, #64		// 64 行
	movz	w15, #0xff00		// 0x0000FF00，一像素
2:	madd	x16, x13, x12, x10	// 行地址
	mov	x17, #256		// 256 × 8 字节 = 512 像素
3:	stp	w15, w15, [x16], #8
	subs	x17, x17, #1
	b.ne	3b
	add	x13, x13, #1
	subs	x14, x14, #1
	b.ne	2b
1:
```

执行到这段时：**MMU 关、I/D cache 关**（`DarwinEnter` 清了 `SCTLR_EL1.M/C/I`）、**DAIF 全屏蔽**、`x0` = boot_args 物理地址、**还没设栈**。所以只写物理帧缓冲，不碰栈、不动 `x0`（后面 `mov x20, x0` 还要用它）。

反汇编核对（`llvm-objdump`，built object 与 prelinked 内核逐字节一致）：

```
fffffff007424488 <__start>:
fffffff007424488: 140006f5   b   0xfffffff00742605c <_start_first_cpu>
fffffff00742605c <_start_first_cpu>:
fffffff00742605c: aa0003e9   mov x9, x0
fffffff007426060: f940152a   ldr x10, [x9, #0x28]
...
fffffff0074260b0: d510109f   msr OSLAR_EL1, xzr      ← 原来的第一条
```

改动固化成补丁：`~/UniXNU/patches/xnu/zzzz-chenfeng-kcrumb.patch`（40 行，单 hunk；在已应用的树上 `git apply --reverse --check` 通过，所以下次构建会跳过它）。

payload 里也核对过：`payload.img` 中面包屑字节序列只出现 1 次（文件偏移 `0x52305c`），入口字 `0x1400001e` 正确跳向 `entry+0x78` 的 stage-1 cave，两者相对距离 `0x1BD4` 与 `start_first_cpu - _start` 一致。

### 58.3 两遍构建（PMGR 审计）结果

同第 53.2 节的流程：pass1 不设 `CHENFENG_PMGR_FULL`（stub 桥），pass2 设 `CHENFENG_PMGR_FULL=1`（真桥 + 合约审计）。

| 步骤 | 结果 |
|---|---|
| pass1（stub 桥，`--kernelcache out/ipsw/21H461/kernelcache.decompressed`）| rc=0，`kernel.macho` = `841c622bb7dbaa14…` |
| pass2（真 PMGR 桥 + 审计）| rc=0，`kernel.macho` = `c452934a423bc530…` |
| payload（`--trust-cache out/ipad-trust.bundle`）| rc=0，payload 内核 = `6f7cd6bdb3a18066…`（旧版 `cc865e0affe43fbd…`）|
| vendor_boot | rc=0，`out/vendor_boot-chenfeng-ipad-kcrumb.img`，100,663,296 B，`79fa09aeb21f7f35…` |

pass2 里 `build-platform-power.py` 确实重建了真桥（`build/sheng-platform-power/libShengPlatformPower.a` 254,936 B，`build-report.json` 是完整的 340 槽绑定报告），审计通过 —— **这次内核改动没有触发 `Original executable differs`**：被审计的是 prelink 进来、固定在原始 VA 上的 Apple kext 段（`0xFFFFFFF004AAEB40` 等），我们的面包屑只落在 `start_first_cpu` 的代码里，不动那些地址。

### 58.4 屏幕上该看到什么（判读表）

帧缓冲 1236×2750、行字节 4944、32bpp。各面包屑的位置：

| 颜色/形状 | 位置（行，列）| 谁画的 | 含义 |
|---|---|---|---|
| 品红 512×64 | 行 0–63，列 0–511 | `DarwinBreadcrumb`（DarwinBoot）| 交接前一刻到了 |
| **绿 512×64** | **行 64–127，列 0–511** | **本次内核面包屑** | **`start_first_cpu` 开始执行** |
| 蓝，整屏宽、约 172 行高 | 行 ~172 起 | payload 的 stage-1 cave（挂在内核入口）| 内核入口第一条指令执行并跳到 `start_first_cpu` |
| 品红，整屏宽、约 172 行高 | 行 ~344 起 | stage-2 cave（挂在 MMU 打开处）| 已过 `msr SCTLR_EL1` |

**别把两种蓝搞混**：UniXNU 菜单自己的蓝色竖条是窄的、上面有白字（"chenfeng first boot: U…"）；stage-1 的蓝是**整屏宽、无字**的带。同理 stage-2 的品红也是整宽带，和 DarwinBoot 那块 512×64 的小品红不是一个东西。

判读：

| 现象 | 结论 |
|---|---|
| 品红 + 绿 | 内核入口和 `start_first_cpu` 都跑到了 → 复位点在更后面；下一步把面包屑往 `arm_init` / bootstrap 页表建立处挪 |
| 品红 + 绿 + 蓝 | 同上；若只有蓝没有绿，说明 `start_first_cpu` 第一条指令就出事 |
| 只有品红（+ 菜单蓝）| 连 `start_first_cpu` 都没进 → 查 `DarwinEnter` 的 `br x1` 落点、`SCTLR`/异常级别 |
| 连品红都没有 | 回退到第 55/56 节的结论（交接之前的问题）|

### 58.5 刷机命令

```bash
fastboot reboot-bootloader
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-kcrumb.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb.img"
```

boot 镜像（UEFI）**不用重做**：内核在 vendor_boot 的 payload 里，`Mu-chenfeng-crumb.img` 从 22:47 起就没变（`e6f811d899b38190…`），第 57 节的「不跳转」对照实验用的就是它。注意不要和 22:47 那个 `vendor_boot-chenfeng-ipad-crumb.img` 混了 —— 那个里的内核还没有面包屑。

### 58.6 两个坑（下次别再踩）

1. **`/tmp` 会随 WSL 发行版重启被清空**。今晚 WSL 被重启过两次，`/tmp/kcrumb*.log` 和备份的 `start.s` 一起没了，改第二版时差点在 `_start` 里重复插入。日志、备份一律放 `E:\新建文件夹 (2)\build-logs\`。
2. **`_start` 之后的 0 填充属于 payload 探针**（stage cave、panic 屏）。任何插在 `_start` 里的代码都会让 payload 打包报 `not the kernel these probes are for`。要动内核入口，先看 `scripts/patch-xnu-entry-probe.py` 的 `ENTRY_VA` / `CAVES` / `PANIC_CAVE_END`。

### 58.7 复现脚本

| 脚本 | 作用 |
|---|---|
| `scripts/crumb-kernel-edit2.sh` | 把面包屑插到 `start_first_cpu`（已执行）|
| `scripts/crumb-kernel-build2.sh` | 两遍构建 + payload + vendor_boot |
| `scripts/crumb-verify.sh` / `crumb-verify2.sh` | 反汇编入口、确认面包屑进了 prelinked 内核和 `payload.img` |
| `scripts/crumb-save-patch2.sh` | 把改动固化成 `patches/xnu/zzzz-chenfeng-kcrumb.patch` |
