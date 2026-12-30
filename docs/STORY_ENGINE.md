# The story engine: a page for level writers

A level is one script, `game/story/levels/levelN/levelN.gd`, that `extends Mission`. It fills in a briefing card and a list of **beats**.
A beat is an ordinary function; you write what happens from top to bottom and `await` whatever has to happen first. If the player dies
or fails, the engine drops the half-run beat and starts it again from the last checkpoint. Level 1 beats 1 to 3 are the worked example.

## What a level fills in

| Function | What it is for | Example |
|---|---|---|
| `map_index()` | Which map in `MatchMaps` | `return 0` (Drydock) |
| `briefing()` | Lines of the card | `return PackedStringArray(["TESSALY HARBOUR. 05:40."])` |
| `beats()` | The beats, in order | `return [_slip, _first_check_in]` |
| `build()` | Once: props and stand-in ground | `gate = stage.door(Vector3(0, 1.3, 0), Vector3(3, 2.6, 0.2))` |
| `set_scene(index)` | Before a beat starts or restarts: put people and things right, reading `memory` | `put(friend(&"ruta"), Vector3(1, 0, 2), 90.0)` |

## Calls inside a beat

| Call | What it does | Example |
|---|---|---|
| `say(id)` | Says a line; `await` it to wait till heard, leave `await` off to queue it | `await say(&"l1_090")` |
| `say(id, true)` | Urgent: cuts in | `say(&"l1_520", true)` |
| `say_when_free(id)` | Waits for quiet, then says it | `await say_when_free(&"l1_100")` |
| `objective(text, where)` | Line top left; marker and distance if `where` is a place or node | `objective("Find Gade", desk)` |
| `source = ...` | The tiny line under markers | `source = "SRC: ORRIN"` |
| `prompt(text)` | One key lesson; `""` removes it | `prompt("%s  Knife" % InputSetup.key_name(&"melee"))` |
| `await reached(place, friends, radius)` | Player is there (and friends, if `true`); place is a point or a `BattleMap.Area` | `await reached(OFFICE, true)` |
| `await used(usable)` | Someone held F on it | `await used(hold_point(at, "cut the chain"))` |
| `hold_point(where, words, hold, reach)` | Makes a hold-F thing, gone after a restart | `var lever := hold_point(at, "pull the lever")` |
| `await cleared(group)` | All of the group down or given up, none waiting | `await cleared(guards)` |
| `await seconds(n)` | Game time; pause stops it | `await seconds(2.0)` |
| `await until(func)` | Any condition of your own | `await until(func() -> bool: return player.crouch > 0.5)` |
| `await any_of([...])` | First of several; says which | `var i = await any_of([when_cleared(g), when_after(90.0)])` |
| `when_reached / when_used / when_cleared / when_after` | The conditions, for `any_of` | `when_reached(door)` |
| `checkpoint()` | Restart here: this beat, `memory`, the player's spot | `checkpoint()` |
| `memory` | What must be remembered | `memory.sheet = true` |
| `idle_line(id, after, again)` | Said if the player stands about | `idle_line(&"l1_500", 30.0, 45.0)` |
| `ahead_line(id, where, radius)` | Said if the player gets there before the friends | `ahead_line(&"l1_510", Vector3(9, 0, 8))` |
| `await fail(words)` | Level lost: words, fade, checkpoint | `await fail("They heard you.")` |
| `await check_in()` | Channel 8 on screen, hold F anywhere | `await check_in()` |
| `await bearing(where, name)` | Hand compass, hold F on a landmark | `await bearing(TOWER, "the church tower")` |
| `await read_page(heading, body)` | A page on screen, closed with F | `await read_page("TRIM SCHEDULE", text)` |

For an **optional** thing, make it early and ask later: `var seen := when_used(page)` ... `if seen.call(): ...`.

## People

| Call | What it does | Example |
|---|---|---|
| `friend(who, at, facing)` | Gets (or brings in) `marrow`, `ruta`, `pell`, `bas` | `var bas := friend(&"bas")` |
| `put(person, at, facing)` | Places them | `put(bas, Vector3(3, 0, 1), 180.0)` |
| `.go(where, fast, look)` | Walk or run there | `bas.go(HUT, true)` |
| `.follow(player, offset)` | Keep beside; x right, z behind | `ruta.follow(player, Vector3(2, 0, 2))` |
| `.lead(points, player)` | Lead, wait and look back | `marrow.lead(path, player)` |
| `.take_cover(danger)` | Nearest cover facing the danger | `ruta.take_cover(enemy_at)` |
| `.hold_door(where, outward)` | Kneel there watching out | `marrow.hold_door(door, outside)` |
| `.point(where, seconds)` | Point at a place (the nearer arm; a soldier keeps his rifle in the right) | `ruta.point(tracks)` |
| `.gesture(name, seconds)` | `talk_calm`, `talk_urgent`, `talk_nervous`, `listen`, `nod`, `shake_head`, `shrug`, `think`, `wave_on`, `wave`, `knock`, `show_left`, `show_right`, `crouch_talk` | `bas.gesture(&"nod")` |
| `.posture(name)` | Holds it until changed: `crouch`, `work_table`, `read`, `look_out`, `lean`, `hurt_walk`, `""` to stand | `gade.posture(&"work_table")` |
| `.sit(where, facing)` / `.stand_up()` | Walks to a seat (the middle of its top), turns and sits; gets up | `nan.sit(CRATE, 90.0)` |
| `.look_at_person(who)` | Head and eyes follow him; `null` to stop | `hale.look_at_person(player)` |
| `.give_up()` | Hands up | `man.give_up()` |
| `.kneeling = true` | Kneel | `bas.kneeling = true` |
| `.mortal = true` | May now die (they cannot otherwise) | `bas.mortal = true` |
| `weapons_free(true)` | Friends may shoot (the alarm does this) | `weapons_free(true)` |

People do most of this by themselves: they breathe and shift their weight while they wait, look up when the player
stands before them, turn their heads to whoever speaks, move their mouth with their own lines (with a hand gesture at
the start of a long one, two fingers to the ear on the radio) and blink. Those the cast gives no gun have empty hands.
The movements are recorded ones (`characters/moves`, made by `art/moves/moves.py`); after adding or changing voice
lines run `node art/moves/lips.js`, or the new ones are said with a closed mouth.

## The other side

| Call | What it does | Example |
|---|---|---|
| `group(name, people, quiet)` | Each person `{at, facing, route, bell, guns}`; only `at` is needed. At most 12 fighters alive; the rest wait out of sight | `var g := group("shed", [{"at": p, "route": [p, q]}])` |
| `group.command(&"attack", where, player)` | `attack`, `hold`, `fall_back`, `give_up`; a `route` makes a round; otherwise they stand guard | `g.command(&"give_up")` |
| `raise_alarm(at)` | Everyone knows; `alarm` signal | `raise_alarm(player.global_position)` |
| `alarmed` | Has it happened | `if alarmed:` |

Quiet guards notice by sight (slower when crouched or prone) and sound (a loud shot carries 45 m; silenced, knife and crossbow 5 m),
and by finding a fallen mate. They radio after 1.6 s, or run to `bell`; kill them first and nothing is heard.

## Stage hands (`stage.`)

| Call | Example |
|---|---|
| `explosion(at, radius)` | `stage.explosion(at)` |
| `fire(at, size)` | `stage.fire(at, 1.5)` |
| `lamps(lit)` (those in `lamp_lights`) | `stage.lamps(false)` |
| `light(at, colour, reach, energy)` | `stage.lamp_lights.append(stage.light(at, Color.ORANGE))` |
| `door(at, size)`, `open_door(door)` | `stage.open_door(gate)` |
| `truck(path, speed)` | `stage.truck(PackedVector3Array([a, b]))` |
| `crane_drop(from, to)` | `stage.crane_drop(hook, truck_top)` |
| `helicopter(path, speed, circle)`, `gunfire(from, at, rounds, hurts)` | `var h := stage.helicopter(ring, 14.0, true)` |
| `mortar(at, delay)` | `stage.mortar(upper_room)` |
| `searchlight(at, aim, follows)` | `stage.searchlight(mast, window)` |
| `flare(at, colour)` | `stage.flare(at)` |
| `shake(amount, seconds)` | `stage.shake(0.05, 1.0)` |
| `fade(to, seconds)` | `stage.fade(1.0, 2.0)` |
| `ringing(seconds)` | `stage.ringing(5.0)` |
| `slow(seconds, pace)` | `stage.slow(2.0)` |
| `countdown(seconds, label)`, `time_left()`, `stop_countdown()` | `stage.countdown(45, "Get out")` |
| `weather(fog, light, over)` | `stage.weather(0.08, 0.6)` |
| `ship(path, speed)` | `stage.ship(PackedVector3Array([far, near]))` |
| `box(at, size, colour, solid)` | `stage.box(at, Vector3.ONE, Color.GRAY, true)` |

**Stand-ins that still need real models:** everything made by `box`, the door, truck, crane load, helicopter, ship, flare; level 1's
slip, tower, beacon and nets.

## Lines, subtitles, saving

Lines are read from `game/story/lines.json` (`id: {who, text, through, seconds}`; through is `air`, `radio` or `speaker`), sound from `game/audio/voices/<id>.ogg`.
`script_lines.json` (copied from the level scripts) fills any id the first file lacks. No sound file means text shown for a reading time.
`Campaign.new()` holds open levels, checkpoints and difficulty in `user://story.cfg`; `campaign.start(number, resume)` gives a mission to add to the tree.

## Not in the engine yet

Holding F to drag or carry a person, pressing a wound that must be kept held, leading someone by the arm, boarding and walking a moving
deck, a hint ring for the level 4 fix, and a surrendering man walking away. Each needs a small addition; say which level needs it first.
