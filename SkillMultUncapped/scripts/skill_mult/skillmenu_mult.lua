-- Skill Multiplier
-- Author: Jeferson
-- Code written with Claude (Anthropic) under Jeferson's direction. 
-- The uncapped version has been edited by Gemini (Google)

-- Module loaded by skill_mult.lua (player script): registers the page in
-- Options > Scripts > Skill Multiplier. Uses per-save storage
-- (permanentStorage = false), read with storage.playerSection.
-- Skill Multiplier
-- Author: Jeferson
-- Code written with Claude (Anthropic) under Jeferson's direction. 
-- The uncapped version has been edited by Gemini (Google)

-- Module loaded by skill_mult.lua (player script): registers the page in
-- Options > Scripts > Skill Multiplier. Uses per-save storage
-- (permanentStorage = false), read with storage.playerSection.
local I = require('openmw.interfaces')

-- The 27 vanilla Morrowind skills (OpenMW internal IDs)
local SKILLS = {
    'block', 'armorer', 'mediumarmor', 'heavyarmor', 'bluntweapon',
    'longblade', 'axe', 'spear', 'athletics', 'enchant',
    'destruction', 'alteration', 'illusion', 'conjuration', 'mysticism',
    'restoration', 'alchemy', 'unarmored', 'security', 'sneak',
    'acrobatics', 'lightarmor', 'shortblade', 'marksman', 'mercantile',
    'speechcraft', 'handtohand',
}

I.Settings.registerPage {
    key = 'SkillMult',
    l10n = 'SkillMult',
    name = 'page_name',
    description = 'page_description',
}

-- General group: on/off and global multiplier
I.Settings.registerGroup {
    key = 'SettingsSkillMult',
    page = 'SkillMult',
    l10n = 'SkillMult',
    name = 'group_global_name',
    description = 'group_global_description',
    permanentStorage = false,
    settings = {
        {
            key = 'Enabled',
            renderer = 'checkbox',
            name = 'enabled_name',
            description = 'enabled_description',
            default = true,
        },
        {
            key = 'Multiplier',
            renderer = 'number',
            name = 'multiplier_name',
            description = 'multiplier_description',
            default = 2.0,
            argument = { min = 0 },
        },
        {
            key = 'UncapSkills',
            renderer = 'checkbox',
            name = 'uncap_name',
            description = 'uncap_description',
            default = true,
        },
        {
            key = 'HideLevelUpMessage',
            renderer = 'checkbox',
            name = 'hidelevelup_name',
            description = 'hidelevelup_description',
            default = false,
        },
        {
            key = 'Debug',
            renderer = 'checkbox',
            name = 'debug_name',
            description = 'debug_description',
            default = false,
        },
    },
}

-- Per-skill group: extra multiplier (multiplied by the global one)
local perSkillSettings = {}
for _, id in ipairs(SKILLS) do
    perSkillSettings[#perSkillSettings + 1] = {
        key = id,
        renderer = 'number',
        name = 'skill_' .. id,
        default = 1.0,
        argument = { min = 0 },
    }
end

I.Settings.registerGroup {
    key = 'SettingsSkillMultPerSkill',
    page = 'SkillMult',
    l10n = 'SkillMult',
    name = 'group_perskill_name',
    description = 'group_perskill_description',
    permanentStorage = false,
    settings = perSkillSettings,
}