# Rules for working on Battlegrounds

The owner set these on 27 December 2026 as strict, permanent rules for this project. They hold in every milestone, for
everyone who works on it: the main session, every agent and every crew. The quoted words are the owner's.

1. **"I will notice small details like if one tree or the water in the background looks fake."**
   So check them first: trees, grass, water, hills, sky, far buildings, birds, signs, the back of props, what lies at the edge of the map.
   Something small or far away has to look as real as the gun in the hands. If it cannot, take it out or hide it; never leave a stand-in in view.
2. **"Take your time. If a question comes up, make your best decision so that I can review it in the end."**
   Quality before speed. Do not stop to ask about design or taste: decide, go on, and write the decision with its reason into
   `docs/DECISIONS.md` for the owner to review. (Since 28 December: free things that are safe and under 50 MB each may be downloaded without asking; write name, source, size and licence
   down. Ask first for anything bigger, for installing anything, and before spending money.)
3. **"Zoom in and compare your references and fix whatever looks off, then look again."**
   Take pictures at full size, cut out details and enlarge them two to four times, and lay them next to the reference frames or real photographs of
   the thing. Write down what is off, fix it, take the same picture again. Repeat until nothing stands out. One look is never enough.
4. **Check "here's what I asked for" against "here's what I get", and fix the difference.**
   `docs/ASKED_AND_GOT.md` lists every wish of the owner next to what the game does today. Go through it at every milestone, honestly, by looking at the running
   game and not at the plan, and fix the gaps before calling the milestone done.
5. **"Tell me what feels rough and you couldn't fix."**
   Every report ends with that list, in plain words: what is rough, why it could not be fixed, and what it would take. Never hide it or make it sound better than it is.
6. **"Anytime you are testing, test as a human and see if you find any hesitation or inconsistencies, then ... open up my Brave browser and do the research like an actual human or watch YouTube gameplays."** (added in the afternoon of 27 December)
   Numbers and frozen pictures are not enough. Play in real time, with hands that move like a person's, and write down every stutter, delay, jump, pop and odd moment. A test that stops the clock between
   moves cannot feel lag. When something seems off, look at how real gameplay does it, in Brave, and copy the feel, never the content.

**What the game must have, said on 28 December:** sliding with C while running; three weapons for everybody: primary, secondary and a knife that is always there; a click on the mouse wheel stabs, also in passing; every attachment for every gun that can take it (sights of all
kinds, 2x, 3x, holographic, muzzles, grips and more), chosen in the lobby **without any restrictions**; explosions and flames that look real; a clear effect when somebody drops; and fifteen things to be seen in the picture (list in `docs/GRAPHICS.md`). Study real gameplay on
YouTube and what makers of such games write **before** building, take notes, then build. The PC stays on, unchanged, and nothing may restart it.

Also standing, from earlier: write to the owner in short, plain English, they are not a developer; only CC0 or similar free assets, listed in `CREDITS.md`; copy no
map, character, story, logo, sound or art from other games (real gun names are fine); smooth play on this laptop comes before effects; no AI co-author line in commits;
commit and push regularly; keep `LOGS.md` current; nothing private in this public repository; remove files that are no longer needed.

Where to look: `LOGS.md` (state and next steps), `docs/DESIGN.md` (what the game is), `docs/LOOK.md` (art rules), `docs/GRAPHICS.md` (the owner's graphics list),
`docs/GUNS.md` (making a gun), `docs/story/` (the campaign).
