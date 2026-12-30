-- Shared helpers of the magic items. Server only, required by the items themselves
MagicItems = MagicItems or {}

-- Items that must not feed effects that work on every spell
local IGNORED_ITEMS = {
	item_lia_arbiter_amulet = true,
}

-- Real spells and items, not toggles and attack modifiers
function MagicItems.IsCountedSpell(ability)
	if not ability or ability:IsNull() or IGNORED_ITEMS[ability:GetAbilityName()] then return false end

	local behavior = ability:GetBehaviorInt()
	if bit.band(behavior, DOTA_ABILITY_BEHAVIOR_TOGGLE) ~= 0 or bit.band(behavior, DOTA_ABILITY_BEHAVIOR_ATTACK) ~= 0 then
		return false
	end

	return ability:GetCooldown(-1) > 0 or ability:GetManaCost(-1) > 0
end
