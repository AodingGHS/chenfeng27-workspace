## 94. UFS 链接：组件选择机制没生效（2026-12-11 02:39）

### 94.1 机制（从源码确认）

`kernel.py::archive_plan()`：

```python
specs = {spec['id']: spec for spec in ctx.component_specs}      # 被选中的组件
required = {id for id, spec in specs.items() if spec.get('build') and spec.get('build_stage','kernel')=='kernel'}
providers = board['kernel'].get('embedded_components', {})

explicit = any(entry.startswith('component:') for entry in entries)
if not explicit:
    for identifier in specs:          # ← 没有 component: 条目时，所有被选中组件自动进归档
        if identifier not in providers:
            add_component(identifier)
```

`components.py::selected()` 只看 `ctx.board['components']['include']`。

### 94.2 尝试与结果

在 board.toml 末尾加：

```toml
[components]
include = ["ShengUfs"]
```

构建输出：**`kernel preflight: 0 selected components - archive inputs present`** —— 选择列表没被应用（`ctx.component_specs` 为空），内核里仍然搜不到 `org.blu-sharky.NativeUfs` / `qcom,ufshc`。

说明：`components.resolve(ctx, modules)` 在这条 build 路径上没有把 board 的 `[components]` 带进来，或者 profiles 合并时该键被覆盖/丢弃。

### 94.3 下一步（二选一，都需要读构建入口）

1. 在 `cli.py` 里找 `components.resolve(ctx, ...)` 的调用点，确认 kernel 构建前 `component_specs` 是否被填充；必要时把 board 的 `[components] include` 传进去；
2. 或者走 `[kernel] embedded_components = { NativeUfs = "build-arm-driver.py NativeUfs" }`，并把 `component:NativeUfs` 放进 archives —— 但前置仍是「组件被选中」。

### 94.4 当前产物

`out/vendor_boot-chenfeng-ipad-ufs.img` = `f4fd9e5590f3281f…`（内核**不含** UFS，等同于之前的稳定版）。
设备稳定组合仍为 `vendor_boot-chenfeng-ipad-noroot.img`（`ea0ca795…`）+ `Mu-chenfeng-crumb2.img`（`26b8576f…`）。
