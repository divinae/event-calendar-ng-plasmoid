import QtQuick

// The moon drawn as it looks: its lit part at the exact phase, shaded like a sphere, with the maria
// (the dark seas) where they are, and the dark part faintly lit by earthshine. Turned upside down
// south of the equator, where the moon is seen that way round.
Canvas {
	id: disc

	property real phase: 0 // 0 new, 0.25 first quarter, 0.5 full, 0.75 last quarter
	property bool southern: false
	property bool darkTheme: true

	// The maria, on a unit disc (x right, y down) as seen from the north: [x, y, rx, ry].
	readonly property var maria: [
		[-0.55, -0.05, 0.32, 0.45], // Oceanus Procellarum
		[-0.25, -0.38, 0.27, 0.24], // Imbrium
		[-0.05, -0.68, 0.42, 0.09], // Frigoris
		[0.18, -0.36, 0.16, 0.15], // Serenitatis
		[0.32, -0.08, 0.20, 0.18], // Tranquillitatis
		[0.67, -0.27, 0.10, 0.10], // Crisium
		[0.55, 0.12, 0.12, 0.18], // Fecunditatis
		[0.35, 0.30, 0.09, 0.09], // Nectaris
		[-0.18, 0.35, 0.16, 0.13], // Nubium
		[-0.48, 0.36, 0.09, 0.09], // Humorum
	]

	onPhaseChanged: requestPaint()
	onSouthernChanged: requestPaint()
	onDarkThemeChanged: requestPaint()
	onWidthChanged: requestPaint()
	onHeightChanged: requestPaint()

	function paintDisc(ctx, r, light, mare) {
		var g = ctx.createRadialGradient(-r * 0.3, -r * 0.3, 0, 0, 0, r)
		g.addColorStop(0, light[0])
		g.addColorStop(1, light[1])
		ctx.fillStyle = g
		ctx.beginPath()
		ctx.arc(0, 0, r, 0, 2 * Math.PI)
		ctx.fill()
		// Each mare soft edged: a radial gradient fading out, in its own ellipse.
		maria.forEach(function(m) {
			ctx.save()
			ctx.translate(m[0] * r, m[1] * r)
			ctx.scale(m[2], m[3])
			var mg = ctx.createRadialGradient(0, 0, 0, 0, 0, r)
			mg.addColorStop(0, mare)
			mg.addColorStop(0.45, mare)
			mg.addColorStop(1, Qt.rgba(mare.r, mare.g, mare.b, 0))
			ctx.fillStyle = mg
			ctx.beginPath()
			ctx.arc(0, 0, r, 0, 2 * Math.PI)
			ctx.fill()
			ctx.restore()
		})
	}

	onPaint: {
		var ctx = getContext("2d")
		ctx.reset()
		var r = Math.min(width, height) / 2 - 1
		if (r <= 0) {
			return
		}
		ctx.translate(width / 2, height / 2)
		if (southern) {
			ctx.rotate(Math.PI)
		}
		var p = ((phase % 1) + 1) % 1

		// The dark part: earthshine, a little lighter than the background.
		paintDisc(ctx, r, darkTheme ? ["#41454d", "#2c2f35"] : ["#5b5f68", "#3a3d44"], Qt.rgba(0, 0, 0, 0.12))

		// The lit part: the bright limb's half disc and the terminator, a half ellipse.
		var waxing = p <= 0.5
		var k = Math.cos(2 * Math.PI * (waxing ? p : 1 - p)) // 1 new .. 0 quarter .. -1 full
		if (Math.abs(k) < 0.001) {
			k = 0.001
		}
		if (p > 0.005 && p < 0.995) {
			ctx.save()
			ctx.beginPath()
			ctx.save()
			if (!waxing) {
				ctx.scale(-1, 1)
			}
			ctx.arc(0, 0, r, -Math.PI / 2, Math.PI / 2, false) // the limb, top to bottom on the right
			ctx.scale(k, 1)
			ctx.arc(0, 0, r, Math.PI / 2, -Math.PI / 2, true) // the terminator, back up
			ctx.restore()
			ctx.closePath()
			ctx.clip()
			paintDisc(ctx, r, ["#fffef8", "#cfccc2"], Qt.rgba(0.45, 0.46, 0.5, 0.22))
			ctx.restore()
		}

		// A thin rim, so a new moon still shows where it is.
		ctx.strokeStyle = darkTheme ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.2)
		ctx.lineWidth = 1
		ctx.beginPath()
		ctx.arc(0, 0, r, 0, 2 * Math.PI)
		ctx.stroke()
	}
}
