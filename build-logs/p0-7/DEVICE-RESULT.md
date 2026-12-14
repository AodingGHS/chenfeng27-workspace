# P0-7 真机通过 · 2026-12-14

照片 1797211079184.jpg，SHA-256 为 4545747AB0AFA96907F528DDD301B454185FC6B890AE81F0BACBE1198D324C45。BUILD 60603 G k=1，倒计时 108 秒。[设备日志](device-20261214-091642.log) 和 [镜像清单](manifest.json)。

| 同一 60603 | [旧卷](../p0-6c/DEVICE-RESULT.md) | P0-7 |
|---|---|---|
| FAT32 数据簇数 | 22966 | 97526 |
| Block IO last | 184153 | 196607 |
| 枚举总数 | 6 | 7 |
| Self | SFS 不支持 | 同前 |
| 扫描 | 六卷 OPEN 未找到 | V1 R OK bytes=469，首卷命中即停止 |
| 配置 | builtin，4 项 | RAM=seen，SELECT V1，TOML OK，APPLY OK，external，1 项 |

旧卷低于驱动要求的 65525 簇。保持应用、驱动和四文件内容不变，修正 FAT32 布局后真机已能读取并应用外部配置。Self 的错误不妨碍后续扫描。

用户已目视确认自定义菜单及预期启动项出现，菜单显示验收通过。照片仅覆盖诊断页。尚未验证 DarwinBoot 调度、内核加载或 XNU 入口执行。

Fastboot 的 super 读取请求未获支持。vendor_boot_a 写入和临时启动各一次，均退出 0。A 槽仍为测试镜像，未恢复原厂。下一步保留当前基线，单独验证 DarwinBoot 加载过程。
