# Dungeon Eye (DungeonDiving)

Windows-only C# game (open-source remake of Eye of the Beholder II). .NET Framework 4.5.1 WinForms/OpenGL app built on an external **ArcEngine** framework. There are no tests, no CI, no lint/format config.

## Build

- Solution: `DungeonEye.sln` / project `DungeonEye.csproj`. Startup object `DungeonEye.Game` (`[STAThread] Main()`).
- Target framework: .NET Framework 4.5.1 (`v4.5.1`). OutputType `WinExe`.
- Configurations: `Debug`/`Release` × platforms `AnyCPU`/`x64`/`x86`. Output goes to `bin\<Platform>\Debug\` / `bin\<Platform>\Release\` (note the space in `Any CPU` for AnyCPU).
- Requires **Visual Studio / MSBuild on Windows**. This Linux environment has no MSBuild/Mono, so it cannot build here; do not attempt `dotnet build`.
- Hard dependency on sibling repo `..\ArcEngine`: `ArcEngine.dll` and `WeifenLuo.WinFormsUI.Docking.dll` are referenced via `HintPath` `..\ArcEngine\Framework\bin\Any CPU\Debug\...`. ArcEngine is not vendored in this repo; obtain/build it separately first or the project will not compile.

## Run / data

- Runtime working directory must contain `data/`: `data/Game.bnk` (asset bank), `data/settings.xml`, `data/savegame.xml`.
- `data/settings.xml` keys: `inputscheme` (azerty/qwerty), `language`, `HPAsBar`, `Tunes`, `Sounds`, `FullScreen`.
- `Trace.Start("log.html", ...)` writes `log.html` at runtime (gitignored).
- In-game editor: press `Insert` to open the ArcEngine editor (adds a "Load Party" toolbar button → `PartyForm`).

## Architecture (high level)

- `Game` (`DungeonEye.cs`) extends `ArcEngine.GameBase`; registers assets (Dungeon, Item, Monster, DecorationSet, Spell, Hero) with their editor forms; uses `ScreenManager` for screens (MainMenu, GameScreen, IntroScreen, CharGen, OptionMenu).
- `GameSettings` (static) holds `DrawHPAsBar`, `SaveGameName` (`data/savegame.xml`), `MaxGameSaveSlot` (6), `SavedGames`.
- Game logic under `Game/` (entities, monsters, spells, square actors, scripts); editor UI under `Forms/`; asset editor forms under `Forms/Asset/`, `Forms/Actor/`, `Forms/Actions/`.

## Conventions

- Designer files are auto-generated (`*.Designer.cs`, `*.resx`) — edit only if necessary and keep `.cs`/`.Designer.cs` in sync.
- `Properties/Resources.resx` and `Settings.settings` drive generated `Resources.Designer.cs` / `Settings.Designer.cs` (`AutoGen`).
- No package restore / NuGet config present; references are framework assemblies plus the two ArcEngine DLLs.
