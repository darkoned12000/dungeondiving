# Dungeon Eye (DungeonDiving)

Open-source remake of **Eye of the Beholder II** (SSI/Westwood, 1991).  
Project site: http://www.dungeoneye.net — credits in `credits.txt` (lead: Iliak / Adrien Hémery, Mimic Prod).

> **Disclaimer:** This document is technical documentation, not legal advice. See [License & intellectual property](#license--intellectual-property).

## What this repository is

A single Windows desktop application, `DungeonEye` (assembly version `0.4.0.0`):

- **Type:** `WinExe` (GUI game), .NET Framework **4.5.1**, C#.
- **Entry point:** `DungeonEye.Game.Main()` (`[STAThread]`) → `game.Run()` (ArcEngine `GameBase`).
- **Resolution/window:** 640×400, OpenGL 2.1, nearest-neighbor textures, optional fullscreen.
- **Gameplay:** first-person dungeon crawler (party of heroes, monsters, spells, items, mazes, scripted events, automap, save slots).
- **Editor:** built-in level/asset editor toggled with `Insert` (ArcEngine editor host, plus a custom "Load Party" button → `PartyForm`).

There are **no tests, no CI, no lint/format config** in this repo.

## Repository layout

```
DungeonEye.sln / DungeonEye.csproj   solution + MSBuild project
DungeonEye.cs                        Game entry point / screen registration
Game/                                game logic (entities, monsters, spells, square actors, scripts, GUI)
Forms/                               WinForms editor UI (Asset/, Actor/, Actions/, Wizards/)
Interfaces/                          IDoor, IFloorPlate, IItem, IMonster, IPit, IMazeZone, ISpell
Properties/                          AssemblyInfo, Resources.resx, Settings.settings
data/                                Game.bnk (asset bank), settings.xml, savegame.xml
Documentation/                       AD&D rules FAQ, EOB2 hex/item docs, manuals, cluebook
```

## Tech stack & dependencies

### Engine: ArcEngine (external, NOT in this repo)

Almost all framework code lives in a sibling repository that is **not vendored here**:

- Referenced as `..\ArcEngine\Framework\bin\Any CPU\Debug\ArcEngine.dll` (hint path relative to the project file), plus `WeifenLuo.WinFormsUI.Docking.dll` from the same location.
- Namespaces used: `ArcEngine`, `ArcEngine.Audio`, `ArcEngine.Editor`, `ArcEngine.Graphic`, `ArcEngine.Input`, `ArcEngine.Storage`, `ArcEngine.Utility.ScreenManager`, `ArcEngine.Asset`.
- Provides: `GameBase`, `ScreenManager`, `ResourceManager`, `BankStorage`/`StorageBase`, `AudioManager`, `Display`, `Mouse`/`Keyboard`, editor host, asset forms (`DungeonForm`, `ItemForm`, …).
- Version implied by `AssemblyInfo`: `0.4.0.0`. Source headers in every file claim **GNU GPL v3** (ArcEngine's license text is copy-pasted into all files, including game files).
- **Consequence:** you cannot build this repo without first obtaining/building ArcEngine into `../ArcEngine/Framework/bin/Any CPU/Debug/`. The repo will not compile as-is on a machine that only has this repository.

### Graphics / windowing

- **OpenTK 1.1.0.0** (`OpenTK`, `OpenTK.GLControl`) — legacy OpenGL 2.1 bindings (`GameWindowParams.Major = 2, Minor = 1`). OpenTK 1.1 is long obsolete.
- **WeifenLuo.WinFormsUI.Docking** — DockPanel Suite-style docking for the editor UI.

### Platform

- **.NET Framework 4.5.1** (`v4.5.1`), WinForms + GDI (`System.Drawing`, `System.Windows.Forms`), XML (`System.Xml.Linq`).
- **MSBuild** project (`ToolsVersion="12.0"`, VS2015-era). Configurations: `Debug`/`Release` × `AnyCPU`/`x64`/`x86`; outputs to `bin\<Platform>\Debug\` / `bin\<Platform>\Release\` (note the space in `Any CPU`).
- Startup object: `DungeonEye.Game`. No NuGet/packages.config — references are framework assemblies + the two ArcEngine DLLs.

### Data / assets

- `data/Game.bnk` — ArcEngine `BankStorage` asset bank (graphics, tilesets, scenes, sounds, …).
- `data/settings.xml` — keys: `inputscheme` (azerty/qwerty), `language`, `HPAsBar`, `Tunes`, `Sounds`, `FullScreen`.
- `data/savegame.xml` — up to 6 save slots (`MaxGameSaveSlot = 6`), party/location/hero state.
- Runtime writes `log.html` (ArcEngine `Trace.Start`) — gitignored.

## Building

Requires **Windows + Visual Studio / MSBuild** (no MSBuild/Mono is available in a typical Linux checkout, and `dotnet build` will not work for .NET Framework 4.5.1 + WinForms + OpenTK 1.1).

1. Obtain/build the sibling **ArcEngine** repo so that `../ArcEngine/Framework/bin/Any CPU/Debug/ArcEngine.dll` and `WeifenLuo.WinFormsUI.Docking.dll` exist.
2. Open `DungeonEye.sln` in Visual Studio (2015+; toolchain 12.0) and build `Debug|Any CPU` (or desired platform).
3. Run from the output directory; ensure `data/` (and `Game.bnk`) is present at the working directory (they are `Content`/`None` items copied by build layout as configured).

There is no headless/CI build defined.

## Runtime controls & editor

- `Insert` — open the ArcEngine editor (adds the "Load Party" toolbar button → `PartyForm`).
- Settings are loaded from `data/settings.xml` at startup; `GameSettings` holds `DrawHPAsBar`, `SaveGameName`, `MaxGameSaveSlot`, `SavedGames`.

## Upgrade candidates (if you modernize this)

| Area | Current | Candidate | Notes |
|---|---|---|---|
| Framework | .NET Framework 4.5.1 | .NET 6/8 (WinForms supported) | Removes Windows-only legacy runtime; requires project file migration. |
| Engine (ArcEngine) | External sibling, v0.4, GPL v3, unavailable | Vendor it, or port to MonoGame / Godot / Unity / Raylib | ArcEngine is the biggest blocker — its source must be secured first. |
| OpenGL | OpenTK 1.1 (GL 2.1) | OpenTK 4.x or Silk.NET | OpenTK 1.1 APIs (`GameBase`, `Display`, `SpriteBatch`) are ArcEngine wrappers; port cost is large. |
| Editor docking | WeifenLuo.WinFormsUI.Docking | DockPanel Suite (current) / Avalonia / WPF | UI is WinForms designer-generated (`.Designer.cs`/`.resx`). |
| Storage | Custom `BankStorage` (`.bnk`) | Standard archive/asset pipeline | Bank format is ArcEngine-specific. |
| Audio | ArcEngine `AudioManager` | OpenAL / NAudio / FMOD | Tied to engine. |
| Input | azerty/qwerty schemes | Modern input (RawInput/SDL) | Minor. |
| Rendering | Fixed 640×400, nearest-neighbor | Scalable/HD, shader pipeline | Visual upgrade; touches Display init. |
| Data | XML settings/savegame | JSON + schema validation | Low risk. |

General guidance: because ArcEngine owns the game loop, rendering, storage, and editor, **the realistic modernization paths are (a) vendor/upgrade ArcEngine in place, or (b) a rewrite onto a modern engine reusing only the game data/logic and assets.** Incremental porting of `Game/` logic is feasible once an engine abstraction exists.

## License & intellectual property

- Every source file in this repo carries the **ArcEngine licence header** (GNU GPL v3 text, "This file is part of ArcEngine", copyright 2008–2011 Adrien Hémery / Mimic Prod). There is **no top-level `LICENSE` file** in this repository, so the exact licensing of the *Dungeon Eye* game code vs. the *ArcEngine* engine code is ambiguous — treat it as GPL v3 unless you verify otherwise with the author.
- **GPL v3 implications (if it applies):** if you distribute a modified version, you must provide corresponding source under GPL v3, keep copyright/license notices, and (for network/aggregate use) follow the license's terms. Changing code does not by itself remove these obligations.
- **Copyrighted game content:** this is a remake of *Eye of the Beholder II*. The banked assets in `data/Game.bnk` and the mazes/monsters/items are derived from a copyrighted commercial game (SSI/Westwood; rights now with Wizards of the Coast / Hasbro depending on asset). The code license does not grant rights to those assets. Do not redistribute `Game.bnk` or derived art/audio without confirming rights.
- **Trademarks:** "Dungeon Eye", "Eye of the Beholder" and related names/logos are trademarks of their respective owners; this project is a fan remake.
- **"If I change it enough, does it become mine?"** No. Rewriting or heavily modifying does not automatically transfer copyright or void the original license; the result is generally a *derivative work* still subject to the original terms. A genuinely independent implementation (clean-room rewrite with no access to this code) could be separately copyrightable, but it is risky and does not free you from rights in the original game's assets/content. **Consult a lawyer** before commercializing or redistributing.

## What you can do with this source

- Study, modify, and run it locally for personal/educational use.
- Build tooling/editors around the data formats, respecting the license and asset rights.
- Contribute fixes/improvements back to the upstream project (https://github.com/darkoned12000/dungeondiving).
- If GPL v3 applies and you distribute, you must ship source and keep notices (and not ship copyrighted assets without rights).

## Limits

- Cannot legally redistribute `data/Game.bnk` or other original-game-derived assets without rights.
- Cannot remove/ignore the GPL v3 notice if it applies; cannot relicense a derivative as proprietary without compliance.
- Cannot build/run without the external ArcEngine + Windows toolchain.
- No tests/CI — regressions are caught only by manual playtesting.

## Maintainer / upstream

- Upstream: https://github.com/darkoned12000/dungeondiving
- More info: http://www.dungeoneye.net