# godot-ai-gamedev-kit

![Status](https://img.shields.io/badge/status-WIP%20personal%20notebook-blue)
![Engine](https://img.shields.io/badge/Godot-4.x%20(4.8%20tested)-478cbf)
![Style](https://img.shields.io/badge/style-Neo--PSX%20%2F%20Retro%203D-555555)

一份持续演进的个人工程笔记与可复用 Agent Skills 库，专门沉淀 **AI 辅助开发 Godot 4（Neo-PSX / 复古 3D）游戏** 过程中踩过的实坑、硬规范与参考代码。

> **定位说明**：这是一个 **持续完善中的个人笔记（WIP）**，不包含任何具体游戏项目剧情、关卡名称或第三方模型/贴图资产。目前覆盖 **3D 场景搭建与光影 Look-Dev、跨包资产规整、多会话 `git worktree` 并行协作、Viewmodel 防穿模与 3D 物理容器/背包规范**；后续随着敌人 AI 与完整生存玩法继续打磨成熟，再按模块增量补充。

---

## 目录结构

```text
godot-ai-gamedev-kit/
├── README.md
├── CHANGELOG.md
├── skills/                                        # 8 个即插即用的 Agent Skills（可拷入任意项目 .agents/skills/）
│   ├── godot-ai-dual-session-workflow/            # 策划监修 × 短上下文施工会话 + 总控×CLI 工人分波流
│   │   └── SKILL.md
│   ├── godot-git-worktree-parallel-dev/           # git worktree 多会话并行与独立 .godot/imported 缓存隔离
│   │   └── SKILL.md
│   ├── godot-performance-and-test-architecture/   # <100 行瘦身 main.gd、按需测试套件、RuntimeMode 与热路径缓存
│   │   └── SKILL.md
│   ├── godot-scene-lookdev-and-antifakegreen/     # 真实 F5 组合态审图、CanvasLayer 分层、双面阴影与扇形防卡脚
│   │   └── SKILL.md
│   ├── godot-3d-scene-and-prop-rules/             # 实体厚墙、防 Z-fighting、11 条标杆摆件与 AABB 门禁
│   │   └── SKILL.md
│   ├── godot-psx-asset-pipeline/                  # 跨包去塑料感、脏玻璃、Blender 空心内腔拆件与筛选瘦身流
│   │   └── SKILL.md
│   ├── godot-viewmodel-subviewport-and-3d-inventory/ # Viewmodel SubViewport 分层、FOV 同步、SAT OBB 背包与移速基线
│   │   └── SKILL.md
│   └── godot-diegetic-containers-and-doors/       # 三层物理容器、随动门闩、交互优先精度、虚影稳放与自发光卫生
│       └── SKILL.md
├── knowledge/                                     # 精炼经验总纲与按主题拆分的踩坑手册
│   ├── EXPERIENCE.md                              # 每次开工必读的最高频总红线
│   ├── build_rules.md                             # 3D 建筑、室内硬装、碰撞、家具与标杆摆件规则
│   └── lessons/
│       ├── godot4_pitfalls.md                     # Godot 4.x / GDScript / Steam 无头 / vertex_lighting / 缓存与序列化
│       ├── scene_and_art_pitfalls.md              # 实体厚墙、分层栈、手电汇聚、室内移速与扇形防卡脚
│       └── ai_collab_pitfalls.md                  # 组合态审图铁律、总控×CLI 工人波次、worktree 白名单与 Git 纪律
└── templates/                                     # 零耦合开局模板、工具脚本与着色器
    ├── AGENTS.md.template                         # 自动加载项目约束卡模板（≤40行）
    ├── PROJECT_MEMORY.md.template                 # 跨会话持久项目记忆锚点模板
    ├── tools/
    │   └── worktree_helper.ps1                    # 通用 Godot 4 git worktree + 独立缓存克隆脚本
    ├── scripts/
    │   ├── runtime_mode.gd                        # 统一 CLI / 自动化模式静态判定类
    │   ├── psx_asset_normalizer.gd                # 跨包 @tool 材质规整器（脏玻璃/去塑料高光/双面投影）
    │   ├── fps_stepup_controller.gd               # 写实移速 + 扇形意图防卡脚第一人称控制器 + 真阴影手电
    │   ├── world_noise_bus.gd                     # 通用带 TTL 衰减的 3D 世界噪音事件总线
    │   └── procedural_sfx.gd                      # 零外部音频依赖的程序化 SFX 合成模板
    └── shaders/
        ├── psx_480p_steady/                       # 480p 稳态复古套件（已去 vertex_lighting 保大面光池）
        ├── psp_chunky/                            # Nearest 世界 UV、双面材质与玻璃着色器
        └── diegetic/
            └── vital_vignette.gdshader            # 分通道着色（红=血量 / 冷灰=疲劳与饥饿）边缘暗角
```

---

## 当前成熟度（WIP 路线图）

- [x] **AI 协作流**：双会话分工、`PROJECT_MEMORY.md` 锚点、`git worktree` 并行缓存隔离、总控审图 × CLI 工人分波流、**组合态审图铁律**
- [x] **测试与性能架构**：`<100` 行瘦身 `main.gd` 动态加载烟测/截图套件、`RuntimeMode` 统一判定、`Mesh` RID 缓存、无损像素贴图门禁
- [x] **3D 场景与光影 Look-Dev**：`3.2m` 人体尺度、防纸片墙与 Z-fighting、`CanvasLayer` 分层栈、逐像素漫反射（去 `vertex_lighting`）、动态手电汇聚与双面投影、11 条标杆摆件门禁
- [x] **PSX 资产管线**：跨包去塑料感规整、脏玻璃替换、Blender 批转/拆件/5 面空心内腔、1:1 展厅验收、离线筛选台瘦身
- [x] **Viewmodel 与物理容器/背包规范**：`SubViewport` 层序与 FOV 同步、低位边缘持物与 `2.5 m/s` 室内移速、SAT 15 轴 OBB 背板锚定 3D 背包、三层容器/随动门闩/交互优先精度
- [x] **基础感官反馈模板**：分通道生理暗角着色器、通用世界噪音总线
- [ ] **正式 NPC / 敌人 AI 动画（Mixamo）与完整感知循环**（待后续打磨成熟后沉淀）
- [ ] **程序化环境音效与昼夜调度模板**（待后续打磨成熟后沉淀）

---

## 快速接入新项目

1. 将需要的技能文件夹复制到目标 Godot 项目的 `.agents/skills/`（适用于支持 `SKILL.md` 的 Agent 工具，如 Antigravity / OpenCode / Claude Code）。
2. 将 `templates/AGENTS.md.template` 复制为项目根目录 `AGENTS.md`，填入你的 Godot 可执行文件路径（Windows Steam 版无独立 `*_console.exe`，详见 `knowledge/lessons/godot4_pitfalls.md`）。
3. 将 `templates/PROJECT_MEMORY.md.template` 复制为 `docs/PROJECT_MEMORY.md`，并在 `docs/` 中按需引入 `knowledge/` 里的规范。
4. 按需复制 `templates/shaders/` 与 `templates/scripts/` 到新项目，检查 `@export` 路径参数即可直接使用。

---

## 维护原则

- **只存可复用方法论，不存具体项目资料**：每次迭代只提取经实机验证有效的规则、坑点、参数与通用模板，严禁混入项目剧情、第三方资产或本机绝对路径。
- **高频规则瘦身**：始终保持 `EXPERIENCE.md` 与项目 `AGENTS.md` 短小精炼，详细案例下沉到 `knowledge/lessons/` 按需查阅，避免撑爆 Agent 上下文。

---

*English summary: Personal WIP notebook containing reusable Agent Skills, Godot 4 (Neo-PSX / retro 3D) engineering rules, scene look-dev & anti-fake-green validation guidelines, decoupled shaders, and starter GDScript templates. No game-specific lore, private paths, or third-party assets are included.*
