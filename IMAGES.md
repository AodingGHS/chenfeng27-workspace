> **目标已切换至 [iPhone 版 iOS 27.0.1（24A446）](BOOT-ROADMAP.md)**。17.7.11 仅作硬件基线。下一次可使用 [CPU 初筛 UEFI](out/Mu-chenfeng-ios27-cpu.img) 临时引导，保留现有 CFUM 诊断版 A 槽。

> **最新主线 · 2026-12-13**　改用 [CFUM 固件交接诊断](CFUM.md)。下文 M1b 及旧版步骤仅留档。下一轮使用配套 UEFI 和诊断内核，未授权刷写。

> **2026-12-13 M1b 更新**　旧 DMA 偏移未经证明，推算的固件页与历史内核范围重叠。暂停旧版提交实验。当前 [M1b](out/vendor_boot-chenfeng-m1b-check.img) 只用于映射前诊断，尚未上机。详见 [STATUS §148](STATUS.md) 和 [哈希记录](build-logs/chenfeng-m1b/build.log)。

> **2026-12-13 更正：暂停刷写旧版 vb-adoptaddr.img 和 vb-adoptinfo.img。** 构建参数 3257724928 对应 0xC22CF000，与历史 UTRLBA 0xC22F1000（3257864192）相差 0x22000。下文旧刷写步骤作废。v2 脚本按十六进制计算十进制值，实际地址仍需真机确认。

## M1 独立诊断产物（2026-12-13）

[vendor_boot-chenfeng-m1-check.img](out/vendor_boot-chenfeng-m1-check.img) · SHA-256 `bcba8dc1f8cb8e298e8260fa170538d065e7c3694a8144d541ec1055156ff5e3`。尚未上机。预期在 UFS 提交前主动停机显示参数，仅供检查交接状态。详见 [M1 路线图](BOOT-ROADMAP.md)。

# 历史镜像（C:\cf\）

| 镜像 | sha256 | 说明 |
|---|---|---|
| `vb-adoptaddr.img` | `97444cdc7d90638e40ff704927475e251029e7cad6999d83abbaa5cb50db941e` | **停用**：adopt + nois + panic（含指针修复） |
| `vb-adoptinfo.img` | `41b43de0c9c216cd91499cf3c0d6a8c730e28a07aba9ac9bc37dbdc5350c21bd` | adopt 模式指针快照 |
| `vb-fwcmd.img` | `f738fbc00ec4f8064e88a28a81f391b08ce556d5135f2da9f4d720b96df51d4f` | 固件列表 + 驱动完整 hostNop |
| `vb-ring6.img` | `3090bf751d8fd02e6de1d96b50f8dc9aef9e7875bd67f844c73bddcf555db8c8` | 固件列表 + 内存 OCS 轮询 |
| `vb-nostop.img` | `43f039293fa0988464ba899b9b93285ee8264269b8efb314f7a1732720a6d509` | 不 stop，但改 UTRLBA |
| `vb-nostopls.img` | `abdbbe8d74e227b9cdfe2f208f8ec2f1219e2d4081db734471b43ddf1d96e383` | nostop + linkstart + tm |
| `vb-pristine.img` | `e56a9753ead6e9ca5ea68bce0f7965dd2b25a75aa7721f329ed15acacbca5c53` | 任何写之前的原始寄存器快照 |
| `vb-timer.img` | `0ca7603cb1019e251606238188a43db441aacdc796367e0c17dc52d70e5ee508` | 直接测定时器是否前进 |
| `vb-hibe2.img` | `7f43641456bc2ec55885bc801a51fbb19c2a04da2c7dce3fa99473f48346961e` | 自动休眠退出结果 |
| `vb-tm.img` | `d77caccd7bbd252343c1b748458abf0079d7ddf5e4bca7a3b067a1876f2ac062` | 任务管理列表 |
| `vb-fix.img` | `dc07b3394bb95f01a2dc7a8dbcef98a4cb8b5ca9826a4c6cdf074911746620fa` | 合并修复候选 |
| `vb-regdump.img` | `47707e1a515ea5332bd87620c7da94ea77f1ae489939fbbed8e0461eaaa90770` | 提交前全量寄存器 |
| `vb-reset.img` | `19b5728e6e17a4bb7336c430fd4d6481fd0f876ead6920581b311982388928df` | 控制器复位后重试 |
| `vb-pwrsweep.img` | `c689c1e7f6eef7ca32f494a5e7c35f526d91788c3df0e134033f951cf05cc6e8` | PA_PWRMODE 扫描 |
| `vb-ring2.img` | `7de49b1528e362da76dba0cb9276d5db9d2b9dcb82e94c2dace075a3137a36bf` | 写门铃 + 读一次门铃（无 dsb） |
| `vb-ring3.img` | `b938b54bc44d3d7bd7e5ba5777aa20f11e0e8affbf17124b6a6ab2a93ed29b80` | 写门铃 + 读一次 IS |
| `vb-stage1.img` | `718b1b5471ebcb03b639eff300033fb535d59309b71946ee87b3063dc9b05617` | 只准备描述符（不敲门铃） |
| `vb-stage2.img` | `8d6bd10a1068426f854e0f81329c0f83ea05db0819a022feeb1cd27d96416aff` | 准备 + 敲门铃 |

恢复包：`C:\cf\restore\`（原厂 vendor_boot、misc-fixed、脚本、platform-tools 34.0.5）。


**2026-12-13 v2 待真机验证**　[out/vendor_boot-chenfeng-ipad-adoptaddr-v2.img](out/vendor_boot-chenfeng-ipad-adoptaddr-v2.img)（工作区 out 目录），SHA-256 为 7985fc310089e7a37054a17050331200affc5eb2259ba876dc9c068b110c13cd 。两轮内核构建和 payload 均成功，内核 b5ec975e…，成品读回 native-ufs-adopt=3257864192。尚未刷写，未验证 UTP。仅重建了 adoptaddr 版。
