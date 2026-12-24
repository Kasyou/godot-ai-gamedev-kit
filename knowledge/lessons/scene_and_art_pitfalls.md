# 3D 场景搭建、光照阴影与摆件防翻车手册

> 汇总自多轮 Neo-PSX 室内/街区/角色实战复盘。**核心铁律：所有摆位与尺寸必须基于实测世界 AABB 与接触面约束，严禁靠人眼盲猜坐标。**

---

## 一、 建筑结构、外墙与防“火柴盒”

1. **人体尺度与碰撞解耦**：`4.0m` 模数室内空旷像仓库，住宅按 `0.80` 缩成 **`3.2m` 模数**（层高 `~3.2m`、门高 `~2.03m`），家具保持 `1.0` 实尺。`CollisionShape3D` 节点禁止 `scale`，直接把缩放后尺寸写入 `BoxShape3D.size`。
2. **禁止零厚度“纸片墙”**：外部直墙模块常见厚度 `0.0m`。应使用原生 `BoxMesh` 实体厚墙（内 `0.15m` / 外 `0.30m`）+ `wall_corner_fill`（`t/2 × h × t/2`）+ `ceiling_edge`/`ceiling_corner` 收口 + 顶层不透明双面实体屋顶封板（防单面天花透阳光）。
3. **外墙贴图无缝 & 消 Z-fighting**：
   * 禁止对固定 UV 的砖/灰泥墙片做非均匀拉伸（会造成门窗周围拼布色块且切窗）；改用世界坐标 UV（`use_world_uv = true` + Nearest）实体拼块，按实测窗/门框尺寸精确留洞。
   * **外立面退距**：外墙盒内表面须比对应室内墙面**外退 `15~18mm`**（消除红砖/灰泥透穿闪烁），外接缝适度**外扩 `20~25mm`** 盖严竖向接缝条。
4. **门洞勒脚与假窗规避**：外墙 `BasePlinth` 必须在门洞处断开；中近景/可进入建筑尽量用带 3D 凹槽厚度的立体窗模块，避免平面贴图假窗。
5. **楼梯、护栏与双倍偏移坑**：
   * 楼梯平台须做 `>= 0.20m` 厚实体楼板；斜栏杆裁剪须用平面插值切分三角形，收口在转角立柱中心内，避免木条斜刺进走廊。
   * 2F 防跌落碰撞盒严禁下探到 `1F` 高度形成透明空气墙。
   * 挂在已偏移到墙平面的 `WallBody` 下的门框碰撞盒，局部 `z` 须为 `0.0`（相对 `WallBody`），禁止重复叠加墙面偏移导致门框碰撞柱漂到房间中央。
   * 相邻房间共享墙仅留一面碰撞，避免双门框夹死半开门扇。

---

## 二、 光照、阴影与雾效（消除斜纹与穿墙光）

6. **太阳阴影穿透斜纹（青蓝斑马条纹）**：
   * **根因**：外部单面墙/天花/屋顶网格背向太阳时不投影，导致阳光穿墙叠加 `shadow acne`。
   * **已验证修复**：非玻璃结构网格统一设 `cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED`（玻璃保持 `SHADOW_CASTING_SETTING_OFF`），太阳光开 **PSSM 4 段**（`directional_shadow_mode = 2`），`shadow_bias = 0.08`、`shadow_normal_bias = 1.8`。
7. **禁止假白灯 & 路灯穿墙**：
   * 删除悬空无灯具的 `RoomLight_*` 大白灯；仅在实体灯具（壁灯/台灯）处挂微弱暖光（`energy = 0.45~0.55, range = 5.5~6.0m`）。
   * 室外路灯严禁用无阴影大范围 `OmniLight3D`（必穿墙照亮暗房），改用朝下 `SpotLight3D`（`shadow_enabled = true, spot_angle = 58°, spot_range = 12.5m, shadow_bias = 0.08`）+ 极小灯头辉光（`range <= 2.0m`）。
   * 手电筒主光开 `shadow_enabled = true`（`bias = 0.08, normal_bias = 1.6, energy = 2.2~2.5`），配弱无阴影 `FlashlightSpill` 柔化边缘。
8. **贴图分辨率与脏玻璃**：整屋共用 `256` 图集会糊成 `~32px/墙`，优先用 `1024` 档或世界 UV 独立平铺贴图。门窗玻璃表面替换为低亮微透明暗灰脏玻璃（关自发光、关投影），避免远处像发光灯箱。
9. **雾距与背景遮挡**：约 `80m` 阴冷街区参考 `fog_depth_begin = 11~14m`、`fog_depth_end = 44~54m`，尽头街口背后补远景围合楼防露虚空。

---

## 三、 家具标准化、AABB 校验与角色手部

10. **原点、正面与几何判别**：
    * 统一标准化原点 = 底部中心、正面 = `+Z`（并烘焙过高冰箱等异常缩放）；**但使用外部资产前仍须实测正面轴**，禁止盲猜（如炉灶/收音机/电视/空调出风口/路牌正面）。
    * 可动部件按子 AABB 相对柜体判别：高 `< 12%` → 上盖；高 `< 0.35m` 且 `< 50%` → 抽屉；其余 → 合页门。门板/抽屉独立挂 `StaticBody3D + 交互脚本`，不计入主体盒碰撞。
11. **11 条摆件校准要点**：详见 [../build_rules.md](../build_rules.md) 第 9 节（树干细碰撞+树池、敞门车拆双盒、壁灯离门框 `≥0.15m`、厨房主通道 `≥0.90m`、空调架 `0mm` 贴合、分体花盆根茎居中入土、禁止微缩落地设备/箱体、静物与可拾取 `Interactables/` 分层、正面点积 `>0.7`、同房零穿模 `AABB`、校验覆盖装饰与扫掠）。
12. **通用世界 AABB 与重叠函数（GDScript）**：
    ```gdscript
    func world_aabb(n: Node3D) -> AABB:
        var lo := Vector3(INF, INF, INF)
        var hi := Vector3(-INF, -INF, -INF)
        var found := false
        for c: Node in n.find_children("*", "MeshInstance3D", true, false):
            var m: MeshInstance3D = c as MeshInstance3D
            if m.mesh == null: continue
            var b: AABB = m.global_transform * m.get_aabb()
            lo = lo.min(b.position); hi = hi.max(b.end); found = true
        return AABB(lo, (hi - lo).max(Vector3.ZERO)) if found else AABB()

    func overlap(a: AABB, b: AABB) -> Vector3:
        return (a.end.min(b.end) - a.position.max(b.position)).max(Vector3.ZERO)
    ```
13. **第一人称手部与第三人称切换**：不可从第三人称连指手套手直接抠图当第一人称手；严禁加会照亮世界的 `HandFill` 补光；袖子用双面无光材质防背光变黑；`SpringArm3D` 排除玩家自身 RID，切换视角时同步更新相机、身体、手部、射线与放置控制器引用。
14. **全局自发光卫生（防暗房发光纸箱）**：部分第三方 FBX/GLB 自带 `emission_enabled = true` 或 `unshaded` 材质，暗室中会诡异发亮。必须在 `--smoke-test` 中全树扫描材质，除白名单（灯芯/UI/引导框）外全部清零。
15. **空心抽屉内腔 vs `swap_mesh`**：`closed.glb ↔ open.glb` 切换易跳贴图或丢前面板，高频文件柜/抽屉应改用真 `slide_node` 独立抽屉（如 `0.42m` 行程）；焊死主力家具须在 Blender 挖出 **5 面密封空心内腔** 并贴匹配色温的 `48×48` 粗糙木/旧钢 PSX 肌理，杜绝漏底与死黑。
16. **门闩随门扇运动 + 静态锁扣**：严禁把门闩留在墙面世界坐标导致开门后悬空。活动门闩须挂在旋转门扇节点下随门开合，静态锁扣挂在门框/静墙侧。
17. **斜贴低台阶被滑走**：`_try_step_up()` 若只沿 `move_and_slide()` 后的切向速度探测，玩家斜按 `W` 贴着路缘石/门槛会被导向滑走。须围绕**移动意图向量**发射 `[0°, ±20°, ±40°]` 扇形探测，配合 `inward.dot(intent) >= 0.20` 过滤擦边墙面，并在后探射线开启 `hit_from_inside = true` 自动排除整面实墙。
18. **`CanvasLayer` 分层顺序（统一复古质感 + 锐利文字）**：`Viewmodel SubViewport` 放 `layer = 99`（位于 `480p PostFX` `layer = 100` 下方，让双臂/道具吃到统一抖色），边缘生理暗角 `101`、原生字幕 `102`、3D 背包 UI/提示 `105` 放 `PostFX` 上方保锐利。
19. **手电动态汇聚 + 贴墙回缩 & 阴影偏移收紧**：手电筒光束动态朝准星中心射线命中点汇聚，贴墙时略微后缩防穿墙漏光；确认非玻璃结构件全部开 `DOUBLE_SIDED` 投影后，可将偏移收紧至 `Sun 0.04/0.75`、`Flashlight 0.04/0.60`。
20. **低位边缘持物构图 & `3.2m` 室内正常人移速**：手持斧头/提灯不要高举正中挡视野，保持低位偏侧确认存在感即可，开 `Tab` 时尽量维持自然持姿不拧麻花手腕；`3.2m` 住宅室内 `walk = 4.0 m/s` 像滑冰飙车，建议降至 `walk = 2.5 / sprint = 4.6 / crouch = 1.35 m/s`（烟测用相对 `walk_speed` 比例断言）。
