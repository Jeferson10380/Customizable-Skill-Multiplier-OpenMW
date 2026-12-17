-- Multiplicador de Skills
-- Autor: Jeferson
-- Codigo escrito com Claude (Anthropic) sob direcao de Jeferson.

-- Script do jogador: multiplica o ganho de progresso de skill por uso.
--
-- O motor so sobe UM nivel por evento de uso e descarta o progresso excedente.
-- Para multiplicadores altos, reaplicamos o uso da skill varias vezes
-- (cada aplicacao pode subir um nivel).
local I = require('openmw.interfaces')
local storage = require('openmw.storage')
local ui = require('openmw.ui')
local self = require('openmw.self')
local types = require('openmw.types')

-- Registra a pagina de configuracoes (precisa vir antes de ler o storage)
require('scripts.skill_mult.skillmenu_mult')

local general = storage.playerSection('SettingsSkillMult')
local perSkill = storage.playerSection('SettingsSkillMultPerSkill')

local MAX_EXTRA_USES = 200  -- trava de seguranca
local reentrant = false     -- evita recursao ao reaplicar o uso
local warnedMissing = false

local function readNumber(section, key, fallback, label)
    local v = section:get(key)
    if type(v) ~= 'number' then
        if not warnedMissing and general:get('Debug') == true then
            warnedMissing = true
            print(('[SkillMult] AVISO: configuracao "%s" nao encontrada no storage; usando valor padrao %s')
                :format(label or key, tostring(fallback)))
        end
        return fallback, false
    end
    return v, true
end

local function skillBase(skillId)
    local ok, stat = pcall(function() return types.NPC.stats.skills[skillId](self) end)
    if ok and stat then return stat.base end
    return nil
end

local function onSkillUsed(skillId, options)
    if reentrant then return end
    if general:get('Enabled') == false then return end

    local g, gFound = readNumber(general, 'Multiplier', 2.0, 'Multiplier')
    local s = readNumber(perSkill, skillId, 1.0, skillId)
    local mult = g * s
    local baseGain = options.skillGain
    if type(baseGain) ~= 'number' or baseGain <= 0 then return end

    local debug = general:get('Debug') == true  -- desligado por padrao
    local before = skillBase(skillId)

    local whole = math.floor(mult)
    local frac = mult - whole

    if whole < 1 then
        options.skillGain = baseGain * mult
    else
        options.skillGain = baseGain
        local extras = math.min(whole - 1, MAX_EXTRA_USES)
        reentrant = true
        for _ = 1, extras do
            I.SkillProgression.skillUsed(skillId, {
                skillGain = baseGain, useType = options.useType, scale = options.scale,
            })
        end
        if frac > 0 then
            I.SkillProgression.skillUsed(skillId, {
                skillGain = baseGain * frac, useType = options.useType, scale = options.scale,
            })
        end
        reentrant = false
    end

    if debug then
        local after = skillBase(skillId)
        local msg = ('[SkillMult] %s: mult=%.2f (global=%.2f%s x skill=%.2f) ganho=%.4f nivel %s->%s')
            :format(skillId, mult, g, gFound and '' or ' PADRAO-NAO-LIDO', s,
                    baseGain, tostring(before), tostring(after))
        print(msg)
        ui.showMessage(msg)
    end
end


-- Opcional (EXPERIMENTAL): oculta "Your X skill increased to N" nos aumentos
-- por uso. O motor emite a mensagem no proprio codigo de level-up, entao o
-- mod assume o aumento nesses casos, aplicando o mesmo que o motor faria.
-- Se qualquer leitura falhar, nao faz nada e o motor segue normalmente.
local function onSkillLevelUp(skillId, source, options)
    if general:get('HideLevelUpMessage') ~= true then return end

    local sources = I.SkillProgression.SKILL_INCREASE_SOURCES
    if not sources or source ~= sources.Usage then return end
    if type(options) ~= 'table' then return end

    local inc = options.skillIncreaseValue
    if type(inc) ~= 'number' or inc <= 0 then return end

    -- 1) so leituras: se algo falhar aqui, nada foi alterado
    local ok, ctx = pcall(function()
        local stat = types.NPC.stats.skills[skillId](self)
        local lvl = types.Actor.stats.level(self)
        local attrs = lvl.skillIncreasesForAttribute
        local specs = lvl.skillIncreasesForSpecialization
        return {
            stat = stat, lvl = lvl, attrs = attrs, specs = specs,
            base = stat.base, progress = lvl.progress,
            attrNow = options.levelUpAttribute and attrs[options.levelUpAttribute],
            specNow = options.levelUpSpecialization and specs[options.levelUpSpecialization],
        }
    end)
    if not ok or not ctx then return end

    -- 2) escritas
    local wrote = pcall(function()
        if options.levelUpAttribute and ctx.attrNow then
            ctx.attrs[options.levelUpAttribute] =
                ctx.attrNow + (options.levelUpAttributeIncreaseValue or 0)
        end
        if options.levelUpSpecialization and ctx.specNow then
            ctx.specs[options.levelUpSpecialization] =
                ctx.specNow + (options.levelUpSpecializationIncreaseValue or 0)
        end
        if type(options.levelUpProgress) == 'number' and ctx.progress then
            ctx.lvl.progress = ctx.progress + options.levelUpProgress
        end
        ctx.stat.base = math.min(ctx.base + inc, 100)
    end)
    if not wrote then
        print('[SkillMult] Falha ao aplicar o aumento de skill silenciosamente.')
        return
    end
    return false  -- cancela o comportamento padrao (e a mensagem)
end

if I.SkillProgression then
    I.SkillProgression.addSkillUsedHandler(onSkillUsed)
    if I.SkillProgression.addSkillLevelUpHandler then
        I.SkillProgression.addSkillLevelUpHandler(onSkillLevelUp)
    end
    -- Mostra o que existe de fato no storage ao carregar o jogo
    if general:get('Debug') == true then
        local ok, t = pcall(function() return general:asTable() end)
        if ok and t then
            for k, v in pairs(t) do print(('[SkillMult] storage geral: %s = %s'):format(k, tostring(v))) end
        end
    end
else
    print('[SkillMult] Interface SkillProgression indisponivel. Requer OpenMW 0.49+.')
end

return {}
