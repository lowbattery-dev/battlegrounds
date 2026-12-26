# Work log

How far the game has come, and where to pick it up. Newest entry first.

**Now:** milestone 2 of 9, movement and the rifle on a test range. In progress.
**To resume, tell Claude:** "Read LOG.md and carry on from where you left off."

## Milestones

| # | Milestone | Status |
|---|---|---|
| 1 | Research and design | Done |
| 2 | Movement and one rifle on a test range | In progress |
| 3 | Bots | Not started |
| 4 | Team Deathmatch on Drydock | Not started |
| 5 | Bomb, Zone and kill replays | Not started |
| 6 | Menu, settings and ranks | Not started |
| 7 | All weapons, two more maps, killstreaks and perks | Not started |
| 8 | Story with voices | Not started |
| 9 | Polish and the Windows .exe | Not started |

## Milestone 2 in detail

| Part | Status | Where |
|---|---|---|
| Movement: walk, sprint, crouch, jump, climb, stairs | Done, checked | `game/player/` |
| Rifle rules: fire rate, recoil, spread, reload, damage | Done, checked | `game/weapons/` |
| Health and body-part damage | Done, checked | `game/core/` |
| Screen display, tuning panel (F1), pause menu (Esc) | Done, checked | `game/ui/` |
| Rifle model, hands and animation | Being built | `downloads/m2-parts/viewmodel` |
| Sounds | Being built | `downloads/m2-parts/audio` |
| Test range map and targets | Being built | `downloads/m2-parts/range` |
| Impacts, bullet marks, tracers, brass | Being built | `downloads/m2-parts/fx` |
| Put it all together, fix, frame rate test | Not started | |
| Your playtest | Waiting | |

The four parts still being built are saved in `downloads/m2-parts/` on this PC only, refreshed every two minutes. That folder is not on GitHub.

### Next steps, in order

1. Finish the four parts. If the PC was switched off midway, start from the copies in `downloads/m2-parts/`. `BRIEF.md` there holds the shared rules, and the `.js` file holds each part's full instructions.
2. Copy each finished part into `game/`, then make the changes each builder asked for.
3. Move the rifle closer to the camera. It sits too far forward and shows its whole stock.
4. Run the mechanics check (39 checks) and the frame rate test, and look at screenshots of every area.
5. Have the code reviewed for bugs, and fix what is found.
6. Fill in `CREDITS.md`, then delete `downloads/` and other leftovers.
7. You playtest. Double-click `Play Battlegrounds.bat`, press F1 to adjust how it feels, and say what is wrong.

### Commands

```
tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game -- --test=mechanics
tools\godot\Godot_v4.8-stable_win64_console.exe --path game -- --test=perf
```

## Entries

### 26 December 2026

- Studied the original game and wrote the design. You approved it and asked for killstreaks, perks, ranks and kill replays, so they are now in the plan.
- Downloaded Godot 4.8 (checked against its official checksum) and the CC0 gun sound library.
- Tested the graphics chip: about 250 fps with shadows and more triangles than our budget, so there is room for good looks.
- Wrote movement, the rifle's rules, recoil, damage and health. An automatic check drives the player like a robot: 39 of 39 checks pass.
- Fixed a bump when walking down stairs, quick trigger taps getting lost, and click-to-aim sticking after a menu closes.
- Built the screen display, tuning panel and pause menu.
