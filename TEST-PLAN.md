# 真机测试计划（UTP 攻克）

所有镜像都在 `C:\cf\`，用 `scripts/run-image.ps1` 或 `scripts/watch-fastboot.ps1` 刷入。
每次开机流程：长按电源+音量下进 fastboot → 刷镜像 → `fastboot boot C:\cf\uefi.img` → **拍屏幕**。

## 第 0 步（最先做）：`vb-ring2.img` / `vb-ring3.img` ← 最根本的一次判定

写门铃后**不设 dsb**、只读一次寄存器就 panic：

| 屏幕 | 结论 |
|---|---|
| `ring2: db=0` | 写被接受、控制器已取走请求 ⇒ 卡点不在写，改查轮询/中断路径 |
| `ring2: db=1` | 写返回但请求未取走 ⇒ 控制器不处理该 UTRD |
| 彩条 | 写+读即挂死 ⇒ **总线级卡死确认**，转复位/PWRMODE 路线 |

## 第 0a 步：`vb-ring.img`（旧模式，带 dsb 对照）

**做法**：完全不碰固件的列表状态（不 stop、不改 UTRLBA/UTRLRSR），直接对固件槽 0 敲一次门铃，
用纯 `IODelay` 有界轮询，然后 panic 打印结果。

| 屏幕 | 结论 | 下一步 |
|---|---|---|
| `NATIVE_UFS ring: dbBefore=… db=0 is=… loops=…` | **门铃在"未改动"状态下可用** | 说明是我们的 stop/start 破坏了状态 → 改用"沿用固件列表"方案（第 0b 步）|
| `ring: db=1 … loops=2000` | 门铃写返回但命令没被处理 | 控制器不接受该 UTRD → 需要重写固件列表内容 |
| 彩条 | **门铃写本身在任何状态下都挂死** | 硬件/固件级问题，转第 2–4 步（复位/扫描）|

### 第 0b 步（若第 0 步成功）：`vb-fwcmd.img`

把我们的 NOP 命令写进**固件原有列表**（0xC22F1000 对应内存）再敲门铃，复用驱动的 UTRD 构造；若 rc=0（命令完成）说明「沿用固件列表」可行，随即改造为正式读根路径。

### 第 0c 步（若 fwcmd 成功）：`vb-tm.img`

切回自己的列表，但保留正确寄存器语义 + 任务管理列表，跑完整 bring-up。

## 第 1 步：`vb-tm-doorbell.img`

**假设**：驱动从未配置任务管理列表（`UTMRLBA 0x70` + `UTMRLRSR 0x80`），Linux 在第一次敲门铃前必配。

| 屏幕 | 结论 | 下一步 |
|---|---|---|
| `NATIVE_UFS doorbell: write returned` | **TM 配置解开了门铃挂死** | 刷 `vb-tm.img` 跑完整路径 |
| 彩条 | TM 不是原因 | 进第 2 步 |

## 第 2 步：`vb-regdump.img`

打印提交前全部寄存器（CAP/VER/HCS/HCE/IS/IE/UTRLBA/UTRLDR/UTRLRSR/UTMRLBA/UTMRLRSR/UIC*）。

| 关键字段 | 期望 | 若不符 |
|---|---|---|
| `utrlsr=00000001` | 列表已发布 | =0 说明 `UTRLRSR` 写入未被接受 → 查 HCE/HCS 时序 |
| `hcs=0000010f` | 就绪 | 其它值 → 控制器状态异常 |
| `is=00000000`、`ie=00000000` | 干净 | 有残留 → 先清 |
| `utrlba < 32 位` | 设备地址 | 仍是大地址 → 基址参数没生效 |

## 第 3 步：`vb-reset.img`

刷完后控制器走一次完整复位（HCE↓ → HCS.UFSHCR → 等待清零 → HCE↑）再提交。

| 屏幕 | 结论 |
|---|---|
| 有 panic 文案（NOP OUT 等）| 复位后能提交 → 之前是残留状态问题 |
| 彩条 | 复位无效 |

## 第 4 步：`vb-pwrsweep.img`

扫描 `PA_PWRMODE` 取值 1..7 / 0x10..0x12，看器件接受哪个（返回 0 表示接受）。
若某个值被接受，链路/器件可能被唤醒，再重跑第 1 步。

## 第 5 步（若 UTP 通了）

`vb-tm.img` 或 `vb-utrlrsr.img`（都是完整路径）。此时应看到：

| 屏幕 | 含义 |
|---|---|
| `root layout failed: GPT header read` | 读块失败 → 查 READ(10) 与 PRDT |
| `no valid root manifest` | 读到了但没有清单 → 检查 userdata 是否被格式化过（本地已校验镜像正确）|
| `root window …` / APFS 相关 | **进入根挂载**，里程碑 |

## 备查

- 根镜像本地校验：`python3 scripts/verify-userdata-image.py C:\cf\userdata.img`
- 恢复安卓：`C:\cf\restore\restore-android.ps1`（可加 `-PowerOff`）
- 值守日志：`C:\cf\watch-fastboot.log`
