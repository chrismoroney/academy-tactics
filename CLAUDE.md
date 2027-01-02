# Academy Tactics (working title)

One playable battle of a turn-based tactics game in Godot, from one codebase,
running as (1) a web build opened in Safari and (2) an app installed on the
owner's iPhone through Xcode. No TestFlight or App Store for now.

## Current status

- Steps 1-5: done. The owner approved moving on from version 0.2.0 without
  giving detailed feedback on it.
- Step 6 (simulation and balance): done, all tests pass. Version 0.3.0 is on both
  builds. The owner played it, won, and is fine with the difficulty.
- The owner wants the game to feel more immersive, like Three Houses, and asked
  about creating characters, preferably in an anime style.
- Duels (version 0.6.0, merged, approved by the owner): each attack opens an
  animated close-up of the two fighters.
- Characters (version 0.5.0, merged): Maris, Odo,
  Pell and Quill have portraits, backgrounds and battle lines. The owner
  approved the drawn style "for now". Richer
  art, if wanted later: VRoid Studio (free 3D anime character maker; its terms
  allow images in games, but some items have their own terms), ready-made packs
  (check each license; the repo is public, so the files get redistributed), or
  commissioned art.
- Next button (tests pass; not yet in either build or tried by the owner): selects
  the next student who can act, in map order, through the same code as a tap.
- Full or Quick fights (tests pass; not yet in either build or tried by the owner):
  a button beside Sound. Quick shows each blow on the map instead of opening the
  duel, for both sides. Full is the default. Combat results are the same.
- One enemy's reach (tests pass, but the look has not been checked on a screen; not
  yet in either build or tried by the owner): with no student selected, tapping an
  enemy marks where it can move (hollow violet squares) and the further tiles it can
  attack (orange crosses; a small one in the corner if someone stands there). It
  stays until the next tap on the map, Next, End turn or Restart; Danger can be
  switched meanwhile. `tiles_threatened_by()` in `battle.gd` decides it, and
  `threatened_tiles()` adds those up, so the two always agree.
- Battle summary (tests pass, but the look has not been checked on a screen; not
  yet in either build or tried by the owner): after a win or a defeat, the result
  screen lists each student's damage dealt, enemies defeated, damage taken and
  whether they fell, and names a standout. A battle saved by an older version still
  loads, counts from zero and says the summary is incomplete.
- How to play (tests pass, but the look has not been checked on a screen; not yet
  in either build or tried by the owner): six short pages with drawn examples. They
  open by themselves before the first new battle, never over a resumed one, and
  again with the Help button in the header, which is off while anything plays out.
  To make room, the header's words are slightly smaller.
- That completes the planned scope. Do not start anything from the long-term
  vision without the owner asking for it.

### Balance (400 unseen battles per style, `scripts/simulate.sh 400 500001`)

| Player style | Before | After |
|---|---|---|
| Patient (holds until something is in reach) | 98% wins | 82% wins |
| Reckless (plays like the enemy AI) | 87% wins | 70% wins |

"Before" used 300 battles from seed 1. Only stats in `data/classes.json` and
`data/units.json` changed; the formulas, weapons and map did not. Small stat
changes swing results a lot, so always simulate after editing. Known weak spots:
the mage and archer still fall often (patient play: they survive about 1 in 4).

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
  identifiers, personal email, signing files or the unlisted web address.
  These live in the ignored `local.env` (APPLE_TEAM_ID, VERCEL_PROJECT,
  VERCEL_ORG_ID, VERCEL_PROJECT_ID). `build_ios.sh` puts the Team ID into a
  temporary copy of `export_presets.cfg`.
- This folder is under Documents, which iCloud syncs here. iCloud file
  attributes can break iOS code signing, so build output goes outside Documents,
  in `~/Library/Caches/academy-tactics/`.
- `xcode-select` points at the Command Line Tools, not Xcode. Scripts set
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` instead of
  changing the system setting.

## Code layout

- `rules/`: the game rules, with no scenes or UI. `formulas.gd` holds every
  tunable combat number. `Combat.forecast()` decides all numbers and the order
  of blows; `Combat.resolve()` only rolls dice against that forecast. `battle.gd`
  owns phases, turns and what is legal; illegal requests are refused.
- `data/`: terrain, weapons, classes, units and maps as JSON.
- `tests/`: `test_*.gd` files extending `TestCase`; not included in the builds.
- `scenes/`: what the player sees. `battle_screen.gd` turns taps into requests to
  the rules and plays results out; `board_view.gd` only draws and reports taps.
- `rules/enemy_ai.gd` only chooses; it works for either team (for simulations).
- `rules/battle_record.gd` counts what each unit really did (HP actually lost, never
  overkill); `Battle.attack()` feeds it. `standout()` explains its rule: most enemies
  defeated, then damage dealt, then damage taken, then map order.
  `scenes/battle_summary.gd` only shows it.
- `scenes/help_card.gd` is How to play. Its examples are small `BoardView`s with
  their own little battles, marked by the real rules; its numbers come from
  `data/` and `formulas.gd`. Keep it so: never type a number into the text. If a
  balance change stops an example from showing what its page is about, a test fails.
  Closing it writes `help/seen`; until then it opens before every new battle.
- `rules/battle_save.gd` turns a battle into plain data and back, dice included.
  Damaged saves are refused and a new battle starts. If the save format changes,
  raise `VERSION` (now 2; version 1, without counts, still loads). The screen saves
  to `user://battle.json` after every action; an enemy's move and attack are saved
  together.
- `data/characters.json` holds who a unit is and what they say; it never affects
  the rules. `scenes/character.gd` loads it, `speech_banner.gd` shows a spoken
  line, `profile_card.gd` the page behind the portrait. Each student says
  each kind of line once per battle, except criticals. One random student speaks
  at the start, when a friend falls and on winning.
- `assets/portraits/<unit id>/` holds calm, hurt and triumph pictures. PNG or WebP
  files there replace the SVG ones, which `tools/draw_portraits.py` draws.
- `scenes/duel_view.gd` acts out a fight over the map, from strikes the rules
  already decided. A tap skips it. Pictures are in `assets/fighters/<unit id>/`,
  or `raider_<class>/` for enemies: calm, hurt, triumph, plus the weapon arm, which
  turns at the shoulder. The same script draws them; its measurements must match
  the constants at the top of `duel_view.gd`.
- Quick fights: `_show_approach()` and `_show_blow()` in `battle_screen.gd` send each
  blow to the duel or to words on the map (`note` in `board_view.gd`). Only lines
  about a fallen student are spoken. A change of setting counts from the next fight.
- `scenes/player_settings.gd` keeps the sound and fights choices, and whether
  How to play was seen, in `user://settings.cfg`. Write through it, so that one
  choice never erases another.
- `scenes/sound_box.gd` plays `assets/sounds/`, which `tools/make_sounds.py`
  generates. On iPhone the app follows the silent switch.
- `tests/play_scene.gd` plays whole battles through the real screen with taps, in
  three screen shapes. Without a display Godot fixes the window at 64x64, so it
  uses its own SubViewport.
- After adding a script, run Godot once with `--import` in the repo and commit
  the new `.uid` file.

## Commands

Run from the repo folder. Output goes to `~/Library/Caches/academy-tactics/`.

- `scripts/test.sh`: run all automated tests (about 12 seconds).
- `scripts/simulate.sh [battles] [first seed]`: simulate battles and print win
  rates and per-unit results. Also checks for crashes and illegal states.
- `scripts/build_web.sh`: export the web build.
- `scripts/serve_web.sh`: test it on this computer at http://localhost:8060.
- `scripts/deploy_web.sh`: upload the last web build to the unlisted Vercel
  address, `https://<VERCEL_PROJECT>.vercel.app`. The owner approved Vercel for
  this project's builds.
- `scripts/build_ios.sh`: export the Xcode project only.
- `scripts/install_ios.sh`: export, compile, sign and install on the plugged-in
  iPhone. Also the fix when free signing expires after 7 days.

The bundle ID is `com.chrismoroney.academytactics`. Keep it: changing it makes a
separate app with separate saves. The Browser pane's server launcher can't read
Documents on this Mac, so start `serve_web.sh` from the shell.

Always run the scripts directly. Never `source scripts/common.sh` from another
shell: it copies the project folder it works out from its own location.

The built-in Browser pane runs slowly while hidden, so do not judge animation
speed there.
