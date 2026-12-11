import QtQuick 2.1
import qb.components 1.0
import qb.base 1.0
import FileIO 1.0

App {
	id: ovApp

	property url trayUrl : "OvTray.qml"
	property url tileUrl : "OvTile.qml"

	property url thumbnailIcon: "qrc:/tsc/ovIcon.png"
	property url tileIcon: "qrc:/tsc/ovTile.png"

	property url ovScreenUrl : "OvScreen.qml"
	property url ovSettingsUrl : "OvSettings.qml"
	property OvSettings ovSettings
	property OvScreen ovScreen

	// plain JS arrays (no JSON-string building)
	property variant departures : []		// rows: {tijd, lijn, richting, vervoerder}
	property variant haltes : []			// rows: {href, stoparea, stoptype, naam}
	property variant tileDepartures : []	// first 3 (filter-applied) rows for the tile

	// settings
	property string ovHalte : ""
	property string stationFilter : ""
	property string filter : ""
	property string screenTitle : ""

	property variant ovFetchRequest : null

	FileIO {
		id: ovSettingsFile
		source: "file:///mnt/data/tsc/ov.userSettings.json"
	}

	function init() {
		registry.registerWidget("tile", tileUrl, this, null, {thumbLabel: qsTr("OV"), thumbIcon: thumbnailIcon, thumbCategory: "general", thumbWeight: 30, baseTileWeight: 10, thumbIconVAlignment: "center"});
		registry.registerWidget("screen", ovScreenUrl, this, "ovScreen");
		registry.registerWidget("screen", ovSettingsUrl, this, "ovSettings");
		registry.registerWidget("systrayIcon", trayUrl, this, "ovTray");
	}

	Component.onCompleted: {
		loadSettings();
	}

	function loadSettings() {
		var settingsString = ovSettingsFile.read();
		if (settingsString.length > 2) {
			try {
				var temp = JSON.parse(settingsString);
				if (temp["ovHalte"]) ovHalte = temp["ovHalte"];
				if (temp["stationFilter"]) stationFilter = temp["stationFilter"];
				if (temp["screenTitle"]) screenTitle = temp["screenTitle"];
				if (temp["filter"]) filter = temp["filter"];
				if (ovHalte !== "") getOV();
			} catch (e) {
				console.log("Ov: ongeldig instellingenbestand: " + e);
			}
		}
		ovTimer.start();
	}

	function saveSettings() {
		// save user settings
		var tmpUserSettingsJson = {
			"ovHalte": ovHalte,
			"stationFilter": stationFilter,
			"filter": filter,
			"screenTitle": screenTitle
		};
		var saveFile = new XMLHttpRequest();
		saveFile.open("PUT", "file:///mnt/data/tsc/ov.userSettings.json");
		saveFile.send(JSON.stringify(tmpUserSettingsJson));
	}

	function decodeEntities(text) {
		var s = text;
		s = s.replace(/&#x27;|&#39;/g, "'");
		s = s.replace(/&quot;/g, "\"");
		s = s.replace(/&bull;/g, "");
		s = s.replace(/&#160;|&nbsp;/g, " ");
		s = s.replace(/&ndash;|&dash;/g, "-");
		s = s.replace(/&amp;/g, "&");	// last, so &amp;quot; is not double-decoded
		return s;
	}

	function trimSpaces(s) {
		return s.replace(/^\s+|\s+$/g, "");
	}

	// value between tagPrefix's closing '>' and the next '<', at or after `from`.
	// Returns null when the tag is not found - never guesses offsets (the old
	// fixed-offset code produced garbage on missing tags and could loop forever).
	function fieldAfter(text, from, tagPrefix) {
		var k = text.indexOf(tagPrefix, from);
		if (k < 0) return null;
		k = text.indexOf(">", k);
		if (k < 0) return null;
		var l = text.indexOf("<", k);
		if (l < 0) return null;
		return { "value": decodeEntities(text.substring(k + 1, l)), "end": l };
	}

	function parseDepartures(htmlText) {
		var result = [];
		var i = htmlText.indexOf('href="/journey/');
		if (i < 0) return result;
		i = htmlText.indexOf('<div class="ott-dep', i);
		var guard = 0;
		while (i > 0 && guard < 40) {
			guard = guard + 1;
			var fTijd = fieldAfter(htmlText, i, '<div class="ott-dep');
			var fLijn = fieldAfter(htmlText, i, '<div class="ott-lin');
			var fRichting = fieldAfter(htmlText, i, '<div class="ott-des');
			var fVervoerder = fieldAfter(htmlText, i, '<div class="ott-pro');
			if (fTijd === null || fLijn === null || fRichting === null || fVervoerder === null) break;
			result.push({
				"tijd": fTijd.value,
				"lijn": fLijn.value,
				"richting": fRichting.value,
				"vervoerder": fVervoerder.value
			});
			i = htmlText.indexOf('href="/journey/', fVervoerder.end);
			if (i > 0) i = htmlText.indexOf('<div class="ott-dep', i);
		}
		return result;
	}

	function parseHaltes(htmlText) {
		var result = [];
		var i = htmlText.indexOf("<a href");
		var guard = 0;
		while (i > 0 && guard < 60) {
			guard = guard + 1;
			var j = htmlText.indexOf('"', i + 10);
			var k = htmlText.indexOf("tt-main-stoparea-title", i);
			if (j < 0 || k < 0) break;
			var l = htmlText.indexOf("<", k);
			if (l < 0) break;
			var href = htmlText.substring(i + 9, j);
			var stoparea = decodeEntities(htmlText.substring(k + 24, l));
			var stoptype = "";
			var naam = "";
			var kb = htmlText.indexOf("<b>", l);
			if (kb > 0) {
				var lb = htmlText.indexOf("</b>", kb);
				var ldiv = htmlText.indexOf("</div>", kb);
				if (lb > 0 && ldiv > lb) {
					stoptype = decodeEntities(htmlText.substring(kb + 3, lb));
					naam = trimSpaces(decodeEntities(htmlText.substring(lb + 4, ldiv)));
				}
			}
			result.push({ "href": href, "stoparea": stoparea, "stoptype": stoptype, "naam": naam });
			i = htmlText.indexOf("<a href", i + 10);
		}
		return result;
	}

	function getMode(text) {
		switch (text) {
			case "Bus": return "Bus";
			case "Met": return "Metro";
			case "Tra": return "Tram";
			case "Vee": return "Boot";
			default: break;
		}
		return "?";
	}

	function searchHaltes(searchStr) {
		var xmlhttp = new XMLHttpRequest();
		ovFetchRequest = xmlhttp;
		ovFetchWatchdog.restart();
		xmlhttp.onreadystatechange = function() {
			if (xmlhttp.readyState == 4) {
				ovFetchWatchdog.stop();
				ovFetchRequest = null;
				if (xmlhttp.status == 200) {
					haltes = parseHaltes(xmlhttp.responseText);
				}
			}
		}
		xmlhttp.open("GET", "https://drgl.nl/searchengine?query=" + searchStr, true);
		xmlhttp.send();
	}

	function getOV() {
		var xmlhttp = new XMLHttpRequest();
		ovFetchRequest = xmlhttp;
		ovFetchWatchdog.restart();
		xmlhttp.onreadystatechange = function() {
			if (xmlhttp.readyState == 4) {
				ovFetchWatchdog.stop();
				ovFetchRequest = null;
				if (xmlhttp.status == 200) {
					departures = parseDepartures(xmlhttp.responseText);
					updateTileDepartures();
				}
			}
		}
		xmlhttp.open("GET", "https://drgl.nl" + ovHalte, true);
		xmlhttp.send();
	}

	// tile rows: first 3 departures that pass the destination filter.
	// computed here so the tile updates on every refresh - it used to depend
	// on the departures screen having been shown at least once.
	// tijd is cleaned to plain HH:MM; the delay suffix ("+3"/"-2") becomes its
	// own field so the tile can color the time without wasting width.
	function updateTileDepartures() {
		var rows = [];
		var mode = getMode(screenTitle.substring(0, 3));
		for (var i = 0; i < departures.length && rows.length < 3; i++) {
			if (filter === "" || departures[i]["richting"].indexOf(filter) > -1) {
				var tijd = departures[i]["tijd"];
				var sp = tijd.indexOf(" ");
				rows.push({
					"tijd": sp > 0 ? tijd.substring(0, sp) : tijd,
					"delay": sp > 0 ? trimSpaces(tijd.substring(sp + 1)) : "",
					"lijn": departures[i]["lijn"],
					"richting": departures[i]["richting"],
					"mode": mode
				});
			}
		}
		tileDepartures = rows;
	}

	Timer  {
		id: ovTimer
		interval: 120000 // retrieve refreshed info every 2 minutes
		running: false
		repeat: true
		onTriggered: {
			if (ovHalte !== "") getOV();
		}
	}

	// xhr.timeout/ontimeout are unreliable on this Qt5 build - a watchdog
	// Timer is the real bound. On timeout the abort leaves the last data in place.
	Timer {
		id: ovFetchWatchdog
		interval: 12000
		repeat: false
		onTriggered: {
			if (ovFetchRequest !== null) {
				console.log("Ov: fetch watchdog fired, request aborted");
				ovFetchRequest.abort();
				ovFetchRequest = null;
			}
		}
	}
}
