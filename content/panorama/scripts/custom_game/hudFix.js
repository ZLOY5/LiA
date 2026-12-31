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
	npc_dota_hero_witch_doctor: true, // voodoo_shaman
	npc_dota_hero_skywrath_mage: true, // keeper_of_secrets
	npc_dota_hero_enigma: true, // energy_manipulator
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
	$.Schedule(0.1, updateShop);
	$.Schedule(0.1, updatePortraitGlow);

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
	if (!panel) return;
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

// Heroes with a replaced model: Dota sets do not fit them, so the screen after the pick has no set choice.
// Add a hero by its Dota name.
var HEROES_WITHOUT_SETS = {
	npc_dota_hero_wisp: true, // Golem
	npc_dota_hero_pangolier: true, // Ice Giant
	npc_dota_hero_skeleton_king: true, // Thief King
	npc_dota_hero_primal_beast: true, // Knight of Chaos
};

function fixHeroSets(preGame, heroName) {
	var hidden = !!HEROES_WITHOUT_SETS[heroName];
	var tabButton = preGame.FindChildTraverse("HeroLoadoutTabButton");
	if (tabButton) {
		setPanelHidden(tabButton, hidden);
		// The "/" after the button has no id
		var tabs = tabButton.GetParent();
		setPanelHidden(tabs.GetChild(tabs.GetChildIndex(tabButton) + 1), hidden);
	}
	setPanelHidden(preGame.FindChildTraverse("HeroLoadoutTab"), hidden);
	setPanelHidden(preGame.FindChildTraverse("PersonaSelector"), hidden);
	if (hidden && preGame.BHasClass("HeroLoadoutTabVisible")) $.DispatchEvent("DOTASetSelectedStrategyTab", "Strategy");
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
	fixHeroSets(preGame, playerInfo ? playerInfo.player_selected_hero : "");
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

// Items of LiA, including recipes. The Spherical Staff keeps the name of the Dota scepter
function isLiaItem(itemName) {
	return /^item_(recipe_)?(lia_|ultimate_scepter$)/.test(itemName);
}

// Hides the panel if there is a Dota item in it. Empty slots stay
function hideDotaItem(panel) {
	var image = panel.FindChildTraverse("ItemImage");
	var itemName = image ? image.itemname : "";
	setPanelHidden(panel, !!itemName && !isLiaItem(itemName));
}

// Pinned items at the start of every match. The player can change them until the match ends
var PINNED_SLOTS = 7;
var pinnedItems = [
	"item_lia_health_stone_potion",
	"item_lia_mana_stone_potion",
	"item_lia_health_elixir",
	"item_lia_mana_elixir",
	"item_lia_healing_ward",
	"item_lia_dust_of_appearance",
];
var pinnedList = null;
var draggedItemName = "";

function setPinnedItem(index, itemName) {
	var slot = pinnedList.GetChild(index);
	pinnedItems[index] = itemName;

	if (slot.liaItem) {
		slot.liaItem.visible = false;
		slot.liaItem.DeleteAsync(0);
		slot.liaItem = null;
	}
	if (!itemName) return;

	slot.liaItem = $.CreatePanel("DOTAShopItem", slot, "", { itemname: itemName });
	slot.liaItem.style.width = "42px";
	slot.liaItem.style.height = "30px";
}

// Dota marks the shop item being dragged with this class
function findDraggedItem() {
	var dragged = shopPanel.FindChildrenWithClassTraverse("DraggedShopItem")[0];
	var image = dragged ? dragged.FindChildTraverse("ItemImage") : null;
	return image ? image.itemname : "";
}

function pinDraggedItem(index) {
	draggedItemName = findDraggedItem() || draggedItemName;
	if (!isLiaItem(draggedItemName)) return;
	var oldIndex = pinnedItems.indexOf(draggedItemName);
	if (oldIndex === index) return;
	if (oldIndex >= 0) setPinnedItem(oldIndex, "");
	setPinnedItem(index, draggedItemName);
}

function createPinnedSlot(index) {
	var slot = $.CreatePanel("Panel", pinnedList, "");
	slot.style.width = "42px";
	slot.style.height = "30px";
	slot.style.margin = "0px 3px";
	slot.style.backgroundColor = "#00000088";

	$.RegisterEventHandler("DragEnter", slot, function () {
		slot.style.brightness = "2";
		return true;
	});
	$.RegisterEventHandler("DragLeave", slot, function () {
		slot.style.brightness = "1";
		return true;
	});
	$.RegisterEventHandler("DragDrop", slot, function () {
		slot.style.brightness = "1";
		pinDraggedItem(index);
		return true;
	});

	var remove = $.CreatePanel("Button", slot, "RemoveButton");
	remove.style.width = "13px";
	remove.style.height = "13px";
	remove.style.align = "right top";
	remove.style.zIndex = "1"; // above the item
	remove.style.backgroundColor = "#000000dd";
	remove.style.backgroundImage = "url('s2r://panorama/images/control_icons/24px/x_close.vsvg')";
	remove.style.backgroundSize = "9px 9px";
	remove.style.backgroundPosition = "center center";
	remove.style.backgroundRepeat = "no-repeat";
	remove.visible = false;
	remove.SetPanelEvent("onactivate", function () {
		setPinnedItem(index, "");
	});
}

// Own section instead of Dota's. That one is a setting of the player shared with normal Dota games:
// a LiA item dropped there pushes a Dota item out of it. So Dota's section is hidden as a whole,
// and this one is next to it, not inside, so that no drop can reach it
function createPinnedSection(dotaSection) {
	var parent = dotaSection.GetParent();
	var oldSection = parent.FindChild("LiaPinnedSection"); // left after the script is reloaded
	if (oldSection) oldSection.DeleteAsync(0);

	var section = $.CreatePanel("Panel", parent, "LiaPinnedSection");
	section.style.flowChildren = "down";
	section.style.width = "100%";
	section.style.height = "84px";
	section.style.backgroundColor = "gradient(linear, 0% 0%, 0% 100%, from(#1c2027), to(#010101))";
	section.style.backgroundImage = "url('s2r://panorama/images/hud/reborn/bg_pinned_items_psd.vtex')";
	section.style.backgroundSize = "cover";

	var title = $.CreatePanel("Label", section, "");
	title.text = $.Localize("#dota_item_build_common_items");
	title.style.horizontalAlign = "center";
	title.style.marginTop = "3px";
	title.style.marginBottom = "2px";
	title.style.fontSize = "14px";
	title.style.fontWeight = "semi-bold";
	title.style.textTransform = "uppercase";
	title.style.letterSpacing = "1px";
	title.style.color = "#a9b3b9";

	pinnedList = $.CreatePanel("Panel", section, "LiaPinnedItems");
	pinnedList.style.flowChildren = "right";
	pinnedList.style.horizontalAlign = "center";
	for (var i = 0; i < PINNED_SLOTS; i++) createPinnedSlot(i);
	for (var j = 0; j < PINNED_SLOTS; j++) setPinnedItem(j, pinnedItems[j] || "");
}

function updatePinnedItems() {
	var dotaSection = shopPanel.FindChildTraverse("PinnedItems");
	if (!dotaSection) return;
	dotaSection.style.visibility = "collapse";
	if (!pinnedList || !pinnedList.IsValid()) createPinnedSection(dotaSection);

	draggedItemName = findDraggedItem();

	for (var k = 0; k < PINNED_SLOTS; k++) {
		var slot = pinnedList.GetChild(k);
		slot.FindChild("RemoveButton").visible = !!pinnedItems[k] && slot.BHasHoverStyle();
	}
}

// The live portrait does not show status effects, so the form of the Prisoner of the Abyss is a glow
// along the edge of the portrait. The picture itself keeps its colors
var PORTRAIT_GLOWS = {
	modifier_abyss_prisoner_blue_form: "#2f7dff",
	modifier_abyss_prisoner_red_form: "#ff2a1a",
};

var portraitGlow = null;
var portraitGlowColor = null;

function getPortraitGlowColor(unit) {
	if (Entities.GetUnitName(unit) !== "npc_dota_hero_sven") return null;
	for (var i = 0; i < Entities.GetNumBuffs(unit); i++) {
		var color = PORTRAIT_GLOWS[Buffs.GetName(unit, Entities.GetBuff(unit, i))];
		if (color) return color;
	}
	return null;
}

function updatePortraitGlow() {
	$.Schedule(0.1, updatePortraitGlow);

	var color = getPortraitGlowColor(Players.GetLocalPlayerPortraitUnit());
	if (color === portraitGlowColor) return;

	if (!portraitGlow || !portraitGlow.IsValid()) {
		var container = dotaHud.FindChildTraverse("PortraitContainer");
		if (!container) return;
		// The panel may be left from the previous load of this script
		portraitGlow = container.FindChildTraverse("LiaPortraitGlow") || $.CreatePanel("Panel", container, "LiaPortraitGlow");
		portraitGlow.hittest = false;
		portraitGlow.style.width = "100%";
		portraitGlow.style.height = "100%";
	}
	if (color)
		portraitGlow.style.backgroundColor =
			"gradient( radial, 50% 50%, 0% 0%, 75% 75%, from( " + color + "00 ), color-stop( 0.55, " + color + "00 ), to( " + color + "ff ) )";
	portraitGlow.style.visibility = color ? "visible" : "collapse";
	portraitGlowColor = color;
}

var shopPanel = null;

// Shop: no Neutrals tab, and only LiA items in the search and the guide.
// Runs often because the search results change while typing.
function updateShop() {
	$.Schedule(0.1, updateShop);

	if (!shopPanel || !shopPanel.IsValid()) shopPanel = dotaHud.FindChildTraverse("shop");
	if (!shopPanel) return;

	hidePanelsWithClass(shopPanel, "GridNeutralsTabContainer");

	// The "CTRL + Right-click" hint is at the bottom of this panel, which is only as high as the items
	// and lets it overlap the last row. Full height moves the hint down to the pinned items
	var shopContents = shopPanel.FindChildTraverse("GridMainShopContents");
	if (shopContents) shopContents.style.height = "100%";

	// The search and the filter by stats
	for (var result of shopPanel.FindChildrenWithClassTraverse("SearchResult")) hideDotaItem(result);

	updatePinnedItems();

	// Guides of other players may have Dota items
	var itemBuild = shopPanel.FindChildTraverse("ItemBuild");
	if (!itemBuild) return;
	for (var category of itemBuild.FindChildrenWithClassTraverse("ItemBuildCategory")) {
		var itemList = category.FindChildTraverse("ItemList");
		if (itemList) for (var item of itemList.Children()) hideDotaItem(item);
	}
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
		// Dota Plus timers under the top bar while Alt is held: runes, wisdom shrine, lotus, jungle camps
		hidePanel(dotaHud, "TimersContainer");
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
