# Battlegrounds

An offline first-person shooter for Windows, inspired by the shooters of 2010. Fight with and against computer-controlled soldiers in three team modes, or play a short story campaign. No internet needed, and made to run on a laptop without a gaming graphics card.

![The firing range](docs/pictures/range.jpg)

| Aiming down the sights | The armoury |
|---|---|
| ![Aiming](docs/pictures/aiming.jpg) | ![The armoury](docs/pictures/armoury.jpg) |

**Status:** in development. The test range is playable: double-click `Play Battlegrounds.bat` with Godot 4.8 in `tools/godot`. Progress is in [LOG.md](LOG.md).

## What is in it

- A test range with 44 real guns, from the M1911 to the M60, each with its own model, sound, recoil and reload
- Sprinting, diving, crawling and climbing; knife, grenades, rockets, bullets that go through walls
- An armoury to look at and pick every gun

## What comes next

- Bots that take cover and work as a team, Team Deathmatch on the Drydock map (being built now)
- Bomb and Zone modes, two more maps, ranks, loadouts, killstreaks and perks
- A five-level story

## How it is made

Everything is built by scripts that are in this repository: guns and soldiers in Blender ([how to make a gun](docs/GUNS.md)), sounds from free recordings, maps in code. See also the [design](docs/DESIGN.md), the [art rules](docs/LOOK.md) and the [graphics list](docs/GRAPHICS.md).

Built with [Godot 4](https://godotengine.org). Outside assets, all free and CC0, are listed in [CREDITS.md](CREDITS.md).

Battlegrounds is an original project. It is not connected to or endorsed by any other game or publisher.
