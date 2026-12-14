import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

import "ForecastChart.js" as ForecastChart
import "Shared.js" as Shared
import "WeatherIcons.js" as WeatherIcons

// The Weather panel's next days as columns (Settings > Weather > Forecast > Fancy): each day's high
// and low as a bar on one scale for all, colored by the temperature; behind it a bar for the chance
// of rain (else its amount), the snow or the wind, chosen in the menu above (or by right click); under
// it that value, the icon and the day. As many days as fit side by side, a week at most.
ColumnLayout {
	id: columns

	property var days: [] // Daily items (WeatherApi.js)
	property bool largeIcons: false
	property real availableHeight: Infinity // The room it has: the plot shrinks to it, down to minPlotHeight

	readonly property string units: plasmoid.configuration.weatherUnits
	readonly property var metrics: ForecastChart.dayMetrics(days)
	readonly property string metric: metrics.indexOf(plasmoid.configuration.weatherForecastMetric) >= 0
		? plasmoid.configuration.weatherForecastMetric : 'rain'
	readonly property bool asChance: ForecastChart.rainAsChance(days)
	readonly property real minColumnWidth: Kirigami.Units.gridUnit * 2.2
	readonly property int shownCount: Math.max(1, Math.min(days.length, 7, Math.floor(width / minColumnWidth)))
	readonly property var shown: days.slice(0, shownCount)
	readonly property real scale: ForecastChart.dayScale(shown, metric, asChance)
	readonly property real tempHigh: shown.reduce(function(max, day) { return Math.max(max, day.temp.max) }, -Infinity)
	readonly property real tempLow: shown.reduce(function(min, day) { return Math.min(min, day.temp.min) }, Infinity)
	readonly property color barColor: Kirigami.Theme.linkColor
	readonly property real labelHeight: Math.ceil(fontMetrics.height)
	readonly property real iconSize: largeIcons ? Kirigami.Units.iconSizes.medium : Kirigami.Units.iconSizes.smallMedium
	// All but the plot: the menu's row, and under the bars the value, the icon and the day.
	readonly property real fixedHeight: (metrics.length > 1 ? metricButton.implicitHeight + spacing : 0)
		+ 2 * labelHeight + iconSize + 3 * Kirigami.Units.smallSpacing
	readonly property real minPlotHeight: Kirigami.Units.gridUnit * 4
	readonly property real minimumHeight: fixedHeight + minPlotHeight
	readonly property real plotHeight: Math.max(minPlotHeight, Math.min(Kirigami.Units.gridUnit * 8, availableHeight - fixedHeight))

	spacing: Kirigami.Units.smallSpacing

	FontMetrics {
		id: fontMetrics
		font.pointSize: Kirigami.Theme.smallFont.pointSize
	}

	function metricText(key) {
		switch (key) {
		case 'snow': return units === 'imperial' ? i18nc("weather forecast bars", "Snow (in)") : i18nc("weather forecast bars", "Snow (cm)")
		case 'wind': return units === 'imperial' ? i18nc("weather forecast bars", "Wind (mph)") : i18nc("weather forecast bars", "Wind (km/h)")
		default: return asChance ? i18nc("weather forecast bars", "Rain (%)")
			: units === 'imperial' ? i18nc("weather forecast bars", "Rain (in)") : i18nc("weather forecast bars", "Rain (mm)")
		}
	}
	// A day's value under its bar: whole numbers, the snow and the rain amount with one decimal below 10,
	// the rain in inches with two below 1.
	function valueText(day) {
		var value = ForecastChart.dayValue(day, metric, asChance)
		var rainAmount = metric === 'rain' && !asChance
		if (metric === 'snow' && units === 'imperial') {
			value = value / 2.54
		} else if (rainAmount && units === 'imperial') {
			value = value / 25.4
		}
		var decimals = rainAmount && units === 'imperial' && value > 0 && value < 1 ? 2
			: (metric === 'snow' || rainAmount) && value > 0 && value < 10 ? 1 : 0
		return Number(value).toLocaleString(Qt.locale(), 'f', decimals)
	}
	function chooseMetric(key) {
		plasmoid.configuration.weatherForecastMetric = key
	}

	// The bars' menu: what they show, right aligned above them.
	PlasmaComponents3.ToolButton {
		id: metricButton
		Layout.alignment: Qt.AlignRight
		visible: columns.metrics.length > 1
		flat: true
		font.pointSize: Kirigami.Theme.smallFont.pointSize
		text: columns.metricText(columns.metric) + " ▾"
		onClicked: metricMenu.popup(metricButton, 0, metricButton.height)
	}
	PlasmaComponents3.Menu {
		id: metricMenu
		Repeater {
			model: columns.metrics
			PlasmaComponents3.MenuItem {
				text: columns.metricText(modelData)
				checkable: true
				checked: modelData === columns.metric
				autoExclusive: true
				onTriggered: columns.chooseMetric(modelData)
			}
		}
	}

	Item {
		id: plot
		Layout.fillWidth: true
		Layout.preferredHeight: columns.plotHeight + columns.labelHeight + Kirigami.Units.smallSpacing
			+ columns.iconSize + columns.labelHeight + 2 * Kirigami.Units.smallSpacing

		MouseArea {
			anchors.fill: parent
			acceptedButtons: Qt.RightButton
			enabled: columns.metrics.length > 1
			onClicked: function(mouse) { metricMenu.popup(plot, mouse.x, mouse.y) }
		}

		Row {
			anchors.fill: parent
			Repeater {
				model: columns.shown
				Item {
					id: column
					readonly property date date: new Date(modelData.dt * 1000)
					readonly property bool weekend: date.getDay() === 0 || date.getDay() === 6
					readonly property bool isToday: Shared.isSameDate(date, new Date())
					// The temperature bar's ends: the high and the low on one scale, room for the labels.
					readonly property real labelRoom: columns.labelHeight + 2
					function tempY(temp) {
						var span = columns.tempHigh - columns.tempLow
						var top = labelRoom
						var height = columns.plotHeight - 2 * labelRoom
						return top + (span > 0 ? height * (columns.tempHigh - temp) / span : height / 2)
					}
					readonly property real highY: tempY(modelData.temp.max)
					readonly property real lowY: Math.max(highY + 4, tempY(modelData.temp.min))

					width: plot.width / columns.shownCount
					height: plot.height

					// The weekend, faintly shaded
					Rectangle {
						visible: column.weekend
						x: 1
						width: parent.width - 2
						height: columns.plotHeight
						radius: Kirigami.Units.cornerRadius
						color: Kirigami.Theme.textColor
						opacity: 0.05
					}
					// The rain, snow or wind
					Rectangle {
						readonly property real value: ForecastChart.dayValue(modelData, columns.metric, columns.asChance)
						width: Math.round(parent.width * 0.6)
						x: Math.round((parent.width - width) / 2)
						height: Math.max(1, Math.round(columns.plotHeight * Math.min(1, value / columns.scale)))
						y: columns.plotHeight - height
						radius: 2
						gradient: Gradient {
							GradientStop { position: 0; color: Qt.rgba(columns.barColor.r, columns.barColor.g, columns.barColor.b, 0.7) }
							GradientStop { position: 1; color: Qt.rgba(columns.barColor.r, columns.barColor.g, columns.barColor.b, 0.2) }
						}
					}
					// The high and the low, colored by the temperature
					Rectangle {
						width: Math.max(4, Math.round(Kirigami.Units.gridUnit * 0.35))
						radius: width / 2
						x: Math.round((parent.width - width) / 2)
						y: column.highY
						height: column.lowY - column.highY
						gradient: Gradient {
							GradientStop { position: 0; color: ForecastChart.colorAt(ForecastChart.toCelsius(modelData.temp.max, columns.units)) }
							GradientStop { position: 1; color: ForecastChart.colorAt(ForecastChart.toCelsius(modelData.temp.min, columns.units)) }
						}
					}
					PlasmaComponents3.Label {
						anchors.horizontalCenter: parent.horizontalCenter
						y: column.highY - height - 1
						textFormat: Text.PlainText
						font.pointSize: Kirigami.Theme.smallFont.pointSize
						text: Shared.formatTemp(modelData.temp.max)
					}
					PlasmaComponents3.Label {
						anchors.horizontalCenter: parent.horizontalCenter
						y: column.lowY + 1
						textFormat: Text.PlainText
						font.pointSize: Kirigami.Theme.smallFont.pointSize
						opacity: 0.7
						text: Shared.formatTemp(modelData.temp.min)
					}

					Column {
						y: columns.plotHeight + Kirigami.Units.smallSpacing
						width: parent.width
						spacing: Kirigami.Units.smallSpacing / 2
						PlasmaComponents3.Label {
							readonly property bool some: ForecastChart.dayValue(modelData, columns.metric, columns.asChance) > 0
							anchors.horizontalCenter: parent.horizontalCenter
							textFormat: Text.PlainText
							font.pointSize: Kirigami.Theme.smallFont.pointSize
							color: some ? columns.barColor : Kirigami.Theme.disabledTextColor
							text: columns.valueText(modelData) + (columns.metric === 'rain' && columns.asChance ? "%" : "")
						}
						Kirigami.Icon {
							anchors.horizontalCenter: parent.horizontalCenter
							width: columns.iconSize
							height: columns.iconSize
							source: WeatherIcons.source(modelData.iconName, plasmoid.configuration.weatherIconStyle)
							fallback: modelData.iconName
						}
						PlasmaComponents3.Label {
							anchors.horizontalCenter: parent.horizontalCenter
							textFormat: Text.PlainText
							font.pointSize: Kirigami.Theme.smallFont.pointSize
							font.weight: column.isToday ? Font.Bold : Font.Normal
							color: column.isToday ? Kirigami.Theme.textColor : Kirigami.Theme.disabledTextColor
							// "Tue 1"
							text: Qt.locale().dayName(column.date.getDay(), Locale.ShortFormat) + " " + column.date.getDate()
						}
					}
				}
			}
		}
		// The bars' baseline
		Rectangle {
			y: columns.plotHeight
			width: parent.width
			height: 1
			color: Kirigami.Theme.textColor
			opacity: 0.2
		}
	}
}
