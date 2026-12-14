# P0-8 · 60801 按键及启动阶段诊断

基于 60603 独立构建。输出 out/Mu-chenfeng-p08-keys.img，1163264 字节，SHA-256 fa1cea749bc8cd3ac772b47aac70d32587bd8be54f24ec9330c2a4706ba953a0。未操作设备。保留 P0-7 vendor_boot_a，临时启动需另行授权。

## 观察方法

等诊断页自动进入菜单。先观察 tick 每秒增加约 10，再短按一次音量减，观察 KEY 计数、S 扫描码与 U 字符码。IN=1 仅表示检测到输入设备。若 tick 继续变化而 KEY 不动，检查事件和驱动映射。若 KEY 增加但无选择，记录键码。单项菜单的高亮不移动属于预期。只有准备好实际启动时才测试电源键，建议全程录像。原有确认键仍可启动 XNU，无额外确认框。

- 01–04 选中、启动入口、设置变量、准备设备树。
- 05–07 查找加载器、准备 kext、即将调用加载器。RET 后为 EFI_STATUS，07 RET 表示回调已返回。
- 08–15 为 DarwinBoot 自身绘制的进入、打开卷、读内核、解析内核、读 ADT、读 trustcache、视频与内存、首次 GetMap 前。每项表示到达该处，不保证该操作成功。最后一项无法证明 XNU 已执行。驱动返回菜单后中间画面可能被覆盖，GOP 不可用时标记也可能缺失。
- 主菜单禁用无输入时的自动选择，定时器创建、启动或等待错误时提示并重试。未改变硬件键码映射。启动后仍可能黑屏、卡死或重启。

## 离线验证

WSL 运行 bash build-logs/p0-8/build.sh 再运行 bash build-logs/p0-8/verify.sh。依赖本机 p06c.work 和原工具链。见 source.diff、build.log、check.log、menu.log、SHA256SUMS。真实菜单函数配模拟事件和绘制服务通过 13 项测试，页面与基础格式化回归通过。最终镜像内应用、DarwinBoot、ramdisk 驱动均与构建输出一致，ButtonsDxe 和 ramdisk 驱动与原版一致。尚未验证真机按键、绘制时序或 XNU 交接。
