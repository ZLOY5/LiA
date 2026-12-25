"use strict";

// Health, mana and damage in the hero card on the pick screen. Dota fills them in with its own attribute bonuses,
// so replace them with the LiA values that LiA_GameMode.lua (SendHeroStartStats) puts into the net table.
(function () {
	var preGame = null;

	function findPreGame() {
		var panel = $.GetContextPanel();
		while (panel.GetParent()) panel = panel.GetParent();
		return panel.FindChildTraverse("PreGame");
	}

	// The hero in the card may be just clicked, not picked yet
	function getShownHero(heroInspect) {
		var movie = heroInspect.FindChildTraverse("HeroMovie");
		var name = movie ? movie.heroname : "";
		if (!name) {
			var playerInfo = Game.GetLocalPlayerInfo();
			name = playerInfo ? playerInfo.possible_hero_selection : "";
		}
		return name ? "npc_dota_hero_" + name.replace("npc_dota_hero_", "") : "";
	}

	function setValue(heroInspect, row, labelClass, variable, value) {
		heroInspect.SetDialogVariableInt(variable, value);
		var label = row ? row.FindChildrenWithClassTraverse(labelClass)[0] : null;
		if (label) label.SetDialogVariableInt(variable, value);
	}

	// Dota sets its own numbers again on every hero change, so repeat
	function update() {
		if (!Game.GameStateIsBefore(DOTA_GameState.DOTA_GAMERULES_STATE_PRE_GAME)) return;
		$.Schedule(0.1, update);

		if (!preGame || !preGame.IsValid()) preGame = findPreGame();
		var heroInspect = preGame ? preGame.FindChildTraverse("HeroInspect") : null;
		if (!heroInspect) return;

		var hero = getShownHero(heroInspect);
		var stats = hero ? CustomNetTables.GetTableValue("hero_start_stats", hero) : null;
		if (!stats) return;

		setValue(heroInspect, heroInspect.FindChildTraverse("HealthRow"), "MaxResource", "max_health", stats.health);
		setValue(heroInspect, heroInspect.FindChildTraverse("ManaRow"), "MaxResource", "max_mana", stats.mana);

		var damageIcon = heroInspect.FindChildrenWithClassTraverse("DamageIcon")[0];
		setValue(heroInspect, damageIcon ? damageIcon.GetParent() : null, "AttributeNumbers", "damage", stats.damage);
	}

	update();
})();
