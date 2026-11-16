<div align="center">

<img src="docs/logo.png" width="128" alt="猫砂" />

# 🐾 猫砂

**德鲁伊要看的东西，都在这一盆里。**

**无限服（WoW Forever）** 德鲁伊专用监控 · 接口 16001 · 简体中文 & English

[English 🇬🇧](README.md) · [盆里有什么](#-盆里有什么) · [安装](#-安装) · [命令](#%EF%B8%8F-命令)

</div>

---

> 🚧 **0.1.0 —— 刚拆封，还没进游戏测过。**
> 代码通过了离线测试（一个会发 secret 值的模拟客户端），但还没在真实客户端里跑过。
> 第一次进游戏请对照 [`docs/verification.md`](docs/verification.md) 逐项验收。肯定有毛边，欢迎反馈。

## 🕯️ 致 Kuron

图标里的猫是献给 **Kuron** 的。他是德鲁伊 Discord 社区的贡献者，一年前离开了我们。
谢谢你为德鲁伊们做的一切。这一盆，是给你的。🧡

## 👀 先看一眼

![主题](docs/mockup.png)

<sub>六个主题在猎豹形态、经典布局下的样子。按插件自身数值画的示意图（`tools/mockup.py`），不是游戏截图，图标是占位色块。</sub>

## 📦 盆里有什么

### 🔋 资源条：任何形态都看得到蓝
主资源条跟着你变：猫是 ⚡ 能量，熊是 😤 怒气，其他形态是 💧 法力。蓝量永远不会消失：
猫和熊形态下有一条细法力条跟着。当你是熊或者人形时，还有一条细的**后台能量**条，
告诉你变回猫时有多少能量在等你——可以单独一条，也可以叠在主资源条下面。

### 🔴 连击点
五格，按无限服的规则跟随目标。方块、柔边、圆形、菱形……还有**猫爪印** 🐾。

### 🔄 变形计数
*「还能再变一次吗？」* 不用心算。一个徽章告诉你蓝量还够变形几次，
另一个告诉你猎豹形态下还能用几次变形之力。**战斗中**一样实时更新。

### ✨ 清晰预兆提示
节能施法一触发你就知道：资源条外圈脉冲发光、闪一下、计时线、大图标，想要的话还有音效。
不需要在冷却管理器里做任何设置。

### 🎯 猫德循环提示
不是「下一个按这个」的跑马灯。五个**固定格子**，条件满足就亮，每个位置永远只代表一件事：

| 格子 | 什么时候亮 |
|---|---|
| 🩸 **撕扯** | 快掉了（或者 4 星以上目标身上没有） |
| 🩸 **斜掠** | 快掉了（或者目标身上没有） |
| 🦷 **撕咬** | 4 星或 5 星时能量够了 |
| 💠 **变形之力** | 冷却好了、蓝够、能量不高于阈值 |
| ⏳ **攒能量** | 4 星以上但撕咬的能量还不够——先别花 |

每一项都有独立开关。数值来自 wowsims 的野性循环，分**纯猫 / 撕碎**和**混合 / 爪击**两套预设，
每个数字都可以自己改。

### ⏱️ 冷却图标排
资源条上下各一排图标，**取代游戏自带冷却管理器的显示**，同时仍然拿它当数据来源：
「核心」冷却在上，「功能」冷却在下，顺序就是你在游戏设置里排的顺序。
想用自己的列表？加法术 ID 和饰品栏就行。

### 🎨 捏成你喜欢的样子
- **6 个主题** —— 野性、Ellesmere、暴雪、午夜、小猫、极简
- **5 种布局** —— 经典、紧凑、加宽、下置、叠底
- 材质、字体、边框、颜色、尺寸、模块顺序：选完主题之后每一项仍然可以单独改
- 装了 LibSharedMedia 的话，里面的材质和字体会自动出现
- 设置窗口里直接**实时预览**每个形态
- 按角色保存配置，支持复制、重置、文本导出 / 导入

### 🤝 和 EllesmereUI 和平共处
跟随它的强调色，在它的设置里加一页，加入它的解锁模式；
当它的冷却管理器接管了游戏冷却栏时，猫砂不会去碰那些栏。不装 EllesmereUI 也完全能用。

## 📥 安装

1. 把 `ForeverCatLitter` 文件夹复制到 `World of Warcraft/_forever_/Interface/AddOns/`
2. `/reload`
3. 输入 `/fcl` 打开设置

在仓库目录下，一行命令完成复制：

```powershell
powershell -ExecutionPolicy Bypass -File tools\install.ps1 -Game "C:\Program Files (x86)\World of Warcraft\_forever_"
```

## ⌨️ 命令

| 命令 | 作用 |
|---|---|
| `/fcl` | ⚙️ 打开设置 |
| `/fcl unlock` · `/fcl lock` | 🖱️ 移动监控 |
| `/fcl preview cat`（或 `bear`、`caster`、`moonkin`、`off`） | 👁️ 用示例数值预览某个形态 |
| `/fcl reset` | 📍 放回屏幕中间 |
| `/fcl status` | 🔍 查看检测结果，以及最近的错误 |
| `/fcl debug` | 🐛 开关调试信息 |

`/catlitter` 也可以。

## 🧠 战斗中是怎么活下来的

无限服用的是新版插件 API：战斗中的能量、冷却时间和光环都是 **secret 值**，
插件可以*显示*，但不能*读取*。猫砂从头到尾都是按这条规则设计的：

- 📊 资源条直接拿原始值，自己画
- 🔢 次数和阈值是交给游戏引擎求值的阶梯曲线
- ⏳ 减益计时是由引擎驱动的按钮
- 💡 清晰预兆靠盯着技能消耗变成 0 来发现

完整的来龙去脉，包括哪些已经验证、哪些还只是推测，见 [`docs/api-notes.md`](docs/api-notes.md)。

## 🛠️ 开发者看这里

```bash
glua tests/run.lua              # 离线测试（Lua 5.1，gopher-lua 即可）
python tools/locales.py         # 检查每条文本都有中文翻译
python tools/make_textures.py   # 重新生成材质和图标
python tools/mockup.py          # 重画主题示意图
```

先读 [`docs/spec.md`](docs/spec.md)、
[`docs/architecture.md`](docs/architecture.md) 和 [`docs/api-notes.md`](docs/api-notes.md)。

## 💛 致谢

- 🧮 游戏数据与循环规则：[wowsims Forever](https://github.com/wowsims/forever)
- 🔬 API 调研：Durts 的 [Catnip](https://github.com/DurtsGaming/Catnip)、
  [ForeverAuras](https://github.com/neroxrw/foreverauras)、
  [EllesmereUI](https://github.com/EllesmereGaming/EllesmereUI)、
  [Lychee Dev](https://github.com/Follen/Lychee-Dev)
- 🖼️ 部分材质和字体来自 ForeverAuras
- 🐱 还有 Kuron，一直都在

猫砂自己的代码和美术以 **MIT 协议**发布（见 [`LICENSE`](LICENSE)）：随便用、随便改、随便学。
少数随附的第三方文件保留各自的许可，[`NOTICE.md`](NOTICE.md) 逐个列出。
