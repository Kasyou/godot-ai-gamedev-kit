# Godot 4 跨项目开发经验与施工总红线（EXPERIENCE）

> 精炼高频必读版。具体原理、实测尺寸与代码片段见 `lessons/` 下的 3 份专题手册：
> * 技术与管线坑：[lessons/godot4_pitfalls.md](lessons/godot4_pitfalls.md)
> * 3D 场景与美术坑：[lessons/scene_and_art_pitfalls.md](lessons/scene_and_art_pitfalls.md)
> * AI 协作防翻车：[lessons/ai_collab_pitfalls.md](lessons/ai_collab_pitfalls.md)

---

## 一、 环境、渲染与无头运行铁律

1. **Windows Steam 版 Godot 4.8 无头日志**：
   * Steam 版无独立 `*_console.exe`，运行 `--headless --import` 或 `--smoke-test` 时**必须附带 `--log-file <路径>`**，并同时检查 `$LASTEXITCODE` 与日志文件。
   * **禁止并发**：打开 Godot 编辑器时严禁跑 `--headless --import` 或场景生成器；导入前必须清掉项目目录内残留的 `.blend`。多会话并行须用兄弟目录 `git worktree` + 独立物理拷贝 `.godot/imported/`。
2. **截图验收必须非 headless（反假绿）**：
   * `--headless` 视口输出为空，截图验收必须正常窗口启动（`--resolution 1400x900`），等待两帧 `process_frame` + `RenderingServer.frame_post_draw` 后保存 PNG 并亲眼审查。
   * 截图模式严禁修改 `WorldEnvironment`、`Sun`、`exposure`、雾距或任何灯光能量（用 `_env_snapshot()` 断言未篡改）。
3. **480p 稳态复古着色器参数**：
   * `renderer/rendering_method = "gl_compatibility"`，`default_texture_filter = 0`（Nearest）。
   * `psx_surface.gdshader`：`affine_strength = 0.0`、`snap_resolution = 0.0`（防长玩眩晕）。
   * `post_psx.gdshader`：`target_height = 480.0`、`color_levels = 24.0`、`dither_strength = 0.3`。
   * 世界 UV 墙面使用 `psp_chunky_nearest.gdshader`（勿用会线性过滤变糊的原版线性采样 shader）。
4. **真阴影与杜绝穿墙假光**：
   * 单面墙/天花/屋顶网格须开启 `SHADOW_CASTING_SETTING_DOUBLE_SIDED`，太阳光开启 **PSSM 4 段**（`directional_shadow_mode = 2`），`shadow_bias = 0.08`、`shadow_normal_bias = 1.8`，消除斜向太阳条纹。
   * 手电筒主光 `shadow_enabled = true`（`bias = 0.08`, `normal_bias = 1.6`）；室外路灯用朝下 `SpotLight3D`（`shadow_enabled = true`）防穿墙透光；禁止无实体灯具的悬空大白灯。
5. **文本编码红线**：Python 写 `.tscn/.tres/.gd` 一律使用 `encoding="utf-8", newline="\n"`（无 BOM）；**严禁使用 PowerShell `Set-Content -Encoding utf8`**。

---

## 二、 3D 建筑、模数与家具物理铁律

1. **人体尺度与防“纸片墙/火柴盒”**：
   * 住宅推荐 `3.2m` 模数（`0.80` 建筑缩放，家具保持 `1.0` 实尺）。
   * 外部直墙常见厚度 `0.0m`，侧看必穿帮！须用实体厚墙（内 `0.15m`/外 `0.30m`）+ `wall_corner_fill` + `ceiling_edge` + 坡屋顶/山墙/门廊/女儿墙/踢脚线。
   * 外墙装饰板用世界坐标 UV，内表面比室内墙面外退 `15~18mm`（消 Z-fighting），外接缝扩 `20~25mm` 盖严端头；门口处断开 `BasePlinth`。
2. **防 Z-fighting & 碰撞规范**：
   * 室内地板须比地面 `Ground` 抬高至少 `0.02m`；同一可见面只由一块几何提供。
   * `BoxShape3D.size` 写实际尺寸，`CollisionShape3D` **禁止二次 `scale`**；运行时生成并要 `PackedScene.pack()` 保存的节点**必须设 `node.owner = scene_root`**。
   * 低台阶不卡脚：`_try_step_up()` 沿移动意图做**扇形多方向探测（`0/±20/±40°`）** + 多高度前探（`0.03/0.09/0.17/0.25m`）+ 法线朝内滤波（`dot >= 0.20`），抬升后用短计时器保持高度，**禁止叠加额外水平 `move_and_collide()` 造成暴冲**。
   * **Viewmodel `SubViewport` 与 FOV 同步**：第一人称手臂/手持工具/3D 背包放独立透明 `SubViewport`（**`layer = 99 < PostFX 100 < UI 101/102/105`**，既统一 480p 复古质感又保原生字锐利）；动态同步环境光与手持暖光；计算 `Tab`/`Q` 背包取景前**必须先同步相机 FOV**。
   * **禁止大平板用 `vertex_lighting` + 正常人移速**：`psx_surface.gdshader` 用逐像素漫反射（否则大路面丢失手电/路灯光池）；`3.2m` 室内步行默认 **`walk = 2.5 / sprint = 4.6 / crouch = 1.35 m/s`**（`4.0` 会像滑冰）。
   * **瘦身入口 + 按需测试套件**：生产 `main.gd` 保持 `<100` 行，烟测与截图套件放独立 `.gd` 动态 `load()`；用 `RuntimeMode` 统一 CLI 模式判断。
   * **全局自发光卫生 & 组合态审图**：`--smoke-test` 扫描清零非白名单 `emission/unshaded`；**严禁只凭单件特写图放行**，必须验收真实双持与满载 `Tab`/`Q` 组合图。
3. **几何约束优先于手写坐标**：
   * 摆家具前先量真实世界 `AABB` 与实测正面轴（禁假定全为 `+Z`），按**接触面 → 功能组 → 禁区（窗洞/窗帘/暖气/门扇/`0.9m` 通道/柜门抽屉扫掠）**落位，并遵守 `build_rules.md` 11 条永久摆件校准规则。

---

## 三、 GDScript 4 与 AI 协作防翻车红线

1. **GDScript 严格类型坑**：字典、`for x in array`、`get_active_material(0)` 返回 `Variant`，**禁止用 `:=`**；`Basis.abs()` 不存在；含 `await` 的辅助函数调用处必写 `await`；`cam.look_at()` 必须在 `add_child()` 之后。
2. **实事求是与反假绿**：改动前先读取磁盘真实 `.tscn/.glb/.png`；自动校验须覆盖装饰件与可动扫掠且各分类计数 `> 0`，并以真实 `F5` 截图审查为准；同一方向连续两次失败立刻回退重估。
3. **保护手工成果与工作区整洁**：开放 `set_editable_instance(node, true)`，单图定向修改（禁止盲调全量 `main()` 覆盖手工场景）；只显式 `git add <本次文件>`；临时测试文件用完连同 `.gd.uid` 删除。
4. **跨包材质规整与资产瘦身**：非金属压制塑料高光（`roughness = 0.88..0.95, metallic = 0, NEAREST`）；修复黑 `baseColorFactor`；玻璃替换低亮脏玻璃（关自发光/投影）；删除废件前必交叉核对全部活跃场景引用。
