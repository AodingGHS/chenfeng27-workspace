## 60. 根因找到：bootstrap 页表池不够 8 GiB（2026-12-10 23:28）

### 60.1 真机现象（用户反馈）

- 品红（DarwinBoot）、绿（A）、整屏宽的蓝带（payload 的 stage-1 cave）都在
- 品红与绿**一样宽**（都是 512 px）→ 绿确实是内核画的 A 格
- **绿之后设备一直停着，不复位**，没有黄（B）、没有红（C）

### 60.2 判读：不是异常，是死循环

「一直停着、不复位」+ 只到 A → 死在 A 与 B 之间，即**设栈 / bootstrap 页表建立**这一段。这段里唯一的死循环就是 `native-4k-bootstrap-capacity.patch` 加的保护分支：

```asm
	b Lbootstrap_tables_exhausted
Lbootstrap_tables_exhausted:
	// MMU is still off. Stop with the offending cursor/end preserved for
	// the early debugger rather than corrupting memory or forging a map.
	b Lbootstrap_tables_exhausted
```

池子不够时就会命中它，此时 MMU 还关着、什么也打不出来 —— 现象正是「停住」而不是「复位」。

### 60.3 算一下：8 GiB 需要 19 页，池子只有 16 页

池子：`BOOTSTRAP_TABLE_SIZE`（`osfmk/arm/pmap/pmap.h`）在 native 4 KiB 分支上是 **16 页**（ARM_LARGE_MEMORY 分支才是 34 页，本板用不到）。
布局：页 0 = V=P 的 L1、页 1 = KVA 的 L1，剩下 **14 页**给 L2。

输入（都来自 DarwinBoot 实际写进 `boot_args` 的值）：

| 量 | 值 |
|---|---|
| `physBase`（`BA_PHYS_BASE`）| `0x8C007C000` |
| `virtBase`（`BA_VIRT_BASE`）| `0xFFFFFFF00427C000` |
| `memSize`（`BA_MEM_SIZE` = owned）| `0x200000000`（8 GiB）|
| `slide` = `_mh_execute_header` − physBase | `0x2D88000`（45 MiB）|
| mach header 物理地址 | `0x8C2E04000` |
| 要映射的字节 = memSize − slide | `0x1FD278000` |
| 2 MiB 块数 = 上值 >> 21 | **4073** |

按 `create_bootstrap_mapping` 的算法（首表只填到 1 GiB 边界，之后每表 512 项）：

| 映射 | L2 表数 | 明细 |
|---|---|---|
| V=P（起始 `0x8C2E04000`）| **8** | 首表 489 项 + 7 张满表 |
| KVA（起始 `0xFFFFFFF00427C000`）| **9** | 首表 479 项 + 7 张满表 + 尾表 10 项 |
| 合计 | **2 + 8 + 9 = 19 页** | 池子 16 页 → **必然耗尽** |

交叉验证：`arm_vm_init.c` 里的 DEBUG 断言自己算的是 `pages_used = 2 × (l1_entries + 1) = 20`，也超过 16 —— 说明 16 页本来就写小了，只是那条断言要等 MMU 打开、走到 `arm_vm_init` 才会 panic，而我们在更早的 `start.s` 就已经卡死了。

**这解释了为什么 QEMU 能跑真机不能**：QEMU 那边 owned memory 特意调到 512 MiB，一个映射只要 1 张 L2 表，2+1+1 = 4 页，16 页绰绰有余。

### 60.4 改动

1. `osfmk/arm/pmap/pmap.h`：native 4 KiB 分支 **16 → 34 页**（和 ARM_LARGE_MEMORY 一致，覆盖每套映射 16 GiB），并在注释里写清 19/20 这两个数从哪来。
2. `osfmk/arm64/start.s`：在 `Lbootstrap_tables_exhausted` 里加**白格 D**（行 256–319，`0x00FFFFFF`）。这样万一还停在池子耗尽，屏上是白色而不是「只有绿」，一眼能分清。
3. 补丁整理：见 60.6。

四格现在的地址与含义：

| 格 | 地址 | 行 | 颜色 | 含义 |
|---|---|---|---|---|
| A | `0xFFFFFFF00743605C` | 64–127 | 绿 `0x0000FF00` | 入口例程第一条 |
| D | `0xFFFFFFF0074362DC` | 256–319 | 白 `0x00FFFFFF` | **页表池耗尽**（死循环标记）|
| B | `0xFFFFFFF00743633C` | 128–191 | 黄 `0x00FFFF00` | 栈 + bootstrap 页表建完 |
| C | `0xFFFFFFF007436448` | 192–255 | 红 `0x00FF0000` | 开 MMU 前 |

### 60.5 构建结果（两遍 + PMGR 审计）

| 步骤 | 结果 |
|---|---|
| pass1（stub 桥）| rc=0，`kernel.macho` = `567c28dd36bce2e4…` |
| pass2（真桥 + 审计）| rc=0，`kernel.macho` = `1f7b257027004dde…` |
| payload | rc=0，payload 内核 = `a6896d3e95001507…`，`payload.img` = `df77792181b50551…` |
| vendor_boot | `out/vendor_boot-chenfeng-ipad-pool34.img`，100,663,296 B，`7a78351189f0e836…` |

核对：`assym.s` 里 `BOOTSTRAP_TABLE_BYTES 139264` = 0x22000 = **34 页**；面包屑序言在 prelinked 内核和 `payload.img` 里都是 1×`mov x9,x0` + 3×`mov x9,x20`，行号分别是 64/128/192/256。

### 60.6 刷机与判读

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-pool34.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb.img"
```

| 屏上 | 结论 / 下一步 |
|---|---|
| 绿 + 黄 + 红 | 页表池问题解决，一路走到开 MMU；接下来看是否出现 panic 屏或下一个停止点（重点：`arm_vm_init` 的 `Unsupported memory configuration`、`BOOTSTRAP_TABLE_SIZE too small`）|
| 绿 + 白 | 池子还是不够（那就再往上加，或把映射窗口裁小）|
| 绿 + 黄，无红 | 死在 TCR/TTBR/MAIR 或 `set_mmu_ttb` |
| 只有绿 | 死循环不在池子保护里，去查更早的代码 |

### 60.7 新坑：补丁必须有「层次」

今晚第二个坑比第一次更隐蔽：把 `pmap.h` 的 16 改成 34、把 D 格插进 `Lbootstrap_tables_exhausted` 之后，**构建直接死在打补丁**：

```
error: patch failed: osfmk/arm/pmap/pmap.h:115
error: patch failed: osfmk/arm64/start.s:426
error: patch failed: osfmk/arm64/genassym.c:270
```

原因是 `native-4k-bootstrap-capacity.patch` 曾经**加过**这些行，我们又在另一个补丁里改了它加的行 —— 构建脚本对每个补丁只做两件事：能反向应用就跳过，否则正向应用；「改别人加的行」两种情况都不满足。

**规则**：改一个补丁新增过的行，必须把改动折回那个补丁本身，不能叠一个新补丁。这次的做法：

```bash
# 删掉旧的 capacity 补丁和两个临时补丁，把三处改动合并成一个
rm patches/xnu/native-4k-bootstrap-capacity.patch \
   patches/xnu/zzzz-chenfeng-kcrumb.patch patches/xnu/zzzz-chenfeng-bootpt.patch
cd ~/UniXNU/out/chenfeng/tree
python3 scripts/save-xnu-patch.py zzzz-chenfeng-entry.patch \
  osfmk/arm/pmap/pmap.h osfmk/arm64/start.s osfmk/arm64/genassym.c
```

现在跑之前的三条都在一个补丁里：页表池容量（含守卫）、A/B/C/D 面包屑、`BOOTSTRAP_TABLE_BYTES` 的 assym 声明。**以后再加面包屑就改这个 `zzzz-chenfeng-entry.patch` 的源文件并重新生成它**，不要再叠新补丁。
