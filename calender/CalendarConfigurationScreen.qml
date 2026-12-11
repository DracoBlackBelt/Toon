import QtQuick 2.1
import qb.components 1.0

Screen {
	id: calendarConfigurationScreen

	screenTitle: "Kalender configuratie"

	onShown: {
		addCustomTopRightButton("Opslaan");
		app.readSettings();		// pick up calendars added by editing the settings file on the device
		enableNotificationsToggle.isSwitchedOn = (app.showNotificationSetting == "Yes");
		enableColorsToggle.isSwitchedOn = (app.showColorsSetting == "Yes");
		enableDimExtendedToggle.isSwitchedOn = (app.showDimTileExtended == "Yes");
		refreshIntervalLabel.inputText = app.refreshIntervalInMinutes;
		refreshCalendarModel();
	}

	// the configured calendars; new calendars are added by editing
	// /mnt/data/tsc/calendar.userSettings.json on the device (over ssh), there is no on-screen input

	function refreshCalendarModel() {
		urlModel.clear();
		var urls = app.calendarSettingsJson['Calendar_URL'];
		if (!(urls instanceof Array)) urls = [];
		for (var i = 0; i < urls.length; i++) {
			urlModel.append({urlName: urls[i], urlColor: app.colorCodes(colorStrForIndex(i))});
		}
	}

	function colorStrForIndex(index) {		// calendars beyond the tenth share the last color
		return (index > 9) ? "9" : index.toString();
	}

	onCustomButtonClicked: {
		hide();
		app.saveSettings();
		app.startOrRefresh();		// fetch the calendars again so changed settings are visible at once
	}

	function saveRefreshIntervalLabel(text) {

		if (text) {
			app.refreshIntervalInMinutes = app.clampRefreshInterval(parseInt(text));
			refreshIntervalLabel.inputText = app.refreshIntervalInMinutes;
		}
	}


	function validateRefreshIntervalLabel(text, isFinalString) {
		if (isFinalString) {
			if (parseInt(text) > 9)
				return null;
			else
				return {title: "Ongeldige invoer", content: "aantal minuten moet minimaal 10 zijn"};
		}
		return null;
	}


	Text {
		id: enableNotificationsLabel
		width: isNxt ? 400 : 320
		height: isNxt ? 44 : 35
		text: "Herinneringen weergeven als notificaties?"
		anchors {
			left: parent.left
			leftMargin : 10
			top: parent.top
			topMargin : 30
		}
		font {
			family: qfont.regular.name
			pixelSize: isNxt ? 20 : 15		}
	}

	OnOffToggle {
		id: enableNotificationsToggle
		height: isNxt ? 45 : 36
		anchors.left: enableNotificationsLabel.right
		anchors.leftMargin: 10
		anchors.top: enableNotificationsLabel.top
		leftIsSwitchedOn: false
		onSelectedChangedByUser: {
			if (isSwitchedOn) {
				app.showNotificationSetting = "Yes"
			} else {
				app.showNotificationSetting = "No"
			}
		}
	}

	Text {
		id: enableColorsLabel
		width: isNxt ? 400 : 320
		height: isNxt ? 44 : 35
		text: "Kalenderkleuren weergeven bij afspraken?"
		anchors {
			left: enableNotificationsToggle.right
			leftMargin: isNxt ? 15 : 12
			top: enableNotificationsLabel.top
		}
		font {
			family: qfont.regular.name
			pixelSize: isNxt ? 20 : 15		}
	}

	OnOffToggle {
		id: enableColorsToggle
		height: isNxt ? 45 : 36
		anchors.left: enableColorsLabel.right
		anchors.leftMargin: 10
		anchors.top: enableColorsLabel.top
		leftIsSwitchedOn: false
		onSelectedChangedByUser: {
			if (isSwitchedOn) {
				app.showColorsSetting = "Yes"
			} else {
				app.showColorsSetting = "No"
			}
		}
	}

	Text {
		id: enableDimExtendedLabel
		width: isNxt ? 400 : 320
		height: isNxt ? 44 : 35
		text: "Drie regels op tegel in dim stand?"
		anchors {
			left: enableNotificationsLabel.left
			top: enableNotificationsLabel.bottom
			topMargin : 10
		}
		font {
			family: qfont.regular.name
			pixelSize: isNxt ? 20 : 15		}
	}

	OnOffToggle {
		id: enableDimExtendedToggle
		height: isNxt ? 45 : 36
		anchors.left: enableDimExtendedLabel.right
		anchors.leftMargin: 10
		anchors.top: enableDimExtendedLabel.top
		leftIsSwitchedOn: false
		onSelectedChangedByUser: {
			if (isSwitchedOn) {
				app.showDimTileExtended = "Yes"
			} else {
				app.showDimTileExtended = "No"
			}
		}
	}

	Text {
		id: addCalendarHint
		width: isNxt ? 390 : 310
		text: "Kalender toevoegen: pas op de Toon het bestand calendar.userSettings.json aan (via ssh)"
		wrapMode: Text.WordWrap
		anchors {
			left: enableDimExtendedToggle.right
			leftMargin: isNxt ? 15 : 12
			top: enableDimExtendedLabel.top
		}
		font {
			family: qfont.regular.name
			pixelSize: isNxt ? 15 : 12		}
	}

	EditTextLabel4421 {
		id: refreshIntervalLabel
		width: isNxt ? 575 : 460
		height: isNxt ? 44 : 35
		leftTextAvailableWidth: isNxt ? 500 : 400
		leftText: "Ververs interval in minuten:"

		anchors {
			left: enableDimExtendedLabel.left
			top: enableDimExtendedLabel.bottom
			topMargin : 10
		}

		onClicked: {
			qnumKeyboard.open("Voer het aantal minuten in:", refreshIntervalLabel.inputText, refreshIntervalLabel, 1 , saveRefreshIntervalLabel, validateRefreshIntervalLabel);
			qnumKeyboard.maxTextLength = 2;
			qnumKeyboard.state = "num_integer_clear_backspace";
		}
	}

	Text {
		id: urlListLabel
		text: "Geconfigureerde kalenders:"
		anchors {
			left: refreshIntervalLabel.left
			top: refreshIntervalLabel.bottom
			topMargin : 30
		}
		font {
			family: qfont.bold.name
			pixelSize: isNxt ? 20 : 15		}
	}

	Rectangle {
		id: gridBack
		height: isNxt ? 265 : 210
		width: isNxt ? 1000 : 780
		color: "#FFFFFF"
		anchors {
			top: urlListLabel.bottom
			topMargin: 20
			left: urlListLabel.left
		}
       		visible: true
	}

	GridView {
		id: urlListGridView

		model: urlModel
		delegate: CalendarConfigurationScreenDelegate {}

		cellWidth: isNxt ? 500 : 400
		cellHeight: isNxt ? 50 : 40

		interactive: false
		flow: GridView.TopToBottom

		anchors {
			fill: gridBack
			topMargin: 10
			leftMargin: 10
		}
	}

	ListModel {
		id: urlModel
	}
}
