#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/alternatives-doc.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$W/ALTERNATIVES.md" <<'EOS'
# 替代路径评估（2026-12-12 10:40）

目标允许"或找到可行替代路径"。这份文档把可能性逐一证伪或给出结论。

## 结论

**没有任何替代路径可以绕过 UFS 拿到 iOS 根文件系统。** UTP 是唯一的路，必须继续攻。

## 逐项评估

### A. 用 UEFI 运行期服务读块设备（mu 常驻）

**不可行。** `Platforms/Xiaomi/chenfengPkg/chenfeng.dsc` 只有 14 个组件，**不含任何 UFS 组件**
（`grep -c Ufs` = 0）。mu 在这台机器上根本不访问 UFS，因此也无法为我们的内核提供块设备服务。

### B. 借用 ABL 的服务

**不可行。** ABL 交接后不提供运行期回调；它自己的 UFS 驱动随交接一起消失。

### C. 用 FAT32 作为 ramdisk 根（payload 卷）

**不可行。** 关键证据：这个 XNU 树里**没有 msdosfs**

```
$ ls ~/UniXNU/out/chenfeng/tree/.cache/xnu-work/bsd/ | grep msdos
(无输出)
$ ls -d .../bsd/msdosfs
no msdosfs source
```

xnu-10063 已移除 msdosfs，内核**没有任何 FAT 文件系统支持**，无法把 payload 卷挂成根。
（board.toml 的 prelink 根里也只有 `com.apple.filesystems.apfs`。）

### D. 把 APFS 镜像放进 ramdisk

**不可行（容量）。** OS 窗口 5.66 GiB + SystemOS 3.08 GiB；vendor_boot 分区只有 96 MiB
（当前 payload 64 MiB），而且真机内存 8 GiB，装不下 5.66 GiB 的 APFS 卷再加内核开销。
另外在 Linux 上也无法**创建** APFS 镜像（需要 macOS `newfs_apfs`）。

### E. 移植 Linux `ufshcd` 驱动

**不是"替代路径"，只是换实现。** 我们缺的不是寄存器操作（已按 Linux/EDK2 对齐），
而是"控制器在 ABL 交接后的状态"这一硬件事实。换实现同样要先解决这个问题。

### F. 在 QEMU 上验证根路径

**可行，但只验证 XNU 侧。** 项目自带 QEMU 目标（`out/qemu/`）。它可以验证
`findRootLayout` → 窗口发布 → APFS 挂载这一段，从而把"根路径"从未知变成已知，
但**不能**替代真机 UFS。建议在 UTP 打通后立刻做，或作为并行验证。

### G. 用自定义 userland 做出"第一屏"

**技术上可行，但不是 iOS。** 需要：msdosfs（不存在）或把 APFS 卷塞进 RAM（容量不足）。
两条都被否掉，所以连"自定义 init 的第一屏"也做不成。

## 因此

UTP 的四个候选实验（hibernate / 停-启序列 / 任务管理列表 / 控制器复位）是**唯一**的前进方向，
已全部就绪并可一键刷入（见 [TEST-PLAN.md](TEST-PLAN.md)、[STATUS.md](STATUS.md) §134）。
EOS
echo "ALTERNATIVES.md: $(wc -l < "$W/ALTERNATIVES.md") lines"
echo "ALTERNATIVES_DONE"
