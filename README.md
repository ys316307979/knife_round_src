# CS2 Knife Round Plugin

> A CounterStrikeSharp plugin for CS2 that adds a mandatory **knife round** at the start of every match (or after warmup). The winning side votes to play as **CT**, **T**, or **Scramble** (randomized teams).
>
> 基于 CounterStrikeSharp 的 CS2 拼刀回合插件：半场/热身结束后强制打一把刀局，胜者投票选择自己当 CT、T 或者全队洗牌。

[![.NET](https://img.shields.io/badge/.NET-7.0%20%7C%2010.0-5C2D91)](https://dotnet.microsoft.com/)
[![CS2](https://img.shields.io/badge/CS2-Source%202-blue)](https://www.counter-strike.net/)
[![Localization](https://img.shields.io/badge/Localization-6%20langs-orange)](#localization)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

---

## ✨ Features

| | English | 中文说明 |
|---|---|---|
| 🔪 Automatic knife round | Knife round starts automatically on round 1 (half-start / after warmup). | 比赛开始/热身结束后，第一回合自动变成拼刀局 |
| 🔫 Weapon enforcement | Strips all guns; only knives allowed. 1s freeze then 5s countdown then fight. | 强制收掉所有枪械，仅允许用刀；冻结 1 秒 + 5 秒倒计时后开打 |
| 🗳️ Winner picks sides | Winning team votes: **CT / T / Scramble** (reshuffle all players). Passes above configured ratio. | 拼刀胜队投票：选 CT / T / 全队洗牌；票数达到设定比例即生效 |
| ⚙️ Manual trigger & disable | `css_knife_round` to force-start; `css_knife_round_disable` to skip this half. | 随时手动开拼刀；当前半场也能一键取消 |
| 🌐 Localization | Built-in 6 languages (see [lang/](lang/)). | 内置 6 种语言，提示语可自由修改 |
| 🎛️ 5 ConVars | `knife_round_enable`, `vote_duration`, `vote_ratio`, `ffa_on_draw`, `debug`. | 5 个控制台变量，参数可调 |

---

## 📋 Requirements

- Counter-Strike 2 server (listen server / community server / dedicated server)
- [CounterStrikeSharp](https://github.com/roflmuffin/CounterStrikeSharp) **v1.0.371 or compatible**
- .NET 7.0 / .NET 10.0 runtime (ships with CounterStrikeSharp)

---

## 🚀 Installation

### Option A (end-users, recommended): grab the release ZIP ✅

1. Go to [**Releases**](../../releases) and download the **`knife_round-v*.zip`** (NOT the "Source code" zip — that's raw C# source).
2. Unzip it. You will get a single folder named **`knife_round/`**.
3. Stop your CS2 server.
4. Copy the entire **`knife_round/`** folder into:
   ```
   game/csgo/addons/counterstrikesharp/plugins/
   ```
   After copying, the layout must be:
   ```
   counterstrikesharp/
   └── plugins/
       └── knife_round/
           ├── knife_round.dll
           ├── knife_round.deps.json
           └── lang/
               ├── en.json
               ├── zh-CN.json
               └── ... (6 language files)
   ```
5. Start the server. The plugin loads automatically.

### Option B (developers): build from source

See [Build from source](#-build-from-source) below.

---

## ⌨️ Commands

| Command | Who can run | Description |
|---|---|---|
| `css_knife_round` | admin / cheat (`sv_cheats 1`) | Force-start a knife round **right now** |
| `css_knife_round_disable` | admin / cheat | Disable the knife round for the **current half** (shown next half) |
| Chat: **`CT`** (case-insensitive) | Only members of the **knife-round-winning team** | Vote "let us play as CT" |
| Chat: **`T`** (case-insensitive) | Only members of the winning team | Vote "let us play as T" |
| Chat: **`SCRAMBLE`** (case-insensitive) | Only members of the winning team | Vote "scramble all teams randomly" |

---

## 🎛️ Console Variables (ConVars)

Set these in `server.cfg` or via `rcon` at runtime.

| CVar | Default | Description |
|---|---|---|
| `knife_round_enable` | `1` | `1` = enabled (global toggle); `0` = completely disable the plugin logic |
| `knife_round_vote_duration` | `10` | How many seconds the "winner picks sides" vote panel stays open |
| `knife_round_vote_ratio` | `0.6` | Vote pass ratio (float). `0.5` = simple majority, `0.6` = 60% of winning team must agree |
| `knife_round_ffa_on_draw` | `0` | What to do if the knife round ends in a **draw** (nobody died / same kills):<br>`0` = fall back to Scramble immediately<br>`1` = start an FFA (free-for-all) sudden death |
| `knife_round_debug` | `0` | `1` = prints extra debug logs to the server console (useful for bug reports) |

Example `server.cfg` snippet:
```cfg
knife_round_enable "1"
knife_round_vote_duration "12"
knife_round_vote_ratio "0.5"
```

---

## 🌐 Localization

All in-game messages live in [`lang/`](lang/). Edit the JSON files freely — the plugin picks them up on next map change (or reload via `css_plugins reload knife_round`).

| File | Language |
|---|---|
| [en.json](lang/en.json) | English |
| [zh.json](lang/zh.json) / [zh-CN.json](lang/zh-CN.json) / [zh-Hans.json](lang/zh-Hans.json) | Simplified Chinese (简体中文) |
| [pl.json](lang/pl.json) | Polish (Polski) |
| [lv.json](lang/lv.json) | Latvian (Latviešu) |

> Want another language? Copy `lang/en.json` → rename it (e.g. `lang/ru.json`) → translate the right-hand strings → PR it back!

---

## 🛠️ Build from source

You don't need this if you just want to **use** the plugin. Use this only when you modify the C# code and want to produce a fresh `knife_round.dll`.

### Prerequisites
- .NET SDK **7.0.410** (any 7.x with Roslyn works). We use the bundled `Roslyn\bincore\csc.dll` directly, no NuGet restore is required.

### Steps

1. Edit `src/KnifeRoundPlugin.cs` (your changes).
2. **Edit the build script / rsp to point at YOUR local `CounterStrikeSharp.API.dll`**:
   - Open `build_clean.rsp` → the very first `/reference:` line that points to `CounterStrikeSharp.API.dll` must match **your own installed CounterStrikeSharp path**.
3. Run the build script in PowerShell:
   ```powershell
   cd f:\MC\JAVAVS\knife_round_src
   powershell -ExecutionPolicy Bypass -File .\rebuild_v5.ps1
   ```
4. Output goes to:
   ```
   bin\Release\net10.0\knife_round.dll        (+ deps.json)
   deploy\knife_round\knife_round.dll          (deploy copy)
   ```
5. Package for release (optional, recreates the 11 KB zip):
   ```powershell
   Compress-Archive -Path deploy\* -DestinationPath knife_round-vNEW.zip
   ```

### Project layout
```
knife_round_src/
├── src/
│   ├── KnifeRoundPlugin.cs     # Plugin logic: event hooks, phase machine, voting, ConVars
│   └── KnifeRound.csproj       # .NET SDK project (net7.0 / net10.0)
├── lang/                       # Localization JSON files (load at runtime)
├── rebuild_v5.ps1              # One-command build script
├── build_clean.rsp             # csc response file (references + sources)
├── deploy/knife_round/         # Ready-to-copy deployment layout
└── README.md                   # This file
```

---

## 📝 License

Released under the **MIT License**. You may fork, modify, and redistribute freely.

---

## ❤️ Credits

- Original author of the closed-source `knife_round` DLL — the plugin behavior and all language keys were reverse-engineered from that DLL.
- [CounterStrikeSharp](https://github.com/roflmuffin/CounterStrikeSharp) team for the awesome CS2 modding API.
