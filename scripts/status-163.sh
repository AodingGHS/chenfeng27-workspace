#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-163.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
s = status.read_text(encoding='utf-8')
add = '''
## 163. CI 攻坚：把 RELEASE 参考内核的真实错误挖出来（2026-12-13 12:25）

### 方法：影子包装上游脚本

设备仓库的 `scripts/` 会合并进 `{tree}/scripts`，因此可以放一个**同功能但带日志**的包装脚本，
而不改动上游文件。新增 `scripts/fileset-reference-logged.py`：用 `importlib` 加载上游
`build-fileset-release-reference.py` 并调用其 `main()`，失败时打印
`build/xnu/fileset-reference/*/snapshot-build.log` 的最后 80 行。

上一轮 CI（`49064280976`）据此第一次看到了此前只在未上传文件里的真实错误：

```
# 首次 RELEASE 链接（预期失败，脚本会自动剔除并重链）
"_t8110dart_get_desc", "_t8110dart_max_translation_levels",
"_t8110dart_vo_tt_index", "_t8110dart_vo_tte", "_uat_get_desc"
   referenced from: -exported_symbol[s_list] command line option

# 重链（真正的阻塞）
"_arm64_platform_sleep_hook", referenced from ArmCpu::start(IOService*) in libArmCpu.a
```

结论：强制导出表里的 Apple 私有平台符号（t8110 DART／UAT）是预期内的、脚本会剔除；
真正的阻塞是 `arm64_platform_sleep_hook`，而我们的桩归档走
`CONFIG_XNU_EXTRA_LD_ARCHIVES`，**该配置不作用于** `build-fileset-release-reference.py`
的私有快照构建。

### 处置（probe 仓库，连续三个提交）

| 提交 | 内容 |
|---|---|
| `ad133e2` | 新增 `scripts/fileset-reference-logged.py`，archives 改为调用它 |
| `1b7e28e` | 去掉 `--lto`（实测不改变失败，只是更慢）|
| `a35f53a` / `45482a1` | 移除可选的 `ArmCpu` 组件及其 archives 标记、桩归档与 `EXTRA_LD_ARCHIVES` |
| `350cbf1` | 同步关掉 `CONFIG_XNU_ARMCPU`（否则构建仍去找 `build/armcpu/libArmCpu.a`）|

`--lto` 那一轮（`49062684413`）证明 LTO 与失败无关；去 `ArmCpu` 后的第一轮（`49065370685`）
暴露出 `libArmCpu.a` 缺失与配置项的耦合，补齐后即为当前这轮（`49066092046`）。

### 经验（可复用）

1. 上游脚本把详细日志写进**工作树内部**时，CI 的日志收集看不到；用设备仓库的 `scripts/` 做影子包装可拿到。
2. OS profile 的强制导出表包含 Apple 私有符号，开源内核缺它们是常态，脚本有自动剔除逻辑。
3. `CONFIG_XNU_EXTRA_LD_ARCHIVES` 只影响主内核链接；参考内核构建有自己的 archive 列表。
4. 组件选择与 `CONFIG_XNU_*` 开关必须同步：去掉组件却留着开关，会去找不存在的归档。
'''
if '## 163.' not in s:
    status.write_text(s.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('STATUS section 163 appended')
else:
    print('STATUS 163 already present')
PY
grep -c '^## 163' "$W/STATUS.md"
echo "STATUS_163_DONE"
