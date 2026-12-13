### 67.3 构建结果

| 文件 | 大小 | sha256 |
|---|---|---|
| `out/Mu-chenfeng-fastboot.img`（boot 镜像 / UEFI）| 1,155,072 | `31b49122ad069b67…` |
| 旧的 `out/Mu-chenfeng-crumb.img`（对照用）| 1,155,072 | `e6f811d899b38190…` |

过程中修的两处：

1. `lld-link: error: undefined symbol: gEfiPartitionInfoProtocolGuid` —— 新的协议 GUID 必须在 `DarwinBoot.inf` 的 `[Protocols]` 段声明（`gEfiPartitionInfoProtocolGuid ## CONSUMES`），AutoGen 才会生成 GUID 定义；
2. 源码里的 NOJUMP 残留（见 67.2），已恢复 `DarwinEnter(...)`。

驱动二进制里能查到字符串：`DarwinBoot.efi` 里有 `bootonce-bootloader`（FD 里的 FV 是压缩的，直接 `grep` 整个 `Mu-chenfeng.img` 查不到是正常的）。

### 67.4 刷法与预期

```bash
fastboot boot "E:\新建文件夹 (2)\out\Mu-chenfeng-fastboot.img"
fastboot flash vendor_boot "E:\新建文件夹 (2)\out\vendor_boot-chenfeng-ipad-cpufull.img"   # 或其他待测镜像
```

开机后 DarwinBoot 日志里会多一行：

```
DARWINBOOT: misc armed bootonce-bootloader; resets land in fastboot
```

之后**探针复位（10 秒）/故障复位**都会直接进 fastboot，`fastboot devices` 能看到设备，接着就能 `flash vendor_boot` + `boot`，不用再点 ABL 菜单。

如果那一行是 `misc refused …` / `misc is not writable` / `no partition info protocol`，说明 QcomPkg 的 `UFSDxe` 不接受写、或没找到 misc 分区 —— 那就还是回 ABL 菜单，把屏上的那行拍下来，我换方案（改成写 GPT 全盘定位 misc，或用 ABL 的 `bootonce` 其他命令名）。
