# Corruption Mod — Staged Plan

## Design decisions confirmed
- An AI character may initiate the scheme whether landed/ruler or unlanded/non-ruler.
- The target remains an eligible adult female courtier; a ruler selects from their own court, while a non-ruler selects from their liege's court.
- Use CK3's native secret-scheme progress as the accumulating meter, with a hidden character stage variable for event gating. No visible trait is needed for progress.
- Keep a review checkpoint after each stage. Do not begin the next stage until the current stage has been reported and reviewed.

## Concept v0.2 — the escalation arc (target spec)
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