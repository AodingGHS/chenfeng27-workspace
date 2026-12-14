# P0-8 真机结果与阶段 13 回放

照片 1797212700532.jpg，SHA-256 43645F43A296882234BB0CC19B5CA3AA47B0C6CB0DC912AAB73BBCB653B03AD3。[临时启动日志](boot-20261214-094346.log)。

KEY 7 S=0000 U=000D，07 CALL LOADER，P8 08 到 13，最后可见 READ TRUSTCACHE。DARWINBOOT 报 boot refused: Compromised Data; firmware retained。确认本次已接收回车并进入 DarwinBoot，已通过内核读取和 ParseKernel、ADT 读取与初步解析，未见 14 VIDEO / MEMORY，未进入 XNU。照片无法确定电源键以外的按键映射。

[只读回放](inspect13.py) 从 P0-7 最终文件提取并解码，复核镜像、压缩区、完整 FAT 和四文件摘要。使用本机 60801 驱动源码的 ValidTrustCaches 函数体，主机适配 U32 和 CompareMem。详见 [日志](inspect13.log)。

- /chosen/memory-map 只有 name。DarwinBoot.c 第 391–394 行没有可登记的 TrustCache，偏移保持 MAX_UINTN。如果文件成功读入，第 1108 行的首个条件即可拒绝，后面的格式检查被短路。
- 单独校验镜像内 91753 字节文件也失败。它与原始 StaticTrustCache 一致，是 IM4P/trst 容器。第 430 行起的检查函数按集合格式读取四字节计数，得到 1711375152，超过允许上限 128。此结果表明格式不匹配，不能据此推断文件遭篡改。
- 阶段 13 还覆盖 GPU addon 和 vroot 读取。照片没有逐分支状态。离线可确定两处输入问题，不能断言真机具体命中的返回行。

下一步在独立副本核对匹配该内核的 ADT 生成选项和信任缓存打包流程，保持校验逻辑，先验证配对和格式。此次未再次操作设备。
