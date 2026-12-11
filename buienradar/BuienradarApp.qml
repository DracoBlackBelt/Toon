import QtQuick 2.1
import qb.components 1.0
import qb.base 1.0
import FileIO 1.0
import "buienradar.js" as BuienradarJS

App {
	id: buienradarApp
	objectName: "BuienradarApp"

		// default weerstation after cold boot if no saved location exists
	property string location : "6344";

	property url tileUrl : "BuienradarTile.qml"
	property url thumbnailIcon: "qrc:/tsc/buienradar.png"
	property string timeStr

	property variant stationArray : []
	property int indexStation

	property string temperatuurGC
	property string gevoelstemperatuur
	property string windsnelheidBF
	property string windrichting
	property string icoonlink
	property string icoonid
	property string icoonzin
	property string icoonimageDim
	property string luchtvochtigheid
	property string luchtdruk
	property string zonopkomst
	property string zononder

	// user settings from config file
	property variant buienradarSettingsJson : {}

	FileIO {
		id: buienradarSettingsFile
		source: "file:///mnt/data/tsc/buienradar.userSettings.json"
 	}

	QtObject {
		id: p

		property variant pendingBuienradar: null
	}


	function init() {
		registry.registerWidget("tile", tileUrl, this, null, {thumbLabel: qsTr("Buienradar"), thumbIcon: thumbnailIcon, thumbCategory: "general", thumbWeight: 30, baseTileWeight: 10, thumbIconVAlignment: "center"});
	}

	Component.onCompleted: {

		//read user settings

		try {
			buienradarSettingsJson = JSON.parse(buienradarSettingsFile.read());
			if (buienradarSettingsJson['selectedStation']) location = buienradarSettingsJson['selectedStation'];
		} catch(e) {
			console.log("Buienradar: Error reading user settings: " + e);
		}
	}

	function updateBuienradar() {

		timeStr = i18n.dateTime(new Date().getTime(), i18n.time_yes);

		var xmlhttp = new XMLHttpRequest();
		xmlhttp.onreadystatechange=function() {

			if (xmlhttp.readyState == 4) {
				p.pendingBuienradar = null;
				buienradarWatchdog.stop();
				if (xmlhttp.status == 200) {

					var brJson = JSON.parse(xmlhttp.responseText);
					indexStation = -1;

						// rebuild the station array from scratch each fetch

					var tmpStationArray = [];
					var metingen = brJson['actual']['stationmeasurements'];

					for (var i=0; i < metingen.length; i++) {
						var stationName = metingen[i]['stationname'];
						tmpStationArray[i] = stationName.length > 12 ? stationName.slice(12) : stationName;
						if (location == metingen[i]['stationid']) indexStation = i;
					}

					stationArray = tmpStationArray;

						// read specific selected location weather data

					if ( indexStation > -1 ) {
						var meting = metingen[indexStation];

							// save actual temp for use in TemperatureLogger app

						var doc2 = new XMLHttpRequest();
						doc2.open("PUT", "file:///var/volatile/tmp/actualBuienradarTemp.txt");
						doc2.send(meting['temperature'] + ":" + meting['timestamp']);

						windsnelheidBF = meting['windspeedBft'];
						windrichting = (typeof meting['winddirection'] === "string") ? meting['winddirection'].toUpperCase() : "";
						luchtdruk = meting['airpressure'];
						temperatuurGC = meting['temperature'];
						gevoelstemperatuur = meting['feeltemperature'];
						luchtvochtigheid = meting['humidity'];

						icoonzin = meting['weatherdescription'];
						var tmpUrl = meting['iconurl'].split("/");
						icoonid = tmpUrl[tmpUrl.length - 1].substring(0, tmpUrl[tmpUrl.length - 1].length - 4);
						icoonlink = "qrc:/tsc/" + icoonid + ".png";

						zonopkomst = brJson['actual']['sunrise'];
						zononder = brJson['actual']['sunset'];

							// link to icon image for dim mode

						icoonimageDim = BuienradarJS.parseWeatherIdAndText("file:///qmf/qml/apps/buienradar/drawables/Dim", icoonid, icoonzin, zonopkomst, zononder, timeStr);
					}
				} else {
					console.log("Buienradar: updateBuienradar failed with status: " + xmlhttp.status);
				}
			}
		}
		p.pendingBuienradar = xmlhttp;
		xmlhttp.open("GET", "https://data.buienradar.nl/2.0/feed/json", true);
		xmlhttp.send();
		buienradarWatchdog.restart();
	}

	Timer {
		id: datetimeTimer
		interval: 600000
		triggeredOnStart: true
		running: true
		repeat: true
		onTriggered: updateBuienradar()
	}

	Timer {
		id: buienradarWatchdog
		interval: 90000
		repeat: false
		onTriggered: {
			if (p.pendingBuienradar) {
				console.log("Buienradar: updateBuienradar timed out; aborting request");
				p.pendingBuienradar.abort();
				p.pendingBuienradar = null;
			}
		}
	}
}
