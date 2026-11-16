# 猫砂 Forever Cat Litter

<img src="docs/logo.png" width="96" alt="Forever Cat Litter" />

**无限服（WoW Forever，接口 16001）** 德鲁伊专用监控：全形态资源条、连击点、变形次数、清晰预兆提示、
猫德循环提示，以及取代游戏自带冷却管理器显示的冷却图标排。内置简体中文和英文。[English](README.md)

> **状态：0.1.0，尚未进游戏验证。** 代码通过了离线测试（带 secret 值的模拟客户端），但还没有在真实
> 客户端里跑过。第一次进游戏请按 `docs/verification.md` 逐项验收。

## 致 Kuron

图标里的猫是献给 **Kuron** 的。他是德鲁伊 Discord 社区的贡献者，一年前离开了我们。
谢谢你为德鲁伊们做的一切。

![主题](docs/mockup.png)

*六个主题在猎豹形态、经典布局下的样子。这是按插件自身数值画的示意图（`tools/mockup.py`），不是游戏截图：图标是占位色块。*

## 功能

| | |
|---|---|
| **资源条** | 主资源条跟随形态：猎豹能量、熊怒气、其他形态法力。猫/熊形态下另有一条细法力条；熊和人形态下有一条细的「后台能量」条，显示猎豹形态攒着的能量（可单独一条，也可叠在主资源条下面）。 |
| **连击点** | 五格（方块、柔边、圆形、菱形、猫爪），按无限服的规则跟随目标。 |
| **变形计数** | 当前蓝量还够变形几次、还够用几次变形之力（猎豹形态）。战斗中实时更新。 |
| **清晰预兆提示** | 资源条外圈脉冲发光、触发闪光、计时线、大图标、可选音效。战斗中可用，无需设置冷却管理器。 |
| **猫德循环提示** | 五个固定格子，满足条件时点亮：撕扯/斜掠即将结束（或不在目标身上）、4/5 星撕咬的能量达标、变形之力能量不高于阈值、攒能量。不是跑马灯。每项有开关；数值有「纯猫/撕碎」和「混合/爪击」两套预设，可自行修改。 |
| **冷却图标排** | 资源条上下各一排。默认镜像游戏冷却管理器（上排「核心」、下排「功能」）并隐藏它的栏，所以仍然在游戏自带设置里挑选冷却。也可以用自定义列表：法术 ID、饰品栏。 |
| **主题与布局** | 六个主题（野性、Ellesmere、暴雪、午夜、小猫、极简）和五种布局（经典、紧凑、加宽、下置、叠底），之后每一项仍可单独修改。装了 LibSharedMedia 时可选用其中的材质和字体。 |
| **EllesmereUI** | 跟随它的强调色、在它的设置里添加页面、可在它的解锁模式里移动；当它的冷却管理器接管了游戏冷却栏时，本插件不去碰那些栏。不装 EllesmereUI 也完全可用。 |
| **配置** | 按角色选择，可复制、重置，支持文本导出/导入（只解析，不执行）。 |

## 安装

把 `ForeverCatLitter` 文件夹复制到 `World of Warcraft/_forever_/Interface/AddOns/`，或者在仓库目录执行：

```powershell
powershell -ExecutionPolicy Bypass -File tools\install.ps1 -Game "C:\Program Files (x86)\World of Warcraft\_forever_"
```

然后 `/reload`，输入 `/fcl` 打开设置。

## 命令

| 命令 | |
|---|---|
| `/fcl` | 打开设置 |
| `/fcl unlock`、`/fcl lock` | 移动监控 |
| `/fcl preview cat\|bear\|caster\|moonkin\|off` | 用示例数值预览某个形态下的样子 |
| `/fcl reset` | 重置位置 |
| `/fcl status` | 查看检测结果（冷却管理器、EllesmereUI、曲线、最近的错误） |
| `/fcl debug` | 开关调试信息 |

## 战斗中是怎么工作的

无限服用的是新版插件 API：战斗中能量、冷却时间和光环都是 secret 值，插件可以显示但不能比较。
本插件完全按这条规则设计：资源条直接吃原始值；次数和阈值用引擎求值的阶梯曲线；减益计时用引擎驱动的
AuraContainer 按钮。细节和尚未验证的部分见 `docs/api-notes.md`。

## 开发

```bash
glua tests/run.lua          # 离线测试（Lua 5.1，gopher-lua 即可）
python tools/locales.py     # 检查每条文本都有中文翻译
python tools/make_textures.py   # 重新生成材质和图标
```

先读 `docs/spec.md`、`docs/architecture.md`、`docs/api-notes.md`。

## 致谢与许可

GPL-3.0（见 `LICENSE`）。游戏数据与循环规则来自 [wowsims Forever](https://github.com/wowsims/forever)。
API 调研参考了 Durts 的 [Catnip](https://github.com/DurtsGaming/Catnip)、
[ForeverAuras](https://github.com/neroxrw/foreverauras)、
[EllesmereUI](https://github.com/EllesmereGaming/EllesmereUI) 和
[Lychee Dev](https://github.com/Follen/Lychee-Dev)。部分材质和字体来自 ForeverAuras；
`NOTICE.md` 列出了每个第三方文件及其许可，以及一个待确认的问题。
