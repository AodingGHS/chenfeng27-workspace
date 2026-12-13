#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/test-plan.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$W/TEST-PLAN.md" <<'EOS'
# 真机测试计划（UTP 攻克）

所有镜像都在 `C:\cf\`，用 `scripts/run-image.ps1` 或 `scripts/watch-fastboot.ps1` 刷入。
每次开机流程：长按电源+音量下进 fastboot → 刷镜像 → `fastboot boot C:\cf\uefi.img` → **拍屏幕**。

## 第 1 步（值守脚本当前目标）：`vb-tm-doorbell.img`

**假设**：驱动从未配置任务管理列表（`UTMRLBA 0x70` + `UTMRLRSR 0x80`），Linux 在第一次敲门铃前必配。

| 屏幕 | 结论 | 下一步 |
|---|---|---|
| `NATIVE_UFS doorbell: write returned` | **TM 配置解开了门铃挂死** | 立刻刷 `vb-tm.img`（去掉门铃探针）跑完整路径 |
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
EOS
echo "TEST-PLAN.md: $(wc -l < "$W/TEST-PLAN.md") lines"
echo "TEST_PLAN_DONE"
