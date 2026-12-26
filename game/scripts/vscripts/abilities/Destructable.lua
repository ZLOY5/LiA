-- the effects stand on the ground, not on the unit: AddNoDraw hides everything attached to the unit
local function PlayEffect(name, origin, radius)
	local particle = ParticleManager:CreateParticle(name, PATTACH_WORLDORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, origin)
	if radius then
		ParticleManager:SetParticleControl(particle, 1, Vector(radius, 1, 1))
		ParticleManager:SetParticleControl(particle, 3, origin)
	end
	ParticleManager:ReleaseParticleIndex(particle)
end

function HideDestructable(event)
	local caster = event.caster
	local origin = caster:GetAbsOrigin()
	BarrelNav:Remove(caster)

	PlayEffect("particles/newplayer_fx/npx_tree_break.vpcf", origin)
	if caster:GetUnitName() == "tnt_barrel" then
		PlayEffect("particles/units/heroes/hero_techies/techies_remote_mines_detonate.vpcf", origin, 500) -- radius of barrel_explosion
	end

	caster:AddNoDraw()
end
