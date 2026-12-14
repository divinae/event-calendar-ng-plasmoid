import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

import "Shared.js" as Shared
import "Moon.js" as Moon

// The Day view's moon (Moon.dayInfo, worked out here): the shown day's phase as the chosen picture
// (Weather Icons, outlined, emoji or drawn), how much of it is lit, when it rises and sets at the weather's place (when there is one),
// and the next full or new moon. "Moon" as the card's title, like the weather card's "Weather".
ColumnLayout {
	id: panel

	property date day: new Date()
	property real latitude: NaN // The weather's place; NaN: no rise and set
	property real longitude: NaN

	property bool active: true // Worked out only while shown (off by default)
	// The day's start: the day passed can be the current time, ticking (the same day: no change).
	readonly property double dayStart: new Date(day.getFullYear(), day.getMonth(), day.getDate()).getTime()
	readonly property var info: active ? Moon.dayInfo(new Date(dayStart), latitude, longitude)
		: { fraction: 0, phase: 0, glyph: 0, phaseKey: 'new', mainAt: null, next: null, riseSet: null }
	readonly property string moonStyle: plasmoid.configuration.dayMoonStyle || 'font'
	readonly property real dimOpacity: appletConfig.darkTheme ? 0.75 : 0.9

	spacing: Kirigami.Units.smallSpacing

	function phaseName(key) {
		switch (key) {
		case 'new': return i18nc("moon phase", "New moon")
		case 'waxingCrescent': return i18nc("moon phase", "Waxing crescent")
		case 'firstQuarter': return i18nc("moon phase", "First quarter")
		case 'waxingGibbous': return i18nc("moon phase", "Waxing gibbous")
		case 'full': return i18nc("moon phase", "Full moon")
		case 'waningGibbous': return i18nc("moon phase", "Waning gibbous")
		case 'lastQuarter': return i18nc("moon phase", "Last quarter")
		default: return i18nc("moon phase", "Waning crescent")
		}
	}
	function timeText(date) {
		return Shared.formatTime(date, appletConfig.timeFormat)
	}
	readonly property string riseSetText: {
		var rs = info.riseSet
		if (!rs) {
			return ""
		} else if (rs.alwaysUp) {
			return i18nc("the moon", "Up all day")
		} else if (rs.alwaysDown) {
			return i18nc("the moon", "Down all day")
		} else if (rs.rise && rs.set) {
			return rs.rise < rs.set
				? i18nc("the moon, %1 and %2 = times", "Rises %1, sets %2", timeText(rs.rise), timeText(rs.set))
				: i18nc("the moon, %1 and %2 = times", "Sets %1, rises %2", timeText(rs.set), timeText(rs.rise))
		}
		return rs.rise ? i18nc("the moon, %1 = time", "Rises %1", timeText(rs.rise))
			: i18nc("the moon, %1 = time", "Sets %1", timeText(rs.set))
	}
	readonly property string nextText: {
		var next = info.next
		if (!next) {
			return ""
		}
		var date = Qt.locale().toString(next.at, "ddd d MMM")
		return next.key === 'full' ? i18nc("%1 = date", "Full moon %1", date) : i18nc("%1 = date", "New moon %1", date)
	}

	PlasmaComponents3.Label {
		text: i18n("Moon")
		textFormat: Text.PlainText
		font.weight: Font.Bold
		font.pointSize: appletConfig.fontPoints(Kirigami.Theme.defaultFont) * 1.25
	}

	RowLayout {
		Layout.fillWidth: true
		spacing: Kirigami.Units.largeSpacing

		// The picture as chosen in Settings > Views (dayMoonStyle).
		Item {
			Layout.alignment: Qt.AlignTop
			Layout.preferredWidth: Kirigami.Units.iconSizes.large
			Layout.preferredHeight: Kirigami.Units.iconSizes.large

			FontIcon {
				anchors.fill: parent
				visible: panel.moonStyle === 'font' || panel.moonStyle === 'outline'
				source: (panel.moonStyle === 'outline' ? "moon-alt-" : "moon-") + panel.info.glyph
				showOutline: false
			}
			PlasmaComponents3.Label {
				anchors.centerIn: parent
				visible: panel.moonStyle === 'emoji'
				textFormat: Text.PlainText
				// fontconfig's emoji font: Qt's own fallback can pick an SVG-in-OpenType one (Twemoji,
				// EmojiOne) that FreeType can't draw, so nothing shows.
				font.family: "emoji"
				font.pointSize: -1
				font.pixelSize: Math.round(parent.height * 0.85)
				text: ({
					new: "\u{1F311}", waxingCrescent: "\u{1F312}", firstQuarter: "\u{1F313}", waxingGibbous: "\u{1F314}",
					full: "\u{1F315}", waningGibbous: "\u{1F316}", lastQuarter: "\u{1F317}", waningCrescent: "\u{1F318}",
				})[panel.info.phaseKey] || "\u{1F311}"
			}
			Loader {
				anchors.fill: parent
				active: panel.moonStyle === 'drawn'
				sourceComponent: MoonDisc {
					// The main phases exactly on their own day (the noon age is up to half a day off).
					phase: panel.info.mainAt ? panel.info.glyph / 28 : (panel.info.phase || 0)
					southern: panel.latitude < 0
					darkTheme: appletConfig.darkTheme
				}
			}
		}

		ColumnLayout {
			Layout.fillWidth: true
			spacing: 0

			PlasmaComponents3.Label {
				Layout.fillWidth: true
				elide: Text.ElideRight
				textFormat: Text.PlainText
				font.weight: Font.DemiBold
				text: panel.info.mainAt
					? i18nc("moon phase %1 at time %2", "%1 at %2", panel.phaseName(panel.info.phaseKey), panel.timeText(panel.info.mainAt))
					: panel.phaseName(panel.info.phaseKey)
			}
			PlasmaComponents3.Label {
				Layout.fillWidth: true
				elide: Text.ElideRight
				textFormat: Text.PlainText
				opacity: panel.dimOpacity
				text: i18nc("the moon, %1 = percent", "%1% lit", Math.round(panel.info.fraction * 100))
			}
			PlasmaComponents3.Label {
				Layout.fillWidth: true
				visible: !!panel.riseSetText
				elide: Text.ElideRight
				textFormat: Text.PlainText
				opacity: panel.dimOpacity
				text: panel.riseSetText
			}
			PlasmaComponents3.Label {
				Layout.fillWidth: true
				visible: !!panel.nextText
				elide: Text.ElideRight
				textFormat: Text.PlainText
				opacity: panel.dimOpacity
				text: panel.nextText
			}
		}
	}
}
