# Customizable Skill Multiplier (OpenMW)

Customizable skill gain for OpenMW 0.49+ (*Morrowind*). Multiplies the progress you earn in every skill by using it.

Works on all 27 vanilla skills, with a global multiplier and an optional extra multiplier per skill. High values work properly: a single use can raise several levels. Does not affect skill books or trainers.

## Features

- Global multiplier (`0` to `100` in standard versions; `1` = vanilla speed).
- Optional extra multiplier per skill (`final value = global × per-skill`).
- Works with high values: a single use can raise several levels.
- In-game settings menu (`Options > Scripts > Skill Multiplier`).
- Experimental **Uncapped** version available for multipliers above `100`.

## Available Versions

Choose **only ONE** version to install — do not enable multiple folders at the same time:

- `SkillMultEnglish` — Standard version in English (`0` to `100` global multiplier).
- `SkillMult_PT-BR` — Standard version in Brazilian Portuguese (`0` to `100` global multiplier).
- `SkillMultUncapped` — Experimental uncapped version (supports multipliers past `100`).

## Installation

1. Extract and place the chosen mod folder anywhere you like.
2. Add the folder path and `skill_mult.omwscripts` to your `openmw.cfg` (or add the folder in the launcher's **Data Files** tab and tick `skill_mult.omwscripts`).
3. Load a save and open `Options > Scripts > Skill Multiplier`.

**Example (`openmw.cfg`):**

```ini
data="C:/path/to/SkillMult"
content=skill_mult.omwscripts
```

**Example (Uncapped version):**

```ini
data="C:/path/to/SkillMultUncapped"
content=skill_mult.omwscripts
```

## Requirements

- OpenMW `0.49` or newer.

> This mod uses OpenMW's Lua scripting (`.omwscripts`), so it will not work with the original *Morrowind* engine or MWSE.

## Notes

- Settings are stored per save. The configuration page only appears with a game loaded.
- `Debug messages` is off by default; when enabled, it displays the multiplier currently in use.
- **Warning:** In the `SkillMultUncapped` version, extreme values can cause very fast leveling and chaotic physics/speed. Keep a backup save while testing.

## Credits

- **Idea, testing and direction:** Jeferson
- **Code:** written with Claude (Anthropic) under Jeferson's direction. Uncapped version code edited with Gemini (Google).
- **Engine API:** Built on the OpenMW Lua API — thanks to the OpenMW team.

## License

This mod's source code is open-source under the **MIT License**. See the `LICENSE` file in this repository (and inside the download archives) for the full text.
