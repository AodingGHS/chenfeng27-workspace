# 60603 菜单观察

1797211975223.jpg 的 SHA-256 为 3E410A95E854EC9016AA32A9178834C46A768DA2A3C35881E785C8CBC0CC8F57。用户报告按过电源键。照片显示 CHENFENG、外部配置路径、唯一高亮 XNU 项、Select an entry 和 Enter: boot，未见 returned 状态。

从 60603 镜像按 FV 文件 GUID 提取并计算 SHA-256。

| 模块 | SHA-256 |
|---|---|
| ButtonsDxe | 98ae2c055828f18baa6728b8952f6dd0f4598d20bdcd0a39adab831d438c2c0a |
| UsbKbDxe | 96537d583290bcee880a7bedc90ae96ff53f6b9d3fbb3d190df81f60c4f47081 |
| DarwinBoot | b3d99f691ab425fa915eb085be3d8d4533d2952969027fed834ac12f43ed32ea |

ButtonsDxe 与 peridot 的 ButtonsDxe.patched.efi 一致。模块存在不能证明按键映射、USB 主机模式或加载器协议已就绪。

Menu.c 135 行提示来自 HasInput 分支。219–241 行在唯一条目上按上下键不会移动高亮。数字 1、回车、换行、空格、SCAN_RIGHT、SCAN_SUSPEND 可触发选择。Main.c 167、176 行调用启动函数，返回后才设置 returned 提示。Boot.c 的 RunXnu 在查协议与调用 Loader->Boot 之前没有更新菜单状态。静止画面无法区分输入未送达和启动未返回。

若无外接键盘，下一轮建议临时诊断版显示菜单计时、最后一次 ScanCode / UnicodeChar、选择事件、进入启动函数、加载器协议结果与回调前后状态。保持 P0-7 分区不变。
