# Corruption Mod — In-Game Test Procedure

## Prerequisites

- **CK3** 1.21+ with `-debug_mode` launch option
- **Carnalitas** (1.21.1.1) + **Arousal Framework** + **Prostitution/Slavery Reimagined**
- **CBO Unofficial** + **CBO Unofficial 1.21 Outfits**
- **Deviant's Mask**
- **Court Whores**
- **Corruption Mod** — registered in the launcher (see `corruption_mod.mod`)

### Launcher Setup

1. Open the **CK3 Launcher** → **Mods** tab.
2. Find **Corruption Mod** in the list.
3. Check the box to enable it.
4. Set load order **after** Carnalitas, CBO, Deviant's Mask, and Court Whores.
5. Click **Play from Launcher** (or **Play** with the mod selected).

> **Note:** If the mod does not appear in the launcher, check that `corruption_mod.mod` exists in `~/Documents/Paradox Interactive/Crusader Kings III/mod/` and has an absolute `path=` field.

### Launching with `-debug_mode`

Add `-debug_mode` to the game's launch options:
- **Steam:** Right-click CK3 → Properties → Launch Options → `-debug_mode`
- **Launcher:** Settings → Gamepad / Launch → add `-debug_mode` to the arguments

---

## Test Procedure

### Step 1 — Start a New Game

- Pick any **female ruler** or **female courtier** at a court with at least 2 other courtiers.
- Recommended: a **female countess or queen** with a full court (so `random_courtier` has candidates).
- **Ironman** is fine — the test interaction is debug-only and does not need cheats.

### Step 2 — Open the Debug Interactions

Press `~` (tilde) to open the console, then type:

```
debug_reload
```

This reloads all debug interactions. (Optional — the interaction should appear without this, but it's a safety net.)

### Step 3 — Start the Corruption Chain

1. Click on a **female courtier** at your court (she is the **victim**).
2. **Right-click** her portrait → the context menu opens.
3. Look for **"Corruption Test"** under the **Debug interactions** section.
4. Click it. The interaction is `auto_accept = yes`, so it fires immediately.

**What happens:**
- `corruption_chain.0001` fires on the victim (she is `ROOT`).
- `scope:actor` = you (the player, the one who right-clicked).
- `scope:recipient` = the victim (the one who was right-clicked).
- `random_courtier` picks a second courtier from the victim's court (excluding you).
- The event has three options:
  - **a) The drink** (30% chance) → `corruption_drink.0001`
  - **b) Hypnosis** (50% chance) → `corruption_hypnosis.0001`
  - **c) Refuse** (20% chance) → `chaste_refusal` modifier, `corruption_idle = 0`

> **Note:** The AI picks the option. If you want to force a specific branch, use the console commands below.

### Step 4 — Follow the Chain

After the chain event, the victim's corruption stage increases:

| Stage | Event | Expected Result |
|-------|-------|-----------------|
| 0 → 1 | `corruption_drink.0001` or `corruption_hypnosis.0001` | `corruption_stage = 1`, `corruption_relentless` modifier |
| 1 → 2 | Stage 2 event | `corruption_stage = 2`, `corruption_insistent` modifier |
| 2 → 3 | `corruption_fully.0001` | `corruption_stage = 3`, `corruption_unresisting` modifier, **Carnalitas sex scene opens** |

### Step 5 — Verify the Carnalitas Scene

At stage 3, the victim's event fires and opens a **Carnalitas sex scene** with the courtier:

- The victim is the **receiving_player** (sub, vaginal, creampie, noncon).
- The courtier is the **giving_player** (dom, active partner).
- The scene opens in the Carnalitas scene window.
- Check the victim's **clothing** — she should be wearing **CBO revealing clothes** (the `corruption_clothing` modifier).
- Check the victim's **traits** — she may have **Court Whore** or **Deviant's Mask** traits.

### Step 6 — Verify Decay

The `corruption_decay_yearly` on_action fires every year:

- If `corruption_idle >= 3` and `corruption_stage >= 1`, the stage decreases by 1.
- `corruption_idle` is set to `0` every time a corruption event fires.
- Use the console to advance time: `date 867.1.1` → `date 868.1.1` (1 year).

---

## Console Commands

### Essential Commands

| Command | Effect |
|---------|--------|
| `debug_reload` | Reload all debug interactions |
| `date <year>.<month>.<day>` | Set the date (for testing decay) |
| `event <event_id>` | Fire an event on the selected character |
| `debug_tooltip` | Show debug tooltips on hover |

### Forcing Specific Corruption Events

Select the victim, then use:

| Command | Effect |
|---------|--------|
| `event corruption_chain.0001` | Fire the chain event (stage 0 → 1) |
| `event corruption_drink.0001` | Fire the drink branch |
| `event corruption_hypnosis.0001` | Fire the hypnosis branch |
| `event corruption_decay.0001` | Fire the decay event |
| `event corruption_fully.0001` | Fire the stage 3 scene |

### Checking Corruption State

| Command | Effect |
|---------|--------|
| `debug_tooltip` | Hover over the victim to see `corruption_stage`, `corruption_idle` |
| `character_interactions` | Show all available interactions on the selected character |

---

## What to Check

### Stage 0 → 1 (Chain Event)

- [ ] `corruption_chain.0001` fires on the victim
- [ ] The event desc shows the victim's first name (`[Recipient.GetFirstName]`)
- [ ] A second courtier is picked (`scope:second_courtier` exists)
- [ ] One of the three options fires (drink, hypnosis, or refuse)
- [ ] `corruption_stage = 1` is set
- [ ] `corruption_relentless` modifier is added
- [ ] `chaste_refusal` or `chaste_defiance` modifier is added

### Stage 1 → 2

- [ ] The stage 2 event fires
- [ ] `corruption_stage = 2` is set
- [ ] `corruption_insistent` modifier is added

### Stage 2 → 3 (Carnalitas Scene)

- [ ] `corruption_fully.0001` fires
- [ ] The Carnalitas sex scene opens
- [ ] The scene is vaginal, creampie, noncon
- [ ] The victim is the receiving_player (sub)
- [ ] The courtier is the giving_player (dom)
- [ ] `corruption_stage = 3` is set
- [ ] `corruption_unresisting` modifier is added
- [ ] The victim wears CBO revealing clothes
- [ ] The victim has Court Whore or Deviant's Mask traits

### Decay (Yearly + Monthly)

- [ ] `corruption_decay_yearly` on_action fires every year (corrpitch.0009, idle N=2)
- [ ] `corruption_decay_monthly` on_action fires every month (corrpitch.0012, idle N=1)
- [ ] If `corruption_idle >= 2` (yearly) or `>= 1` (monthly), the stage decreases by 1
- [ ] `corruption_idle` is reset to `0` after a corruption event

### Arousal Gating (Stage 3)

- [ ] 0007.a (vaginal consensual) only fires when `caf_arousal_level` is unset or >= 2
- [ ] 0007.b (vaginal dubcon) only fires when `caf_arousal_level` is unset or >= 2
- [ ] 0007.c (anal) has no arousal gate (uses `carn_content_anal_enabled` game rule)

### Aftermath Payoff (0008)

- [ ] 0008.a applies `court_whore` trait + `corruption_clothing` modifier + stress 10 + prestige 15
- [ ] 0008.b applies `deviants_mask` trait + `corruption_clothing` modifier

### Chaste Modifiers

- [ ] `chaste_refusal`: +1 diplomacy, -2 intrigue, -20% stress gain multiplier
- [ ] `chaste_defiance`: +2 diplomacy, +1 prowess, -15% stress gain multiplier
- [ ] `chaste_last_stand`: +1 diplomacy, +2 prowess, +1 intrigue, -10% stress gain multiplier

---

## Troubleshooting

### The mod doesn't appear in the launcher

- Check that `corruption_mod.mod` exists in `~/Documents/Paradox Interactive/Crusader Kings III/mod/`
- Check that the `path=` field is an **absolute path** (not relative)
- Check that `descriptor.mod` exists inside `mod/corruption_mod/`

### The "Corruption Test" interaction doesn't appear

- Make sure you launched with `-debug_mode`
- Try `debug_reload` in the console
- Check `error.log` for parse errors (look for `corruption` or `corruption_chain`)

### The Carnalitas scene doesn't open

- Check that Carnalitas is loaded and enabled
- Check `error.log` for `carn_sex_scene` errors
- Make sure the Carnalitas game rules are enabled (vaginal, anal, noncon)
- Check that `carn_sex_scene_effect_v2` is called (look for `carn_sex_scene.001` in the log)

### The `random_courtier` picks nobody

- The victim must be at a court with at least 2 other courtiers
- The victim must be a **court member** (not a guest)
- Check that the victim's court is not empty

---

## File Structure

```
corruption_mod/
  descriptor.mod
  PLAN.md
  TEST.md                          ← this file
  corruption_mod.mod               ← in the parent mod/ directory
  common/
    character_interactions/
      corruption_debug_interactions.txt
    events/
      corruption_events.txt
      corruption_decay_events.txt
    modifiers/
      corruption_modifiers.txt
    on_action/
      corruption_decay.txt
    schemes/
      scheme_types/
        corruption_pitch_scheme.txt
  localizations/
    corruption_l_english.yml
```
