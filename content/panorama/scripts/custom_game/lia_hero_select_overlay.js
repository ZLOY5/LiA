"use strict";

function OnUpdateHeroSelection() {
	for (var playerId of Game.GetAllPlayerIDs()) {
		if (!Players.IsSpectator(playerId)) UpdatePlayer(playerId);
	}
}

function UpdatePlayer(playerId) {
	var playerContainer = $("#HeroSelectPlayersContainer").FindChild("PlayersContainer");
	var playerPanelName = "player_" + playerId;
	var playerPanel = playerContainer.FindChild(playerPanelName);
	if (playerPanel === null) {
		playerPanel = $.CreatePanel("Panel", playerContainer, playerPanelName);
		playerPanel.BLoadLayout("file://{resources}/layout/custom_game/hero_picking_player.xml", false, false);
		playerPanel.AddClass("PlayerPanel");
		playerPanel.AddClass("Slot" + playerId);
		$.CreatePanel("Panel", playerContainer, "Spacer");
	}

	var playerName = playerPanel.FindChildInLayoutFile("PlayerName");
	playerName.text = Players.GetPlayerName(playerId);

	if (playerId == Players.GetLocalPlayer()) {
		playerPanel.AddClass("IsLocalPlayer");
	}

	var playerInfo = Game.GetPlayerInfo(playerId);
	if (!playerInfo) return;

	var localPlayerInfo = Game.GetLocalPlayerInfo();
	if (!localPlayerInfo) return;

	//$.Msg(playerInfo)

	var localPlayerTeamId = localPlayerInfo.player_team_id;
	var playerPortrait = playerPanel.FindChildInLayoutFile("HeroImage");

	playerPanel.AddClass("PlayerInControl");

	var heroName = playerPanel.FindChildInLayoutFile("HeroName");

	if (playerInfo.player_selected_hero !== "") {
		playerPortrait.SetImage("file://{images}/heroes/" + playerInfo.player_selected_hero + ".png");
		playerPanel.SetHasClass("HeroPickTentative", false);
		heroName.text = $.Localize("#" + playerInfo.player_selected_hero);

		playerPortrait.SetPanelEvent("onmouseover", function () {
			playerPanel.ToggleClass("ShowHeroName");
		});
		playerPortrait.SetPanelEvent("onmouseout", function () {
			playerPanel.ToggleClass("ShowHeroName");
		});
	} else if (playerInfo.possible_hero_selection !== "" && playerInfo.player_team_id == localPlayerTeamId) {
		playerPortrait.SetImage("file://{images}/heroes/npc_dota_hero_" + playerInfo.possible_hero_selection + ".png");
		playerPanel.SetHasClass("HeroPickTentative", true);
		heroName.text = $.Localize("#npc_dota_hero_" + playerInfo.possible_hero_selection);

		playerPortrait.SetPanelEvent("onmouseover", function () {
			playerPanel.ToggleClass("ShowHeroName");
		});
		playerPortrait.SetPanelEvent("onmouseout", function () {
			playerPanel.ToggleClass("ShowHeroName");
		});
	}

	if (playerInfo.player_connection_state == DOTAConnectionState_t.DOTA_CONNECTION_STATE_CONNECTED) {
		playerPanel.SetHasClass("PlayerConnecting", false);
		playerPanel.SetHasClass("PlayerConnected", true);
		playerPanel.SetHasClass("PlayerFailedToConnect", false);
		playerPanel.SetHasClass("Disconnected", false);
	} else if (playerInfo.player_connection_state == DOTAConnectionState_t.DOTA_CONNECTION_STATE_DISCONNECTED) {
		playerPanel.SetHasClass("PlayerConnecting", false);
		playerPanel.SetHasClass("PlayerConnected", false);
		playerPanel.SetHasClass("PlayerFailedToConnect", false);
		playerPanel.SetHasClass("Disconnected", true);
	} else if (playerInfo.player_connection_state == DOTAConnectionState_t.DOTA_CONNECTION_STATE_FAILED) {
		playerPanel.SetHasClass("PlayerConnecting", false);
		playerPanel.SetHasClass("PlayerConnected", false);
		playerPanel.SetHasClass("PlayerFailedToConnect", true);
		playerPanel.SetHasClass("Disconnected", false);
	} else if (playerInfo.player_connection_state == DOTAConnectionState_t.DOTA_CONNECTION_STATE_LOADING) {
		playerPanel.SetHasClass("PlayerConnecting", true);
		playerPanel.SetHasClass("PlayerConnected", false);
		playerPanel.SetHasClass("PlayerFailedToConnect", false);
		playerPanel.SetHasClass("Disconnected", false);
	}

	if (playerInfo.player_steamid != 90071996842377222) {
		playerName.SetPanelEvent("onmouseover", function () {
			$.DispatchEvent("DOTAShowProfileCardTooltip", playerName, playerInfo.player_steamid, false);
		});
		playerName.SetPanelEvent("onmouseout", function () {
			$.DispatchEvent("DOTAHideProfileCardTooltip");
		});
	}
}

// Герои, у которых стандартное превью после пика показывает следы базового героя.
// Вместо него ставим свою сцену с обычным юнитом: на него предметы героя не надеваются.
var PREVIEW_UNITS = {
	npc_dota_hero_wisp: "npc_lia_golem_preview",
	npc_dota_hero_pangolier: "npc_lia_ragnor_preview",
	npc_dota_hero_skeleton_king: "npc_lia_skeleton_thief_preview",
	npc_dota_hero_primal_beast: "npc_lia_knight_of_chaos_preview",
};
var PREVIEW_PANEL_ID = "LiaHeroPreview";

function FindStrategyScreen() {
	var panel = $.GetContextPanel();
	while (panel.GetParent()) panel = panel.GetParent();
	return panel.FindChildTraverse("StrategyScreen");
}

function UpdateHeroPreview() {
	var strategyScreen = FindStrategyScreen();
	if (!strategyScreen) return;

	var playerInfo = Game.GetLocalPlayerInfo();
	var unit = playerInfo ? PREVIEW_UNITS[playerInfo.player_selected_hero] : undefined;
	var preview = strategyScreen.FindChildTraverse(PREVIEW_PANEL_ID);

	if (unit && !preview) {
		preview = $.CreatePanel("DOTAScenePanel", strategyScreen, PREVIEW_PANEL_ID, {
			// translateY опускает фигуру с пьедесталом, чтобы голова не закрывала имя и способности
			style: "width:46.5%;height:90%;margin-top:-40px;transform:translateY(135px);",
			unit: unit,
			drawbackground: true,
			particleonly: "false",
			antialias: "true",
			hittest: "false",
		});
		// Под остальными элементами экрана, как стандартное превью
		var firstChild = strategyScreen.GetChild(0);
		if (firstChild && firstChild !== preview) strategyScreen.MoveChildBefore(preview, firstChild);
	} else if (!unit && preview) {
		preview.DeleteAsync(0);
	} else if (!unit) {
		return;
	}

	["HeroModel", "HeroModelLoadout"].forEach(function (id) {
		var stockPreview = strategyScreen.FindChildTraverse(id);
		if (stockPreview) stockPreview.style.visibility = unit ? "collapse" : null;
	});
}

// Pick screen: show a live model instead of a recorded video in the hero card and in the enlarged tile.
// The scene shows the whole unit, so it is larger than the window and shifted to keep the head inside it.
// The tile has the same framing as the card, only smaller. The still picture of the tile is in images/heroes/selection.
var PORTRAIT_MODELS = {
	npc_dota_hero_pangolier: {
		unit: "npc_lia_ragnor_preview",
		card: { width: 868, height: 945, left: -356, top: -357 },
		tile: { width: 808, height: 879, left: -331, top: -336 },
	},
	npc_dota_hero_skeleton_king: {
		unit: "npc_lia_skeleton_thief_preview",
		card: { width: 738, height: 803, left: -315, top: -286 },
		tile: { width: 687, height: 747, left: -293, top: -269 },
	},
	npc_dota_hero_primal_beast: {
		unit: "npc_lia_knight_of_chaos_preview",
		background: "gradient( radial, 50% 33%, 0% 0%, 75% 75%, from( #7a2216 ), to( #160508 ) )",
		card: { width: 700, height: 762, left: -295, top: -256 },
		tile: { width: 652, height: 709, left: -275, top: -238 },
	},
};
var PORTRAIT_MODEL_ID = "LiaPortraitModel";
var PORTRAIT_BACKGROUND = "gradient( linear, 0% 0%, 0% 100%, from( #1d5a78 ), to( #04141c ) )";

// stockPanels - Dota's picture and video that the model replaces
function UpdatePortraitModel(container, hero, frameName, stockPanels) {
	var model = PORTRAIT_MODELS[hero];
	var scene = container.FindChildTraverse(PORTRAIT_MODEL_ID);

	if (model && !scene) {
		var frame = model[frameName];
		scene = $.CreatePanel("DOTAScenePanel", container, PORTRAIT_MODEL_ID, {
			style:
				"width:" + frame.width + "px;height:" + frame.height + "px;" +
				"margin-left:" + frame.left + "px;margin-top:" + frame.top + "px;",
			unit: model.unit,
			drawbackground: true,
			particleonly: "false",
			antialias: "true",
			hittest: "false",
		});
		scene.liaUnit = model.unit;
		scene.liaChecks = 0;
		container.style.overflow = "clip";
		// The scene background is transparent, so we set the color ourselves
		container.style.backgroundColor = model.background || PORTRAIT_BACKGROUND;
	} else if (scene && (!model || scene.liaUnit !== model.unit)) {
		// For another hero with a live model a new scene is created at the next check
		scene.DeleteAsync(0);
		scene = null;
	}

	// The still picture is visible while the model loads, then we hide it, otherwise it sticks out from under the model.
	// The panels are not deleted: they tell us which hero is shown. After a second the model counts as loaded in any case.
	var ready = !!scene && (scene.BHasClass("SceneLoaded") || ++scene.liaChecks > 10);
	if (scene) scene.style.opacity = ready ? "1" : "0.01";
	for (var panel of stockPanels) {
		if (panel) panel.style.opacity = ready ? "0" : "1";
	}
}

function GetPanelHero(panel) {
	var name = panel ? panel.heroname : "";
	return name ? "npc_dota_hero_" + name.replace("npc_dota_hero_", "") : "";
}

// Short description under the mana. Dota's own text can't be replaced through addon_*.txt, so we put our label in place of Dota's
function UpdateHeroDescription(heroInspect, hero) {
	var description = heroInspect.FindChildTraverse("HeroSimpleDescription");
	var paragraph = description ? description.FindChildrenWithClassTraverse("FirstParagraph")[0] : null;
	if (!paragraph) return;

	var key = "lia_hero_description_" + hero;
	var text = PORTRAIT_MODELS[hero] ? $.Localize("#" + key) : "";
	if (text.indexOf(key) !== -1) text = "";

	var label = paragraph.FindChildTraverse("LiaHeroDescription");
	if (!label) {
		if (!text) return;
		label = $.CreatePanel("Label", paragraph, "LiaHeroDescription");
		label.AddClass("HeroDescriptionText");
	}
	label.text = text;
	label.style.visibility = text ? "visible" : "collapse";
	for (var stockLabel of paragraph.FindChildrenWithClassTraverse("HeroDescriptionText")) {
		if (stockLabel !== label && stockLabel.id !== label.id) stockLabel.style.visibility = text ? "collapse" : "visible";
	}
}

function UpdatePickScreen() {
	if (!Game.GameStateIsBefore(DOTA_GameState.DOTA_GAMERULES_STATE_PRE_GAME)) return;
	$.Schedule(0.1, UpdatePickScreen);

	var root = $.GetContextPanel();
	while (root.GetParent()) root = root.GetParent();

	// The hero in the card may be only highlighted, not picked yet
	var preGame = root.FindChildTraverse("PreGame");
	var heroInspect = preGame ? preGame.FindChildTraverse("HeroInspect") : null;
	var cardMovie = heroInspect ? heroInspect.FindChildTraverse("HeroMovie") : null;
	if (cardMovie) {
		var cardHero = GetPanelHero(cardMovie);
		UpdatePortraitModel(cardMovie.GetParent(), cardHero, "card", [cardMovie]);
		UpdateHeroDescription(heroInspect, cardHero);
	}

	// The enlarged tile that appears when hovering over a hero
	var tooltips = root.FindChildTraverse("Tooltips");
	var tile = tooltips ? tooltips.FindChildTraverse("HeroCardTooltip") : null;
	var tileContainer = tile ? tile.FindChildTraverse("ImageContainer") : null;
	if (tileContainer) {
		var tileMovie = tileContainer.FindChildTraverse("HeroMovie");
		var tileImage = tileContainer.FindChildTraverse("HeroImage");
		var isMovieShown = tileMovie && !tileMovie.BHasClass("Hidden");
		var tileHero = GetPanelHero(isMovieShown ? tileMovie : tileImage) || GetPanelHero(tileMovie) || GetPanelHero(tileImage);
		UpdatePortraitModel(tileContainer, tileHero, "tile", [tileMovie, tileImage]);
	}
}

(function () {
	var container = $("#HeroSelectPlayersContainer");
	var playersContainer = $.CreatePanel("Panel", container, "PlayersContainer");

	OnUpdateHeroSelection();
	UpdateHeroPreview();
	UpdatePickScreen();

	GameEvents.Subscribe("dota_player_hero_selection_dirty", UpdateHeroPreview);
	GameEvents.Subscribe("dota_player_update_hero_selection", UpdateHeroPreview);
	GameEvents.Subscribe("dota_player_hero_selection_dirty", OnUpdateHeroSelection);
	GameEvents.Subscribe("dota_player_update_hero_selection", OnUpdateHeroSelection);
	GameEvents.Subscribe("player_fullyjoined", OnUpdateHeroSelection);
	GameEvents.Subscribe("player_team", OnUpdateHeroSelection);
})();
