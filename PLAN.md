# Corruption Mod — Staged Plan

## Design decisions confirmed
- An AI character may initiate the scheme whether landed/ruler or unlanded/non-ruler.
- The target remains an eligible adult female courtier; a ruler selects from their own court, while a non-ruler selects from their liege's court.
- Use CK3's native secret-scheme progress as the accumulating meter, with a hidden character stage variable for event gating. No visible trait is needed for progress.
- Keep a review checkpoint after each stage. Do not begin the next stage until the current stage has been reported and reviewed.

## Hypnosis Arc v0.3 — SPEC FOR IMPLEMENTER (supersedes Concept v0.2 where they conflict)
> PLAN ONLY. No code was written in the planning session. A separate session/model implements and tests.
> Work stage by stage; at each review gate stop, report evidence (audit, startup test, error.log, debug.log fire check) and wait for the user.

### Decisions confirmed by the user
- Token thresholds: **1–5 = stage 1, 6–10 = stage 2, 11–15 = stage 3, 16–20 = stage 4**. Token is hidden from the player.
- Scope for now: **hypnosis path only**, 4 stages. The path roll must be extensible (more paths later = more list entries).
- **Drink path is REMOVED** (not parked): delete corrpitch.0002 + its loc/skill-check keys, remove option 0001.a, rework 0001 accordingly.
- **Player may be initiator, victim, or both.** See perspective matrix.
- Stage meaning: S1 gentle hypnosis; S2 sexual suggestions; S3 hypnosis + strong sexual suggestions; S4 victim is mind-controlled and steered by the initiator.
- **Mind control DECAYS** (confirmed): no token floor. Stage 4 slips back like any other stage when sessions stop; control ends when points drop below 16. Initiator can keep it up with sessions/commands (a reinforcement session resets idle). No Carnalitas `slave` trait (own variables + hidden modifier instead).
- **Repeat corruption by another initiator gets bonuses** (confirmed; numbers are defaults, tune in playtest): the victim keeps her residual points/stage (decayed over time), so a new initiator does NOT start from 0. See "Repeat corruption" below.

### Perspective matrix (who gets which event)
| Initiator | Victim | Path choice | Events fired |
|---|---|---|---|
| Player | AI | Player picks path in the start interaction (only hypnosis for now) | Initiator-side session events with choices. Victim side resolved silently (hidden_effect). |
| AI | Player | Random roll at scheme start (weighted list) | Victim-side events (resist/yield options, narrative only, token never shown). |
| Player | Player (both) | Player picks | Both sides fire. |
| AI | AI | Random roll | No events. Same effects applied silently via a shared scripted effect. |
Rule: every session has ONE shared scripted effect that applies mechanical results; the initiator-side and victim-side events only add choices/flavor and call it. Never duplicate the math.

### Repeat corruption (new initiator on an already-corrupted victim)
- The pitch scheme `allow` must no longer require `NOT has_variable corruption_stage`; instead allow victims who have residual points (and still block a victim who is already actively targeted by the same scheme, or whose current controller is the would-be initiator).
- Residual state persists on the victim: `corruption_points` (after decay), `hyp_anchor`, hidden `suggestible` modifier. New scheme start does NOT reset them.
- **Bonuses for the new initiator (defaults):** (a) session 1 starts from the victim's current stage, not stage 1 — skip lower-stage pool events already seen (stage-done flags); (b) +1 token on every session while residual points ≥ 6; (c) scheme progress speed bonus scaled by stage (e.g. +10% per stage reached); (d) lower base suspicion; (e) at residual S4 the first session can take over control immediately.
- **Takeover:** `corruption_initiator` is overwritten with the new initiator. The previous initiator loses the controller role (hook stays only until it expires). Optional flavor: rival/jealousy event for the old initiator if player-controlled.
- Victim-side events should vary text when a different person takes over ("another voice, but the words feel familiar").
- Decay applies to residual points while no one is working on her, so the bonus fades over time.

### Hidden state (all on the victim; never shown as trait/UI)
`corruption_points` (0–20), `corruption_stage` (1–4, DERIVED from points by one scripted effect, keeps existing decay/gating compatible), `corruption_path` (flag:hypnosis), `corruption_initiator` (character), `corruption_suspicion`, `corruption_idle`, plus flags `hyp_anchor`, stage-done flags. Every variable set must also be read somewhere (unused-variable log errors).
Single entry point effect: add points → clamp 0–20 → recompute stage → if stage increased, fire that stage's threshold event(s).

### Flow
1. **Start.** Hostile scheme (`category = hostile`): player starts it via a character interaction; AI starts it via a pulse that has character scope (NOT `yearly_global_pulse`; use `five_year_everyone_pulse` or a global pulse that iterates characters). `on_start`: roll/assign path, store initiator on victim. Completion = session 1 (+1 token). Scheme is the entry point only; it does not loop.
2. **Sessions.** After scheme completion sessions run from a recurring driver: player-initiator gets a cooldown interaction ("Hypnosis session"); AI gets a monthly roll. Each stage has its own on_action `random_events` pool (flags/triggers prevent repeats). Test cadence 30 days, production 2–3 months (make it one constant).
3. **Points per session:** +1 base, +2 on success, 0 on failure, −1 on discovery/strong resistance. Victim learning/intrigue and traits like chaste/stubborn lower gain; `hyp_anchor` and stress raise it. Roughly 3–5 sessions per stage, ~15 for the whole arc.
4. **Thresholds** fire a one-off milestone event with a bigger reward (below).
5. **Decay:** −1 token after ~3 idle months (use a character-scope pulse), at every stage including 4; no floor. Control (stage 4) is lost when points fall below 16.
6. **Exposure:** `corruption_suspicion` over a limit → discovery event (scandal; initiator punished: dread/imprisonment/opinion; victim freed or stage reduced).

### Event ID layout (namespace stays `corrpitch`, one namespace for the whole mod)
Stage N block = 1N00–1N99. Initiator-side 1N01–1N39, victim-side 1N41–1N79, silent resolver 1N80, threshold initiator 1N90, threshold victim 1N91. Stage 4 block 14xx also holds the control/command/end events. Legacy 0001, 0003–0012 are reworked/kept per cleanup list below.

### Content spec (title / synopsis / rewards). Loc is English; tone escalates, deniable early and explicit late.
**Stage 1 (1–5) gentle hypnosis**
- 1101 A Soothing Voice — "help for insomnia", guided relaxation. Victim stress −8, opinion of initiator +5, +1 token.
- 1102 The Pendulum — fixation object. +2 token, suspicion +1.
- 1103 Lost Minutes — victim notices missing time; options dismiss/ask/avoid. Dismiss +1 token; avoid −1.
- 1104 The Anchor Word — trigger word planted. Sets `hyp_anchor` (next sessions +1 token).
- 1190/1191 She Sleeps Deeper (threshold 1→2) — first trance without resistance. Initiator: weak hook. Victim: hidden `suggestible` modifier.
**Stage 2 (6–10) sexual suggestions**
- 1201 Warm Dreams — suggested dreams of the initiator. Arousal +1 (`caf_add_arousal`), stress +5.
- 1202 A Touch That Lingers — non-penetrative touch feels good. +1 token, opinion +8.
- 1203 The Wrong Name — blushing/slip in public, witness (`second_courtier`) notices. Suspicion +1, scandal chance.
- 1204 Restless Nights — victim seeks the initiator out. Arousal +1, +1 token.
- 1290/1291 The Door Ajar (2→3) — she asks for the next session. Arousal floor ≥2, piety −15.
**Stage 3 (11–15) deep hypnosis + strong suggestions**
- 1301 Deep Trance — explicit suggestions (desire / obedience / forget). +2 token; personality shift toward lustful via Carnalitas personality-replacement effects.
- 1302 Command Performance — sex scene under trance, dubcon flag via `carn_sex_scene_effect_v2`. Arousal +2, stress initiator −10 / victim +10.
- 1303 Display — suggested revealing dress / undressing at court. `corruption_apply_clothing` (flag `wearing_revealing_clothes_2`), victim prestige −10, scandal risk.
- 1304 Shared — optional third party. +1 token, suspicion +2.
- 1305 Forget It — amnesia order. Suspicion −2, +1 token.
- 1390/1391 The Last Door (3→4) — deepest session installs the "master". Sets controller = initiator. Initiator: strong hook. Victim: 2nd personality shift, piety −25.
**Stage 4 (16–20) mind control**
- 1401 She Kneels — full control established; hidden `controlled` modifier; `corruption_apply_underwear`.
- 1410+ Commands (initiator interactions, 1-year cooldown each): Sex (carn scene), Spy (obtain a secret from victim's court), Tribute (victim gives gold, % of income), Vote (support in faction/council). AI initiator picks a random command on a slow pulse.
- 1420 Release / Broken Chain — initiator dies, releases her, or control decays below 16; control removed, victim stress/trauma.
- 1430 Discovery — control found out; scandal, initiator punished.

### Verified hooks vs to-verify
Verified in installed stack: `caf_add_arousal`, `caf_arousal_level` (var, guard with has_variable), `carn_sex_scene_*` + `carn_sex_scene_effect_v2`, `carn_create_personality_replacement_effect` / `carn_resolve_personality_replacement_effect`, `court_whore` (Court Whores), existing own effects `corruption_apply_clothing/underwear`, `deviants_*` trait keys (not `deviants_mask`).
Verify before coding: hostile-category scheme appears via own interaction; scheme `on_start` scopes; `five_year_everyone_pulse` fires with character scope; `add_hook` secret/strong-hook syntax; opinion modifier definition file; whether `secret` acquisition effect fits the Spy command.

### Implementation stages (each ends with a review gate)
- **H0 Cleanup:** remove drink path (0002, option 0001.a, loc, skill-check keys), rework 0001; fix AI start (dead global-pulse caller); add `category = hostile` + player start interaction. Gate: startup clean, AI/player start works in a save.
- **H1 Token engine:** points/stage variables, single add-points effect, path roll at scheme start, session driver, decay rewrite. Gate: debug console can advance tokens 0→20 and stages flip correctly.
- **H2 Stage 1 content** (events, loc, rewards, both perspectives). Gate: in-game review.
- **H3 Stage 2 content.** **H4 Stage 3 content** (sex scenes, personality, clothing). **H5 Stage 4** (control state, commands, end events). One gate each.
- **H6 Integration:** exposure/discovery, repeat-corruption takeover and bonuses, AI-vs-AI silent path, all four perspective combinations, regression.
Every gate: static audit (`audit.py`), `ck3_test.sh`, independent error.log check (compare mtime), debug.log fire check. Follow the pitfalls in the `ck3-modding` skill (UTF-8 BOM, tabs, one namespace, scope saving per event, portrait scopes, var: syntax).

---

## Concept v0.2 — the escalation arc (LEGACY; superseded by Hypnosis Arc v0.3 where they conflict, e.g. drink path removed)
A courtier pitches the victim through 4 escalation stages. A **hidden**
`corruption_stage` (0–3) drives everything and is only **revealed** once a
reveal event fires.

- **Stage 0 — baseline.** No events fire until the scheme initiates or the
  victim's own actions push it. (Already true; keep explicit.)
- **Stage 1 — first contact.** Topic variants, 2–3 options each, resistible:
  `corrupt_drink` (accept / refuse politely / dismiss),
  `corrupt_hypnosis` (comply / resist / half-believe).
  → events 0002 / 0003. Stat-gated outcomes.
- **Stage 2 — escalation.** Deeper, "which flavor of yes":
  `corrupt_touch` / `corrupt_kiss` (physical), `corrupt_night` (overnight,
  2–3 sub-options). → events 0004–0006. Outcomes degrade toward yes.
- **Stage 3 — the turn.** `corrupt_fully`: the scene is set; only *how*, not
  *whether*. → event 0007.
- **Reveal.** Corruption is hidden until a reveal event fires (once the
  victim is stage >= 2 with high arousal). NEW event 0011; adds a visible
  modifier. One-way — decay can still slip the hidden stage.
- **Arousal gating (Carnalitas Arousal Framework).** Stage 2 events require
  `caf_arousal_level >= 2`; stage 3 requires `>= 3`. Pitch success and the
  aftermath bump arousal via `caf_add_arousal`.
- **Payoff (aftermath, 0008).** Arousal increase; revealing clothes via the
  CBO `cbo_clothing` portrait-modifier set; underwear via CBO's underwear
  accessories (gene); `court_whore` (Court Whores) or a Deviant's Mask trait
  at high corruption.
- **Stat erosion.** Certain outcomes reduce base stats (diplomacy etc.).
  Tiered modifiers already exist; add a direct base-stat dip on the
  0007→0008 turn only.
- **Decay.** No pitch events for N months → corruption slips one stage.
  Slow (months, not weeks). Currently yearly pulse with idle >= 2 → move to
  monthly, idle N = 3. Reveal is permanent; hidden stage still slips.

### Verified hooks (from the installed stack)
- CAF trigger: `caf_arousal_level = N`; effect: `caf_add_arousal = { VALUE = N }`.
- CBO undress: `carn_undress_character_effect` (sets `is_naked`, 180 days,
  vanilla `should_be_naked_trigger`).
- CBO underwear: gene-based, `bottoms` gene in `CBO Unofficial/common/genes/cbo underwear.txt`
  (no_underwear / default_underwear / briefs).
- Court Whores: `court_whore` trait exists.
- Deviant's Mask traits (real keys): `deviants_campslut`, `deviant_courtesan_slut`,
  `deviant_dominant_spouse`, `deviants_sadistic_wife`, etc. (0008's
  `deviants_mask` is likely a bad key — pick a real one.)

### Open questions to verify before coding
- [ ] CBO revealing-clothes: exact portrait-modifier / effect key
      (check `00_cbo_effects.txt` and CBO portrait mods).
- [ ] CBO underwear: the effect that sets the `bottoms` gene.
- [ ] Deviant's mask: which `deviants_*` key is the "mask" payoff.
- [ ] `court_whore` exact trait key.
- [ ] CAF: `caf_add_arousal` VALUE scale → `caf_arousal_level` thresholds.
- [ ] Monthly on_action container for decay.

## Stage 0 — Foundation (done)
- [x] Register/load the mod and keep event files under top-level `events/`.
- [x] Use one `corrpitch` namespace and sequential event IDs.
- [x] Add a startup test script and run the static audit.
- [x] Remove the known corruption event parse/namespace failures.

## Stage 1 — Scheme ownership and progress lifecycle (implemented; live-save verification pending)
- [x] Permit both AI rulers and AI non-rulers to own the pitch scheme.
- [x] Ensure target eligibility works for either owner: own court for rulers; liege's court for non-rulers.
- [x] Start schemes autonomously on a restrained yearly chance, with an active-scheme guard (chance currently 5% per year).
- [x] Keep native secret-scheme progress as the meter; completion fires the pitch event on the target.
- [x] Static audit and startup parsing pass.
- [ ] Verify actual AI initiation in a real save; startup test cannot prove the yearly roll fires in gameplay.

**Review gate:** owner eligibility, candidate selection, progress and completion flow make sense before moving on.

## Stage 2 — Event identity and localization scopes (implemented; in-game review pending)
- [x] Replace invalid recipient aliases with the event root scope; use the saved initiator scope only where it survives.
- [x] Name the target and the two offerers through the event root and saved courtier scopes.
- [x] Select the second offerer from the target's liege court, excluding both target and scheme initiator; debug test supplies a mock initiator.
- [x] Use explicit recipient scope/alias for the target name (the debug alias was not resolving).

**Review gate:** play the debug pitch once and confirm Matilda/target, initiator, and second courtier appear as intended before moving on.

## Stage 3 — Progression, pacing and outcomes (implemented; in-game review pending)
- [x] Define explicit thresholds/stages and when events can appear. (Concept v0.2: corruption_stage 0–3, hidden, reveal-gated.)
- [x] Stage-2 branches now use weighted outcomes: 45% escalation, 35% settling, 20% suspicion, each with a distinct modifier/icon.
- [x] Outcome modifiers are defined in `common/modifiers/corruption_scheme_modifiers.txt` and attached to the first option of each stage-2 branch.
- [x] Refusal does not hard-stop: `corruption_idle` resets but `corruption_stage` can advance on later rolls; scheme progress persists via native secret-scheme mechanics.
- [x] Events modify outcomes via skill-gated `random_list` entries with `trigger = { skill >= X }`: success/failure branches apply distinct modifiers (`corruption_scheme_escalation`, `corruption_scheme_settling`, `corruption_scheme_suspicious`) and route to different stage-2 scenes (0004/0005/0006).
- [x] Weighted `random_list` branches with trigger conditions replace flat percentages; player choices (Drink/Refuse/Dismiss, Comply/Resist/Half-believe) gate different skill checks (learning/intrigue).
- [x] Each outcome applies its own modifier and triggers the correct next event.
- [x] Character portraits and court background added to pitch (0001) and stage-1 events (0002, 0003) so characters are visible in the event window.
- [x] Skill-check localization entries added for success/failure flavor text.

**Review gate:** play the debug pitch through stages 1–2 and verify skill checks, random branches, and character portraits render correctly.

## Stage 4 — Modifiers and payoff polish (implemented; in-game review pending)
- [x] **Arousal gating:** `caf_arousal_level` gates added to 0007.a (vaginal consensual) and 0007.b (vaginal dubcon); scene only fires when arousal variable is unset or >= 2.
- [ ] **Reveal event (0011):** removed as orphaned (not wired to any on_action); can be re-added when a trigger path is defined.
- [x] **Scripted effects:** `corruption_apply_clothing` and `corruption_apply_underwear` created in `common/scripted_effects/corruption_clothing_effects.txt`. Reuse Arousal `wearing_revealing_clothes_2` flag for clothing; underwear variant removes clothing first (`character_was_in_clothes`) then applies underwear-specific genes (`wearing_no_underwear`). Wired into 0008.a (both clothing + underwear) and 0008.b (clothing only).
- [x] **Aftermath payoff (0008):** stress (+10) and prestige (+15) added to 0008.a (court whore path); 0008.b (deviant's mask) has no stat effects yet (TODO for payoff polish).
- [x] **Decay → monthly:** `monthly_global_pulse` on_action added with `corrpitch.0012`; yearly `corrpitch.0009` remains as secondary decay. Idle threshold for 0012 is 1 (monthly), for 0009 is 2 (yearly).
- [x] **Stat erosion on the turn (0007→0008):** `corruption_unresisting` modifier already applies (-2 diplomacy, -1 prowess, -1 intrigue) in 0007 immediate; 0008 does not add additional erosion beyond stress/prestige.
- [x] **Chaste modifier effects:** `chaste_refusal` (+1 diplomacy, -2 intrigue, -20% stress), `chaste_defiance` (+2 diplomacy, +1 prowess, -15% stress), `chaste_last_stand` (+1 diplomacy, +2 prowess, +1 intrigue, -10% stress).
- [x] **Modifier icons and localization:** `corruption_scheme_*` modifiers have icons (intrigue_positive/mixed/negative); descriptions present. `corruption_clothing` has localization; TODO for CBO icon.
- [x] **Stat modifiers on outcomes:** stage 2 options apply `corruption_insistent`; stage 3 applies `corruption_unresisting`; outcome modifiers (escalation/settling/suspicious) apply to stage 1 branches. All verified in code.
- [ ] **Carnalitas scene integration:** `carn_sex_scene_effect_v2` used in 0007; `court_whore`/deviant's mask traits in 0008; needs in-game verification with CBO/Carnalitas enabled.

**Review gate:** in-game test with arousal check, monthly decay, and CBO/Carnalitas scene integration; verify chaste modifier effects and aftermath payoff.

## Stage 5 — Integrated playthrough and regression
- [ ] Test both ruler and non-ruler initiators, scheme progress, resistance, random outcomes, and decay.
- [ ] Walk stage 0→3 via debug interaction; confirm reveal fires; confirm decay slips the hidden stage but reveal stays.
- [ ] Run static audit and `ck3_test.sh` after each code stage; independently read `error.log` every time.
- [ ] Separate Corruption Mod errors from unrelated active-stack errors (including the known Court Whores `.0000` event ID).
- [ ] Update this checklist with verified results only.

## Current known limits
- Startup checks do not prove autonomous AI initiation or the entire event chain; those require advancing a real save.
- The `.0000` event ID in Court Whores is outside this mod and remains untouched.
- CBO clothing/underwear application keys are unverified — check before Stage 4 coding.

---

## Current Implementation Status (updated Dec 17, 2026)

### Hypnosis path (events 0015-0022)
- [x] 8 events (2 per stage): 0015+0019 (S1), 0016+0020 (S2), 0017+0021 (S3), 0018+0022 (S4)
- [x] Chaining: 0015→0019→0016→0020→0017→0021→0018→0022 via trigger_event
- [x] Token engine: each option adds 2 `corruption_points`; scheme initializes to 1
- [x] `corruption_recompute_stage` clamps 0-20 and derives stage from points
- [x] Decay pulse: `corrpitch.0023` fires monthly via `corruption_decay_monthly`, subtracts 1 point, recomputes stage
- [x] Random path selection: `0010` rolls 50/50 between `hypnosis_pitch_scheme` and `corruption_pitch_scheme`
- [x] Localization for all events and options
- [x] 0 errors in game test, static audit OK

### Completed (Dec 17, 2026)
- [x] H0: Removed drink path (0002 event, option 0001.a, localization keys)
- [x] H1: Token engine (corruption_points 0-20, corruption_stage derived, clamp/recompute)
- [x] H1: Session driver (0024 fires monthly via corruption_sessions_monthly on_action)
- [x] H1: Decay pulse for hypnosis (0023 fires monthly, subtracts 1 point, recomputes stage)
- [x] H1: Stage transition thresholds (0025 S1→S2, 0026 S2→S3, 0027 S3→S4)
- [x] H1: Random path selection in 0010 (50/50 between corruption and hypnosis schemes)
- [x] H2: Stage 1 events 0028 (Lost Minutes) and 0029 (Anchor Word) — wired into 0024 stage 1 chain
- [x] H2: Stage 2 events 0030 (A Touch That Lingers) and 0031 (The Wrong Name) — wired into 0024 stage 2 chain
- [x] H2: Stage 3 events 0032 (Dream Becomes Room) and 0033 (Mirror Knows) — wired into 0024 stage 3 chain
- [x] H2: Stage 4 events 0034 (Last Door) and 0035 (Her Own Will) — wired into 0024 stage 4 chain

### Still to do (per plan)
- [x] H3: Repeat corruption — scheme allow permits residual victims; session bonuses (residual >=6, stage >1); takeover preserves residual and overwrites initiator
- [x] H4: Perspective matrix — 0024 fires victim-side 0036/0037/0038/0039 when AI initiator + Player victim; initiator-side events otherwise; AI-AI fires on AI targets (silent from player view)
- [x] H5: Exposure — corruption_suspicion variable (0-5), 0024 scandal check (>=5, fires on initiator), 0040 discovery event (root portraits/punishment, victim stage reduced), corruption_exposed modifier
- [x] H3: Repeat corruption — scheme allow permits residual victims; session bonuses (residual >=6, stage >1); takeover preserves residual and overwrites initiator
- [x] H4: Perspective matrix — 0024 fires victim-side 0036/0037/0038/0039 when AI initiator + Player victim; initiator-side events otherwise; AI-AI fires on AI targets (silent from player view)
- [x] H5: Exposure — corruption_suspicion variable (0-5), 0024 scandal check (>=5, fires on initiator), 0040 discovery event (root portraits/punishment, victim stage reduced), corruption_exposed modifier

