import QtQuick 2.1
import qb.components 1.0

Tile {
	id: ovTile

	onClicked: {
		app.ovScreen.show();
	}

	// mode word once, small, above the rows - repeating it per row wasted width
	Text {
		id: tileMode
		text: app.tileDepartures.length > 0 ? app.tileDepartures[0]["mode"] : ""
		visible: text !== ""
		anchors {
			top: parent.top
			topMargin: isNxt ? 12 : 10
			left: parent.left
			leftMargin: isNxt ? 16 : 12
		}
		font {
			family: qfont.semiBold.name
			pixelSize: isNxt ? 17 : 14
		}
		color: (typeof dimmableColors !== 'undefined') ? dimmableColors.waTileTextColor : colors.waTileTextColor
	}

	Column {
		id: departureCol
		spacing: isNxt ? 10 : 7
		anchors {
			top: parent.top
			topMargin: isNxt ? 42 : 34
			horizontalCenter: parent.horizontalCenter
		}

		Repeater {
			model: app.tileDepartures

			Item {
				id: depRow
				width: isNxt ? 228 : 178
				height: isNxt ? 36 : 28

				property color tileColor: (typeof dimmableColors !== 'undefined') ? dimmableColors.waTileTextColor : colors.waTileTextColor

				// line number, right-aligned so 1/9 and 17/19 line up
				Text {
					id: rowLine
					text: modelData["lijn"]
					anchors {
						left: parent.left
						verticalCenter: parent.verticalCenter
					}
					width: isNxt ? 36 : 28
					horizontalAlignment: Text.AlignRight
					elide: Text.ElideRight
					font {
						family: qfont.bold.name
						pixelSize: isNxt ? 24 : 19
					}
					color: depRow.tileColor
				}

				Text {
					id: rowDest
					text: modelData["richting"]
					anchors {
						left: rowLine.right
						leftMargin: isNxt ? 12 : 9
						right: rowTime.left
						rightMargin: isNxt ? 12 : 9
						verticalCenter: parent.verticalCenter
					}
					elide: Text.ElideRight
					font {
						family: qfont.semiBold.name
						pixelSize: isNxt ? 17 : 13
					}
					color: depRow.tileColor
				}

				// clean HH:MM; the delay suffix lives in modelData["delay"],
				// red when it starts with "+" (te laat), green otherwise
				Text {
					id: rowTime
					text: modelData["tijd"]
					anchors {
						right: parent.right
						verticalCenter: parent.verticalCenter
					}
					font {
						family: qfont.bold.name
						pixelSize: isNxt ? 21 : 17
					}
					color: modelData["delay"].indexOf("+") === 0 ? "#FF0000" : "#00FF00"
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
