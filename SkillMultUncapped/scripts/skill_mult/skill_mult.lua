-- Skill Multiplier
-- Author: Jeferson
-- Code written with Claude (Anthropic) under Jeferson's direction.

-- Player script: multiplies the progress gained from using a skill.
--
-- The engine only raises ONE level per use event and discards any excess
-- progress. For high multipliers we re-apply the skill use several times
-- (each application can raise one level).
local I = require('openmw.interfaces')
local storage = require('openmw.storage')
local ui = require('openmw.ui')
local self = require('openmw.self')
local types = require('openmw.types')
local core = require('openmw.core')

-- Registers the settings page (must come before reading the storage)
require('scripts.skill_mult.skillmenu_mult')

local general = storage.playerSection('SettingsSkillMult')
local perSkill = storage.playerSection('SettingsSkillMultPerSkill')

local MAX_EXTRA_USES = 500  -- safety cap for individual engine calls per event
local reentrant = false     -- avoids recursion when re-applying the use
local warnedMissing = false

local function readNumber(section, key, fallback, label)
    local v = section:get(key)
    if type(v) ~= 'number' then
        if not warnedMissing and general:get('Debug') == true then
            warnedMissing = true
            print(('[SkillMult] WARNING: setting "%s" not found in storage; using default %s')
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

-- Calculates required progress for a skill above 100 using Morrowind's vanilla formula
local function getSkillProgressRequirement(skillId, currentBase)
    local requirement = currentBase + 1
    local ok, record = pcall(function() return types.NPC.record(self) end)
    local classRecord = ok and record and record.class and types.NPC.classes.record(record.class)
    local skillRecord = core.stats.Skill.record(skillId)

    if classRecord and skillRecord then
        local isMajor, isMinor = false, false
        for _, s in ipairs(classRecord.majorSkills or {}) do
            if s == skillId then isMajor = true break end
        end
        if not isMajor then
            for _, s in ipairs(classRecord.minorSkills or {}) do
                if s == skillId then isMinor = true break end
            end
        end

        local typeFactor = core.getGMST('fMiscSkillBonus') or 1.25
        if isMajor then
            typeFactor = core.getGMST('fMajorSkillBonus') or 0.75
        elseif isMinor then
            typeFactor = core.getGMST('fMinorSkillBonus') or 1.0
        end

        local specFactor = 1.0
        if classRecord.specialization == skillRecord.specialization then
            specFactor = core.getGMST('fSpecialSkillBonus') or 0.8
        end

        requirement = requirement * typeFactor * specFactor
    end

    return math.max(requirement, 1.0)
end

-- Handles skill advancement past 100 when UncapSkills is enabled
local function applyUncappedGain(skillId, totalGain)
    local ok, stat = pcall(function() return types.NPC.stats.skills[skillId](self) end)
    if not ok or not stat or totalGain <= 0 then return end

    local hideMsg = general:get('HideLevelUpMessage') == true
    local skillRecord = core.stats.Skill.record(skillId)
    local skillName = (skillRecord and skillRecord.name) or skillId

    local remainingGain = totalGain
    local progress = stat.progress

    while remainingGain > 0 do
        local req = getSkillProgressRequirement(skillId, stat.base)
        local needed = (1.0 - progress) * req

        if remainingGain >= needed then
            remainingGain = remainingGain - needed
            progress = 0
            stat.base = stat.base + 1

            if not hideMsg then
                local msg = core.getGMST('sSkillIncreased')
                if msg and msg:find('%%s') then
                    ui.showMessage(msg:format(skillName, stat.base))
                else
                    ui.showMessage(('Your %s skill increased to %d.'):format(skillName, stat.base))
                end
            end
        else
            progress = progress + (remainingGain / req)
            remainingGain = 0
        end
    end

    stat.progress = progress
end

local function onSkillUsed(skillId, options)
    if reentrant then return end
    if general:get('Enabled') == false then return end

    local g, gFound = readNumber(general, 'Multiplier', 2.0, 'Multiplier')
    local s = readNumber(perSkill, skillId, 1.0, skillId)
    local mult = g * s
    local baseGain = options.skillGain
    if type(baseGain) ~= 'number' or baseGain <= 0 then return end

    local debug = general:get('Debug') == true  -- off by default
    local uncap = general:get('UncapSkills') ~= false  -- on by default
    local before = skillBase(skillId)

    -- If uncap is active and the skill is already at or above 100, handle it directly
    if uncap and before and before >= 100 then
        local totalGain = baseGain * mult
        options.skillGain = 0
        applyUncappedGain(skillId, totalGain)

        if debug then
            local after = skillBase(skillId)
            local msg = ('[SkillMult] %s (UNCAP): mult=%.2f (global=%.2f%s x skill=%.2f) gain=%.4f level %s->%s')
                :format(skillId, mult, g, gFound and '' or ' DEFAULT-NOT-READ', s,
                        baseGain, tostring(before), tostring(after))
            print(msg)
            ui.showMessage(msg)
        end
        return
    end

    local whole = math.floor(mult)
    local frac = mult - whole

    if whole < 1 then
        options.skillGain = baseGain * mult
    else
        options.skillGain = baseGain
        local totalExtras = whole - 1
        local loopExtras = math.min(totalExtras, MAX_EXTRA_USES)
        local overflowMult = (totalExtras - loopExtras) + frac

        reentrant = true
        for _ = 1, loopExtras do
            local cur = skillBase(skillId)
            if uncap and cur and cur >= 100 then
                applyUncappedGain(skillId, baseGain)
            else
                I.SkillProgression.skillUsed(skillId, {
                    skillGain = baseGain, useType = options.useType, scale = options.scale,
                })
            end
        end

        if overflowMult > 0 then
            local cur = skillBase(skillId)
            if uncap and cur and cur >= 100 then
                applyUncappedGain(skillId, baseGain * overflowMult)
            else
                I.SkillProgression.skillUsed(skillId, {
                    skillGain = baseGain * overflowMult, useType = options.useType, scale = options.scale,
                })
            end
        end
        reentrant = false
    end

    if debug then
        local after = skillBase(skillId)
        local msg = ('[SkillMult] %s: mult=%.2f (global=%.2f%s x skill=%.2f) gain=%.4f level %s->%s')
            :format(skillId, mult, g, gFound and '' or ' DEFAULT-NOT-READ', s,
                    baseGain, tostring(before), tostring(after))
        print(msg)
        ui.showMessage(msg)
    end
end


-- Optional (EXPERIMENTAL): hides "Your X skill increased to N" on increases
-- from use. The engine emits that message inside its own level-up code, so
-- the mod takes over the increase in those cases, applying what the engine
-- would. If any read fails, it does nothing and the engine proceeds normally.
local function onSkillLevelUp(skillId, source, options)
    if general:get('HideLevelUpMessage') ~= true then return end

    local sources = I.SkillProgression.SKILL_INCREASE_SOURCES
    if not sources or source ~= sources.Usage then return end
    if type(options) ~= 'table' then return end

    local inc = options.skillIncreaseValue
    if type(inc) ~= 'number' or inc <= 0 then return end

    local uncap = general:get('UncapSkills') ~= false  -- on by default

    -- 1) reads only: if anything fails here, nothing has been changed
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

    -- 2) writes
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
        if uncap then
            ctx.stat.base = ctx.base + inc
        else
            ctx.stat.base = math.min(ctx.base + inc, 100)
        end
    end)
    if not wrote then
        print('[SkillMult] Failed to apply the skill increase silently.')
        return
    end
    return false  -- cancels the default behavior (and the message)
end

if I.SkillProgression then
    I.SkillProgression.addSkillUsedHandler(onSkillUsed)
    if I.SkillProgression.addSkillLevelUpHandler then
        I.SkillProgression.addSkillLevelUpHandler(onSkillLevelUp)
    end
    -- Debug only: shows what actually exists in the storage on load
    if general:get('Debug') == true then
        local ok, t = pcall(function() return general:asTable() end)
        if ok and t then
            for k, v in pairs(t) do print(('[SkillMult] general storage: %s = %s'):format(k, tostring(v))) end
        end
    end
else
    print('[SkillMult] SkillProgression interface unavailable. Requires OpenMW 0.49+.')
end

return {}