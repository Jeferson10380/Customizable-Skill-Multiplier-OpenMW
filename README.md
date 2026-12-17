SKILL MULTIPLIER
Customizable skill gain for OpenMW 0.49+ (Morrowind)

Credits
  Idea, testing and direction: Jeferson
  Code: written with Claude (Anthropic) under Jeferson's Direction. Uncapped version has been edited using Gemini for the uncapping of the multiplier.

What it does
  Multiplies the progress you earn in every skill by using it.
  Works on all 27 vanilla skills. Does not affect books or trainers.

Features
  - Global multiplier (0 to 100). 1 = vanilla speed.
  - Optional extra multiplier per skill (final value = global x per-skill).
  - Works with high values: a single use can raise several levels.
  - In-game settings page (Options > Scripts > Skill Multiplier).

Requirements
  - OpenMW 0.49 or newer.

Installation
  1. Put the SkillMult folder anywhere you like.
  2. In openmw.cfg add:
       data="C:/path/to/SkillMult"
       content=skill_mult.omwscripts
     (or add the folder in the launcher's Data Files tab and tick
     skill_mult.omwscripts)
  3. Load a game and open Options > Scripts > Skill Multiplier.

Notes
  - Settings are stored per save. The page only appears with a game loaded.
  - "Debug messages" is off by default; it shows the multiplier in use.
  - Install only ONE version of this mod (English or Portuguese), not both.

