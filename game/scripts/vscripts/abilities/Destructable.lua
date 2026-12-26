function HideDestructable(event)
	event.caster:AddNoDraw()
	BarrelNav:Remove(event.caster)
end