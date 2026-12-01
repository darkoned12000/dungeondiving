# Dungeon Eye Demo (Godot 4)

A minimal, native-Linux, first-person grid dungeon crawler demo inspired by the
structure of the original Dungeon Eye project (maze = 2D tile grid, tile-based
movement, 90-degree turns). Written from scratch in GDScript — no code copied
from the original (GPL v3) repository, and no original game assets are used.

## Run

Open this folder in Godot 4.7+ and press Play, or from the CLI:

```sh
godot --path /home/rhague/Documents/Code_Projects/DungeonDiving/godot-dungeon
```

## Updates

When you make new classes or add things to the game you will want to run this:
 ```sh
 godot --headless --path . --import
 ```

## Controls

- W / Up arrow — move forward
- S / Down arrow — move backward
- A / D — strafe left/right
- Q / Left arrow — turn left (90°)
- E / Right arrow — turn right (90°)

## Notes

- Walls and floor are generated procedurally from the `map` array in `scripts/Main.gd`.
- The red quad is a placeholder "monster" billboard.
- This is a starting point: add textures, real monsters, items, doors, and a
  proper art pipeline as next steps. Assets must be your own or properly licensed.
