.pragma library

.import "Shared.js" as Shared

// Moving a whole series of a recurring event by as much as one of its occurrences moved.
// Used by the event editor and by dragging an occurrence in the week view.

// The instant of a Google start / end object. All-day dates are local midnight.
function instant(obj) {
	if (obj.dateTime) {
		return new Date(obj.dateTime).getTime()
	}
	return Shared.parseLocalDate(obj.date).getTime()
}

function isMidnight(d) {
	return d.getTime() === Shared.startOfDay(d).getTime()
}

// "2026-11-03T10:00:00": a local time without offset (a floating time for CalDAV).
function localDateTimeString(d) {
	var pad = function(n) { return (n < 10 ? '0' : '') + n }
	return Shared.localDateString(d) + 'T' + pad(d.getHours()) + ':' + pad(d.getMinutes()) + ':' + pad(d.getSeconds())
}

// New start / end objects for `series` (the recurring event), when its occurrence that started
// at `occurrenceStart` (a Date) gets the times `start` / `end` (Google objects). The days the
// occurrence moved and its new time of day are applied to the series start in local time, so a
// daylight saving change between the two dates doesn't shift the hour. Timed events keep the
// series' time zone, or get `timeZone` (Google needs one to expand a recurring event). With
// neither (a CalDAV series in floating time) they stay floating: local wall-clock times.
function shiftedTimes(series, occurrenceStart, start, end, timeZone) {
	var newStart = new Date(instant(start))
	var dayShift = Math.round((Shared.startOfDay(newStart) - Shared.startOfDay(new Date(occurrenceStart))) / 86400000)
	var duration = instant(end) - instant(start)
	var seriesStart = new Date(instant(series.start))
	seriesStart.setDate(seriesStart.getDate() + dayShift)
	seriesStart.setHours(newStart.getHours(), newStart.getMinutes(), 0, 0)
	// Whole days (dates, or an all-day out of office's midnights): on a daylight saving day the
	// length in ms isn't a multiple of 24 h.
	var newEnd = new Date(instant(end))
	var wholeDays = start.date || (isMidnight(newStart) && isMidnight(newEnd))
	var seriesEnd = wholeDays ? Shared.addDays(seriesStart, Math.round(duration / 86400000)) : new Date(seriesStart.getTime() + duration)
	if (start.date) {
		return {
			start: { date: Shared.localDateString(seriesStart) },
			end: { date: Shared.localDateString(seriesEnd) },
		}
	}
	var zone = (series.start && series.start.timeZone) || timeZone
	if (!zone) {
		return {
			start: { dateTime: localDateTimeString(seriesStart) },
			end: { dateTime: localDateTimeString(seriesEnd) },
		}
	}
	return {
		start: { dateTime: seriesStart.toISOString(), timeZone: zone },
		end: { dateTime: seriesEnd.toISOString(), timeZone: zone },
	}
}
