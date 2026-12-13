#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/handover-doc.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cat > "$W/HANDOVER.md" <<'EOS'
# 交接：现在的状态与下一步（2026-12-12 10:45）

## 一句话

iOS 根镜像、构建链、恢复包、上游报告**全部就绪**；唯一卡点是 UFS 控制器的
**门铃（UTRLDBR）写入即挂死总线**。四个候选原因已全部做成"刷一次就能判定"的镜像，
替代路径已逐项证伪（没有 UFS 就没有任何根）。

## 手机怎么配合（每次 2 分钟）

1. 长按「电源 + 音量下」10 秒 → fastboot；
2. 我会（或值守脚本会自动）刷镜像并 `fastboot boot uefi.img`；
3. **拍下屏幕**发给我 —— panic 文字是唯一遥测（挂死时是彩条）。

## 现在刷哪张（按顺序）

| 顺序 | 镜像 | 参数 | 屏幕结果 → 结论 |
|---|---|---|---|
| 1 | `vb-fix.img` | `fix=1`（关自动休眠 + 休眠退出 + 任务管理列表）| 出现 `root check`/GPT 文案 ⇒ **通了**，继续根挂载；彩条 ⇒ 换 2 |
| 2 | `vb-hibe2.img` | `hibexit=2` | 看 `ahitBefore`：≠0 ⇒ 自动休眠确实被武装；`uhxs=1` ⇒ 休眠退出成功 |
| 3 | `vb-pristine.img` | `pristine=1` | 一次拿到 ABL 交接的**原始**寄存器（含 `ahit`、`utmrlrsr`、`utrlsr`、`uec*`）|
| 4 | `vb-fwdump.img` | `fwdump=1` | 转储 ABL 的 UTRD/UCD，和我们的构造逐字段对比 |
| 5 | `vb-ring.img` | `ring=1` | 不碰列表直接敲门铃：可用 ⇒ 是我们的 stop/start 破坏状态 |
| 6 | `vb-fwcmd.img` | `fwcmd=1` | 把命令写进固件列表再敲门铃 |
| 7 | `vb-nostop.img` / `vb-nostopls.img` | `nostop=1` | 只改 UTRLBA 不停列表 |
| 8 | `vb-tm.img` / `vb-regdump.img` / `vb-reset.img` / `vb-pwrsweep.img` | — | 兜底诊断 |

值守脚本（`C:\cf\watch-fastboot.log`）会在手机进入 fastboot 时**自动刷第 1 张**，所以
你只要开机进 fastboot 并拍照即可。

## 判读速查

- **彩条** = 门铃写挂死（总线级），本轮所有候选就是为解决它；
- **任何 `NATIVE_UFS …` 文字** = 代码跑到了，按文案定位（文案里都带寄存器值）；
- **`root layout failed: …`** = UTP 已通，问题在根挂载（镜像已离线校验，应能通过 GPT/manifest 阶段）。

## 恢复安卓（随时可用）

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\cf\restore\restore-android.ps1" -PowerOff
```

（原厂 vendor_boot + 重建的 misc + 清 userdata/metadata，约 1 分钟 + 首次开机等待。）

## 关键文件

| 文件 | 内容 |
|---|---|
| [STATUS.md](STATUS.md) | 全程日志（§117–§135 是这两天的 UFS 攻坚）|
| [REVIEW.md](REVIEW.md) | 与 GitHub 上游的差异、修复清单、审计结论 |
| [ANALYSIS.md](ANALYSIS.md) | 驱动各阶段证据链与卡点分析 |
| [ALTERNATIVES.md](ALTERNATIVES.md) | 替代路径逐项证伪 |
| [ISSUE-UPSTREAM.md](ISSUE-UPSTREAM.md) | 可直接提给 UniXNU 的报告 |
| [TEST-PLAN.md](TEST-PLAN.md) | 实验顺序与判读表 |

## 这次会话修掉的真问题（都已进内核）

1. **DMA 基址**：内核物理地址 = 设备地址 + `0x800000000`，原来直接写控制器（参数必须用**十进制**）；
2. 构建链 6 处问题（GitHub 镜像、`meta_features.h`、`-Werror` 字段、驱动目录、wrapper 参数改写、tree 链接）；
3. 驱动 8 个 bug（空指针 ×3、死代码、`read32` 签名、`smmu-skip` 语义、`irqtest` 几何）；
4. 寄存器语义更正：`0x60 = UTRLRSR`（我一度误改成 `0x5C`，已回滚并记录）。
EOS
echo "HANDOVER.md: $(wc -l < "$W/HANDOVER.md") lines"
echo "HANDOVER_DONE"
