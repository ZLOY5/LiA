"use strict";

var dotaHud = $.GetContextPanel().GetParent().GetParent().GetParent().GetParent().GetParent().GetParent();

// LiA intelligence heroes. Only they have Spherical Staff upgrades, so only they keep the Aghanim icon.
// Update the list when AttributePrimary changes in scripts/npc/heroes.
var INT_HEROES = {
	npc_dota_hero_alchemist: true, // alchemist
	npc_dota_hero_mirana: true, // ancient_priestess
	npc_dota_hero_keeper_of_the_light: true, // archmage
	npc_dota_hero_shadow_demon: true, // demonologist
	npc_dota_hero_warlock: true, // earth_lord
	npc_dota_hero_invoker: true, // firelord
	npc_dota_hero_lich: true, // frost_lord
	npc_dota_hero_bane: true, // hermit
	npc_dota_hero_leshrac: true, // keeper_of_the_grove
	npc_dota_hero_disruptor: true, // lord_of_lightning
	npc_dota_hero_abyssal_underlord: true, // necromancer
	npc_dota_hero_chen: true, // paladin
	npc_dota_hero_pugna: true, // skeleton_mage
	npc_dota_hero_spirit_breaker: true, // time_lord
	npc_dota_hero_nevermore: true, // vowen_from_blood
	npc_dota_hero_silencer: true, // wanderer
	npc_dota_hero_lion: true, // warlock
	npc_dota_hero_shadow_shaman: true, // witch_doctor
};

// Valve renames and removes HUD panels in patches: a missing one must not stop the rest of the script.
function hidePanel(parent, id) {
	var panel = parent ? parent.FindChildTraverse(id) : null;
	if (panel) panel.style.visibility = "collapse";
}

(function () {
	/*var func  = function() {
		$.Schedule(0.03,func)
		var scoreboard = dotaHud.FindChildTraverse("scoreboard")
		$.DispatchEvent("DOTACustomUI_SetFlyoutScoreboardVisible", !scoreboard.BHasClass("ScoreboardClosed"))
	}
	func()*/

	hidePanel(dotaHud, "GameInfoButton");

	hidePanel(dotaHud, "CourierControls");
	hidePanel(dotaHud, "CommonItems");

	hidePanel(dotaHud, "GlyphScanContainer");
	hidePanel(dotaHud, "quickstats");

	$.Schedule(1, ValvePlzFix);
	$.Schedule(1, updateAghsStatus);
	$.Schedule(0.1, updatePreGame);

	dotaHud.FindChildTraverse("PreGame").FindChildTraverse("HeaderCenter").style.marginLeft = "1150px";
	hidePanel(dotaHud.FindChildTraverse("PreGame"), "TeamPurchasesStrategyControl");

	var onUpdateHeroSelection = function (data) {
		//$.Msg(data)
		var heroPickAbi = dotaHud
			.FindChildTraverse("PreGame")
			.FindChildTraverse("HeroPickScreen")
			.FindChildTraverse("HeroAbilities");
		for (var panel of heroPickAbi.Children()) {
			if (panel.BHasClass("StatBranch")) panel.style.visibility = "collapse";
			if (panel.BHasClass("InnateAbility")) panel.style.visibility = "collapse";
		}
	};

	GameEvents.Subscribe("dota_player_hero_selection_dirty", onUpdateHeroSelection);

	var randomHeroButton = dotaHud
		.FindChildTraverse("PreGame")
		.FindChildTraverse("HeroPickScreen")
		.FindChildTraverse("RandomButton");
	randomHeroButton.style.saturation = 1;
	randomHeroButton.style.brightness = 1;
	randomHeroButton.SetPanelEvent("onactivate", function () {
		GameEvents.SendCustomGameEventToServer("lia_random_hero", {});
	});
	randomHeroButton.SetPanelEvent("onmouseover", function () {
		randomHeroButton.ClearPropertyFromCode("brightness");
		randomHeroButton.style.brightness = 1.5;
	});
	randomHeroButton.SetPanelEvent("onmouseout", function () {
		randomHeroButton.ClearPropertyFromCode("brightness");
		randomHeroButton.style.brightness = 1;
	});

	var reRandomHeroButton = dotaHud
		.FindChildTraverse("PreGame")
		.FindChildTraverse("HeroPickScreen")
		.FindChildTraverse("ReRandomButton");
	reRandomHeroButton.SetPanelEvent("onactivate", function () {
		GameEvents.SendCustomGameEventToServer("lia_random_hero", {});
	});

	reRandomHeroButton = dotaHud
		.FindChildTraverse("PreGame")
		.FindChildTraverse("StrategyScreen")
		.FindChildTraverse("EnterGameReRandomButton");
	reRandomHeroButton.SetPanelEvent("onactivate", function () {
		GameEvents.SendCustomGameEventToServer("lia_random_hero", {});
	});
})();

var aghsStatus = null;
var aghsTooltip = null;
var abilityTooltip = null;
var heroCardTooltip = null;

function findTooltip(cached, id) {
	if (cached && cached.IsValid()) return cached;
	var tooltips = dotaHud.FindChildTraverse("Tooltips");
	return tooltips ? tooltips.FindChildTraverse(id) : null;
}

// Spherical Staff icon instead of the Aghanim one. The images are compiled through precache.css.
function setStaffIcon(icon, hasStaff) {
	if (!icon) return;
	icon.style.backgroundImage =
		"url('file://{images}/custom_game/spherical_staff_" + (hasStaff ? "on" : "off") + ".png')";
	icon.style.brightness = "1"; // Dota brightens its own darker icon
}

// Hero ability row before the game: no talent tree and innate ability, the staff only for intelligence heroes.
function fixPreviewAbilities(row, isInt) {
	if (!row) return;
	for (var panel of row.Children()) {
		if (panel.BHasClass("StatBranch") || panel.BHasClass("InnateAbility")) panel.style.visibility = "collapse";
		if (panel.BHasClass("ScepterDetails")) {
			panel.style.visibility = isInt ? "visible" : "collapse";
			setStaffIcon(panel, false);
		}
	}
}

// The hero shown on the pick screen may be just clicked, not picked yet, so take it from the panel itself.
function isInspectedHeroInt(heroInspect) {
	var movie = heroInspect.FindChildTraverse("HeroMovie");
	var name = movie ? movie.heroname : "";
	if (name) return !!INT_HEROES["npc_dota_hero_" + name.replace("npc_dota_hero_", "")];
	return heroInspect.BHasClass("InspectHeroIntelligence");
}

function hidePanelsWithClass(parent, className) {
	if (!parent) return;
	for (var panel of parent.FindChildrenWithClassTraverse(className)) panel.style.visibility = "collapse";
}

// Dota reuses these panels, so a hidden one must be given back when the reason is gone
function setPanelHidden(panel, hidden) {
	if (hidden) panel.style.visibility = "collapse";
	else if (panel.liaHidden) panel.ClearPropertyFromCode("visibility");
	panel.liaHidden = hidden;
}

// LiA has no universal heroes. Without the fourth column the other three get 1/4 more width,
// so everything is scaled up by the same amount and there are still 6 heroes in a row.
// Only for sorting by attributes: other sortings have their own layout.
function fixHeroGrid(preGame) {
	var heroGrid = preGame.FindChildTraverse("HeroGrid");
	var categories = heroGrid ? heroGrid.FindChildTraverse("GridCategories") : null;
	if (!categories) return;

	var byAttributes = heroGrid.BHasClass("ConfigType_Preset") && heroGrid.BHasClass("ConfigPreset_Attributes");
	categories.style.uiScale = byAttributes ? "125%" : "100%";

	for (var category of categories.Children()) {
		var isUniversal = byAttributes && category.BHasClass("BalanceIcon");
		setPanelHidden(category, isUniversal);
	}

	for (var card of heroGrid.FindChildrenWithClassTraverse("HeroCard")) {
		setPanelHidden(card, card.BHasClass("Unavailable")); // Dota heroes that are not in LiA
		hidePanel(card, "HeroBadgeStatus");
		hidePanel(card, "OverworldTokens");
	}
	hidePanel(heroGrid, "StickersCategory");

	// Enlarged card on hover: hero level and event tokens
	heroCardTooltip = findTooltip(heroCardTooltip, "HeroCardTooltip");
	hidePanel(heroCardTooltip, "HeroBadge");
	hidePanel(heroCardTooltip, "OverworldTokenContainer");
	var heroName = heroCardTooltip ? heroCardTooltip.FindChildTraverse("HeroName") : null;
	if (heroName) heroName.style.paddingBottom = "2px"; // Dota adds space for the tokens

	// Role Assistant sorts by Dota lanes: remove it from the list of sortings and leave it
	// if Dota remembered it from another game. The event selects the first preset, Attributes
	hidePanel(heroGrid, "RolesOverlay");
	var contextMenus = dotaHud.FindChildTraverse("ContextMenuManager");
	var presets = contextMenus ? contextMenus.FindChildTraverse("PresetConfigs") : null;
	hidePanelsWithClass(presets, "DotaPlusContainer");
	if (heroGrid.BHasClass("ConfigPreset_Roles")) $.DispatchEvent("DOTAHeroGridSelectDefaultConfig");
}

// Hero card on the right: whole square ability icons, health and mana under them
function fixHeroInspect(heroInspect) {
	var abilities = heroInspect.FindChildTraverse("HeroAbilities");
	if (abilities) {
		abilities.style.height = "81px";
		for (var icon of abilities.Children()) icon.style.maxWidth = "81px";
	}
	var healthMana = heroInspect.FindChildrenWithClassTraverse("SectionHealthMana")[0];
	if (healthMana) healthMana.style.marginTop = "386px";
	var description = heroInspect.FindChildTraverse("HeroSimpleDescription");
	if (description) description.style.marginTop = "440px";
	hidePanelsWithClass(description, "SimilarHeroes");
}

// Screen after the pick: no hero level with relics, wards and Friends and Foes
function fixStrategyScreen(preGame) {
	hidePanel(preGame, "StrategyHeroBadge");
	hidePanel(preGame, "StrategyHeroRelicsThumbnail");
	hidePanel(preGame, "StrategyHeroRelicsThumbnailTooltips");
	hidePanel(preGame, "HeroRelicsContainer");
	hidePanel(preGame, "DesiredWardPlacementStrategyControl");

	// The map block takes the place of Friends and Foes
	hidePanel(preGame, "StrategyFriendsAndFoes");
	var strategyMap = preGame.FindChildTraverse("StrategyMap");
	if (strategyMap) strategyMap.style.marginRight = "0px";
}

function updatePreGame() {
	if (!Game.GameStateIsBefore(DOTA_GameState.DOTA_GAMERULES_STATE_PRE_GAME)) return;
	$.Schedule(0.1, updatePreGame);

	var preGame = dotaHud.FindChildTraverse("PreGame");
	if (!preGame) return;

	var heroInspect = preGame.FindChildTraverse("HeroInspect");
	if (heroInspect) {
		fixPreviewAbilities(heroInspect.FindChildTraverse("HeroAbilities"), isInspectedHeroInt(heroInspect));
		fixHeroInspect(heroInspect);
	}

	// Screen after the pick. The second row is invisible and only catches the mouse, it must match the first
	var playerInfo = Game.GetLocalPlayerInfo();
	var isInt = !!playerInfo && !!INT_HEROES[playerInfo.player_selected_hero];
	fixPreviewAbilities(preGame.FindChildTraverse("SelectedHeroAbilities"), isInt);
	fixPreviewAbilities(preGame.FindChildTraverse("SelectedHeroAbilitiesHitTargets"), isInt);

	fixStrategyScreen(preGame);
	fixHeroGrid(preGame);
	hidePanel(preGame, "FriendsAndFoes");
	hidePanel(dotaHud, "HelpTipsManager"); // yellow dots with Dota tips, e.g. next to the sorting
}

// Runs often so that the icon follows the selected unit and the shard block does not flash in the tooltip.
function updateAghsStatus() {
	$.Schedule(0.1, updateAghsStatus);

	if (!aghsStatus || !aghsStatus.IsValid()) {
		var lowerHud = dotaHud.FindChildTraverse("lower_hud");
		aghsStatus = lowerHud ? lowerHud.FindChildTraverse("AghsStatusContainer") : null;

		hidePanel(aghsStatus, "AghsStatusShard");
		hidePanel(aghsStatus, "AghsStatusShardScene");
		hidePanel(aghsStatus, "AghsShardStatusConversion");

		// The shard took the lower third: give its space to the scepter, make the staff as tall
		// as the ability icons and center it in the free space after the last one
		if (aghsStatus) {
			aghsStatus.style.width = "63px";
			aghsStatus.style.height = "63px";
			aghsStatus.style.marginBottom = "25px";
			aghsStatus.style.marginLeft = "-1px";
			aghsStatus.style.marginRight = "4px";
			var scepter = aghsStatus.FindChildTraverse("AghsStatusScepterContainer");
			if (scepter) scepter.style.height = "100%";
		}

		// Invoker's own version of the icon with orbs, Firelord uses the common one
		hidePanel(lowerHud, "InvokerAghsStatusContainer");
	}
	if (aghsStatus) {
		var unitName = Entities.GetUnitName(Players.GetLocalPlayerPortraitUnit());
		aghsStatus.style.visibility = INT_HEROES[unitName] ? "visible" : "collapse";
		setStaffIcon(aghsStatus.FindChildTraverse("AghsStatusScepter"), aghsStatus.BHasClass("HasScepter"));
	}

	// Tooltips are created on the first hover
	aghsTooltip = findTooltip(aghsTooltip, "DOTAHUDAghsStatusTooltip");
	if (aghsTooltip)
		setStaffIcon(aghsTooltip.FindChildTraverse("AghsStatusScepterIcon"), aghsTooltip.BHasClass("HasScepter"));
	hidePanel(aghsTooltip, "BottomSection");
	hidePanel(aghsTooltip, "AghsTooltipConnecter");

	abilityTooltip = findTooltip(abilityTooltip, "DOTAAbilityTooltip");
	var upgrade = abilityTooltip ? abilityTooltip.FindChildTraverse("ScepterUpgradeDescription") : null;
	if (upgrade) setStaffIcon(upgrade.FindChildTraverse("AghsStatusScepterIcon"), upgrade.BHasClass("HeroHasScepter"));
}

// Quickbuy without the teleport scroll and the buyback gold lock. The rest takes their place on the right
function fixQuickBuy() {
	var quickBuy = dotaHud.FindChildTraverse("quickbuy");
	if (!quickBuy) return;

	hidePanel(quickBuy, "StickyItemSlotContainer");
	hidePanel(quickBuy, "BuybackProtection");

	var panels = [
		quickBuy.FindChildTraverse("Hint"),
		quickBuy.FindChildTraverse("SuggestItems"),
		quickBuy.FindChildrenWithClassTraverse("QuickBuyActionsContainer")[0], // the clear button
	];
	for (var panel of panels) if (panel) panel.style.marginRight = "8px";
}

function ValvePlzFix() {
	var iconFixer = function () {
		$.Schedule(1, iconFixer);

		hidePanel(dotaHud.FindChildTraverse("lower_hud"), "StatBranch");
		hidePanel(dotaHud, "level_stats_frame");
		hidePanel(dotaHud, "StatBranchHotkey");
		hidePanel(dotaHud, "StatBranchDrawer");
		hidePanel(dotaHud, "DOTAStatBranch");

		hidePanel(dotaHud, "inventory_neutral_slot_container");
		hidePanel(dotaHud, "inventory_neutral_craft_holder"); // madstone counter
		hidePanel(dotaHud, "RoshanTimerContainer");
		hidePanel(dotaHud, "TormentorTimerContainer");
		fixQuickBuy();

		// Dota tips on the pause screen, the pause label itself stays
		var pausedInfo = dotaHud.FindChildTraverse("PausedInfo");
		hidePanel(pausedInfo, "TipContainer");
		hidePanel(pausedInfo, "PrevTip");
		hidePanel(pausedInfo, "NextTip");

		dotaHud.FindChildTraverse("right_flare").style.marginBottom = "-55px";
		// Healing ward slot: grey ward instead of the Dota scroll while empty.
		// 85% keeps the picture fully behind the item icon once wards are bought.
		var wardSlot = dotaHud.FindChildTraverse("inventory_tpscroll_slot");
		wardSlot.style.boxShadow = "none";
		wardSlot.style.backgroundImage = "url('file://{images}/custom_game/bg_tp_slot.png')";
		wardSlot.style.backgroundSize = "85% 85%";
		wardSlot.style.backgroundPosition = "center center";
		wardSlot.style.backgroundRepeat = "no-repeat";
		wardSlot.style.backgroundColor = "#232323"; // same as the picture's own background

		if (Game.GameStateIsAfter(DOTA_GameState.DOTA_GAMERULES_STATE_PRE_GAME - 1)) {
			var shop = dotaHud.FindChildTraverse("shop");

			shop.RemoveClass("GuidesDisabled");

			var shopItemBuild = shop.FindChildTraverse("Categories");
			var popularItems = shopItemBuild.GetChild(5);
			if (popularItems != null) popularItems.style.visibility = "collapse";
		}

		var tooltipManager = dotaHud.FindChildTraverse("Tooltips");
		var statsTooltip = tooltipManager.FindChildTraverse("DOTAHUDDamageArmorTooltip");

		if (statsTooltip != null) {
			var bonusStr = Number(statsTooltip.FindChildTraverse("BonusStrengthLabel").text.replace(" + ", ""));
			var strength = Number(statsTooltip.FindChildTraverse("BaseStrengthLabel").text);

			if (!isNaN(strength)) {
				if (!statsTooltip.FindChildTraverse("StrengthContainer").BHasClass("NoBonus"))
					strength = strength + bonusStr;

				statsTooltip
					.FindChildTraverse("StrengthDamageLabel")
					.SetDialogVariableInt("primary_attribute_damage", strength * 1.5);
			}

			var bonusAgi = Number(statsTooltip.FindChildTraverse("BonusAgilityabel").text.replace(" + ", ""));
			var agility = Number(statsTooltip.FindChildTraverse("BaseAgilityLabel").text);

			if (!isNaN(agility)) {
				if (!statsTooltip.FindChildTraverse("AgilityContainer").BHasClass("NoBonus"))
					agility = agility + bonusAgi;

				statsTooltip
					.FindChildTraverse("AgilityDamageLabel")
					.SetDialogVariableInt("primary_attribute_damage", agility * 1.5);
			}

			var bonusInt = Number(statsTooltip.FindChildTraverse("BonusIntelligenceLabel").text.replace(" + ", ""));
			var intellect = Number(statsTooltip.FindChildTraverse("BaseIntelligenceLabel").text);

			if (!isNaN(intellect)) {
				if (!statsTooltip.FindChildTraverse("IntelligenceContainer").BHasClass("NoBonus"))
					intellect = intellect + bonusInt;

				statsTooltip
					.FindChildTraverse("IntelligenceDamageLabel")
					.SetDialogVariableInt("primary_attribute_damage", intellect * 1.5);
			}
		}
	};
	iconFixer();
}
