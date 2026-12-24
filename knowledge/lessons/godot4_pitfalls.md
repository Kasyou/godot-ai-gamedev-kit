# Godot 4 / GDScript 技术与管线实坑库

> 基于 Godot 4.7/4.8 实战整理。按 **【踩坑】→【根因】→【已验证做法】** 归档。

---

## 一、 CLI、导入与无头运行

1. **Windows Steam 版 Godot 4.8 无头日志**：Steam 版是 GUI 二进制，无独立 `*_console.exe`。自动化检测必须加 `--headless --path . --log-file logs/<name>.log -- <args>`，事后同时检查 `$LASTEXITCODE` 和日志文件，不可假设 stdout 会回显。
2. **编辑器并发写坏 `.godot` 缓存**：编辑器开着时跑 `--headless --import` 或生成器会并发写乱缓存，导致 Error 面板爆出上千条 `progress_dialog.cpp` 断言。**红线：跑导入/生成前确认编辑器已关闭**；修坏缓存时：关编辑器 → 删 `.godot` → 单次 `--headless --import --quit-after 600` → 再开编辑器。
3. **目录残留 `.blend` 阻塞无头导入**：扫描到 `.blend` 会触发 `Blender path is invalid...` 导致整批 GLB 不生成 `.import`。**红线：项目资产目录只放 `.glb/.fbx`，严禁残留 `.blend`**。
4. **`--headless` 无法截渲染图**：headless 模式保存的视口图为空。出图验收必须**非 headless**启动窗口：
   ```powershell
   & "<GODOT_EXECUTABLE>" --path . --resolution 1400x900 --log-file logs/capture.log -- --capture-screenshots
   ```
   ```gdscript
   add_child((load(scene_path) as PackedScene).instantiate())
   await get_tree().process_frame
   await get_tree().process_frame
   await RenderingServer.frame_post_draw
   get_viewport().get_texture().get_image().save_png(out_png)
   ```
5. **`--quit-after` 帧数与 Parse Error 卡死**：导入用 `--import --quit-after 600`；多帧 `await` 生成器给足 `--quit-after 30000`；脚本有 Parse Error 不会执行 `quit()`，调试时加 `--quit-after 8` 强制退出拿 `SCRIPT ERROR`；语法检查用 `--headless --path . --check-only --script res://xxx.gd`。
6. **命令行传参规范**：带 Autoload 的工程不可直接 `--script test.gd`（会报 `Identifier not found`），应通过主场景检测 `OS.get_cmdline_user_args()` 中的 `--smoke-test`（参数放在 `--` 之后）。

---

## 二、 场景序列化、编码与资产导入

7. **`PackedScene.pack()` 漏掉运行时节点**：运行时 `add_child()` 的节点默认 `owner = null`，`pack()` 会直接忽略（表现为碰撞体/脚本丢失）。**所有需保存的节点必须设 `node.owner = scene_root` 再 `pack()`**。
8. **编辑器无法编辑打包子场景节点**：主场景实例化打包子场景后默认是黑盒，需在保存主场景前调用 `root.set_editable_instance(node, true)` 写入 `[editable path=...]`，才可在编辑器直接展开拖拽子建筑/道具。
9. **禁止连同 GLB 实例子节点一起保存**：`add_child(glb_inst)` 后再修改内部节点并 `pack()` 会造成重名/嵌套实例冲突。**正确做法**：提取 `MeshInstance3D` 的 `mesh`、`material_override`、`surface_override_material` 与 `global_transform` 到普通 `MeshInstance3D`，设 `owner` 后保存。
10. **PowerShell UTF-8 BOM 破坏 `.tscn` & 中文乱码**：`Set-Content -Encoding utf8` 会写入 BOM，引发 `res://xxx.tscn:1 - Parse Error: Expected '['`。**红线：脚本写 `.tscn/.tres/.gd` 统一用 Python `open(..., "w", encoding="utf-8", newline="\n")`**。
11. **FBX 灰模贴图未关联 & 黑色 `baseColorFactor`**：
    * 外部 FBX 常把贴图放在同目录同名 `.png/.jpg`（大小写不一），需按文件名大小写不敏感匹配并套 `StandardMaterial3D`（`TEXTURE_FILTER_NEAREST`）。
    * 部分批转 GLB 即使绑定了 `albedo_texture`，`albedo_color` 仍为纯黑 `(0,0,0)` 会把贴图乘黑；检测 `(r+g+b) < 0.08` 时抬回纯白再叠 tint。
12. **双面屋顶被 `CULL_BACK` 剔除**：部分屋顶法线朝内、原材质 `cull_mode = 2`（DISABLED）。替换材质前须读取原 `cull_mode`，必要时保留 `BaseMaterial3D.CULL_DISABLED`。
13. **着色器覆盖 Nearest 滤波**：sampler 写了 `filter_linear_mipmap_anisotropic` 会让 128px 贴图变糊；应改用 `filter_nearest_mipmap_anisotropic`（见 `templates/shaders/psp_chunky/psp_chunky_nearest.gdshader`）。

---

## 三、 GDScript 4 语法、数学与骨骼坑

14. **Variant 禁止用 `:=` 强推断**：字典、`for x in array`、`get_active_material(0)`、`get_shader_parameter()` 返回 `Variant`，用 `:=` 会报 Parse Error。**必须显式声明类型**。
15. **不存在 `Basis.abs()` 与 `Skeleton3D.reset_bone_pose_rotation()`**：轴对齐 AABB 把两角点做 `global_transform * point` 取 `min/max`；骨骼复位用 `get_bone_rest(b)` 与 `set_bone_pose_rotation(b, rest_q)`。
16. **`.tscn` Transform3D 行主序 vs 运行时列向量**：`.tscn` 文本前 9 个浮点按行写基矩阵，运行时 `basis.x/y/z` 才是列向量轴。**禁止文本手算 yaw**，直接打印 `basis.x/y/z` 核对。
17. **协程 `await` 与 `look_at()` 时序**：含 `await` 的辅助函数调用处必须也写 `await`；`extends SceneTree` + `await process_frame` 易超时，测试场景优先用 `extends Node` 的 `.tscn`；`cam.look_at()` 必须在 `add_child(cam)` 之后调用。
18. **按名称绑定的 `Skin` 与 `ArrayMesh` 重建**：部分 GLB `Skin.get_bind_bone(i)` 全为 `-1`（实为 `get_bind_name(i)`），`bake_mesh_from_current_skeleton_pose()` 会返回 `null`，需用 `skeleton.global_transform * skeleton.get_bone_global_pose(b) * skin.get_bind_pose(b) * vertex` 手动蒙皮；`add_surface_from_arrays()` 不继承源材质，建完须立即 `surface_set_material(0, mat)`。
19. **物理与视觉常规坑**：
    * `BoxShape3D.size` 写实际尺寸，`CollisionShape3D` 禁止二次 `scale`。
    * `SphereMesh.new()` 只改 `radius` 不改 `height = 2 * radius` 会拉成 1m 细针。
    * `CPUParticles3D` 须用 `QuadMesh` + `TRANSPARENCY_ALPHA` + `BILLBOARD_PARTICLES` + `UNSHADED`。
    * 地板平面须高出地面 `Ground` 至少 `0.02m`；算自动相机包围盒时跳过 `Ground` 和 `Label3D`。
20. **Viewmodel `SubViewport` FOV 不同步裁切背包/道具**：切入 `Tab` 整理态（FOV `50°`）时若按旧视角（`75°`）先算距离再切 FOV，会被长焦裁掉上下沿。**正确做法**：抽出 `_sync_vm_fov() -> bool`，在 `_compute_fitted_pose()` 之前调用，并在 `_process()` 帧首监听 FOV 变化即时重算 `_active_pose`。
21. **低分辨率后处理把字幕/小字糊成马赛克**：小字提示与汉字字幕若经 `480p` 全屏后处理缓冲降采样，阅读感极差。**正确做法**：将字幕、物品提示与 HUD 文本独立放到高序号的原生分辨率 `CanvasLayer` 上。
22. **`git worktree` 并行禁止共享 `.godot/` 符号链接**：多个 Godot 进程并发读写同一个 `.godot/imported/` 会损坏缓存。须把 worktree 建在仓库同级兄弟目录（防递归扫描），并用 `robocopy /MIR` 单向物理拷贝独立 `.godot/imported/` 副本（执行前确保无 Godot 进程运行）。
23. **`vertex_lighting` 导致大平板丢失光池**：在 `32m–160m` 未细分路面/广场上开 `vertex_lighting` 会让手电和路灯光池彻底消失。`psx_surface.gdshader` 须改用逐像素 `diffuse_lambert`。
24. **`main.gd` 巨石膨胀 & 逐帧 `surface_get_arrays()` 卡顿**：数万行烟测与截图代码塞在 `main.gd` 会拖慢每次 `F5`；应拆出独立 `main_smoke_suite.gd` / `main_capture_suite.gd` 仅在 CLI 参数下动态 `load()`（`main.gd < 100` 行）。3D 背包拖拽/悬停时须按 **`Mesh.get_rid()` 缓存**顶点与三角面，禁止逐帧调 `surface_get_arrays()`。
25. **自定义低清像素贴图误开有损压缩 + `RuntimeMode` 竞态**：检查 `assets/custom/**/*.png.import` 保持 `compress/mode=0` 无损；将 `--smoke-test`/`--capture*`/`headless` 判定收拢进单一 `RuntimeMode` 静态类，防止子系统 `_ready()` 覆盖先前的 `setup()`。
