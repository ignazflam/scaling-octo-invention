# Corruption Mod — Test Suite

## Overview

This suite tests the corruption_mod (hypnosis corruption scheme) in Crusader Kings III 1.21.1.

**Mod stack** (load order): Carnalitas + Court Whores + Deviant's Mask + CBO Unofficial + corruption_mod (loads last).

## Quick start

```bash
# Basic test: launch CK3, load most recent save, check for corruption errors
./ck3_test.sh                    # loads most recent save (autosave.ck3), waits 120s default
./ck3_test.sh 60 10              # custom timeout (60s), quiet period (10s)

# Main menu only (no save load — fast mod-loading check)
./ck3_test.sh --main-menu

# Load a specific save
./ck3_test.sh --save autosave    # or --save "Mistress.ck3"
./ck3_test.sh --save-last        # most recent save

# Keep the game running (for advanced/console testing)
./ck3_test_launch.sh             # launches and keeps CK3 running with the save
```

## What each test covers

### 1. Basic mod-load test (`ck3_test.sh`)
- Launches CK3 with `-debug_mode`
- Loads the **most recent save** (not the old Thunderrage with a different modlist)
- Waits for mod loading (error.log stabilizes)
- Kills the game, checks error.log for corruption/hypnosis errors
- Reports `CORRUPTION/HYPNOTISM ERRORS: N` with PASS/FAIL
- Restores continue_game.json afterward

**Fixes applied:** no longer auto-loads the old Thunderrage save (different modlist). Default loads the most recent save. Backs up/restores continue_game.json.

### 2. Save-load test (`ck3_test.sh --save-last` / `--save <name>`)
- Loads a specific save and verifies the mod loads without corruption errors in-game
- Use this to verify the mod works in an existing save (backward compatibility)

### 3. Scheme initiator test (advanced — needs console/UI)
- Start the hypnosis scheme on a character (the initiator)
- Verify events fire from the **initiator** side (initiator-side events 0019/0020/0021/0022 + stage events)
- Check that corruption_points/stage increase correctly
- Verify the scheme is active (variables set: corruption_points, corruption_stage, corruption_initiator)

### 4. Scheme receiver test (advanced — needs console/UI)
- Start the scheme, then switch to the **receiver** (victim)
- Verify events work for the receiver (victim-side events 0036/0037/0038/0039 when AI initiator)
- Verify the receiver sees/handles events correctly
- Check that the scheme state is shared between initiator and receiver

## Advanced test: console commands

The CK3 console (enable with `-debug_mode`, open with `~`) supports:
- `load_save <name>` — load a save
- `observe <character_id>` — switch control to a character (the "receiver")
- `event <event_id>` — trigger an event (e.g. `event corrpitch.0015`)
- `effect <effect>` — apply effects
- `run <script.txt>` — run a script file of console commands

### Scenario: start scheme, check initiator events
```
# 1. Load a save with courtiers
load_save <save_name>

# 2. Switch to a character who can start the scheme (the initiator)
observe <initiator_character_id>

# 3. Start the hypnosis scheme on a female courtier target
#    (via UI: right-click target > Schemes > start; or console scheme command if available)

# 4. Verify the scheme started:
#    - corruption_points/stage variables set on the target
#    - 0015 fires on the target
#    - check error.log for corrpitch errors

# 5. Check initiator-side events fire (0019/0020/etc. on the initiator)
```

### Scenario: start scheme, switch to receiver, verify
```
# 1. Start the scheme (initiator side)
# 2. Switch to the receiver (victim):
observe <receiver_character_id>

# 3. Verify receiver-side events fire (0036/0037/0038/0039 if AI initiator)
# 4. Check that the scheme state (corruption_points/stage) is consistent
# 5. Check error.log for errors
```

## Test saves

- `autosave.ck3` — most recent save (Dec 14, before hypnosis arc). Use for save-load testing.
- To test the hypnosis scheme, start a new game with the mod OR load a save and start the scheme via console/UI.
- The console history shows previous testing (`event corrpitch.0001`, `load_save Thunderrage_1230_01_07`).

## Manual console script

A ready-to-run console script is at `console_scheme_test.txt` — open the CK3 console (`~`) and run `run console_scheme_test.txt`. It handles the `observe`/verify steps; the scheme itself is started via UI (right-click target > Schemes > start) since CK3 console has no direct "start scheme" command.

## Automated advanced testing (computer_use)

The advanced scheme tests (start scheme, switch receiver) require interacting with the game UI/console.
Use `computer_use` to drive CK3 (open console `~`, type commands, switch characters). 
Each `computer_use` input action requires user approval.

## Logs

- Error log: `~/Documents/Paradox Interactive/Crusader Kings III/logs/error.log`
- Console history: `~/Documents/Paradox Interactive/Crusader Kings III/console_history.txt`
- Test backups (continue_game.json): `~/Documents/Paradox Interactive/Crusader Kings III/test_backups/`

---

## Advanced scheme test — MANUAL procedure (console automation limitation)

**Status:** The basic test is automated and green (most recent save `autosave.ck3`, 0 corruption errors).
The advanced scheme test (initiator/receiver) is prepared below as a manual procedure, because the
automated console drive hit a tooling limit: `computer_use` can type keystrokes but cannot send the
tilde KEYDOWN that opens the CK3 console (the `key` action rejects `grave`/`backquote`/`~` as invalid
key names; `type_text` sends text, not the hotkey), the console closes after reloads and type-text does
not reopen it, and console commands/events are not captured live in game.log/debug.log/error.log
(only console_history.txt, which flushes on exit). There are no vision credits to read the screen.

### Manual steps (you open the console with `~` while the game window is focused)

1. **Get character IDs** — note the character ID of the scheme initiator and the receiver
   (from the character sheet / console `observe <id>` output, or the save's character list).
2. **Start the scheme** on the initiator targeting the receiver:
   - Right-click the receiver > **Schemes** > start the hypnosis/pitch scheme.
   - OR, if a console command exists in your build, fire the start event.
3. **Verify initiator events** (as the initiator):
   ```
   observe <INITIATOR_CHAR_ID>
   ```
   Check the scheme is active and corruption variables (`corruption_points`/`corruption_stage`)
   are set consistently. Advance a game day/month so the session driver (0024) fires.
4. **Verify receiver events** (switch to the receiver):
   ```
   observe <RECEIVER_CHAR_ID>
   ```
   Confirm the victim-side events fired (0015/0019 chain) and the receiver's corruption state
   is consistent with the initiator's.
5. **Check for errors** — after the run, `save`/`exit` flushes `console_history.txt`; read it there,
   and check `logs/error.log` for `corrpitch`/corruption errors (should be 0).

`console_scheme_test.txt` contains the observe/verify commands. The automated `ck3_test.sh` covers
load-save only; the scheme initiator/receiver scenarios are the manual procedures above (or can be
automated once console input/verification is available).
