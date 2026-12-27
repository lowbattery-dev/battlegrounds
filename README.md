# Battlegrounds

An offline first-person shooter for Windows, inspired by the shooters of 2010. Fight with and against computer-controlled soldiers in three team modes, or play a short story campaign. No internet needed, and made to run on a laptop without a gaming graphics card.

![Drydock, the first map](docs/pictures/drydock.jpg)

| Under fire | The kill cam |
|---|---|
| ![Under fire](docs/pictures/fight.jpg) | ![The kill cam](docs/pictures/killcam.jpg) |

| Aiming down the sights | The armoury |
|---|---|
| ![Aiming](docs/pictures/aiming.jpg) | ![The armoury](docs/pictures/armoury.jpg) |

**Status:** in development. The firing range and Team Deathmatch with bots on the first map are playable: double-click `Play Battlegrounds.bat` with Godot 4.8 in `tools/godot`. Progress is in [LOGS.md](LOGS.md).

## What is in it

- 48 real guns, from the M1911 to the Barrett, each with its own model, sound, recoil and reload
- Team Deathmatch, 1 to 6 a side, against and with bots that see, hear, take cover and work as a team
- Kill cams, medals, minimap, scoreboard; four levels of difficulty
- Drydock, a repair yard with a ship you can fight through; a firing range to try everything
- Drifting volumetric clouds with their shadows, sun beams, lens streaks

## What comes next

- Attachments, grenades of all kinds, gadgets and perks (being built now)
- Bomb and Zone modes, two more maps, ranks, killstreaks
- A five-level story with voices. The [scripts](docs/story/bible.md) are written (they give away the plot)

## How it is made

Everything is built by scripts that are in this repository: guns and soldiers in Blender ([how to make a gun](docs/GUNS.md)), sounds from free recordings, maps in code. See also the [design](docs/DESIGN.md), the [art rules](docs/LOOK.md) and the [graphics list](docs/GRAPHICS.md).

Built with [Godot 4](https://godotengine.org). Outside assets, all free and CC0, are listed in [CREDITS.md](CREDITS.md).

Battlegrounds is an original project. It is not connected to or endorsed by any other game or publisher.
