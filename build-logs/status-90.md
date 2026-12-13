## 90. mdroot4 的两个探针（2026-12-11 02:18）

`mdroot4`（`RAMDisk` + `rd=md0`）实机表现是「闪一下退回 ABL 菜单」——很像内核 panic 后自动重启（iOS 的 panic→reboot），也就是**真的走过了 `while (!service)`**、死在更后面。为定位，做一个探针：

- `out/vendor_boot-chenfeng-ipad-mdroot4-iosroot.img`，`38f980bcd4e81c24…`
  配置：零值 ADT + `cpus=1` + `boot_ramdisk=true`（`RAMDisk` 占位符）+ `rd=md0` + 复位点 `_IOSecureBSDRoot` 调用点之前。

```bash
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-mdroot4-iosroot.img"
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-crumb2.img"
```

| 现象 | 结论 / 下一步 |
|---|---|
| 1–3 秒内复位 | 根卷**挂上了**，停在 `IOSecureBSDRoot`（根卷签名/验证）→ 下一步放宽根卷验证（开发板）|
| 一直停住 | 根卷没挂上（FAT32 未被接受，或 `md0` 不是我们想的那块）→ 转 `RamBlock` 的 sparse 路径 / 或 UFS |

`_load_init_program` 那个探针没打成：`_bsd_init has 0 call(s) to _load_init_program`——它多半是宏或被内联了（`bsd_init.c:1288`），需要换个等价点（`_VFS_ROOT` 之后 / `_bsd_rooted_ramdisk`）。
