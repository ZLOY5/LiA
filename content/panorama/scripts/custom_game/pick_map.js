"use strict";

// LiA map instead of the Dota lane map on the pick screen and on the strategy screen after it. Players mark the spot (wave spawn) they are going to,
// allies see their heroes there. The marks are kept in the pick_spots net table (LiA_GameMode.lua, PickSpot).
(function () {
	var MAP_WIDTH = 240;
	var MAP_HEIGHT = 208;

	// Clickable area of each spot on the map. The glow picture has the same size, icons are centered in it
	var SPOTS = {
		top: { x: 66, y: 0, width: 120, height: 70 },
		left: { x: 0, y: 80, width: 92, height: 92 },
	};
	var ICON_SIZE = 28;

	// Dota lights its lanes to 0.4 on hover, but the LiA map is lighter. A faint glow at rest shows that the spot can be clicked
	var GLOW_IDLE = "0.15";
	var GLOW_HOVER = "0.6";
	var GLOW_MINE = "0.7";

	// Where the map goes: the parent panel, the Dota panels to hide there and the map style
	var PLACES = [
		{
			container: "PreMinimapContainer",
			hide: ["HeroPickMinimap"],
			style: { marginLeft: "71px", marginTop: "50px" }, // in line with the hero grid
			hiddenOnStrategy: true, // Dota also hides its map there
		},
		{
			container: "StrategyMapContents",
			hide: ["StrategyMinimap", "StrategyMapControls"], // the controls are for choosing a Dota lane
			style: { uiScale: "132.5%" }, // as tall as the Dota map
		},
	];

	var preGame = null;

	function findPreGame() {
		var panel = $.GetContextPanel();
		while (panel.GetParent()) panel = panel.GetParent();
		return panel.FindChildTraverse("PreGame");
	}

	function hasClassAbove(panel, className) {
		for (; panel; panel = panel.GetParent()) if (panel.BHasClass(className)) return true;
		return false;
	}

	function getPlayerSpot(playerId) {
		var data = CustomNetTables.GetTableValue("pick_spots", String(playerId));
		return data ? data.spot : "";
	}

	// The picked hero or, if isPicked is false, the one the player is only looking at
	function getPlayerHero(playerId) {
		var info = Game.GetPlayerInfo(playerId);
		var name = info ? info.player_selected_hero || info.possible_hero_selection : "";
		return {
			name: name ? "npc_dota_hero_" + name.replace("npc_dota_hero_", "") : "",
			isPicked: !!info && !!info.player_selected_hero,
		};
	}

	function createSpot(map, name) {
		var data = SPOTS[name];
		var spot = $.CreatePanel("Button", map, "LiaSpot_" + name);
		spot.style.position = data.x + "px " + data.y + "px 0px";
		spot.style.width = data.width + "px";
		spot.style.height = data.height + "px";

		var glow = $.CreatePanel("Panel", spot, "SpotGlow");
		glow.hittest = false;
		glow.style.width = "100%";
		glow.style.height = "100%";
		glow.style.backgroundImage = "url('file://{images}/custom_game/pick_map_glow_" + name + ".png')";
		glow.style.backgroundSize = "100% 100%";
		glow.style.opacity = GLOW_IDLE;
		glow.style.transitionProperty = "opacity";
		glow.style.transitionDuration = "0.113s";
		glow.style.transitionTimingFunction = "ease-in-out";

		var heroes = $.CreatePanel("Panel", spot, "SpotHeroes");
		heroes.hittest = false;
		heroes.hittestchildren = false;
		heroes.style.align = "center center";
		heroes.style.flowChildren = "right-wrap";

		spot.SetPanelEvent("onactivate", function () {
			var isMine = getPlayerSpot(Game.GetLocalPlayerID()) === name;
			GameEvents.SendCustomGameEventToServer("lia_pick_spot", { spot: isMine ? "" : name });
		});
		spot.SetPanelEvent("onmouseover", function () {
			spot.liaHover = true;
			updateGlow(map, name);
		});
		spot.SetPanelEvent("onmouseout", function () {
			spot.liaHover = false;
			updateGlow(map, name);
		});
	}

	function updateGlow(map, name) {
		var spot = map.FindChildTraverse("LiaSpot_" + name);
		var isMine = getPlayerSpot(Game.GetLocalPlayerID()) === name;
		var opacity = isMine ? GLOW_MINE : spot.liaHover ? GLOW_HOVER : GLOW_IDLE;
		spot.FindChildTraverse("SpotGlow").style.opacity = opacity;
	}

	function createMap(container, style) {
		var isExtreme = Game.GetMapInfo().map_name.indexOf("extreme") !== -1;

		var map = $.CreatePanel("Panel", container, "LiaPickMap");
		map.style.width = MAP_WIDTH + "px";
		map.style.height = MAP_HEIGHT + "px";
		map.style.border = "1px solid #3c4b55";
		// The images are compiled through precache.css
		map.style.backgroundImage =
			"url('file://{images}/custom_game/pick_map" + (isExtreme ? "_extreme" : "") + ".png')";
		map.style.backgroundSize = "100% 100%";
		for (var property in style) map.style[property] = style[property];

		for (var name in SPOTS) createSpot(map, name);
		return map;
	}

	function updateSpot(map, name) {
		updateGlow(map, name);

		var players = Game.GetAllPlayerIDs().filter(function (playerId) {
			return getPlayerSpot(playerId) === name;
		});
		var heroes = map.FindChildTraverse("LiaSpot_" + name).FindChildTraverse("SpotHeroes");
		var key = players
			.map(function (playerId) {
				var hero = getPlayerHero(playerId);
				return playerId + hero.name + hero.isPicked;
			})
			.join();
		if (heroes.liaKey === key) return;
		heroes.liaKey = key;

		heroes.RemoveAndDeleteChildren();
		var perRow = Math.min(players.length, Math.floor(SPOTS[name].width / ICON_SIZE));
		heroes.style.width = perRow * ICON_SIZE + "px";
		for (var playerId of players) createHero(heroes, playerId);
	}

	function createIcon(parent, hero) {
		var icon;
		if (hero.name) {
			icon = $.CreatePanel("DOTAHeroImage", parent, "", { heroimagestyle: "icon" });
			icon.heroname = hero.name;
		} else {
			icon = $.CreatePanel("Panel", parent, "");
			icon.style.backgroundImage = "url('s2r://panorama/images/hero_selection/unknown_hero_icon_png.vtex')";
			icon.style.backgroundSize = "100% 100%";
		}
		icon.style.width = ICON_SIZE - 4 + "px";
		icon.style.height = ICON_SIZE - 4 + "px";
		icon.style.align = "center center";
		return icon;
	}

	// Same look as on the Dota lane map: a colored outline, the hero is grey until picked
	function createHero(parent, playerId) {
		var isLocal = playerId === Game.GetLocalPlayerID();
		var hero = getPlayerHero(playerId);

		var cell = $.CreatePanel("Panel", parent, "");
		cell.style.width = ICON_SIZE + "px";
		cell.style.height = ICON_SIZE + "px";

		var outline = createIcon(cell, hero);
		outline.style.textureSampling = "alpha-only";
		outline.style.washColor = isLocal ? "#ffcd46" : "#00ff00";
		outline.style.blur = isLocal ? "gaussian( 0.5 )" : "gaussian( 1 )";
		outline.style.preTransformScale2d = isLocal ? "1.12" : "1.05";
		outline.style.opacity = isLocal ? "1" : "0.6";

		var icon = createIcon(cell, hero);
		if (!hero.isPicked) {
			icon.style.saturation = "0";
			icon.style.brightness = "1.4";
			icon.style.washColor = "#acbfdd";
		}
	}

	function updatePlace(place) {
		var container = preGame.FindChildTraverse(place.container);
		if (!container) return;

		for (var id of place.hide) {
			var panel = container.FindChildTraverse(id);
			if (panel) panel.style.visibility = "collapse";
		}

		if (!place.map || !place.map.IsValid()) {
			// Left from before the script was reloaded
			var oldMap = container.FindChildTraverse("LiaPickMap");
			if (oldMap) oldMap.DeleteAsync(0);
			place.map = createMap(container, place.style);
		}
		if (place.hiddenOnStrategy)
			place.map.style.visibility = hasClassAbove(container, "StrategyVisible") ? "collapse" : "visible";

		for (var name in SPOTS) updateSpot(place.map, name);
	}

	function update() {
		if (!Game.GameStateIsBefore(DOTA_GameState.DOTA_GAMERULES_STATE_PRE_GAME)) return;
		$.Schedule(0.1, update);

		if (!preGame || !preGame.IsValid()) preGame = findPreGame();
		if (!preGame) return;

		for (var place of PLACES) updatePlace(place);
	}

	update();
})();
