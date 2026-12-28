# Academy Tactics (working title)

One playable battle of a turn-based tactics game in Godot, from one codebase,
running as (1) a web build opened in Safari and (2) an app installed on the
owner's iPhone through Xcode. No TestFlight or App Store for now.

## Current status

- Step 1 (setup): waiting for the owner to approve the plan and downloads.
- Nothing playable exists yet. Nothing has been confirmed on an iPhone.

## Working with the owner

- They are not an experienced game developer. Do as much as possible yourself.
  When they must do something by hand, give exact click-by-click steps.
- Work in the order below and STOP after each step so they can try it.
- At each stop: run the tests, refresh both builds, commit, update the status
  above, and say what to try and what isn't working.
- Never say something works on the iPhone until they confirm it on the device.
- Ask before uploading a build anywhere, and before adding any third-party plugin.
- Never ask for their Apple password. They sign in to Xcode themselves.
- Check the official docs for the Godot version in use; don't rely on memory.

## Order of work

1. Check setup, blocking questions, short plan, git, this file.
2. Tiny scene with one tappable square, in Safari on the iPhone AND as an
   installed app, before any gameplay.
3. Rules code with automated tests: movement, range, combat, doubling,
   counterattacks, turn order.
4. Playable battle with touch controls and enemy AI.
5. Forecast, danger-zone toggle, undo, autosave, simple animation and sound.
6. Simulate a few hundred AI-vs-AI battles to catch crashes and lopsided
   balance, then adjust the numbers.

## Scope: one battle

- 7x9 grid, portrait, 4 students vs 5 enemies.
- Win by defeating all enemies; lose if all students fall.
- Player phase, then enemy phase. Each unit moves, then acts or waits.
- Terrain: plain; forest (costs 2 move, +20 avoid); wall (impassable);
  fort (+2 defense, heals 10% at the start of that side's phase).
- Student classes: sword (range 1); lance (range 1, high defense);
  archer (range 2 only); mage (range 1-2, hits resistance, fragile).
- Stats: HP, Str, Mag, Skill, Speed, Def, Res, Move.
- Forecast before committing: damage, hit, crit, number of attacks and the
  counterattack. It must use the same code as the real combat.
- Enemy AI: prefer a kill, then the best expected damage, otherwise advance.
  Show each enemy action clearly.
- Undo a move until the unit acts.
- Toggle to show all tiles the enemies can attack.
- Restart button and win/lose screens.

Do NOT build teaching, story, recruiting, gacha, progression or graduates yet.

### Starting formulas (keep in one file so they are easy to tune)

- damage = Str or Mag + weapon might - Def or Res, minimum 0
- hit % = weapon hit + 2 x Skill - (2 x target Speed + terrain avoid), clamped 0-100
- crit % = Skill / 2, for triple damage
- 4+ more Speed than the opponent = attack twice
- defender counterattacks if the attacker is in its range

### Details the brief left open (assumptions; the owner can change them)

- Attack order: attacker, counterattack, then the faster side's second attack.
  A defender who can counter can also attack twice.
- Units can pass through allies but not opponents, and cannot share a tile.
- Distance is counted in tiles up/down/left/right, not diagonally.
- The fort's +2 applies to Def only, not Res.
- Fractions round down; fort healing is at least 1 HP.
- Enemies use the same four classes as students, with their own stats.

### Long-term vision (context only, do not build)

A roguelite tactics RPG inspired by Fire Emblem: Three Houses. A professor at a
war academy; each run is one school year of about 45 minutes: pick a house,
teach, fight small grid battles, choose missions, face a boss exam. Fallen
students are gone for that run. Survivors graduate and can return as teachers,
parents of new students, or the final boss. All names, characters, art and text
must be original.

## Technical rules

- Godot 4.8 stable, standard build. GDScript with static types, no C#.
- Compatibility renderer. Web export with thread support off.
- Game rules (grid, combat, turns, AI) stay separate from scenes and UI, so they
  can be tested without graphics.
- Units, classes, weapons and maps are data files, not hard-coded.
- Seedable random numbers.
- Simple shapes and icons for art. Tell teams apart by more than color.
- Web audio: use the default Sample playback; procedural audio is unsupported there.

## Phone rules

- Everything works by tap. No hover, right-click or keyboard required.
- Tap a unit, tap a tile, tap a target for the forecast, tap again to confirm.
- Touch targets at least 44pt, readable text, safe areas respected.
- Map on top, unit info and forecast below. Centered portrait layout on desktop.
- Autosave after every action and resume mid-battle after the app closes. Web
  and app saves are separate.

## Builds

- One script per target: web export, and iOS export to an Xcode project.
- iPhone walkthrough must cover signing with a free Apple account, the Team ID, a
  stable bundle ID, Developer Mode, and reinstalling when signing expires (7 days).

## This repo and machine

- The repo is PUBLIC. Never commit the Apple Team ID, device names or
  identifiers, personal email or signing files. Machine settings go in the
  ignored `local.env`; if Godot needs the Team ID in `export_presets.cfg`, the
  iOS script supplies it at export time to a temporary copy.
- This folder is under Documents, which iCloud syncs here. iCloud file
  attributes can break iOS code signing, so build output goes outside Documents,
  in `~/Library/Caches/academy-tactics/`.
- `xcode-select` points at the Command Line Tools, not Xcode. Scripts set
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` instead of
  changing the system setting.

## Commands

None yet. Planned for step 2: `scripts/build_web.sh`, `scripts/serve_web.sh`,
`scripts/build_ios.sh`. Planned for step 3: `scripts/test.sh`. Replace this
section with the real commands as each one is added and run.
