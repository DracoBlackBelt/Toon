import QtQuick 2.1
import qb.components 1.0

Tile {
	id: ovTile

	onClicked: {
		app.ovScreen.show();
	}

	Column {
		id: departureCol
		spacing: isNxt ? 10 : 7
		anchors {
			top: parent.top
			topMargin: isNxt ? 32 : 26
			horizontalCenter: parent.horizontalCenter
		}

		Repeater {
			model: app.tileDepartures

			Item {
				id: depRow
				width: isNxt ? 226 : 176
				height: isNxt ? 30 : 24

				property color tileColor: (typeof dimmableColors !== 'undefined') ? dimmableColors.waTileTextColor : colors.waTileTextColor

				Text {
					id: rowLine
					text: modelData["mode"] + " " + modelData["lijn"]
					anchors {
						left: parent.left
						verticalCenter: parent.verticalCenter
					}
					width: isNxt ? 70 : 55
					elide: Text.ElideRight
					font {
						family: qfont.bold.name
						pixelSize: isNxt ? 20 : 16
					}
					color: depRow.tileColor
				}

				Text {
					id: rowDest
					text: modelData["richting"]
					anchors {
						left: rowLine.right
						leftMargin: isNxt ? 8 : 6
						right: rowTime.left
						rightMargin: isNxt ? 8 : 6
						verticalCenter: parent.verticalCenter
					}
					elide: Text.ElideRight
					font {
						family: qfont.bold.name
						pixelSize: isNxt ? 16 : 13
					}
					color: depRow.tileColor
				}

				Text {
					id: rowTime
					text: modelData["tijd"]
					anchors {
						right: parent.right
						verticalCenter: parent.verticalCenter
					}
					font {
						family: qfont.bold.name
						pixelSize: isNxt ? 20 : 16
					}
					color: modelData["tijd"].indexOf("+") < 0 ? "#00FF00" : "#FF0000"
				}
			}
		}
	}

	Text {
		id: tileNoData
		visible: app.tileDepartures.length === 0
		text: "Geen vertrektijden"
		anchors {
			top: parent.top
			topMargin: isNxt ? 60 : 48
			horizontalCenter: parent.horizontalCenter
		}
		font {
			family: qfont.bold.name
			pixelSize: isNxt ? 18 : 14
		}
		color: (typeof dimmableColors !== 'undefined') ? dimmableColors.waTileTextColor : colors.waTileTextColor
	}

	Text {
		id: tileStop
		text: app.screenTitle
		anchors {
			bottom: parent.bottom
			bottomMargin: isNxt ? 25 : 20
			horizontalCenter: parent.horizontalCenter
		}
		font {
			family: qfont.bold.name
			pixelSize: isNxt ? 15 : 12
		}
		color: (typeof dimmableColors !== 'undefined') ? dimmableColors.waTileTextColor : colors.waTileTextColor
	}
}
