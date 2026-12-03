# Keep On Fighting · 加训闯关小游戏（Godot 4.2+）

## 运行
用 Godot 4.2 或更新版本打开本文件夹（选 `project.godot`），第一次打开会自动导入图片，然后按 F5 运行。
入口是测试菜单 `scenes/menu.tscn`：先选陪伴角色和关卡，再开始。

## 玩法
- 操作：A/D 或 ←/→ 移动，空格/W 跳跃（按住跳得更高），Esc 暂停，R 重来；屏幕上的触屏按钮也能用鼠标点。
- 目标：在限时内收集够数据芯片，然后进入终点门 → **通过**。
- 失败：体力（3 格）耗尽，或时间到。碰到尖刺或无人机、掉进坑里都会扣 1 格体力（掉坑会回到最后站稳的位置）。
- 从上方踩无人机可以击破它。

| 关卡 | 地图宽度 | 限时 | 芯片要求 |
|---|---|---|---|
| 基础训练 | 64 格 | 90 秒 | 6 / 8 |
| 进阶训练 | 80 格 | 100 秒 | 8 / 11 |
| 极限训练 | 96 格 | 110 秒 | 10 / 13 |

## 接入主线
```gdscript
# 在基地训练室里：
GameState.minigame_finished.connect(_on_training_done)
GameState.start_minigame(引路人序号, 关卡序号, "res://scenes/base.tscn")

func _on_training_done(r: Dictionary) -> void:
	if r.passed:
		pass  # 主能力 +4，另外 6 点让玩家自由分配
```
`r` 里有：passed、level、level_name、chips、chips_total、need、time_used、reason、companion。
设置了第三个参数（返回场景）以后，点「退出」会回到那个场景；不设置就回到测试菜单。

## 修改内容
- **关卡**：`scripts/levels.gd` 用文本画地图（图例写在文件开头）。在 `LEVELS` 里加一项就是一个新关卡。
- **角色名字**：`scripts/game_state.gd` 里的 `COMPANIONS`。
- **手感**：`scripts/player.gd` 开头的常量（速度、跳跃力、无敌时间等）。
- **角色动画**：`assets/characters/cX/`，每张动作表切成了 5 行 × 4 帧：
  idle / run / jump / attack / hurt。现在的用法：attack 行用作过关欢呼，hurt 行前 2 帧用作受击、后 2 帧用作倒地失败。
