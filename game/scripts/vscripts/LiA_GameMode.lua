--
CORPSE_MODEL = "models/development/invisiblebox.vmdl" --"models/items/pudge/pudge_skeleton_hook.vmdl"
--"particles/econ/items/bloodseeker/bloodseeker_eztzhok_weapon/bloodseeker_eztzhok_ambient_blade_rope_lv.vpcf"
--"models/props_nature/grass_clump_00f.vmdl"
--"models/creeps/neutral_creeps/n_creep_troll_skeleton/n_creep_troll_skeleton_fx.vmdl"
CORPSE_DURATION = 88


_G.LIA_MODE_SURVIVAL = 1
_G.LIA_MODE_BATTLE_OF_CLANS = 2

_G.HERO_STATS_ATTACK_BONUS = 1.5

--Strenght
_G.HERO_STATS_HEALTH_BONUS = 8
_G.HERO_STATS_HEALTH_REGEN_BONUS = 0.05

--Agility
_G.HERO_STATS_ARMOR_BONUS = 1/6
_G.HERO_STATS_ATTACK_SPEED_BONUS = 1
_G.HERO_STATS_MOVE_SPEED_BONUS = 1

--Intellect
_G.HERO_STATS_MANA_BONUS = 12
_G.HERO_STATS_MANA_REGEN_BONUS = 0.05

------------------------------------------------------------------------------

require('survival/survival')
require('runes')
require('player')
require('upgrades')
require('PseudoRandom')

------------------------------------------------------------------------------

LinkLuaModifier( "modifier_stun_lua", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_hide_lua", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_orn_lua", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_test_lia", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_test_no_cooldown", "survival/modifier_test_no_cooldown.lua", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_test_god_mode", "survival/modifier_test_god_mode.lua", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_knockback_lia", "abilities/modifiers/modifier_knockback_lia.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier( "modifier_archmage_polymorph_lua", "heroes/Archmage/modifier_archmage_polymorph_lua.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier( "modifier_ragnor_model", "heroes/Ragnor/modifier_ragnor_model.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier( "modifier_ragnor_voice", "heroes/Ragnor/modifier_ragnor_voice.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier( "modifier_skeleton_thief_model", "heroes/SkeletonThief/modifier_skeleton_thief_model.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier( "modifier_knight_of_chaos_model", "heroes/KnightOfChaos/modifier_knight_of_chaos_model.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier( "modifier_item_shield_of_death_armor", "items/modifier_item_shield_of_death_armor.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier( "modifier_demonologist_riual_of_summoning_status_effect", "heroes/Demonologist/modifier_demonologist_riual_of_summoning_status_effect.lua", LUA_MODIFIER_MOTION_NONE)

------------------------------------------------------------------------------

if LiA == nil then
	_G.LiA = class({})
end

------------------------------------------------------------------------------

MAX_LEVEL = 50

XP_TABLE = {}
XP_TABLE[1] = 0
for i = 2, MAX_LEVEL do
    XP_TABLE[i] = XP_TABLE[i-1] + i * 100 
end

------------------------------------------------------------------------------

require('filtering')

function LiA:InitGameMode()
    LiA = self

    self.vUserIds = {}
    self.tPlayers = {}
    self.nPlayers = 0
    
    GameRules:SetSafeToLeave(true)
	GameRules:SetHeroSelectionTime(45)

	GameRules:SetPreGameTime(0)
    GameRules:SetShowcaseTime(0)
    GameRules:SetPostGameTime(120)
    GameRules:SetStrategyTime(0)
	--
	GameRules:SetGoldTickTime(0)
	GameRules:SetGoldPerTick(0)
	GameRules:SetHeroMinimapIconScale(0.8)
    GameRules:SetCreepMinimapIconScale(0.8)
	GameRules:SetRuneMinimapIconScale( 0.6 )
    GameRules:SetFirstBloodActive(false)

    GameRules:SetUseBaseGoldBountyOnHeroes(true)

    GameRules:SetStartingGold(130)

    GameRules:SetCustomGameEndDelay(1)
    
	local GameMode = GameRules:GetGameModeEntity()
	GameMode:SetMaximumAttackSpeed(500)
	
    GameMode:SetCustomXPRequiredToReachNextLevel(XP_TABLE)
    GameMode:SetUseCustomHeroLevels(true)
    
    --GameMode:SetRecommendedItemsDisabled(true)
    --GameMode:SetHUDVisible(12, false)
    --GameMode:SetHUDVisible(1, false) 
    GameMode:SetTopBarTeamValuesVisible(false)
    GameMode:SetHudCombatEventsDisabled(true)
    
    GameMode:SetBuybackEnabled(false)
    GameMode:SetTowerBackdoorProtectionEnabled(false)
    GameMode:SetStashPurchasingDisabled(false)
    GameMode:SetLoseGoldOnDeath(false)

    GameRules:LockCustomGameSetupTeamAssignment(true)
    GameRules:SetCustomGameSetupRemainingTime(0)
    GameRules:SetCustomGameSetupAutoLaunchDelay(0)
    GameRules:SetCustomGameTeamMaxPlayers( DOTA_TEAM_GOODGUYS, 8 )
    GameRules:SetCustomGameTeamMaxPlayers( DOTA_TEAM_BADGUYS, 0 )

    GameRules:SetTimeOfDay(0.5)
    GameMode:SetDaynightCycleDisabled(true)

    GameMode:SetCustomAttributeDerivedStatValue(DOTA_ATTRIBUTE_STRENGTH_DAMAGE,HERO_STATS_ATTACK_BONUS)
    GameMode:SetCustomAttributeDerivedStatValue(DOTA_ATTRIBUTE_AGILITY_DAMAGE,HERO_STATS_ATTACK_BONUS)
    GameMode:SetCustomAttributeDerivedStatValue(DOTA_ATTRIBUTE_INTELLIGENCE_DAMAGE,HERO_STATS_ATTACK_BONUS)

    GameMode:SetCustomAttributeDerivedStatValue(DOTA_ATTRIBUTE_STRENGTH_HP,HERO_STATS_HEALTH_BONUS)
    GameMode:SetCustomAttributeDerivedStatValue(DOTA_ATTRIBUTE_STRENGTH_HP_REGEN,0.003)
    GameMode:SetCustomAttributeDerivedStatValue(DOTA_ATTRIBUTE_AGILITY_ARMOR,1/6)
    GameMode:SetCustomAttributeDerivedStatValue(DOTA_ATTRIBUTE_AGILITY_ATTACK_SPEED,1)
    GameMode:SetCustomAttributeDerivedStatValue(DOTA_ATTRIBUTE_INTELLIGENCE_MANA,HERO_STATS_MANA_BONUS)
    GameMode:SetCustomAttributeDerivedStatValue(DOTA_ATTRIBUTE_INTELLIGENCE_MANA_REGEN,0.015)
    GameMode:SetInnateMeleeDamageBlockAmount(0)
	GameMode:SetInnateMeleeDamageBlockPercent(0)
	GameMode:SetInnateMeleeDamageBlockPerLevelAmount(0)



    PlayerResource:SetCustomPlayerColor(0, 255, 3, 3)
    PlayerResource:SetCustomPlayerColor(1, 0, 66, 255)
    PlayerResource:SetCustomPlayerColor(2, 28, 230, 185)
    PlayerResource:SetCustomPlayerColor(3, 84, 0, 129)
    PlayerResource:SetCustomPlayerColor(4, 255, 252, 1)
    PlayerResource:SetCustomPlayerColor(5, 254, 186, 14)
    PlayerResource:SetCustomPlayerColor(6, 32, 192, 0)
    PlayerResource:SetCustomPlayerColor(7, 229, 91, 176)

    --listeners
    ListenToGameEvent('game_rules_state_change', Dynamic_Wrap(LiA, 'OnGameStateChange'), self)
    ListenToGameEvent('player_disconnect', Dynamic_Wrap(LiA, 'OnDisconnect'), self)
    ListenToGameEvent('player_connect_full', Dynamic_Wrap(LiA, 'OnConnectFull'), self)
    ListenToGameEvent('dota_player_gained_level', Dynamic_Wrap(LiA, 'OnPlayerLevelUp'), self)
    ListenToGameEvent('dota_player_learned_ability', Dynamic_Wrap(LiA, 'OnPlayerLearnedAbility'), self)
    ListenToGameEvent('npc_spawned', Dynamic_Wrap(LiA, 'OnNPCSpawned'), self)
    ListenToGameEvent('entity_killed', Dynamic_Wrap(LiA, 'OnEntityKilled'), self)
	GameMode:SetDamageFilter( Dynamic_Wrap( LiA, "FilterDamage" ), self )
    GameMode:SetHealingFilter( Dynamic_Wrap( LiA, "FilterHealing" ), self )
	
	CustomGameEventManager:RegisterListener("glyph_clicked", Dynamic_Wrap(LiA, "GlyphClick"))
	CustomGameEventManager:RegisterListener("lia_trade_request", Dynamic_Wrap(LiA, "TradeRequest"))
	CustomGameEventManager:RegisterListener("shared_hero_toggle", Dynamic_Wrap(LiA, "SharedHeroToggle"))
	CustomGameEventManager:RegisterListener("shared_units_toggle", Dynamic_Wrap(LiA, "SharedUnitsToggle"))
	CustomGameEventManager:RegisterListener("disable_help_toggle", Dynamic_Wrap(LiA, "DisableHelpToggle"))
	
    CustomGameEventManager:RegisterListener("lia_random_hero", Dynamic_Wrap(LiA, "RandomHero"))
    CustomGameEventManager:RegisterListener("lia_pick_spot", Dynamic_Wrap(LiA, "PickSpot"))

    trigger_shop = Entities:FindByClassname(nil, "trigger_shop") --находим триггер отвечающий за работу магазина
    
	GameRules.UnitKV = LoadKeyValues("scripts/npc/npc_units_custom.txt")
	MergeTables(GameRules.UnitKV, LoadKeyValues("scripts/npc/npc_heroes_custom.txt")) --Load HeroKV into UnitKV

	self:SendHeroStartStats()

	GameRules.Damage = LoadKeyValues("scripts/kv/damage_table.kv")

	Upgrades:Init() 
end


-- Здоровье, мана и урон героев на 1 уровне для карточки в выборе героя (hero_card_stats.js):
-- сама Дота считает их там по своим бонусам за атрибуты
function LiA:SendHeroStartStats()
    local primaryStat = {
        DOTA_ATTRIBUTE_STRENGTH = "AttributeBaseStrength",
        DOTA_ATTRIBUTE_AGILITY = "AttributeBaseAgility",
        DOTA_ATTRIBUTE_INTELLECT = "AttributeBaseIntelligence",
    }

    for name, kv in pairs(GameRules.UnitKV) do
        if type(kv) == "table" and string.find(name, "^npc_dota_hero_") and kv.StatusHealth and kv.AttributeBaseStrength then
            local primary = kv[primaryStat[kv.AttributePrimary]] or 0
            CustomNetTables:SetTableValue("hero_start_stats", name, {
                health = kv.StatusHealth + kv.AttributeBaseStrength * HERO_STATS_HEALTH_BONUS,
                mana = kv.StatusMana + kv.AttributeBaseIntelligence * HERO_STATS_MANA_BONUS,
                damage = math.floor((kv.AttackDamageMin + kv.AttackDamageMax) / 2 + primary * HERO_STATS_ATTACK_BONUS),
            })
        end
    end
end

function LiA:OnGameStateChange()  
    if GameRules:State_Get() == DOTA_GAMERULES_STATE_HERO_SELECTION then
    	print("LIA_MODE_SURVIVAL")
        self.GameMode = LIA_MODE_SURVIVAL
        Survival:InitSurvival()
        Stats.MatchStart()
    end
    if self.GameMode == LIA_MODE_SURVIVAL then
        Survival:OnGameStateChange()
    else 

    end
end

function LiA:OnConnectFull(event)
    PrintTable("OnConnectFull",event)
	
	local playerID = event.PlayerID
    local player = PlayerResource:GetPlayer(playerID)
   
    self.vUserIds[event.userid] = player
    player.userid = event.userid
    
    --local playerSteamID = PlayerResource:GetSteamAccountID(playerID)
    --print("SteamID = ",playerSteamID)
    
    table.insert(self.tPlayers,player)
    self.nPlayers = self.nPlayers + 1  

    Upgrades:InitPlayer(playerID)

    if self.GameMode == LIA_MODE_SURVIVAL then
        Survival:OnConnectFull(event)
    end

end

function LiA:OnDisconnect(event)
    PrintTable("OnDisconnect",event)

    
    local playerID = event.PlayerID

    PlayerResource:SetReadyToRound(playerID,false)

    local player = PlayerResource:GetPlayer(playerID)
    
    for k,v in pairs(self.tPlayers) do 
        if player == v then
            table.remove(self.tPlayers,k)
        end
    end
   
    if not PlayerResource:IsFakeClient(playerID) then
        self.nPlayers = self.nPlayers - 1
    end

    if self.GameMode == LIA_MODE_SURVIVAL then
        Survival:OnDisconnect(event)
    end
end

-- DisableWearables сломан со стороны Доты, поэтому убираем предметы базового героя сами
local function StripWearables(unit)
    for _, child in pairs(unit:GetChildren()) do
        if child:GetClassname() == "dota_item_wearable" then
            UTIL_Remove(child)
        end
    end
end

-- Innate abilities are not learned, the hero has them from the start
local INNATE_ABILITIES = {
    npc_dota_hero_skywrath_mage = "keeper_of_secrets_arcane_orb",
    npc_dota_hero_sven = "abyss_prisoner_blood_bond",
}

function LiA:OnNPCSpawned( event )
    local spawnedUnit = EntIndexToHScript( event.entindex )
    if spawnedUnit:IsHero() then
        spawnedUnit:AddNewModifier(spawnedUnit,nil,"modifier_upgrades",nil)

        local innateName = INNATE_ABILITIES[spawnedUnit:GetUnitName()]
        local innate = innateName and spawnedUnit:FindAbilityByName(innateName)
        if innate and innate:GetLevel() == 0 then
            innate:SetLevel(1)
        end

        if spawnedUnit:GetUnitName() == "npc_dota_hero_wisp" then
            local golemModel = "models/items/warlock/golem/ti9_cache_warlock_tribal_warlock_golem/ti9_cache_warlock_tribal_golem_alt.vmdl"
            Timers:CreateTimer(0, function()
                if spawnedUnit:IsNull() then return end
                spawnedUnit:SetOriginalModel(golemModel)
                spawnedUnit:SetModel(golemModel)
            end)

            -- Предметы могут появиться не сразу после спавна, поэтому проверяем несколько раз
            local stripsLeft = 5
            Timers:CreateTimer(0, function()
                if spawnedUnit:IsNull() then return end
                StripWearables(spawnedUnit)
                stripsLeft = stripsLeft - 1
                if stripsLeft > 0 then return 0.5 end
            end)
        end

        if spawnedUnit:GetUnitName() == "npc_dota_hero_primal_beast" and not spawnedUnit:HasModifier("modifier_knight_of_chaos_model") then
            spawnedUnit:AddNewModifier(spawnedUnit, nil, "modifier_knight_of_chaos_model", nil)
        end

        if spawnedUnit:GetUnitName() == "npc_dota_hero_skeleton_king" and not spawnedUnit:HasModifier("modifier_skeleton_thief_model") then
            spawnedUnit:AddNewModifier(spawnedUnit, nil, "modifier_skeleton_thief_model", nil)
        end

        if spawnedUnit:GetUnitName() == "npc_dota_hero_pangolier" and not spawnedUnit:HasModifier("modifier_ragnor_model") then
            spawnedUnit:AddNewModifier(spawnedUnit, nil, "modifier_ragnor_model", nil)
            if spawnedUnit:IsRealHero() then
                spawnedUnit:AddNewModifier(spawnedUnit, nil, "modifier_ragnor_voice", nil)
            end
        end
   end

    if self.GameMode == LIA_MODE_SURVIVAL then
        Survival:OnNPCSpawned(event)
    end
end

function LiA:OnEntityKilled(event)
    local killed = EntIndexToHScript(event.entindex_killed or -1)

    -- Базовый герой голема (Ио) при смерти прячет свою модель, поэтому возвращаем её, чтобы тело осталось лежать
    if killed and killed:GetUnitName() == "npc_dota_hero_wisp" and killed:IsRealHero() then
        local checksLeft = 15
        Timers:CreateTimer(0, function()
            -- hidden ставит Survival:HideHero, такого героя показывать нельзя
            if killed:IsNull() or killed:IsAlive() or killed.hidden then return end
            killed:RemoveNoDraw()
            checksLeft = checksLeft - 1
            if checksLeft > 0 then return 0.1 end
        end)
    end
end

function LiA:OnPlayerLevelUp(event)
	--DeepPrintTable(event)
	local player = EntIndexToHScript(event.player)
	local hero
	if player then
    	hero = player:GetAssignedHero()
    else
    	return
    end
    --print(hero:GetUnitName(), "Lvl Up")

    --[[if not hero.abilityPointsUsed then
    	hero.abilityPointsUsed = 0 
    end
    
    if hero:GetAbilityPoints() > 22-hero.abilityPointsUsed then
    	hero:SetAbilityPoints(22-hero.abilityPointsUsed)
    end

    if hero.abilityPointsUsed >= 22 then 
    	hero:SetAbilityPoints(0)
    end]]
end

function LiA:OnPlayerLearnedAbility(event)
    local player = EntIndexToHScript(event.player)
	local hero
	if player then
    	hero = player:GetAssignedHero()
    else
    	return
    end
    
    --[[if not hero.abilityPointsUsed then
    	hero.abilityPointsUsed = 0 
    end

    hero.abilityPointsUsed = hero.abilityPointsUsed + 1 ]]
end

function LiA:TradeRequest(event)
	--print("TradeRequest")
	--DeepPrintTable(event)

	local playerID = event.PlayerID
	event.PlayerID = nil

    if Survival.State == SURVIVAL_STATE_DUEL_TIME then SendErrorMessage(playerID, "#lia_hud_error_cant_trade_on_duels") return end
	
	for sTradePlayerID,data in pairs(event) do
		
		local tradePlayerID = tonumber(sTradePlayerID)
		
		if data.gold > 0 then
			local playerGold = PlayerResource:GetGold(playerID)
			if data.gold > playerGold then
				data.gold = playerGold
			end

			PlayerResource:ModifyGold(playerID, -data.gold, false, DOTA_ModifyGold_Unspecified)
			PlayerResource:ModifyGold(tradePlayerID, data.gold, false, DOTA_ModifyGold_Unspecified)

		end

		if data.lumber > 0 then
			local playerLumber = PlayerResource:GetLumber(playerID)
			if data.lumber > playerLumber then
				data.lumber = playerLumber
			end

			PlayerResource:ModifyLumber(playerID, -data.lumber)
			PlayerResource:ModifyLumber(tradePlayerID, data.lumber)

		end

        local toastData = {eventType = 4, from = playerID, to = tradePlayerID}

        if data.gold > 0 then
            toastData.gold = data.gold
        end

        if data.lumber > 0 then
            toastData.lumber = data.lumber
        end

        CreateToast(toastData)

	end
end

function LiA:SharedHeroToggle(event)
	PlayerResource:SetUnitShareMaskForPlayer( event.PlayerID, event.togglePlayerID, 1, event.state == 1  )
end

function LiA:SharedUnitsToggle(event)
	PlayerResource:SetUnitShareMaskForPlayer( event.PlayerID, event.togglePlayerID, 2, event.state == 1  )
end

function LiA:DisableHelpToggle(event)
	PlayerResource:SetUnitShareMaskForPlayer( event.PlayerID, event.togglePlayerID, 4, event.state == 1  )
end


function LiA:GlyphClick(event)
	--print(event.PlayerID)
	onPlayerReadyToWave(event.PlayerID)
end


function DisableShop()
    trigger_shop:Disable()
end

function EnableShop()
    trigger_shop:Enable()
end

-- Спот, к которому игрок собирается идти, показывается союзникам на карте в выборе героя (pick_map.js).
-- Это только метка, на старт игры она не влияет
function LiA:PickSpot(event)
    if GameRules:State_Get() >= DOTA_GAMERULES_STATE_PRE_GAME then return end

    if event.spot == "top" or event.spot == "left" or event.spot == "" then
        CustomNetTables:SetTableValue("pick_spots", tostring(event.PlayerID), {spot = event.spot})
    end
end

function LiA:RandomHero(event)
    if GameRules:State_Get() >= DOTA_GAMERULES_STATE_HERO_SELECTION then
        if not PlayerResource:HasRandomed(event.PlayerID) then
            --print("Random")
            PlayerResource:GetPlayer(event.PlayerID):MakeRandomHeroSelection()
            PlayerResource:SetHasRandomed(event.PlayerID)
            if PlayerResource:GetGold(event.PlayerID) == 330 then
                PlayerResource:ModifyGold(event.PlayerID, -150, false, DOTA_ModifyGold_Unspecified)
            else
                PlayerResource:ModifyGold(event.PlayerID, 50, false, DOTA_ModifyGold_Unspecified)
            end
        --[[elseif PlayerResource:CanRepick(event.PlayerID) and PlayerResource:GetGold(event.PlayerID) >= 50 then 
            print("RePick")
            PlayerResource:GetPlayer(event.PlayerID):MakeRandomHeroSelection()
            PlayerResource:SetCanRepick(event.PlayerID,false)
            --PlayerResource:ModifyGold(event.PlayerID, -250, false, DOTA_ModifyGold_Unspecified)]]
        end
    end
end
