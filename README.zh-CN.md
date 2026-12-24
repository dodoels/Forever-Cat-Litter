<div align="center">

<img src="docs/logo.png" width="128" alt="猫砂" />

# 🐾 猫砂

**德鲁伊要看的东西，都在这一盆里。**

**无限服（WoW Forever）** 德鲁伊专用监控 · 接口 16001 · 简体中文 & English

[![CurseForge](https://img.shields.io/badge/CurseForge-Miao%20Litter-F16436?style=for-the-badge&logo=curseforge&logoColor=white)](https://www.curseforge.com/wow/addons/miao-litter)
[![新手盒子](https://img.shields.io/badge/%E6%96%B0%E6%89%8B%E7%9B%92%E5%AD%90-%E7%8C%AB%E7%A0%82-3B82F6?style=for-the-badge)](https://www.wclbox.com/games/1/PluginItem/37253?version=9)

[English 🇬🇧](README.md) · [盆里有什么](#-盆里有什么) · [安装](#-安装) · [命令](#%EF%B8%8F-命令)

</div>

---

> 🐱 **本插件为作者个人游戏使用。** 有任何反馈可以联系，但不保证实现。

## 🕯️ 致 Kuron

图标里的猫是献给 **Kuron** 的。他一年前因病长眠于月光林地。在魔兽怀旧服中，Kuron帮助维护和分享关于野德的社区资讯，帮助全球野德玩家在这个职业专精里获取了大量的知识以及乐趣。感谢他对德鲁伊社区做的一切。🧡

## 👀 先看一眼

![主题](docs/mockup.png)

<sub>六个主题在猎豹形态、经典布局下的样子。按插件自身数值画的示意图（`tools/mockup.py`），不是游戏截图，图标是占位色块。</sub>

## 📦 盆里有什么

### 🔋 资源条：任何形态都看得到蓝
主资源条跟着你变：猫是 ⚡ 能量，熊是 😤 怒气，其他形态是 💧 法力。它下面有一条尺寸永远不变的细行：
猫形态放 💧 法力，人形态放**后台能量**（变回猫时在等你的能量），熊形态两个都放、上下各半。

**切换形态时什么都不会跳。** 资源条、连击点行和徽章在任何形态下位置和尺寸都不变，变的只是里面的内容。

🌙 **五秒回蓝**（默认关）**：** 消耗法力后（变形也算），法力条会变暗五秒，随着完整回蓝恢复再亮回来。

⚔️ **平砍计时**和**公共冷却**各是一条细线，不抢地方；槌击排队时平砍计时线会变橙色。

❤️ **血条**和 🪄 **施法条**（都默认关）。

### 🔴 连击点
五个点平铺在资源条的宽度上，按无限服的规则跟随目标。方块、柔边、圆形、菱形……还有大大的**猫爪印** 🐾。

### 🔄 变形计数
*「还能再变一次吗？」* 不用心算。一个徽章告诉你蓝量还够变形几次，旁边还有小一号的格子，
你会的其他每个形态各一个，猫 → 熊 → 猫怎么切一眼就能算清。另一个徽章告诉你猎豹形态下还能用几次变形之力。
**战斗中**一样实时更新。

### ✨ 清晰预兆提示
节能施法一触发你就知道：资源条左右两侧各有一道蓝色光弧在跳动，外加闪光、计时线、大图标，想要的话还有音效。
不需要在冷却管理器里做任何设置。

### 🎯 猫德循环提示
不是「下一个按这个」的跑马灯，也不多占一排。提示就是**在对应技能的冷却图标上加一圈发光边框**，再加上能量条上的刻度：

| 位置 | 你会看到 | 什么时候 |
|---|---|---|
| 🩸 **撕扯** / **斜掠** | 减益剩余时间，以及红框 | 快掉了 |
| 🦷 **撕咬** | 金框 | 4 星或 5 星时能量够了 |
| 🦷 **撕咬** | 蓝框 | 4 星以上但能量还不够：攒着，先别花 |
| 💠 **变形之力** | 金框 | 冷却好了、蓝够、能量不高于阈值 |
| ⚡ **能量条** | 刻度线 | 4 星和 5 星撕咬的能量要求，以及变形之力的阈值 |

数值来自 wowsims 的野性循环。猫砂会根据天赋判断你是**纯猫 / 撕碎**还是**混合 / 爪击**
（点了撕碎攻击，撕碎的能量消耗会更低），自动用对应的那套数值；也可以手动指定，或者自己填。每一项都有独立开关。

目标是元素生物、亡灵或机械时，撕扯、斜掠、突袭和割伤上会先出现黄色 **?**，等你的流血打上去再判断：
变成红色 ❌ 就是免疫。这个功能在副本里不起作用。

### 🐻🌙 熊和枭兽的提示
其他形态也一样，数值来自 wowsims 的熊坦和平衡循环。

- 🐻 **熊**：**原始撕咬**就绪且怒气够时金框；**槌击**怒气到了亮金框（会给原始撕咬留够怒气），排队后显示绿勾；
  血量低时**树皮术**和**狂暴回复**亮金框；**割伤**和**挫志咆哮**显示剩余时间，其他职业的同类减益也算挫志。
- 🐻 熊的额外图标（默认关）：上排始终显示目标身上的降攻减益，没有时变红；**强效石盾药水**的剩余时间。
- 🌙 **枭兽**：**月火术**和**虫群**计时（人形态也有），日月蚀有层数时**星火术**发光，法力低时**激活**金框。
- ✨ **精灵之火**的剩余时间，每个形态都有；绿色 + 表示是别人上的。

### 🔊 施法音效
给自己的技能配上自己的声音：撕扯打出去咔哒一声，变形之力一声铃响。在「施法音效」页想加几条加几条：
选技能、填游戏目录里的 `.ogg`、`.wav` 或 `.mp3` 路径、选什么时候播放、点测试试听，还能给自己写个备注。

### ⏱️ 冷却图标排
资源条上下各一排图标，数据来自**游戏自带的冷却管理器**：「重要技能冷却」在上，「效能技能冷却」在下，顺序就是你在那里排的顺序。
上排永远只有一行、从中间向两边展开，而且只显示当前形态真正能放的技能（猫形态下不会出现原始撕咬，也不会出现星火术）。
想用自己的列表？加法术 ID 和饰品栏就行。

超出距离的技能会变色，图标上还能显示**按键绑定**（默认关）。

觉得方块太无聊？图标可以换成 ⚪ **圆形**或**圆角**，加边缘暗角或一点高光，边框也能单独设置。

> 💡 请在游戏设置里关掉游戏自带冷却管理器的*显示*，免得同样的东西看两遍。关掉之后猫砂仍然能读到你的列表。

### 🧿 追踪增益效果和追踪的状态栏
游戏的冷却管理器还有两个列表：**追踪增益效果**和**追踪的状态栏**。打开后猫砂也会显示它们：把你身上的增益显示成冷却图标上方的一排小图标，
或者监控下方的计时条，带剩余时间和层数。显示哪些和冷却图标一样，完全跟游戏的冷却管理器走；它没有的增益，也可以按法术 ID 自己添加，比如物品的效果。两个都默认关闭。

### 🎨 捏成你喜欢的样子
- **6 个主题** —— 野性、Ellesmere、暴雪、午夜、小猫、极简
- **5 种布局** —— 经典、紧凑、加宽、下置、叠底
- 材质、字体、边框、颜色、尺寸、模块顺序：选完主题之后每一项仍然可以单独改
- 装了 LibSharedMedia 的话，里面的材质和字体会自动出现
- 设置窗口里直接**实时预览**每个形态
- 按角色保存配置，支持复制、重置、文本导出 / 导入

### 🧪 实验性功能
单独一页，都默认关：
- **姿态变换修复**：在猎豹形态下再按 `/cast !猎豹形态` 这类宏，不会再卡两秒按不出技能。暴雪修复这个问题后，这个功能会删除。
- **施法延迟**：用滑块调整可以提前多久按下一个技能。

### 🤝 和 EllesmereUI 和平共处
跟随它的强调色，在它的设置里加一页，加入它的解锁模式；
当它的冷却管理器接管了游戏冷却栏时，猫砂不会去碰那些栏。不装 EllesmereUI 也完全能用。

## 🧩 监控的每一块

![布局](docs/mockup-layout.png)

<sub>监控的每一块。虚线框的默认关闭，要自己打开。</sub>

## 📥 安装

最省事：在 [新手盒子](https://www.wclbox.com/games/1/PluginItem/37253?version=9) 或 [CurseForge](https://www.curseforge.com/wow/addons/miao-litter) 安装，之后也会自动更新。

手动安装：

1. 把 `ForeverCatLitter` 文件夹复制到 `World of Warcraft/_forever_/Interface/AddOns/`
2. `/reload`
3. 输入 `/miao` 打开设置（或者 Esc → 选项 → 插件 → 猫砂）

在仓库目录下，一行命令完成复制：

```powershell
powershell -ExecutionPolicy Bypass -File tools\install.ps1 -Game "C:\Program Files (x86)\World of Warcraft\_forever_"
```

仅限德鲁伊：其他职业上插件什么都不做。

## ⌨️ 命令

| 命令 | 作用 |
|---|---|
| `/miao` | ⚙️ 打开设置 |
| `/miao unlock` · `/miao lock` | 🖱️ 移动监控 |
| `/miao preview cat`（或 `bear`、`caster`、`moonkin`、`off`） | 👁️ 用示例数值预览某个形态 |
| `/miao reset` | 📍 放回屏幕中间 |
| `/miao status` | 🔍 查看检测结果，以及最近的错误 |
| `/miao debug` | 🐛 开关调试信息 |

## 🧠 战斗中是怎么活下来的

无限服用的是新版插件 API：战斗中的能量、冷却时间和光环都是 **secret 值**，
插件可以*显示*，但不能*读取*。猫砂从头到尾都是按这条规则设计的：

- 📊 资源条直接拿原始值，自己画
- 🔢 次数和阈值是交给游戏引擎求值的阶梯曲线
- ⏳ 减益计时是由引擎驱动的按钮
- 💡 清晰预兆靠盯着技能消耗变成 0 来发现

完整的来龙去脉，包括哪些已经验证、哪些还只是推测，见 [`docs/api-notes.md`](docs/api-notes.md)。

## 🛠️ 开发者看这里

测试在本地跑，每次推送和发布前都要全部通过；打版本 tag 会自动打包并发布。

```bash
python tools/test_all.py        # 跑全部检查和测试，包括从每个已发布版本升级
glua tests/run.lua              # 离线测试（Lua 5.1，gopher-lua 即可）
python tools/check.py           # 检查 toc、职业限制、素材文件
python tools/locales.py         # 检查每条文本都有中文翻译
python tools/make_textures.py   # 重新生成材质和图标
python tools/mockup.py          # 重画主题示意图
```

先读 [`docs/spec.md`](docs/spec.md)、[`docs/architecture.md`](docs/architecture.md) 和
[`docs/api-notes.md`](docs/api-notes.md)。

## 👤 作者

**@SOSO财高八抖**（英文名 **@Elspeth**）

- 🐾 [miao.tips](https://miao.tips) —— 野德一站式攻略站
- 🧮 [wowsimscn.com](https://wowsimscn.com) —— 全职业战斗模拟器
- 📺 [Bilibili](https://space.bilibili.com/919498) —— 我的个人主页
- 💬 [Druid Discord](https://discord.com/invite/classicdruid) —— 德鲁伊社区

## 💛 致谢

- 💬 [德鲁伊 Discord](https://discord.com/invite/classicdruid) 社区，感谢大家分享的知识、反馈和点子
- 🛠️ 贡献者：
  - [NerdEgghead](https://github.com/NerdEgghead)：槌击排队绿勾、熊的降攻减益计时和石盾药水计时
  - Nidjo：图标上的公共冷却转圈、修复进战斗后监控出现太慢
- 🧮 游戏数据与循环规则：[wowsims Forever](https://github.com/wowsims/forever)
- 🔬 API 调研：Durts 的 [Catnip](https://github.com/DurtsGaming/Catnip)、
  [ForeverAuras](https://github.com/neroxrw/foreverauras)、
  [EllesmereUI](https://github.com/EllesmereGaming/EllesmereUI)、
  [Lychee Dev](https://github.com/Follen/Lychee-Dev)
- 🧪 姿态变换修复的调研来源：PonP 的 Druid Shift Hold、SuiChi 的 Form Shift Control
- 🖼️ 部分材质和字体来自 ForeverAuras；设置窗口背景里的猫由
  [Alexandr Karpov](https://alexknightgr.artstation.com/) 绘制
- 🐱 还有 Kuron，一直都在

## 📜 许可协议（LICENSE）

**GNU 通用公共许可协议第 2 版（GPL v2）** —— Copyright (C) 2026 Elspeth (@SOSO财高八抖) and the
Miao Litter contributors。全文见 [`LICENSE`](LICENSE)。

你可以使用、研究、修改和分享猫砂。**但必须沿用同一协议，请严格遵守：** 你传播的任何副本或修改版都必须继续采用
GPL 第 2 版，并附带完整源代码、版权声明和协议全文。不得将其改成闭源或其他协议的作品。本插件不附带任何担保。

[`NOTICE.md`](NOTICE.md) 列出了随附的第三方文件（来自 ForeverAuras 的材质同为 GPL 第 2 版，字体为 SIL 开源字体许可）。
