### 58.8 真机结果（2026-12-10 23:1x，用户反馈）：品红 + 绿

刷 `vendor_boot-chenfeng-ipad-kcrumb.img` + `Mu-chenfeng-crumb.img` 后，屏上是**品红块 + 绿块**。

判读：DarwinBoot 的品红在、内核画的绿也在 → **`_start`（`b start_first_cpu`）和 `start_first_cpu` 的第一条指令都执行了**。第 56/57 节留下的「跳转到底成不成功」这个不确定因素到此排除：内核确实被跳进来了，复位点在 `start_first_cpu` 之后。

待确认（下一张照片）：绿块出现之后设备是**复位回 ABL 菜单**还是**停在那儿不动**；以及屏上有没有**整屏宽的蓝带**（payload 的 stage-1 cave，挂在入口）和**整屏宽的品红带**（stage-2，挂在开 MMU 处）。

---

## 59. 阶梯面包屑：入口例程内三点（2026-12-10 23:17）

### 59.1 设计

58 节证明「入口例程开始执行」之后，用同一个宏在 `start_first_cpu` 里放三格色块，一次上机把复位点夹到 0x3xx 字节的范围内：

| 标号 | 地址（链接时）| 屏上（512×64）| 证明什么 |
|---|---|---|---|
| A | `0xFFFFFFF00742605C`（`LEXT(start_first_cpu)`）| 行 64–127，**绿** `0x0000FF00` | 入口例程开始执行（= 58 节那一格）|
| B | `0xFFFFFFF0074262E4`（`Lbootstrap_tables_ready`，`b common_start` 前）| 行 128–191，**黄** `0x00FFFF00` | 栈设好、bootstrap 页表（失效 + V=P/KVA 两套 L1/L2）全部建完 |
| C | `0xFFFFFFF0074263F0`（`common_start` 里 `MOV64 x0, SCTLR_EL1_DEFAULT` 前）| 行 192–255，**红** `0x00FF0000` | TCR/TTBR/MAIR 都设好，马上开 MMU（`msr SCTLR_EL1, x0` 现在在 `0xFFFFFFF007426458`）|

三格都是**同一条宏展开**：

```asm
	.macro CHENFENG_CRUMB args, row, lo, hi
	mov	x9, \args			// boot_args, physical
	ldr	x10, [x9, #0x28]		// Video.v_baseAddr
	cbz	x10, 9f
	ldr	x11, [x9, #0x50]		// Video.v_depth
	and	w11, w11, #0xff
	cmp	w11, #32
	b.ne	9f
	ldr	x12, [x9, #0x38]		// Video.v_rowBytes
	cmp	x12, #2048
	b.lo	9f
	mov	x13, #\row
	mov	x14, #64
	movz	w15, #\lo
	movk	w15, #\hi, lsl #16
8:	madd	x16, x13, x12, x10
	mov	x17, #256			// 512 pixels
7:	stp	w15, w15, [x16], #8
	subs	x17, x17, #1
	b.ne	7b
	add	x13, x13, #1
	subs	x14, x14, #1
	b.ne	8b
9:
	.endm
```

调用点：

```asm
LEXT(start_first_cpu)
	CHENFENG_CRUMB x0, 64, 0xff00, 0x0000		// A: green
...
	CHENFENG_CRUMB x20, 128, 0xff00, 0x00ff		// B: yellow
	b		common_start
...
	CHENFENG_CRUMB x20, 192, 0x0000, 0x00ff		// C: red
	MOV64   x0, SCTLR_EL1_DEFAULT
	MSR_SCTLR_EL1_X0
```

**寄存器安全性**（三格都在 MMU/cache 关、DAIF 屏蔽、`x0`/`x20` 是 boot_args 的条件下）：

- A 点：`x9..x17` 尚未使用；
- B 点：`create_bootstrap_mapping` 的 scratch（`x9..x13`）用完了，`x14`/`x15` 两个游标也死了；
- C 点：`common_start` 到现在只用过 `x0 x1 x19 x25`，`x15` 只在不带 `XNU_NATIVE_ARCH_TIMER` 的分支里用，而本板 `start.o` 带 `-DXNU_NATIVE_ARCH_TIMER=1`，那段编译掉了。

三格都用 `\row` 参数化（64/128/192），互不重叠；stage-1 cave 的整屏宽蓝带（行 ~172 起）会先画，我们在列 0–511 上覆盖它，其余列仍是蓝的。

### 59.2 构建结果（两遍 + PMGR 审计）

| 步骤 | 结果 |
|---|---|
| pass1（stub 桥）| rc=0，`kernel.macho` = `f141d995dabbe035…` |
| pass2（真桥 + 审计）| rc=0，`kernel.macho` = `28972795743bbfe8…` |
| payload（`patch-xnu-entry-probe.py --panic-screen --no-reset`）| rc=0，payload 内核 = `00c15bb2e6f333d5…` |
| payload.img | `2bf210c547ed3b4b…` |
| vendor_boot | `out/vendor_boot-chenfeng-ipad-ladder.img`，100,663,296 B，`9fe713651371a6ad…` |

核对（`crumb-ladder-verify.sh`）：面包屑序言在 prelinked 内核和 `payload.img` 里都是 **1 处 `aa0003e9`（A）+ 2 处 `aa1403e9`（B/C）**，偏移分别是 `0x52305c / 0x5232e4 / 0x5233f0`；入口字仍是 `0x1400001e`（跳向 entry+0x78 的 stage-1 cave），说明探针补丁照旧生效。

### 59.3 判读

| 屏上（品红下面依次往下）| 结论 / 下一步 |
|---|---|
| 绿 + 黄 + 红 都有 | 一直到开 MMU 前都活着 → 复位点在 `msr SCTLR_EL1` 之后。下一格要放在**MMU 打开后**，但那时帧缓冲未被内核页表映射，得先确认 bootstrap 映射覆盖 0xE3940000，或改走串口/内存日志 |
| 绿 + 黄，无红 | 死在 `common_start` 的 TCR/TTBR/MAIR 设置或 `set_mmu_ttb` |
| 只有绿 | 死在设栈或建 bootstrap 页表：重点查 `Linvalidate_bootstrap` 写 `bootstrap_pagetables` 是否可写、`create_bootstrap_mapping` 的 `BOOTSTRAP_TABLE_SIZE` 是否够、`Lbootstrap_tables_exhausted` 是否被命中（那条是 `b .` 死循环）|
| 连绿都没有 | 与 58.8 矛盾：先确认 58.8 看到的绿是不是右下角 24×24 的绿方块（`DarwinEnter` 画的），而不是 512×64 的横条 |

**特别注意 `Lbootstrap_tables_exhausted`**：页表池不够时它会 `b .` 原地死循环——现象会是「屏上停在绿或黄，设备不复位」。如果这次看到绿/黄之后设备**一直停着不复位**，第一件事就是去查这个分支有没有被命中（把面包屑挪进该分支即可证实）。

### 59.4 刷机

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-ladder.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb.img"
```

### 59.5 新踩的坑：改了内核代码必须重新生成 crumb 补丁

`patches/xnu/zzzz-chenfeng-kcrumb.patch` 是**手工改动固化的补丁**，一旦 `start.s` 又改了，构建脚本会在打补丁那一步直接失败：

```
build-xnu-4k-baseline.sh: line 61: git -C .cache/xnu-work apply --check "$PATCH" failed
error: patch failed: osfmk/arm64/start.s:463
error: osfmk/arm64/start.s: patch does not apply
```

解法（已脚本化）：

```bash
cd ~/UniXNU/out/chenfeng/tree
python3 scripts/save-xnu-patch.py zzzz-chenfeng-kcrumb.patch osfmk/arm64/start.s
git -C .cache/xnu-work apply --reverse --check ~/UniXNU/patches/xnu/zzzz-chenfeng-kcrumb.patch   # 必须通过
```

即「改内核 → 重新生成补丁 → 两遍构建」三步，缺一不可。
