# Level 1: Low Tide

**Place:** Tessaly harbour (Drydock, south and middle, plus a slip and the lamp house).
**Time:** Day 1, 05:40. Low water 05:50.
**Light:** still, cold grey dawn warming to thin yellow. Wet stone.
**Guns:** Commando; silenced M1911; 2 grenades; knife.
**With you:** Marrow, Ruta, Pell, Bas. Nan stays with the launch (voice).
**Length:** 9 to 11 minutes.

## Briefing card

    TESSALY HARBOUR. 05:40.
    FIND THE HARBOUR MASTER, O. GADE.
    CHECK IN WITH THE DIRECTOR.

Every objective marker carries a tiny second line: `SRC: MAINLAND`. No one mentions it.

## Ground

```
   N     [CRANE]====crane walk============            [FUEL HUT]  (5)
         |  |        stacked crates        [truck]        |
  [HARBOUR OFFICE]--+                                     |
      (3)           |   +------ SHIP HULL IN DOCK -----+  |
         net sheds  +---|  walk through: hatch, ribs   |--+--- steps ---[LAMP HOUSE] (6)
           (3)      |   +------------------------------+  |              (up, east)
         paint shed=+====== offices ===== tool store ====+   <- flank: indoors
              |
           ladder (1)          . church tower (far, N)
  ~~~~~~~~~~[EAST SLIP]~~~~~~~~~~~~~~~~~~~~ * green beacon ~~~~~~ sea ~~~
```

## Beats

### 1. The slip (learn to move). About 90 s.
**See and do:** Mud. One-line key prompts teach by doing: walk; sprint; dive at the mooring chain (crouch while sprinting); crawl under it; climb the ladder. On the quay Marrow holds out her hand compass. Raise it and hold F on the church tower, then on the green beacon. Two pencil lines cross on a corner chart.
**Objective:** `Climb the ladder` / `Fix your position` / `Follow Marrow`
**Enemies:** none.
**Lines:**
- `l1_010` **NAN** (dry): "Cargo ashore. Ladder's on your left. Mind the weed, it bites."
- `l1_020` **PELL** (dry): "Oh five forty-one. Lantern lands. Sergeant unimpressed. Logged."
- `l1_030` **MARROW** (calm): "Orrin. Walk on my right. I like it there."
- `l1_040` **BAS** (warm): "Have you eaten, Orrin? In the boat doesn't count."
- `l1_050` **MARROW** (calm): "Now then. Where are you?"
- `l1_060` **TAM** (calm): "Here."
- `l1_070` **MARROW** (dry): "Says who?"
- `l1_080` **MARROW** (calm): "Two things you can see. Then you know."
- `l1_090` **MARROW** (calm): "My compass. Church tower, green beacon. Don't keep it."
- `l1_100` **PELL** (dry): "Card says east slip. Box says fish market."
- `l1_110` **MARROW** (dry): "Then get me two kippers while we're there."

**Next:** both landmarks held.
**Dawdle:** `l1_490` after 20 s at the ladder. The compass prompt waits.
**Ahead:** the quay gate is shut until the lesson ends.
**Checkpoint:** at the end.

### 2. First check-in. About 40 s.
**See and do:** Behind fish boxes the radio clicks. Hale greets everyone, then moves Tam: on screen, Tam's hand turns the dial to **8**, where every check-in happens. **Hold F: Check in** appears, unexplained and unskippable. (Check-in 1.)
**Objective:** `Check in`
**Lines:**
- `l1_120` **HALE** (warm, radio): "Morning, Ilse. Morning, all. Kettle's been on since three."
- `l1_130` **HALE** (warm, radio): "Dov, did your mother get that hospital date?"
- `l1_140` **PELL** (warm): "Thursday. See that? He remembered."
- `l1_150` **HALE** (warm, radio): "Tam, go to channel eight a moment."
- `l1_160` **HALE** (warm, radio): "Small favour. Check in often, so I know where to worry."
- `l1_170` **HALE** (low, radio): "And a word about Ilse. For me, not the file."
- `l1_180` **TAM** (calm, radio): "Orrin. East slip. All ashore. Sergeant's fine."
- `l1_190` **HALE** (warm, radio): "Good. Nobody gets hurt. Look after each other."

**Next:** check-in done.
**Dawdle:** the prompt waits. Marrow ties a bootlace.

### 3. Quiet: the net sheds and the office. About 2 min.
**See and do:** Hanging nets give cover from two guards on a round. Knife them, shoot them or slip past. A knife prompt appears behind the first; an aim and fire prompt offers the net-shed lamp to the silenced pistol. In the harbour office: a tipped chair, a steaming kettle, fresh tyre tracks toward the crane. On the desk, a tide book and a stamped letter (optional page, hold F): "Your report of a position error. NO FAULT FOUND. E.H." Then **Hold F: Check in** (check-in 2).
**Objective:** `Reach the harbour office` / `Find Gade` / `Check in`
**Enemies:** 2 walking guards, a third smoking in the net shed door. On alarm, 4 more come from the crane end. They come out of beat 4's ten. That fight ends at the sheds; office and check-in 2 then play, and only then does the dock gate open.
**Lines:**
- `l1_200` **MARROW** (low): "Two on the quay. Quietly."
- `l1_210` **PELL** (low): "Their radio's on. Man says his feet are cold."
- `l1_220` **MARROW** (calm): "Miss Gade's in the office, we're told."
- `l1_230` **RUTA** (low): "Empty. Kettle's warm. Tyre tracks to the fuel hut."
- `l1_240` **TAM** (calm, radio): "Orrin. Net sheds. Going to the fuel hut. Sergeant's fine."
- `l1_250` **RUTA** (cold): "Somebody told them we were coming."
- `l1_260` **PELL** (dry): "Wasn't me. I only told my mother."

**Next:** check-in done.
**Dawdle:** `l1_500` after 30 s without movement.
**Ahead:** `l1_510` past the sheds alone. **Alarm:** `l1_520`.
**Checkpoint:** at the office door.

### 4. First firefight: across the dry dock. About 3 min.
**See and do:** Prompts to reload and throw: a grenade by the first keel block, two men bunched beyond. Hale's last thought arrives just before the first shot.
**Objective:** `Cross the dry dock`
**Enemies:** 10 in all, at most 7 alive. 4 behind crates on the far lip, 2 on the crane walk, then 4 from the tool store at halfway.
**Fight layout:** Keel blocks, hull plates, crate stacks. Three ways: (a) crane-side crates, long and open; (b) through the hull, tight, two enemies inside; (c) indoors along the offices to come out behind them. **Halfway change:** a truck brings the last 4 and Vesk starts on the loudspeaker. Shoot it and it stops mid-word.
**Lines:**
- `l1_270` **HALE** (calm, radio): "And leave her old lamp dark. You'll only draw them."
- `l1_280` **MARROW** (tense): "Contact. Far side of the dock."
- `l1_290` **MARROW** (tense): "Through the hull, Orrin. I'll hold this side."
- `l1_300` **RUTA** (hurried): "Two on the crane walk. High left."
- `l1_310` **MARROW** (tense): "Say again?"
- `l1_320` **RUTA** (hurried): "Crane walk. Two. Left!"
- `l1_330` **VESK** (warm, loudspeaker): "Good morning. I'm afraid you're not on our list."
- `l1_340` **VESK** (warm, loudspeaker): "We offer safe passage. Harbour included. Do ask about our rates."
- `l1_350` **PELL** (dry): "Can someone shoot the shop assistant?"

**Next:** far lip clear.
**Dawdle:** enemies edge forward through the hull. `l1_540` if you are hit standing in the open.
**Ahead:** Marrow and Ruta always keep one route behind you covered.
**Checkpoint:** inside the hull and again at the far lip.

### 5. The fuel hut. About 2 min.
**See and do:** Two men slosh diesel along the hut door; a truck idles under the crane, men climbing out. Shoot the yellow release and the load of chain drops on the truck. Then cut the padlock.
**Objective:** `Drop the load` / `Cut the lock`
**Enemies:** 6: two at the door (they take cover once shot at), 4 by the truck. After 90 s one lights a flare and walks slowly to the door: the objective changes to `Stop the flare` and he is marked.
**Lines:**
- `l1_360` **GADE** (cold): "Somebody's pouring diesel under my door."
- `l1_370` **MARROW** (tense): "Orrin. Truck under the crane. Shoot the release."
- `l1_380` **BAS** (hurried): "I'll watch your back, love. Do the lock."

**Next:** lock cut.
**Dawdle:** `l1_530` every 25 s. If the flare reaches the door: fade, restart.
**Checkpoint:** before and after.

### 6. The lamp. About 90 s.
**See and do:** Gade looks at nobody, takes her tide book and climbs to the lamp house. Pump the oil pressure while she lights it: warm and steady, seen as far as the breakwater. Out on the wall its partner stands dark.
**Objective:** `Follow Gade` / `Pump the lamp`
**Enemies:** none.
**Lines:**
- `l1_390` **GADE** (cold): "You're late. I don't need rescuing. I need my tide book."
- `l1_400` **BAS** (warm): "You need a biscuit first. Sit."
- `l1_410` **GADE** (low): "My boy was on the Plover. He trusted his box."
- `l1_420` **GADE** (low): "Your director sent flowers. Before the police came. Kind man."
- `l1_430` **GADE** (calm): "Nobody runs this lamp but me."
- `l1_440` **GADE** (calm): "Lamps in line, you're home. Nobody looks now."
- `l1_450` **GADE** (cold): "The low one's on the wall. No oil since they came."
- `l1_460` **HALE** (warm, radio): "Lovely work, all six of you. Sleep if you can."
- `l1_470` **MARROW** (calm): "Orrin. Compass. You've still got it."
- `l1_480` **MARROW** (dry): "Hang on to it till dinner. Then I want it back."

**Trigger:** end of level.
**Dawdle:** Gade waits at the pump, winding her watch.

## Spares (triggers are in the beats)

- `l1_490` **MARROW** (dry): "The ladder, Orrin. It won't climb itself."
- `l1_500` **MARROW** (calm): "Waiting's fine. Waiting's most of it."
- `l1_510` **MARROW** (cold): "Back here. You're ahead of your own cover."
- `l1_520` **RUTA** (cold): "They've seen us. So much for quiet."
- `l1_530` **GADE** (cold): "Still diesel. Still my door."
- `l1_540` **MARROW** (tense): "Get behind something. Then shoot."

## What a second play shows
The office was emptied minutes before Lantern arrived. The stamp says E.H. Hale wanted the lamp dark. His flowers came before the police.
