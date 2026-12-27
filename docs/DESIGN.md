# Battlegrounds: research and design

Status: approved on 26 December 2026, then widened the same day to the full weapon range of the original. Milestone 2 is in progress.

Battlegrounds is an offline first-person shooter for Windows. One player fights with and against bots in three team modes, or plays a five-level story. It is inspired by how *Call of Duty: Black Ops* (2010) plays. The guns carry their real names. It uses none of that game's maps, characters, story, logos, sounds or art.

---

## Part 1. What I learned

### How I studied it

- **Watched on YouTube**, muted, paused at chosen moments: two Team Deathmatch matches, one Search and Destroy match, one Domination match, one more match frame by frame for the shooting, and three campaign missions (a prison escape, a launch-site raid and a city battle).
- **Read on the Call of Duty Wiki:** Team Deathmatch, Search and Destroy, Domination, Hardpoint, health, one map, two campaign missions, and four weapons.

### Rules and timings

| Mode | What the original does |
|---|---|
| Team Deathmatch | 100 points per kill, first team to 7,500 (75 kills). The match I watched had a 10-minute clock. |
| Search and Destroy | One life per round. 5 s to plant, 45 s fuse, 5 s to defuse. Rounds last 2:30, first to 4 wins, sides swap after round 3. |
| Domination | Three flags, about 10 s to capture. Each flag gives 1 point every 5 s, first to 200. |
| Hardpoint | One zone that moves. 1 point per second while only your team is inside, nothing while both teams are inside. |

Hardpoint is **not** in the 2010 game. It arrived in the sequel. I still use it as the main model for our Zone mode, because "fight to hold a marked area" describes it exactly.

### Match flow

1. A loading screen shows the map, mode and a tip.
2. A short countdown with the picture in grey ("match begins in 5"). You can look around but not move.
3. Play. The scoreboard is held up on a key.
4. The end: a result, a replay of the last kill, then the full scoreboard.
5. Search and Destroy shows a short card between rounds with the result, the reason and the score.

### Screen layout (HUD)

- **Top left:** minimap. You are yellow, teammates are green.
- **Bottom left:** clock, team scores as numbers and bars, and a word such as WINNING. The kill feed sits just above.
- **Bottom right:** rounds in the magazine / rounds in reserve, and grenades. The number turns red when low.
- **Centre:** a yellow "+100" on a kill, and a "Reload" prompt when nearly empty.
- **Top centre:** short medal messages such as a double kill.
- **In the world:** objective markers with a letter and a verb (Capture, Defend), also drawn on the minimap.
- **Damage:** red specks at the screen edges, growing to a full red screen near death.

### Shooting

- The player has 100 health. Older games in the series start healing 5 s after the last hit. I did not find the exact figure for the 2010 game.
- Most automatic guns kill in 3 to 5 hits, so fights last a fraction of a second.
- Aiming takes about 0.20 s with an SMG, 0.25 s with a rifle and 0.40 s with a sniper.
- Rifle reload is about 2.8 s, or 3.8 s from empty. An SMG takes 2.1 s or 2.8 s.
- Damage falls off with distance, which gives each weapon class its own range.
- Frame by frame, **the sights stay locked to the screen centre while the view kicks**. Brass flies out to the right. The gun drops away quickly for a reload.
- Heavier guns slow you down, and sidestepping while aiming is much slower with a rifle than with an SMG.

### Spawns

Two approaches appear in the series. The older one spawns you near teammates and away from enemies. The other only checks that no enemy can see the spot. The first feels fairer, so I use it and add the sight check. I found no exact description of the 2010 rules.

### Why the maps work

- They are small. The first fight comes within seconds.
- There are three routes between the two sides, with links between them.
- One strong spot in the middle that everybody wants, and that can be attacked from several sides.
- Long views are cut by containers, vehicles and walls, so no single spot controls the whole map.
- Every area has one obvious landmark.

### Campaign

- Each mission opens with a short briefing card: place, date, order.
- A named squadmate leads. You follow, then fight, then do something different, then fight again.
- The pace changes every couple of minutes: quiet start, loud fight, countdown, hold-out, escape.
- Subtitles show the speaker's name in colour. Objective markers show the distance.

---

## Part 2. The game

### Main decisions

| Topic | Decision |
|---|---|
| Engine | Godot 4.8 (stable, released 10 December 2026), Compatibility renderer, GDScript |
| Resolution | 1280×720 drawn, scaled to the screen. A setting lowers it further if needed. |
| Team size | 2v2 to 6v6. Default 5v5: you, 4 friendly bots and 5 enemies. |
| Setting | A made-up island in the 1990s |
| Look | Photographed surfaces, a real sky, scanned and hand-built props, film-like colour and effects. One clear team colour each (blue and orange). The rules are in `docs/LOOK.md`, the wanted features in `docs/GRAPHICS.md` |

### Controls

| Action | Key |
|---|---|
| Move / jump and climb low walls | WASD / Space |
| Sprint (holds your breath while using a sniper scope) | Shift |
| Crouch / lie down | Ctrl or C / Z |
| Dive to the ground | Crouch or lie down while sprinting |
| Fire / aim | Left mouse / right mouse |
| Reload / use something: hold (plant, defuse, open, pick up) | R / F |
| Switch weapon | 1, 2 or mouse wheel |
| Knife / grenade (hold to cook) | V / G |
| Armoury (on the range) | B |
| Scoreboard / pause | Tab / Esc |

All keys can be changed in Settings, along with mouse speed, field of view, volume, subtitles and picture quality.

### Movement

| | |
|---|---|
| Walking / sideways / backwards | 4.8 / 3.9 / 3.4 m a second, less with heavy guns |
| Sprint | 1.5 times walking, for 4 s |
| Crouched / crawling | 65% / 15% of walking |
| Jump | 1 m high. Ledges up to 1.75 m can be climbed. |

Starting and stopping have a little weight, as if the boots grip the ground. Diving throws you about 3 m forward and flat.

### Weapons

Every multiplayer gun of the original game is here and plays the same way, plus the M4A1. Five more from the wider series follow first: SCAR-H, Kar98k, Barrett .50cal, Intervention and MP40. The guns have their real names. The numbers below follow the ones measured by players of the original. **The models and sounds are ours.**

You carry two guns: a main weapon, and a pistol, launcher or special weapon.

**Assault rifles**

| Gun | Fires | Rounds a minute | Damage near / far | Full until / least from | Magazine + spare | Reload / from empty | Aim |
|---|---|---|---|---|---|---|---|
| M4A1 | Automatic | 700 | 36 / 26 | 30 / 50 m | 30 + 90 | 2.4 / 3 s | 0.24 s |
| M16 | Three-round burst | 938 | 40 / 30 | 50 / 62.5 m | 30 + 90 | 2.03 / 2.36 s | 0.25 s |
| Enfield | Automatic | 750 | 35 / 25 | 37.5 / 50 m | 30 + 90 | 2.45 / 3 s | 0.2 s |
| M14 | Single shots | 625 | 50 / 40 | 37.5 / 50 m | 20 + 60 | 2.4 / 3.45 s | 0.25 s |
| FAMAS | Automatic | 938 | 35 / 25 | 37.5 / 50 m | 30 + 90 | 2.5 / 3.3 s | 0.35 s |
| Galil | Automatic | 750 | 40 / 30 | 37.5 / 50 m | 35 + 105 | 2.8 / 3.8 s | 0.25 s |
| AUG | Automatic | 938 | 35 / 25 | 37.5 / 50 m | 30 + 90 | 2.6 / 3.05 s | 0.25 s |
| FN FAL | Single shots | 625 | 50 / 40 | 37.5 / 50 m | 20 + 60 | 2.5 / 3.1 s | 0.25 s |
| AK-47 | Automatic | 750 | 40 / 30 | 37.5 / 50 m | 30 + 90 | 2.5 / 3.25 s | 0.25 s |
| Commando | Automatic | 750 | 40 / 30 | 37.5 / 50 m | 30 + 90 | 2.05 / 2.55 s | 0.25 s |
| G11 | Three-round burst | 1250 | 35 / 25 | 37.5 / 50 m | 48 + 144 | 2.7 / 3.85 s | 0.25 s |

**Submachine guns**

| Gun | Fires | Rounds a minute | Damage near / far | Full until / least from | Magazine + spare | Reload / from empty | Aim |
|---|---|---|---|---|---|---|---|
| MP5K | Automatic | 750 | 40 / 20 | 18.75 / 25 m | 30 + 90 | 2.9 / 3.2 s | 0.2 s |
| Skorpion | Automatic | 750 | 50 / 20 | 5 / 10 m | 20 + 60 | 2.35 / 3.2 s | 0.2 s |
| MAC-11 | Automatic | 938 | 30 / 20 | 17.5 / 25 m | 20 + 60 | 2.1 / 2.8 s | 0.2 s |
| AK-74u | Automatic | 750 | 35 / 20 | 18.75 / 25 m | 30 + 90 | 2.1 / 2.8 s | 0.2 s |
| Uzi | Automatic | 938 | 30 / 20 | 17.5 / 25 m | 32 + 96 | 2.4 / 3.25 s | 0.2 s |
| PM63 | Automatic | 938 | 30 / 20 | 17.5 / 25 m | 20 + 60 | 2.05 / 2.85 s | 0.2 s |
| MPL | Automatic | 938 | 30 / 20 | 17.5 / 25 m | 32 + 96 | 2.25 / 3 s | 0.25 s |
| Spectre | Automatic | 938 | 30 / 20 | 17.5 / 25 m | 30 + 90 | 2.3 / 3 s | 0.2 s |
| Kiparis | Automatic | 938 | 30 / 20 | 17.5 / 25 m | 20 + 60 | 2.1 / 2.65 s | 0.25 s |

**Machine guns**

| Gun | Fires | Rounds a minute | Damage near / far | Full until / least from | Magazine + spare | Reload / from empty | Aim |
|---|---|---|---|---|---|---|---|
| HK21 | Automatic | 750 | 40 | Any distance | 30 + 90 | 3.75 / 4.75 s | 0.35 s |
| RPK | Automatic | 750 | 40 | Any distance | 40 + 120 | 4 / 5.5 s | 0.35 s |
| M60 | Automatic | 535 | 50 / 40 | 25 / 37.5 m | 100 + 100 | 9.7 / 9.7 s | 0.35 s |
| Stoner 63 | Automatic | 938 | 40 | Any distance | 30 + 90 | 3.2 / 3.8 s | 0.25 s |

**Sniper rifles**

| Gun | Fires | Rounds a minute | Damage near / far | Full until / least from | Magazine + spare | Reload / from empty | Aim |
|---|---|---|---|---|---|---|---|
| Dragunov | Single shots | 234 | 70 | Any distance | 10 + 30 | 2.95 / 3.75 s | 0.4 s |
| WA2000 | Single shots | 234 | 70 | Any distance | 6 + 18 | 3.2 / 3.85 s | 0.4 s |
| L96A1 | Bolt action | 50 | 70 | Any distance | 5 + 15 | 3.3 / 3.5 s | 0.4 s |
| PSG1 | Single shots | 234 | 70 | Any distance | 5 + 15 | 3.2 / 3.5 s | 0.4 s |

**Shotguns**

| Gun | Fires | Rounds a minute | Damage near / far | Full until / least from | Magazine + spare | Reload / from empty | Aim |
|---|---|---|---|---|---|---|---|
| Olympia | Single shots | 212 | 8 × 40 / 10 | 10 / 15 m | 2 + 18 | 3.3 / 3.9 s | 0.2 s |
| Stakeout | Pump action | 63 | 8 × 40 / 10 | 7 / 16 m | 4 + 12 | 1 s, then 0.57 s each | 0.2 s |
| SPAS-12 | Single shots | 312 | 8 × 30 / 10 | 7.5 / 15 m | 8 + 24 | 1.5 s, then 0.57 s each | 0.2 s |
| HS-10 | Single shots | 341 | 8 × 30 / 10 | 7.5 / 15 m | 4 + 12 | 1.35 s, then 0.65 s each | 0.2 s |

**Pistols**

| Gun | Fires | Rounds a minute | Damage near / far | Full until / least from | Magazine + spare | Reload / from empty | Aim |
|---|---|---|---|---|---|---|---|
| ASP | Single shots | 938 | 40 / 20 | 8.75 / 22.5 m | 7 + 21 | 1.25 / 1.4 s | 0.13 s |
| M1911 | Single shots | 625 | 40 / 20 | 8.75 / 22.5 m | 7 + 21 | 1.63 / 1.8 s | 0.1 s |
| Makarov | Single shots | 625 | 40 / 20 | 8.75 / 22.5 m | 8 + 24 | 1.63 / 1.92 s | 0.15 s |
| Python | Single shots | 625 | 50 / 30 | 8.75 / 30 m | 6 + 18 | 1.6 s, then 0.65 s each | 0.15 s |
| CZ75 | Single shots | 625 | 40 / 20 | 11.25 / 25 m | 12 + 36 | 1.63 / 2.01 s | 0.15 s |

**Launchers**

| Gun | What it does | Hit / blast damage | Blast radius | Magazine + spare | Reload | Aim |
|---|---|---|---|---|---|---|
| M72 LAW | One-shot rocket tube. Can follow aircraft. | 1000 / 160 to 70 | 5.7 m | 1 + 0 | None | 0.5 s |
| RPG-7 | Shoulder rocket with one reload. Flies straight and wobbles. | 150 / 160 to 70 | 5.7 m | 1 + 1 | 3.3 s | 0.5 s |
| Strela-3 | Aircraft killer. Locks on, and will not fire at anything else. | 1000 / 160 to 70 | 5.7 m | 1 + 1 | 3 s | 0.5 s |
| China Lake | Pump-action grenade launcher. Lob it round corners. | 135 / 155 to 25 | 7.62 m | 2 + 0 | 1.3 s, then 0.45 s | 0.5 s |

**Special**

| Gun | What it does | Hit / blast damage | Blast radius | Magazine + spare | Reload | Aim |
|---|---|---|---|---|---|---|
| Ballistic Knife | A knife that fires its blade. Silent, slow and always lethal. | 250 | None | 1 + 1 | 1.5 s | 0.25 s |
| Crossbow | Crossbow. The bolt sticks, beeps, then explodes. | 50 / 200 to 75 | 4 m | 1 + 2 | 2.75 s | 0.25 s |

### More guns from the wider series

**First come the SCAR-H, Kar98k, Barrett .50cal, Intervention and MP40; the others follow later.** These are the World War II and modern guns of the other games in the series, with their numbers fitted to this game's 100 health. The Kar98k, Mosin-Nagant and Arisaka use open sights and are quicker to the eye than a scoped rifle.

**Rifles**

| Gun | Fires | Rounds a minute | Damage near / far | Full until / least from | Magazine + spare | Reload / from empty | Aim |
|---|---|---|---|---|---|---|---|
| SCAR-H | Automatic | 645 | 40 / 30 | 45 / 55 m | 20 + 60 | 2.85 / 3.03 s | 0.25 s |
| ACR | Automatic | 789 | 30 / 20 | 45 / 57.5 m | 30 + 90 | 2.03 / 2.36 s | 0.25 s |
| STG-44 | Automatic | 535 | 40 / 30 | 37.5 / 50 m | 30 + 90 | 2.45 / 3.35 s | 0.25 s |
| M1 Garand | Single shots | 444 | 45 / 35 | 37.5 / 50 m | 8 + 56 | 3.4 / 1.65 s | 0.25 s |
| Gewehr 43 | Single shots | 600 | 40 / 30 | 37.5 / 50 m | 10 + 60 | 3 / 4 s | 0.25 s |
| M1 Carbine | Single shots | 600 | 40 / 30 | 37.5 / 50 m | 15 + 75 | 2.9 / 3.7 s | 0.2 s |
| FG42 | Automatic | 938 | 35 / 25 | 37.5 / 50 m | 20 + 80 | 2.4 / 3.5 s | 0.25 s |

**Submachine guns**

| Gun | Fires | Rounds a minute | Damage near / far | Full until / least from | Magazine + spare | Reload / from empty | Aim |
|---|---|---|---|---|---|---|---|
| MP5 | Automatic | 895 | 42 / 20 | 15 / 20 m | 30 + 90 | 2.53 / 3.03 s | 0.2 s |
| UMP45 | Automatic | 666 | 40 / 35 | 15 / 21 m | 32 + 96 | 2.5 / 3.03 s | 0.2 s |
| P90 | Automatic | 938 | 30 / 20 | 18.75 / 25 m | 50 + 100 | 2.76 / 3.5 s | 0.2 s |
| Vector | Automatic | 1111 | 25 / 20 | 18.75 / 25 m | 30 + 120 | 2.2 / 2.76 s | 0.2 s |
| MP40 | Automatic | 535 | 40 / 29 | 18.75 / 25 m | 32 + 96 | 2.3 / 2.9 s | 0.2 s |
| Thompson | Automatic | 750 | 40 / 20 | 18.75 / 25 m | 20 + 80 | 2.1 / 2.7 s | 0.2 s |
| PPSh-41 | Automatic | 1250 | 25 / 15 | 18.75 / 25 m | 71 + 142 | 2.5 / 4.1 s | 0.2 s |
| Type 100 | Automatic | 750 | 40 / 20 | 18.75 / 25 m | 30 + 90 | 2.25 / 2.75 s | 0.2 s |
| Sten | Automatic | 535 | 40 / 25 | 17.5 / 25 m | 32 + 96 | 1.8 / 3 s | 0.2 s |

**Machine guns**

| Gun | Fires | Rounds a minute | Damage near / far | Full until / least from | Magazine + spare | Reload / from empty | Aim |
|---|---|---|---|---|---|---|---|
| RPD | Automatic | 705 | 40 | Any distance | 100 + 100 | 9.7 / 9.7 s | 0.35 s |
| MG42 | Automatic | 1200 | 30 | Any distance | 50 + 150 | 6 / 6 s | 0.35 s |
| BAR | Automatic | 545 | 45 / 35 | 37.5 / 50 m | 20 + 80 | 2.75 / 3.25 s | 0.35 s |

**Sniper and bolt-action rifles**

| Gun | Fires | Rounds a minute | Damage near / far | Full until / least from | Magazine + spare | Reload / from empty | Aim |
|---|---|---|---|---|---|---|---|
| Intervention | Bolt action | 65 | 70 | Any distance | 5 + 15 | 2.28 / 4.14 s | 0.4 s |
| Barrett .50cal | Single shots | 300 | 70 | Any distance | 10 + 20 | 3.4 / 4.4 s | 0.45 s |
| Kar98k | Bolt action | 48 | 70 | Any distance | 5 + 40 | 1.15 s, then 0.5 s each | 0.28 s |
| Mosin-Nagant | Bolt action | 45 | 70 | Any distance | 5 + 40 | 1.15 s, then 0.5 s each | 0.3 s |
| Arisaka | Bolt action | 46 | 70 | Any distance | 5 + 40 | 1.15 s, then 0.5 s each | 0.28 s |

**Shotguns**

| Gun | Fires | Rounds a minute | Damage near / far | Full until / least from | Magazine + spare | Reload / from empty | Aim |
|---|---|---|---|---|---|---|---|
| M1014 | Single shots | 300 | 8 × 30 / 12 | 7.5 / 14 m | 7 + 21 | 1 s, then 0.57 s each | 0.2 s |
| AA-12 | Automatic | 400 | 8 × 20 / 10 | 7.5 / 12.5 m | 8 + 24 | 2.75 / 3.58 s | 0.2 s |
| Double Barrel | Single shots | 212 | 8 × 40 / 15 | 12.5 / 15 m | 2 + 20 | 2.65 / 3.3 s | 0.2 s |
| M1897 Trench Gun | Pump action | 58 | 8 × 35 / 10 | 7.5 / 15 m | 6 + 18 | 0.9 s, then 0.6 s each | 0.2 s |
| KS-23 | Pump action | 52 | 8 × 50 / 12 | 8 / 16 m | 3 + 15 | 1.1 s, then 0.7 s each | 0.2 s |

**Pistols**

| Gun | Fires | Rounds a minute | Damage near / far | Full until / least from | Magazine + spare | Reload / from empty | Aim |
|---|---|---|---|---|---|---|---|
| Desert Eagle | Single shots | 400 | 50 / 30 | 8.75 / 30 m | 7 + 21 | 1.96 / 2.1 s | 0.15 s |
| USP .45 | Single shots | 625 | 40 / 25 | 13.75 / 20 m | 12 + 36 | 1.6 / 1.9 s | 0.15 s |
| M9 | Single shots | 625 | 40 / 25 | 13.75 / 20 m | 15 + 45 | 1.6 / 1.9 s | 0.15 s |
| G18 | Automatic | 1111 | 30 / 20 | 6.25 / 12.5 m | 33 + 66 | 2.3 / 3 s | 0.15 s |
| Tokarev TT-33 | Single shots | 625 | 40 / 20 | 6.25 / 15 m | 8 + 24 | 2 / 2.25 s | 0.15 s |
| Walther P38 | Single shots | 625 | 40 / 20 | 6.25 / 15 m | 8 + 24 | 2.1 / 2.5 s | 0.15 s |

**Launchers:** the M79 Thumper lobs one grenade at a time (135 direct, 155 to 25 blast, 7.62 m), and the Panzerschreck carries three rockets (150 direct, 160 to 70 blast, 6 m).

How damage works:

- Everyone has 100 health. Damage falls evenly between the two distances.
- Headshots do 1.4 times the damage, 1.5 with the M14, and 2 with sniper rifles. Snipers do 1.5 times to the chest, and the PSG1 to the stomach too.
- Shotguns do nothing beyond 15 or 16 m.
- Bullets go through thin things and lose strength: wood best, concrete and metal worst. Machine guns and snipers go through the most.
- The knife always kills. It reaches about 2 m, with a short rush at someone right in front.
- The grenade goes off 3.5 s after the pin is pulled and kills within about 4 m.

### What makes a shot feel right

Every shot triggers all of these, and each can be tuned alone:

1. View kick: each shot throws the view at a random speed within that gun's limits, up and sideways, and a steady pull brings it back. Fast guns climb, slower ones bounce on the spot. This is the principle the original uses.
2. Gun kick on the model, separate from the view, with the sights still centred when aiming.
3. A muzzle flash for a frame or two, with a brief light.
4. Brass thrown to the right.
5. A layered sound: a sharp crack, a body and a tail that differs indoors and outdoors.
6. An impact by surface (metal, wood, concrete, dirt, body) with its own sound, puff and mark.
7. On a hit, a white hit marker and a tick. On a kill, a red marker, a deeper sound and "+100".
8. A tracer on some rounds.

Also included: a crosshair that widens when you move, gun sway and bob, reloads that can be cut short after the magazine is in, footsteps that change with the surface, and near-miss cracks.

### Health and damage

100 health. Healing starts 5 s after the last hit and takes about 1.5 s. A red mark shows where a hit came from.

### Bots

- They use the same guns, damage and health as you. They do not cheat with extra damage.
- They see only what is in front of them and not behind walls. They hear shots and footsteps, and remember where they last saw you.
- They move between marked cover points, peek, fire in bursts, reload behind cover, throw grenades at people who stay put, and back off when hurt.
- A team director gives each bot a job: attack, flank, hold, plant, defuse or guard. That is what makes them look like a team.
- To save processor time, bots take turns thinking, about 5 to 10 times a second each.

| Difficulty | Reaction time | Aim | Behaviour |
|---|---|---|---|
| Recruit | 0.80 s | Poor | Stands still to shoot, rarely flanks |
| Regular | 0.6 s | Misses at first | Uses cover, sometimes flanks |
| Veteran | 0.28 s | Good | Flanks, throws grenades, trades kills |
| Elite | 0.20 s | Very good | Full teamwork, punishes mistakes |

### Modes

**Team Deathmatch.** 100 points per kill. Match length: Short (30 kills, 5 min), Normal (50 kills, 8 min) or Long (75 kills, 10 min). Respawn after 3 s.

**Bomb.** One life per round, two sites (A and B), 5 s plant, 45 s fuse, 5 s defuse, 2:00 rounds. Sides swap halfway. Match length: first to 2, 4 or 6. After you die you can watch teammates or skip to the end of the round. I shortened the rounds from 2:30 because waiting alone is dull.

**Zone.** One marked area moves every 60 s between fixed places, and the next place is shown 10 s early. Your team earns 1 point per second while only your side is inside. Respawns are always on. Match length: first to 100, 150 or 250.

### Loadouts

Before a match you choose a main weapon, a second weapon, attachments, a grenade, a gadget and three perks, and save up to five sets.

| Part | Choices |
|---|---|
| Attachments | Red dot sight, open reflex sight, 4× scope, heat sight, variable zoom, silencer, bigger magazine, taped double magazine, front grip, faster trigger (SMGs), under-barrel grenade launcher, under-barrel shotgun, speed loader, two pistols at once |
| Lethal | Frag grenade (done), sticky grenade, throwing axe |
| Tactical | Flash, stun, smoke, gas, decoy |
| Gadget | Tripwire mine, remote charge, motion sensor, spawn beacon |

### Killstreaks

Kills in one life, without dying, earn a reward. Bots earn them too. You pick three before a match.

| Kills | Reward | What it does |
|---|---|---|
| 3 | Sweep | Shows enemies on your team's minimap for 25 s |
| 3 | Scuttler | A small remote-controlled car with a bomb |
| 4 | Static | Scrambles the enemy minimap for 30 s |
| 5 | Supply Drop | A crate with a random reward lands where you mark it |
| 5 | Firewall | A strip of ground burns for 10 s |
| 6 | Sentry | A gun on legs that guards a spot |
| 6 | Mortar Run | Shells land on three spots you pick on the map |
| 7 | Gunhawk | A helicopter circles and fires at enemies |
| 8 | High Sweep | Like Sweep, but also shows which way enemies face |
| 9 | Overwatch | You fire from the helicopter's door yourself |

Bomb mode keeps its count between rounds, but only while you stay alive.

### Perks

One from each group.

| Group | Choices |
|---|---|
| Body | **Light Kit** (move faster), **Pack Mule** (pick up ammo from the fallen), **Low Profile** (hidden from Sweep, Sentry and Gunhawk), **Padding** (35% less blast damage), **Head Start** (rewards need one kill fewer) |
| Hands | **Deep Cut** (bullets go through more), **Long Breath** (steadier scopes), **Steady Grip** (35% tighter hip fire), **Quick Hands** (reload in half the time), **Kitted Out** (two attachments) |
| Senses | **Clear Head** (flash, stun and gas hurt less), **Long Legs** (sprint twice as long), **Soft Soles** (silent steps), **Last Word** (a pistol and one more chance when you fall), **Tinkerer** (see and disarm gadgets) |

### Ranks

30 ranks, saved on this PC. Kills, assists, objectives and wins give points, and harder bots give more. Ranks unlock perks, killstreaks, sights and weapon colours. Every weapon type is open from the start, so nothing important is locked away.

### Kill replays

The game keeps the last few seconds of where everyone stood, aimed and fired. After you die it plays them back from the killer's view, and you can skip it. The last kill of each match or Bomb round is replayed for everyone.

### Spawning

Each map has 16 or more spawn spots. The game scores every one: closer to teammates is better, closer to enemies is worse, and a spot an enemy can see is ruled out unless nothing else is left. A recent death nearby also counts against it.

### Maps

All three maps are original. Each is about 60 × 45 m, with three routes, one contested middle, two bomb sites and four zone positions.

**1. Drydock.** A small repair yard at dawn. Balanced for every weapon. Built first.

```
 WEST            NORTH ROUTE: quay and crane, long view           EAST
 spawn  ==== crane ======= stacked crates ======= fuel hut ====  spawn
   |            |               |                    |             |
   +--------- [A] ------ SHIP HULL IN DOCK ------- [B] ------------+
   |            |        (walk through it)           |             |
 spawn  ==== paint shed ===== offices ===== tool store ========  spawn
                 SOUTH ROUTE: indoors, close range
```

**2. Switchyard.** A rail depot at midday. Small and fast, best for SMG and shotgun. Lines of wagons form the lanes, with gaps you can cut through, and a raised signal cabin in the middle.

**3. Relay.** A radio station on a snowy ridge at dusk. The most open map, best for rifle and sniper. One long outer route, a covered cable trench, and a two-floor control building in the middle.

### Story: "Dead Reckoning"

The island of Tessaly Reach, 1994. Ships keep running onto rocks in clear weather. A private security company, **Corvane**, has taken the island's navigation station and is sending ships false positions, then charging owners for "safe passage". A six-person coastal rescue and security unit, **Lantern**, is the only team close enough to act.

You play **Tam Orrin**, Lantern's newest member. **Sergeant Ilse Marrow** leads, dry and calm. **Dov Pell** handles radios and talks too much. **Director Hale** gives orders from the mainland.

| Level | Place | What you do | What is different |
|---|---|---|---|
| 1. Low Tide | Fishing harbour, dawn | Land, learn the controls, free the harbour master | Guided start, first firefight |
| 2. Cut the Line | Rail depot | Fight through the wagons, blow up two fuel cars | Planting charges, a timed exit |
| 3. Long Night | Radio station, snow | Hold the control room while Pell takes back the signal | Defence against waves |
| 4. Glasshouse | Research gardens, fog | Go in quietly, reach the records room | Sniper and stealth. Learn that Hale has been working for Corvane. |
| 5. Breakwater | The sea wall, storm | Break through, stop the false signal, get out | Biggest fight, then a five-minute countdown |

The full scripts are in `docs/story/`: a bible (people, timeline, clues, running threads) and one file for each level, with every spoken line in `art/voices/lines/`.

Each level lasts about 8 to 12 minutes, with checkpoints. Levels 1 to 3 reuse parts of the three team maps, which keeps the work realistic. Every line is voiced and subtitled, with the speaker's name in colour.

### Sound and voices

- Gun sounds start from free real recordings (CC0), layered and shaped.
- Voices come from a text-to-speech program run once on this PC. The files are saved in the project, so the game stays offline. You hear samples first.

---

## Part 3. Making it run on this PC

Target: 60 fps at 720p on Intel UHD 620, never below 30.

| Limit | Budget |
|---|---|
| Triangles in view | Under 150,000 |
| Draw calls | Under 300 |
| Soldiers on the map | 12 at most, about 1,500 triangles each |
| Lights | One sun. All other light is baked into the maps ahead of time. |
| Shadows | Sun shadows only, short range, with an off switch |
| Effects | Fixed pools for brass, marks and puffs, reused and never piling up |

**Testing.** At every milestone a scripted run plays a full-size match and records average fps, the slowest 1% of frames, and the worst single frame. The laptop slows down as it heats up, so I will also test after it is warm.

**If it is too slow,** in order: lower the drawing resolution, turn off shadows, cut effects, then reduce team size.

## Part 4. Honest limits

- **Graphics.** The aim is the look of Black Ops itself: photographed surfaces, realistic guns and hands, real light. Limits remain on this laptop's small graphics chip: fewer things on screen at once, simpler shadows, and faces and bodies that will not match a studio with a motion-capture stage.
- **Animation.** Free animations are simpler than motion capture. Soldiers will look a little stiff.
- **Voices.** Generated voices are clear but weaker at shouting and strong emotion. I will write lines that suit them.
- **Bots.** Good enough for a proper fight, but not like real people.
- **Shooting feel.** This can get close, because it depends on timing, sound and tuning more than on graphics. It gets the most time.

**Not planned:** online play and vehicles.

## Part 5. Build order

1. Research and design. *Done.*
2. Movement and all the guns on a test range, with an armoury to pick from. *In progress.*
3. Bots that move, take cover, shoot and work as teams.
4. Team Deathmatch on Drydock, with HUD, score and match end. Movement is recorded from here on, so kill replays can use it.
5. Bomb and Zone, plus kill replays.
6. Main menu, settings, and saved ranks.
7. Two more maps, loadouts with attachments and gadgets, killstreaks and perks.
8. Story with voices and subtitles.
9. Polish, performance pass and the Windows .exe.

## Part 6. How it is organised

```
battlegrounds/
  docs/        this document
  game/        the Godot project
    player/    movement, camera, input
    weapons/   shooting code, one data file per weapon
    bots/      senses, decisions, team director
    modes/     deathmatch, bomb, zone, story
    maps/      the three maps and story levels
    ui/        HUD, menus, subtitles
    audio/  models/
  tests/       automatic checks and the fps run
  CREDITS.md   every outside asset and its licence
```

Weapon and difficulty numbers live in data files, so changing the feel after a playtest is quick.

## Sources

- Wiki: [Team Deathmatch](https://callofduty.fandom.com/wiki/Team_Deathmatch), [Search and Destroy](https://callofduty.fandom.com/wiki/Search_and_Destroy), [Domination](https://callofduty.fandom.com/wiki/Domination), [Hardpoint](https://callofduty.fandom.com/wiki/Hardpoint), [Health System](https://callofduty.fandom.com/wiki/Health_System), [Firing Range](https://callofduty.fandom.com/wiki/Firing_Range), [Executive Order](https://callofduty.fandom.com/wiki/Executive_Order), [The Defector](https://callofduty.fandom.com/wiki/The_Defector), [Galil](https://callofduty.fandom.com/wiki/Galil), [AK-74u](https://callofduty.fandom.com/wiki/AK-74u), [SPAS-12](https://callofduty.fandom.com/wiki/SPAS-12), [L96A1](https://callofduty.fandom.com/wiki/L96A1)
- Video: [Team Deathmatch 1](https://www.youtube.com/watch?v=IfYU8fS0WSA), [Team Deathmatch 2](https://www.youtube.com/watch?v=3ZaLmsgtl2k), [Search and Destroy](https://www.youtube.com/watch?v=6rwFWg30VEw), [Domination](https://www.youtube.com/watch?v=HAWh4YGzCtw), [rifle handling](https://www.youtube.com/watch?v=MzJaj7K2gGo), [mission 1](https://www.youtube.com/watch?v=76r09j7Juvk), [mission 2](https://www.youtube.com/watch?v=k-SFdjoEkmY), [mission 3](https://www.youtube.com/watch?v=4QA8Hj6oepM)
