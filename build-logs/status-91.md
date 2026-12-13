## 91. `boot refused: Unsupported` = boot 镜像没有 ramdisk（2026-12-11 02:22）

### 91.1 诊断结果

装上「失败原因停留」的诊断 loader（`Mu-chenfeng-diag.img`，`fd4ee9f6a74f4767…`）后，`mdroot4-iosroot` 版实机停在：

```
DARWINBOOT: boot refused: Unsupported; firmware retained
```

对应 `DarwinBoot.c` 的这段：

```c
if (Request->Ramdisk != NULL) {
    ... 占位符必须全零 ...
} else if (RamdiskOffset != MAX_UINTN) {
    Status = EFI_UNSUPPORTED;   /* ADT 有 RAMDisk 占位符，但 loader 手里没有 ramdisk */
    goto Fail;
}
```

结论：**`fastboot boot Mu-chenfeng-*.img` 这条链路的 boot 镜像不带 ramdisk**（`Request->Ramdisk == NULL`），所以只要 ADT 里放 `RAMDisk` 占位符就必然被 loader 拒绝。之前一切能启动，靠的是 ADT 用 `PackedRAMDisk`（配合 vendor_boot 的 ramdisk）。

### 91.2 尝试过但不通的

- `unixnu bootimg --ramdisk payload.img`：失败，`unixnu: device tree (--dtb) not found: None` —— 这条命令需要完整 DTB，而这个板子的 boot 镜像一直是由 mu-silicium 的 UEFI 构建产出的（只含 FD，无 ramdisk）。

### 91.3 三条可行路线（供下次接续）

| 路线 | 做法 | 工作量 |
|---|---|---|
| **A. 让 loader 描述 vendor_boot 的 ramdisk** | DarwinBoot 已经能读那卷里的文件；把该块设备的物理区间写进 ADT 的 `RAMDisk`（需要拿到卷背后的内存范围）| 中 |
| **B. 给 boot 镜像加 ramdisk** | 改 mu-silicium 的 boot 镜像打包，让 `Request->Ramdisk` 非空（或修好 `bootimg --dtb`）| 中 |
| **C. 真机存储（UFS）** | 引入 `ShengUfs`/`NativeUfs` 分叉并接入，用真机根卷 | 大，但是正路 |

### 91.4 设备当前可用状态

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-noroot.img"   # ea0ca795…
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"                              # 26b8576f…
```

回到「内核跑到 `bsd_init`、等根设备」的稳定状态（彩条）。诊断版 loader `Mu-chenfeng-diag.img` 和 mdroot 系列镜像都保留在 `out/` 下，供下次继续。
