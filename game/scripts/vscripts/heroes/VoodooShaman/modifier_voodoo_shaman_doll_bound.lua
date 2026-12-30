-- On an enemy bound to the doll: only the icon and the link, the work is done by modifier_voodoo_shaman_doll
modifier_voodoo_shaman_doll_bound = class({})

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_doll_bound:IsHidden()
	return false
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_doll_bound:IsDebuff()
	return true
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_doll_bound:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_doll_bound:OnCreated( kv )
	if not IsServer() then
		return
	end

	local doll = EntIndexToHScript(kv.doll)
	local parent = self:GetParent()
	if not doll then
		return
	end

	local particle = ParticleManager:CreateParticle("particles/custom/voodoo_shaman/voodoo_shaman_doll_link.vpcf", PATTACH_CUSTOMORIGIN, doll)
	ParticleManager:SetParticleControlEnt(particle, 0, doll, PATTACH_POINT_FOLLOW, "attach_hitloc", doll:GetAbsOrigin(), true)
	ParticleManager:SetParticleControlEnt(particle, 1, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", parent:GetAbsOrigin(), true)
	self:AddParticle(particle, false, false, -1, false, false)
end
