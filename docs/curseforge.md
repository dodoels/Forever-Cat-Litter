# Publishing on CurseForge

Project: **Miao Litter 猫砂**, ID 1810878, <https://www.curseforge.com/wow/addons> (created
2026-11-17 by elspethbado). The ID is in the `.toc` as `## X-Curse-Project-ID`.

The description editor is rich text and does not render Markdown. Open
`docs/curseforge-description.html` in a browser, copy the formatted part and paste it into the
editor (the Markdown versions below are kept for other sites).

## Steps

1. **Get the zip.** Either from GitHub (every green CI run keeps it as an artifact; every version
   tag publishes it as a release, through `.github/workflows/release.yml`) or locally with
   `python tools/package.py` → `dist/MiaoLitter-<version>.zip`. It holds one folder,
   `ForeverCatLitter/`, with `LICENSE` and `NOTICE.md` inside it.
2. **Create the project** at <https://authors.curseforge.com> (sign in, *Create Project*):
   - Game: World of Warcraft. Type: Addons.
   - Name: `Miao Litter`. Summary: the one-line summary below.
   - Categories: Class → Druid (main); Combat; Unit Frames or Buffs & Debuffs as secondary.
   - Licence: GNU General Public License version 2 (GPLv2).
   - Logo: `docs/logo.png` (square).
   - Description: paste the text below. No source link: the repository is private (the zip itself
     carries the Lua source, which is what GPL v2 asks for).
3. **Wait for approval.** New projects are reviewed by CurseForge before they go public.
4. **Upload the file** (*Files → Upload File*): the zip, release type (Alpha or Beta while it is
   early), the changelog for this version from `CHANGELOG.md`, and the game version: pick the WoW
   Forever entry that matches interface 16001. (The exact label in their list has not been checked
   by us; Catnip publishes for Forever the same way.)
5. **Turn on automatic uploads** (once):
   - Add `## X-Curse-Project-ID: <id>` to `ForeverCatLitter/ForeverCatLitter.toc` (the ID is on
     the project page). The CurseForge app also uses it to match installs.
   - Create an API token at <https://authors.curseforge.com/#/settings/api-tokens> and store it in
     GitHub: repository → Settings → Secrets and variables → Actions → New repository secret,
     name `CURSE_TOKEN` (the workflow also accepts `CF_API_KEY`).
6. **Each release after that**: set `## Version` in the `.toc`, add the entry to `CHANGELOG.md`,
   push, wait for CI to pass, then tag:
   `git tag v<version>` and `git push origin v<version>`.
   `.github/workflows/release.yml` checks and tests again, publishes the GitHub release and
   uploads the same build to CurseForge, with the changelog entry as its release notes. A tag
   containing `alpha` or `beta` (e.g. `v1.1.0-beta.1`) is uploaded as that release type.

Until the token and the project ID are both set, the upload step only packages (a dry run) and the
zip is uploaded by hand. "Run workflow" on the Release workflow is always a dry run, useful to
check the pipeline without publishing anything. Verified 2026-11-17: the packager recognises the
addon as a WoW Forever build (game version 1.60.1, from interface 16001).

## Before publishing

- The icon is made from the author's own photo (`NOTICE.md`), so it can be used as the public logo.
- `docs/verification.md` still has open items. Alpha or Beta is the honest release type until the
  0.2.0 changes have been checked in game.

## Summary (one line)

> Druid HUD for WoW Forever: resource bars in every form, combo points, shapeshift counter, Clearcasting alert, cat rotation hints and cooldown rows.

## Description (English)

```markdown
# 🐾 Miao Litter

**Everything a druid needs to see, in one tidy box.** A Druid HUD for **WoW Forever**. English and 简体中文 built in.

Type **/miao** to open the settings.

## What you get

* 🔋 **Resource bars in every form** – energy as a cat, rage as a bear, mana otherwise, with a thin row under it for mana and for the Cat Form energy waiting for you. Nothing jumps when you shapeshift.
* 🔴 **Combo points** – five points across the bar; squares, circles, diamonds or paw prints.
* 🔄 **Shapeshift counter** – how many more shifts your mana pays for, for each form you know, plus Shifting Power casts. Live in combat.
* ✨ **Clearcasting alert** – blue arcs bounce on both sides of your bars when Omen of Clarity procs.
* 🎯 **Cat rotation hints** – no scrolling queue: glowing borders on your own cooldown icons (Rip, Rake, Bite, Shifting Power) and marks on the energy bar. Numbers from the wowsims feral rotation, picked from your talents.
* ⏱️ **Cooldown rows** – fed by the game's own Cooldown Manager, showing only what your current form can cast.
* 🎨 **Six themes, five layouts**, profiles, LibSharedMedia textures and fonts.
* 🤝 **Works alongside EllesmereUI**, or completely on its own.

## Good to know

* **Druids only.** On any other class the addon does nothing.
* Track Rip, Rake, Ferocious Bite and Shifting Power in the game's Cooldown Manager to get their hints, and switch the game's own Cooldown Manager display off so you don't see everything twice.
* Early version, made by the author for personal play. Feedback is welcome, but nothing is promised.

## Links

* 🐾 [miao.tips](https://miao.tips) – one-stop feral druid guide
* 🧮 [wowsims.com/forever](https://wowsims.com/forever) – combat simulator for every class
* 📺 [Bilibili](https://space.bilibili.com/919498) – the author's page
* 💬 [Druid Discord](https://discord.com/invite/classicdruid) – the druid community

The cat in the icon is for **Kuron**, who died of illness a year ago and rests in Moonglade. In WoW Classic, Kuron helped maintain and share the community's feral druid knowledge. Thank you for everything you did for the druid community.

Licensed under the GNU GPL version 2.
```

## Description (中文)

```markdown
# 🐾 猫砂

**德鲁伊要看的东西，都在这一盆里。** **无限服（WoW Forever）** 德鲁伊专用监控，内置简体中文和英文。

输入 **/miao** 打开设置。

## 有什么

* 🔋 **全形态资源条** —— 猫能量、熊怒气、其他形态法力，下面一条细行放法力和后台能量。切换形态时什么都不会跳。
* 🔴 **连击点** —— 五个点平铺在资源条上，方块、圆形、菱形或猫爪印。
* 🔄 **变形计数** —— 蓝量还够变形几次，你会的每个形态各算一份，外加变形之力次数。战斗中实时更新。
* ✨ **清晰预兆提示** —— 节能施法触发时，资源条两侧蓝色光弧跳动。
* 🎯 **猫德循环提示** —— 不是跑马灯：在你自己的冷却图标上加发光边框（撕扯、斜掠、撕咬、变形之力），能量条上加刻度。数值来自 wowsims 的野性循环，按天赋自动选择。
* ⏱️ **冷却图标排** —— 数据来自游戏自带的冷却管理器，只显示当前形态能放的技能。
* 🎨 **六个主题、五种布局**，配置文件，支持 LibSharedMedia 材质和字体。
* 🤝 **可与 EllesmereUI 共存**，也可以完全独立使用。

## 须知

* **仅限德鲁伊。** 其他职业上插件什么都不做。
* 想要对应的提示，请在游戏冷却管理器里追踪撕扯、斜掠、凶猛撕咬和变形之力；并把游戏自带冷却管理器的显示关掉，免得看两遍。
* 早期版本，为作者个人游戏使用。有任何反馈可以联系，但不保证实现。

## 链接

* 🐾 [miao.tips](https://miao.tips) —— 野德一站式攻略站
* 🧮 [wowsimscn.com](https://wowsimscn.com) —— 全职业战斗模拟器
* 📺 [Bilibili](https://space.bilibili.com/919498) —— 我的个人主页
* 💬 [Druid Discord](https://discord.com/invite/classicdruid) —— 德鲁伊社区

图标里的猫是献给 **Kuron** 的。他是德鲁伊 Discord 社区的贡献者，一年前离开了我们。

以 GNU GPL 第 2 版发布。
```
