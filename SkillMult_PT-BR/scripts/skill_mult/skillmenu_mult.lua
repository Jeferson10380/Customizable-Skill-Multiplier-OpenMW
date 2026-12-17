-- Multiplicador de Skills
-- Autor: Jeferson
-- Codigo escrito com Claude (Anthropic) sob direcao de Jeferson.

-- Modulo carregado por skill_mult.lua (script do jogador): registra a pagina
-- em Opcoes > Scripts > Multiplicador de Skills. Usa armazenamento por save
-- (permanentStorage = false), lido com storage.playerSection.
local I = require('openmw.interfaces')

-- As 27 skills do Morrowind vanilla (IDs internos do OpenMW)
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

-- Grupo geral: liga/desliga e multiplicador global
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
            argument = { min = 0, max = 100 },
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

-- Grupo por skill: multiplicador extra (multiplicado pelo global)
local perSkillSettings = {}
for _, id in ipairs(SKILLS) do
    perSkillSettings[#perSkillSettings + 1] = {
        key = id,
        renderer = 'number',
        name = 'skill_' .. id,
        default = 1.0,
        argument = { min = 0, max = 100 },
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
