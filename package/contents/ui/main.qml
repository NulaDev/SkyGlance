import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    // ---------- state ----------
    property var wx: null
    property var aq: null
    property string errorText: ""
    property bool loading: false
    property int requestSeq: 0
    property int pendingRequests: 0
    property var lastUpdate: null
    property var nowTick: new Date()
    property int view: Plasmoid.configuration.defaultForecast

    // scale unit: every size in the full view is a multiple of this
    property real u: Kirigami.Units.gridUnit
    function px(k) { return Math.max(6, Math.round(u * k)) }

    readonly property var cfg: Plasmoid.configuration
    readonly property bool fahr: cfg.useFahrenheit
    readonly property string lat: cfg.latitude
    readonly property string lon: cfg.longitude
    readonly property string place: cfg.locationName

    readonly property color fg: inPanel ? Kirigami.Theme.textColor
                              : cfg.textColorMode === 1 ? "#f4f6fb"
                              : cfg.textColorMode === 2 ? "#1a1b26"
                              : cfg.textColorMode === 3 && wallLum >= 0 ? (autoDark ? "#1a1b26" : "#f4f6fb")
                              : Kirigami.Theme.textColor
    // darker accents when text is dark (bright background)
    readonly property bool lightBg: lum(fg) < 0.5
    function fgA(a) { return Qt.rgba(fg.r, fg.g, fg.b, a) }
    // secondary text stays solid unless "dim secondary text" is turned on
    readonly property color sub: cfg.dimSecondary ? fgA(cfg.secondaryOpacity / 100) : fg
    readonly property real tileA: cfg.tileOpacity / 100

    readonly property color hiColor: lightBg ? "#c8510f" : "#ff9055"
    readonly property color loColor: lightBg ? "#1c64c4" : "#5eaeff"
    readonly property color rainColor: loColor
    readonly property color sunColor: lightBg ? "#a86f00" : "#ffc857"
    readonly property color snowColor: lightBg ? "#3a78b0" : "#bfe6ff"

    readonly property string windUnit: fahr ? "mph" : "km/h"
    readonly property string currentIcon: wx ? iconFor(wx.current.weather_code, wx.current.is_day) : "weather-none-available"
    readonly property string currentTemp: wx ? fmt(wx.current.temperature_2m) : "–"
    property real shownTemp: 0
    Behavior on shownTemp { enabled: root.cfg.animations; NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    onWxChanged: if (wx) shownTemp = wx.current.temperature_2m

    preferredRepresentation: (Plasmoid.formFactor === PlasmaCore.Types.Planar
                              || Plasmoid.formFactor === PlasmaCore.Types.MediaCenter)
                             ? fullRepresentation : compactRepresentation

    Plasmoid.backgroundHints: cfg.bgStyle === 1 ? PlasmaCore.Types.StandardBackground
                                                : PlasmaCore.Types.NoBackground

    readonly property color panelColor: cfg.bgColorMode === 1 ? cfg.bgColor : Kirigami.Theme.backgroundColor

    toolTipMainText: place
    toolTipSubText: wx ? currentTemp + " · " + describe(wx.current.weather_code) : errorText

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh")
            icon.name: "view-refresh"
            onTriggered: root.refresh()
        }
    ]

    onLatChanged: { aq = null; detailKey = ""; refresh() }
    onLonChanged: { aq = null; detailKey = ""; refresh() }
    onFahrChanged: refresh()

    Timer {
        interval: Math.max(5, root.cfg.updateMinutes) * 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.nowTick = new Date()
    }

    // ---------- helpers ----------
    function fmt(v) {
        if (v === undefined || v === null) return "–"
        var r = Math.round(v)
        return (r < 0 ? "−" + (-r) : String(r)) + "°"
    }

    function describe(c) {
        var m = {
            0: i18n("Clear"), 1: i18n("Mostly clear"), 2: i18n("Partly cloudy"), 3: i18n("Overcast"),
            45: i18n("Fog"), 48: i18n("Rime fog"),
            51: i18n("Light drizzle"), 53: i18n("Drizzle"), 55: i18n("Heavy drizzle"),
            56: i18n("Freezing drizzle"), 57: i18n("Freezing drizzle"),
            61: i18n("Light rain"), 63: i18n("Rain"), 65: i18n("Heavy rain"),
            66: i18n("Freezing rain"), 67: i18n("Freezing rain"),
            71: i18n("Light snow"), 73: i18n("Snow"), 75: i18n("Heavy snow"), 77: i18n("Snow grains"),
            80: i18n("Light showers"), 81: i18n("Showers"), 82: i18n("Heavy showers"),
            85: i18n("Snow showers"), 86: i18n("Heavy snow showers"),
            95: i18n("Thunderstorm"), 96: i18n("Storm with hail"), 99: i18n("Storm with hail")
        }
        return m[c] !== undefined ? m[c] : i18n("Unknown")
    }

    function iconFor(c, isDay) {
        var n = isDay ? "" : "-night"
        if (c === 0) return "weather-clear" + n
        if (c === 1 || c === 2) return "weather-few-clouds" + n
        if (c === 3) return "weather-overcast"
        if (c === 45 || c === 48) return "weather-fog"
        if (c >= 51 && c <= 55) return "weather-showers-scattered" + n
        if (c === 56 || c === 57 || c === 66 || c === 67) return "weather-freezing-rain"
        if (c === 61 || c === 80) return "weather-showers-scattered" + n
        if (c === 63 || c === 65 || c === 81 || c === 82) return "weather-showers"
        if (c === 71 || c === 77 || c === 85) return "weather-snow-scattered" + n
        if (c === 73 || c === 75 || c === 86) return "weather-snow"
        if (c === 95) return "weather-storm" + n
        if (c === 96 || c === 99) return "weather-hail"
        return "weather-none-available"
    }

    function hm(s) { return (!s || s.length < 16) ? 0 : parseInt(s.substr(11, 2), 10) * 60 + parseInt(s.substr(14, 2), 10) }
    function dur(m) {
        var h = Math.floor(m / 60), mm = m % 60
        return h > 0 ? i18n("%1h %2m", h, mm) : i18n("%1m", mm)
    }

    function aqiInfo(v) {
        if (v === undefined || v === null) return { t: "–", c: fg }
        if (v <= 20) return { t: i18n("Good"), c: "#4cd07d" }
        if (v <= 40) return { t: i18n("Fair"), c: "#a6d94c" }
        if (v <= 60) return { t: i18n("Moderate"), c: "#ffc857" }
        if (v <= 80) return { t: i18n("Poor"), c: "#ff9055" }
        if (v <= 100) return { t: i18n("Very poor"), c: "#ff5a5a" }
        return { t: i18n("Extreme"), c: "#c77dff" }
    }
    function uvColor(v) {
        if (v < 3) return "#4cd07d"
        if (v < 6) return "#ffc857"
        if (v < 8) return "#ff9055"
        if (v < 11) return "#ff5a5a"
        return "#c77dff"
    }

    function get(url, seq, ok, fail) {
        var x = new XMLHttpRequest()
        x.timeout = 15000
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (seq !== root.requestSeq) return
            if (x.status === 200) {
                try { ok(JSON.parse(x.responseText)) } catch (e) { fail(i18n("Bad response")) }
            } else {
                fail(x.status === 0 ? i18n("No connection") : "HTTP " + x.status)
            }
        }
        x.ontimeout = function () {
            if (seq !== root.requestSeq) return
            fail(i18n("Request timed out"))
        }
        x.open("GET", url)
        x.send()
    }

    function refresh() {
        if (!lat || !lon) {
            errorText = i18n("Pick a city in the widget settings")
            return
        }
        var seq = ++requestSeq
        pendingRequests = 2
        loading = true
        function doneOne() {
            if (seq !== root.requestSeq) return
            pendingRequests = Math.max(0, pendingRequests - 1)
            loading = pendingRequests > 0
        }
        var base = "?latitude=" + lat + "&longitude=" + lon + "&timezone=auto"
        get("https://api.open-meteo.com/v1/forecast" + base
            + "&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,"
            + "weather_code,pressure_msl,cloud_cover,wind_speed_10m,wind_direction_10m,wind_gusts_10m,"
            + "dew_point_2m,visibility"
            + "&hourly=temperature_2m,precipitation_probability,weather_code,is_day,relative_humidity_2m,"
            + "wind_speed_10m,wind_gusts_10m,pressure_msl,dew_point_2m,visibility,cloud_cover,precipitation,uv_index,"
            + "rain,showers,snowfall"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,"
            + "uv_index_max,precipitation_probability_max,precipitation_sum,wind_speed_10m_max,rain_sum,showers_sum,snowfall_sum"
            + "&forecast_days=8"
            + (fahr ? "&temperature_unit=fahrenheit&wind_speed_unit=mph" : ""),
            seq,
            function (d) { wx = d; errorText = ""; lastUpdate = new Date(); nowTick = new Date(); doneOne() },
            function (e) { errorText = e; doneOne() })
        get("https://air-quality-api.open-meteo.com/v1/air-quality" + base
            + "&current=european_aqi,pm2_5,pm10,ozone,nitrogen_dioxide,sulphur_dioxide,"
            + "alder_pollen,birch_pollen,grass_pollen,mugwort_pollen,olive_pollen,ragweed_pollen"
            + "&hourly=european_aqi,alder_pollen,birch_pollen,grass_pollen,mugwort_pollen,olive_pollen,ragweed_pollen"
            + "&forecast_days=2",
            seq,
            function (d) { aq = d; doneOne() },
            function (e) { aq = null; doneOne() })
    }

    // ---------- derived data ----------
    // ---- rain or snow? ----
    readonly property var snowCodes: [71, 73, 75, 77, 85, 86]
    // what falls in hourly slot i: "snow", "rain" or "mix"
    function hourKind(i) {
        var h = wx.hourly, code = h.weather_code[i], t = toC(h.temperature_2m[i])
        var sn = h.snowfall ? (h.snowfall[i] || 0) : 0
        var rn = (h.rain ? (h.rain[i] || 0) : 0) + (h.showers ? (h.showers[i] || 0) : 0)
        if (snowCodes.indexOf(code) >= 0) return "snow"
        if (sn > 0 && rn <= 0) return "snow"
        if (rn > 0 && sn <= 0) return "rain"
        if (sn > 0 && rn > 0) return "mix"
        // no precipitation in the model for this hour: decide by temperature
        return t <= 0.5 ? "snow" : t < 2.5 ? "mix" : "rain"
    }
    function dayKind(i) {
        var d = wx.daily
        if (snowCodes.indexOf(d.weather_code[i]) >= 0) return "snow"
        var sn = d.snowfall_sum ? (d.snowfall_sum[i] || 0) : 0
        var rn = (d.rain_sum ? (d.rain_sum[i] || 0) : 0) + (d.showers_sum ? (d.showers_sum[i] || 0) : 0)
        if (sn > 0 && rn <= 0.1) return "snow"
        if (sn > 0) return "mix"
        if (rn > 0) return "rain"
        return toC(d.temperature_2m_max[i]) <= 1 ? "snow" : "rain"
    }
    function kindIcon(k) { return k === "snow" ? "❄" : k === "mix" ? "🌨" : "💧" }

    // chances over the next 24 hours, split into rain and snow
    readonly property var precipOdds: {
        if (!wx) return null
        var h = wx.hourly, s = hourIndex(h.time)
        var r = { rain: 0, snow: 0, rainSum: 0, snowSum: 0, firstRain: -1, firstSnow: -1 }
        for (var i = s; i < Math.min(s + 24, h.time.length); i++) {
            var p = h.precipitation_probability[i] || 0, k = hourKind(i)
            if (k !== "snow") { r.rain = Math.max(r.rain, p); if (p >= 50 && r.firstRain < 0) r.firstRain = i }
            if (k !== "rain") { r.snow = Math.max(r.snow, p); if (p >= 50 && r.firstSnow < 0) r.firstSnow = i }
            r.rainSum += (h.rain ? (h.rain[i] || 0) : 0) + (h.showers ? (h.showers[i] || 0) : 0)
            r.snowSum += h.snowfall ? (h.snowfall[i] || 0) : 0
        }
        // which one to show: whatever is actually possible; if neither, go by the temperature
        r.mode = r.rain > 0 && r.snow > 0 ? "both" : r.snow > 0 ? "snow"
               : r.rain > 0 ? "rain" : (toC(wx.current.temperature_2m) <= 1 ? "snow" : "rain")
        r.label = r.mode === "both" ? i18n("Rain · Snow") : r.mode === "snow" ? i18n("Snow chance") : i18n("Rain chance")
        r.value = r.mode === "both" ? r.rain + "% · " + r.snow + "%"
                : (r.mode === "snow" ? r.snow : r.rain) + "%"
        return r
    }

    readonly property var hours: {
        if (!wx) return []
        var cur = wx.current.time.substring(0, 13)
        var t = wx.hourly.time, start = 0
        for (var i = 0; i < t.length; i++) {
            if (t[i].substring(0, 13) >= cur) { start = i; break }
        }
        var step = Math.max(1, cfg.hourStep), out = []
        for (var j = start + step; j < t.length && out.length < cfg.hourCount; j += step) {
            out.push({
                label: t[j].substring(11, 16),
                temp: wx.hourly.temperature_2m[j],
                code: wx.hourly.weather_code[j],
                day: wx.hourly.is_day[j],
                pop: wx.hourly.precipitation_probability[j],
                kind: hourKind(j),
                hourIndex: j
            })
        }
        return out
    }

    readonly property var days: {
        if (!wx) return []
        var out = [], d = wx.daily
        for (var i = 0; i < Math.min(cfg.dayCount, d.time.length); i++) {
            var dt = new Date(d.time[i] + "T12:00:00")
            out.push({
                label: i === 0 ? i18n("Today") : Qt.formatDate(dt, "ddd"),
                code: d.weather_code[i],
                hi: d.temperature_2m_max[i],
                lo: d.temperature_2m_min[i],
                pop: d.precipitation_probability_max[i],
                kind: dayKind(i),
                dayIndex: i
            })
        }
        return out
    }

    // day: sunrise -> sunset. night: sunset -> next sunrise.
    readonly property var sun: {
        if (!wx || !wx.daily || !wx.daily.sunrise || !wx.daily.sunset || !wx.daily.sunrise[0] || !wx.daily.sunset[0]) return null
        var d = wx.daily
        var now = hm(wx.current.time)
        var rise = hm(d.sunrise[0]), set = hm(d.sunset[0])
        var hasNext = d.sunrise.length > 1
        var nextRise = (hasNext ? hm(d.sunrise[1]) : rise) + 1440
        var r = { rise: d.sunrise[0].substr(11, 5), set: d.sunset[0].substr(11, 5),
                  length: i18n("Daylight %1", dur(set - rise)) }
        if (now >= rise && now <= set) {
            r.day = true
            r.progress = (now - rise) / Math.max(1, set - rise)
            r.from = r.rise
            r.to = r.set
            r.text = i18n("Sunset in %1", dur(set - now))
            r.label = i18n("Sunset in")
            r.left = dur(set - now)
            r.span = r.length
        } else if (now > set) {
            r.day = false
            r.progress = (now - set) / Math.max(1, nextRise - set)
            r.from = r.set
            r.to = (hasNext ? d.sunrise[1] : d.sunrise[0]).substr(11, 5)
            r.text = i18n("Sunrise in %1", dur(nextRise - now))
            r.label = i18n("Sunrise in")
            r.left = dur(nextRise - now)
            r.span = i18n("Night %1", dur(nextRise - set))
        } else {
            var prevSet = set - 1440 // yesterday's sunset, close enough
            r.day = false
            r.progress = (now - prevSet) / Math.max(1, rise - prevSet)
            r.from = r.set
            r.to = r.rise
            r.text = i18n("Sunrise in %1", dur(rise - now))
            r.label = i18n("Sunrise in")
            r.left = dur(rise - now)
            r.span = i18n("Night %1", dur(rise - prevSet))
        }
        r.progress = Math.max(0, Math.min(1, r.progress))
        return r
    }

    readonly property var moon: {
        var _tick = nowTick
        var syn = 29.530588853
        var age = ((Date.now() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000) % syn
        if (age < 0) age += syn
        var p = age / syn
        var names = [["🌑", i18n("New moon")], ["🌒", i18n("Waxing crescent")],
                     ["🌓", i18n("First quarter")], ["🌔", i18n("Waxing gibbous")],
                     ["🌕", i18n("Full moon")], ["🌖", i18n("Waning gibbous")],
                     ["🌗", i18n("Last quarter")], ["🌘", i18n("Waning crescent")]]
        var idx = Math.floor(p * 8 + 0.5) % 8
        return { emoji: names[idx][0], name: names[idx][1],
                 illum: Math.round((1 - Math.cos(2 * Math.PI * p)) / 2 * 100) }
    }

    readonly property string updatedText: {
        if (!lastUpdate) return ""
        var mins = Math.floor((nowTick - lastUpdate) / 60000)
        return mins < 1 ? i18n("Updated just now") : i18n("Updated %1 min ago", mins)
    }

    readonly property var statList: {
        if (!wx) return []
        var c = wx.current, units = wx.current_units || {}, L = []
        if (cfg.showHumidity) L.push({ key: "humidity", k: i18n("Humidity"), v: c.relative_humidity_2m + "%" })
        if (cfg.showWind) L.push({ key: "wind", k: i18n("Wind"), v: Math.round(c.wind_speed_10m) + " " + windUnit, arrow: c.wind_direction_10m })
        if (cfg.showGusts) L.push({ key: "gusts", k: i18n("Gusts"), v: Math.round(c.wind_gusts_10m) + " " + windUnit })
        if (cfg.showPressure) L.push({ key: "pressure", k: i18n("Pressure"), v: Math.round(c.pressure_msl) + " hPa" })
        if (cfg.showDewPoint) L.push({ key: "dew", k: i18n("Dew point"), v: fmt(c.dew_point_2m) })
        if (cfg.showVisibility && c.visibility !== undefined) {
            var vis = units.visibility === "ft" ? (c.visibility / 5280).toFixed(1) + " mi"
                                                : (c.visibility / 1000).toFixed(1) + " km"
            L.push({ key: "visibility", k: i18n("Visibility"), v: vis })
        }
        if (cfg.showClouds) L.push({ key: "clouds", k: i18n("Clouds"), v: c.cloud_cover + "%" })
        if (cfg.showPrecipNow) L.push({ key: "precip", k: i18n("Precip. now"), v: n1(c.precipitation, 1) + " " + (units.precipitation || "mm"), c: rainColor })
        if (cfg.showRainChance && precipOdds)
            L.push({ key: "rain", k: precipOdds.label, v: precipOdds.value,
                     c: precipOdds.mode === "snow" ? snowColor : rainColor })
        if (cfg.showUv) {
            var uv = wx.daily && wx.daily.uv_index_max ? wx.daily.uv_index_max[0] : null
            L.push({ key: "uv", k: i18n("UV max"), v: n1(uv, 1), c: uv !== null && uv !== undefined ? uvColor(uv) : fg })
        }
        if (cfg.showAqi) {
            var a = aq && aq.current ? aq.current.european_aqi : null
            var info = aqiInfo(a)
            L.push({ key: "aqi", k: i18n("Air (EU AQI)"), v: a !== null && a !== undefined ? Math.round(a) + " · " + info.t : "–", c: info.c })
        }
        if (cfg.showPollen) {
            var best = null
            if (aq && aq.current) {
                var kinds = [["alder_pollen", i18n("Alder")], ["birch_pollen", i18n("Birch")],
                             ["grass_pollen", i18n("Grass")], ["mugwort_pollen", i18n("Mugwort")],
                             ["olive_pollen", i18n("Olive")], ["ragweed_pollen", i18n("Ragweed")]]
                for (var i = 0; i < kinds.length; i++) {
                    var val = aq.current[kinds[i][0]]
                    if (val !== null && val !== undefined && (!best || val > best.v)) best = { n: kinds[i][1], v: val }
                }
            }
            if (!best) L.push({ key: "pollen", k: i18n("Pollen"), v: "–" })
            else if (best.v < 1) L.push({ key: "pollen", k: i18n("Pollen"), v: i18n("None"), c: "#4cd07d" })
            else L.push({ key: "pollen", k: i18n("Pollen"), v: best.n + " " + Math.round(best.v),
                          c: best.v < 20 ? "#4cd07d" : best.v < 100 ? "#ffc857" : "#ff5a5a" })
        }
        return L
    }

    // =====================================================================
    // Tile details (opened by clicking a tile)
    // =====================================================================
    property string detailKey: ""
    // where the tapped tile sits, so the detail panel can grow out of it
    property rect detailFrom: Qt.rect(0, 0, 0, 0)
    property real detailFromRadius: 0

    function css(c, a) {
        return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + ","
               + Math.round(c.b * 255) + "," + a + ")"
    }
    function lum(c) { return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b }
    function toC(t) { return fahr ? (t - 32) * 5 / 9 : t }
    function toKmh(v) { return fahr ? v * 1.609 : v }

    function compass(deg) {
        var d = [i18n("N"), i18n("NNE"), i18n("NE"), i18n("ENE"), i18n("E"), i18n("ESE"), i18n("SE"), i18n("SSE"),
                 i18n("S"), i18n("SSW"), i18n("SW"), i18n("WSW"), i18n("W"), i18n("WNW"), i18n("NW"), i18n("NNW")]
        return d[Math.round(((deg % 360) + 360) % 360 / 22.5) % 16]
    }
    function beaufort(kmh) {
        var lim = [1, 6, 12, 20, 29, 39, 50, 62, 75, 89, 103, 118]
        var names = [i18n("Calm"), i18n("Light air"), i18n("Light breeze"), i18n("Gentle breeze"),
                     i18n("Moderate breeze"), i18n("Fresh breeze"), i18n("Strong breeze"), i18n("Near gale"),
                     i18n("Gale"), i18n("Strong gale"), i18n("Storm"), i18n("Violent storm"), i18n("Hurricane")]
        for (var i = 0; i < lim.length; i++) if (kmh < lim[i]) return names[i]
        return names[12]
    }
    function dewComfort(tc) {
        if (tc < 5) return i18n("Dry air")
        if (tc < 10) return i18n("Pleasant, a little dry")
        if (tc < 16) return i18n("Comfortable")
        if (tc < 20) return i18n("Humid, slightly sticky")
        return i18n("Muggy, oppressive")
    }
    function uvAdvice(v) {
        if (v === null || v === undefined) return i18n("No UV data")
        if (v < 3) return i18n("Low: no protection needed.")
        if (v < 6) return i18n("Moderate: sunglasses and sunscreen around midday.")
        if (v < 8) return i18n("High: seek shade between 11 and 16h.")
        if (v < 11) return i18n("Very high: avoid the midday sun.")
        return i18n("Extreme: stay indoors around midday.")
    }
    function aqiAdvice(v) {
        if (v <= 20) return i18n("Air is clean. Great for outdoor activity.")
        if (v <= 40) return i18n("Fair. Fine for almost everyone.")
        if (v <= 60) return i18n("Moderate. Sensitive people may want to limit long outdoor exertion.")
        if (v <= 80) return i18n("Poor. Consider reducing intense outdoor activity.")
        if (v <= 100) return i18n("Very poor. Limit time outdoors.")
        return i18n("Extremely poor. Avoid outdoor activity.")
    }

    // index of the current hour in an hourly time array
    function hourIndex(times) {
        if (!wx || !times) return 0
        var cur = wx.current.time.substring(0, 13)
        for (var i = 0; i < times.length; i++) if (times[i].substring(0, 13) >= cur) return i
        return 0
    }
    // next 24 h of a variable, from "aq" or "wx"
    function series(src, name, scale) {
        var h = src === "aq" ? (aq ? aq.hourly : null) : (wx ? wx.hourly : null)
        if (!h || !h[name]) return null
        var s = hourIndex(h.time), v = [], t = []
        for (var i = s; i < Math.min(s + 25, h.time.length); i++) {
            var x = h[name][i]
            v.push(x === null || x === undefined ? null : x * (scale || 1))
            t.push(h.time[i].substring(11, 13))
        }
        return { v: v, t: t }
    }
    function nowAt(src, name, offset) {
        var h = src === "aq" ? (aq ? aq.hourly : null) : (wx ? wx.hourly : null)
        if (!h || !h[name]) return null
        var i = hourIndex(h.time) + (offset || 0)
        return i >= 0 && i < h[name].length ? h[name][i] : null
    }
    function n1(v, d) { return v === null || v === undefined ? "–" : Number(v).toFixed(d === undefined ? 0 : d) }

    readonly property var detail: {
        if (detailKey === "" || !wx) return null
        var c = wx.current, d = wx.daily, D = null, vis = (wx.current_units && wx.current_units.visibility === "ft")
        var ug = " µg/m³"
        switch (detailKey) {
        case "humidity":
            D = { title: i18n("Humidity"), value: c.relative_humidity_2m + "%",
                  summary: dewComfort(toC(c.dew_point_2m)),
                  chart: series("wx", "relative_humidity_2m"), unit: "%", min: 0, max: 100,
                  info: [[i18n("Dew point"), fmt(c.dew_point_2m)], [i18n("Feels like"), fmt(c.apparent_temperature)],
                         [i18n("Cloud cover"), c.cloud_cover + "%"]] }
            break
        case "wind":
        case "gusts":
            D = { title: detailKey === "wind" ? i18n("Wind") : i18n("Wind gusts"),
                  value: Math.round(detailKey === "wind" ? c.wind_speed_10m : c.wind_gusts_10m) + " " + windUnit,
                  summary: beaufort(toKmh(c.wind_speed_10m)) + " " + i18n("from the %1", compass(c.wind_direction_10m)),
                  chart: series("wx", "wind_speed_10m"), chart2: series("wx", "wind_gusts_10m"),
                  unit: " " + windUnit, min: 0, legend: [i18n("Wind"), i18n("Gusts")],
                  info: [[i18n("Direction"), compass(c.wind_direction_10m) + " · " + Math.round(c.wind_direction_10m) + "°"],
                         [i18n("Gusts now"), Math.round(c.wind_gusts_10m) + " " + windUnit],
                         [i18n("Max today"), d.wind_speed_10m_max ? Math.round(d.wind_speed_10m_max[0]) + " " + windUnit : "–"]] }
            break
        case "pressure":
            var p3 = nowAt("wx", "pressure_msl", -3), dp = p3 === null ? 0 : c.pressure_msl - p3
            var trend = Math.abs(dp) < 1 ? i18n("Steady") : dp > 0 ? i18n("Rising") : i18n("Falling")
            D = { title: i18n("Pressure"), value: Math.round(c.pressure_msl) + " hPa",
                  summary: trend + (Math.abs(dp) >= 1 ? " (" + (dp > 0 ? "+" : "") + dp.toFixed(1) + " hPa / 3h)" : "")
                           + (c.pressure_msl > 1022 ? " · " + i18n("High pressure, usually settled") :
                              c.pressure_msl < 1005 ? " · " + i18n("Low pressure, unsettled") : ""),
                  chart: series("wx", "pressure_msl"), unit: " hPa",
                  info: [[i18n("3 hours ago"), p3 === null ? "–" : Math.round(p3) + " hPa"], [i18n("Trend"), trend]] }
            break
        case "dew":
            D = { title: i18n("Dew point"), value: fmt(c.dew_point_2m), summary: dewComfort(toC(c.dew_point_2m)),
                  chart: series("wx", "dew_point_2m"), unit: "°",
                  info: [[i18n("Temperature"), fmt(c.temperature_2m)], [i18n("Humidity"), c.relative_humidity_2m + "%"]] }
            break
        case "visibility":
            var km = vis ? c.visibility / 5280 : c.visibility / 1000, vu = vis ? " mi" : " km"
            D = { title: i18n("Visibility"), value: km.toFixed(1) + vu,
                  summary: km < 1 ? i18n("Fog") : km < 4 ? i18n("Mist or haze") : km < 10 ? i18n("Moderate visibility")
                                                : i18n("Clear, good visibility"),
                  chart: series("wx", "visibility", vis ? 1 / 5280 : 0.001), unit: vu, min: 0,
                  info: [[i18n("Humidity"), c.relative_humidity_2m + "%"], [i18n("Cloud cover"), c.cloud_cover + "%"]] }
            break
        case "clouds":
            D = { title: i18n("Cloud cover"), value: c.cloud_cover + "%", summary: describe(c.weather_code),
                  chart: series("wx", "cloud_cover"), unit: "%", min: 0, max: 100,
                  info: [[i18n("Visibility"), (vis ? c.visibility / 5280 : c.visibility / 1000).toFixed(1) + (vis ? " mi" : " km")]] }
            break
        case "precip":
            var pr = series("wx", "precipitation"), sum = 0
            if (pr) for (var j = 0; j < pr.v.length; j++) sum += pr.v[j] || 0
            var pu = " " + ((wx.current_units && wx.current_units.precipitation) || "mm")
            D = { title: i18n("Precipitation"), value: n1(c.precipitation, 1) + pu,
                  summary: sum > 0 ? i18n("%1 expected in the next 24 hours", sum.toFixed(1) + pu)
                                   : i18n("Nothing expected in the next 24 hours"),
                  chart: pr, unit: pu, min: 0, bars: true,
                  info: [[i18n("Today's total"), d.precipitation_sum && d.precipitation_sum[0] !== null ? d.precipitation_sum[0].toFixed(1) + pu : "–"],
                         [i18n("Next 24h"), sum.toFixed(1) + pu]] }
            break
        case "rain":
            var po = precipOdds, pop = series("wx", "precipitation_probability")
            if (!po) break
            var hu = wx.hourly_units || {}
            var ru = " " + (hu.rain || "mm"), su = " " + (hu.snowfall || "cm")
            var hh = function (i) { return wx.hourly.time[i].substring(11, 16) }
            var parts = []
            if (po.firstSnow >= 0) parts.push(po.firstSnow === hourIndex(wx.hourly.time) ? i18n("Snow likely right now")
                                                                                          : i18n("Snow likely around %1", hh(po.firstSnow)))
            if (po.firstRain >= 0) parts.push(po.firstRain === hourIndex(wx.hourly.time) ? i18n("Rain likely right now")
                                                                                          : i18n("Rain likely around %1", hh(po.firstRain)))
            var none = po.mode === "snow" ? i18n("No snow expected in the next 24 hours")
                     : po.mode === "rain" ? i18n("No rain expected in the next 24 hours")
                     : i18n("Low chance of rain or snow in the next 24 hours")
            var info = []
            if (po.mode !== "snow") info.push([i18n("Rain chance"), po.rain + "%"], [i18n("Rain, next 24h"), po.rainSum.toFixed(1) + ru])
            if (po.mode !== "rain") info.push([i18n("Snow chance"), po.snow + "%"], [i18n("Snow, next 24h"), po.snowSum.toFixed(1) + su])
            D = { title: po.label + " · " + i18n("next 24h"), value: po.value,
                  color: po.mode === "snow" ? snowColor : rainColor,
                  summary: parts.length ? parts.join(" · ") : none,
                  chart: pop, unit: "%", min: 0, max: 100, info: info }
            break
        case "uv":
            var uvNow = nowAt("wx", "uv_index")
            var uvMax0 = d.uv_index_max ? d.uv_index_max[0] : null
            D = { title: i18n("UV index"), value: n1(uvMax0, 1) + " " + i18n("max"),
                  summary: uvAdvice(uvMax0), chart: series("wx", "uv_index"), unit: "", min: 0,
                  info: [[i18n("Right now"), n1(uvNow, 1)], [i18n("Max today"), n1(uvMax0, 1)]] }
            break
        case "aqi":
            var a = aq && aq.current ? aq.current : {}
            D = { title: i18n("Air quality (EU AQI)"), value: a.european_aqi !== undefined ? Math.round(a.european_aqi) + " · " + aqiInfo(a.european_aqi).t : "–",
                  color: aqiInfo(a.european_aqi).c,
                  summary: a.european_aqi !== undefined ? aqiAdvice(a.european_aqi) : i18n("No air quality data"),
                  chart: series("aq", "european_aqi"), unit: "", min: 0,
                  info: [["PM2.5", n1(a.pm2_5, 1) + ug], ["PM10", n1(a.pm10, 1) + ug], ["O₃", n1(a.ozone) + ug],
                         ["NO₂", n1(a.nitrogen_dioxide, 1) + ug], ["SO₂", n1(a.sulphur_dioxide, 1) + ug]] }
            break
        case "pollen":
            var b = aq && aq.current ? aq.current : {}
            var kinds = [["alder_pollen", i18n("Alder")], ["birch_pollen", i18n("Birch")], ["grass_pollen", i18n("Grass")],
                         ["mugwort_pollen", i18n("Mugwort")], ["olive_pollen", i18n("Olive")], ["ragweed_pollen", i18n("Ragweed")]]
            var top = kinds[0], info = []
            for (var k = 0; k < kinds.length; k++) {
                info.push([kinds[k][1], n1(b[kinds[k][0]]) + " /m³"])
                if ((b[kinds[k][0]] || 0) > (b[top[0]] || 0)) top = kinds[k]
            }
            D = { title: i18n("Pollen"), value: top[1] + " " + n1(b[top[0]]),
                  summary: (b[top[0]] || 0) < 1 ? i18n("No significant pollen right now")
                           : i18n("Highest: %1 (grains per m³)", top[1]),
                  chart: series("aq", top[0]), unit: "", min: 0, info: info }
            break
        }
        if (!D && detailKey.indexOf("day:") === 0) {
            var di = parseInt(detailKey.substring(4), 10)
            if (di >= 0 && di < d.time.length) {
                var dayStr = d.time[di], dv = [], dt = []
                for (var hi2 = 0; hi2 < wx.hourly.time.length; hi2++) {
                    if (wx.hourly.time[hi2].substring(0, 10) === dayStr) {
                        dv.push(wx.hourly.temperature_2m[hi2])
                        dt.push(wx.hourly.time[hi2].substring(11, 13))
                    }
                }
                var pu2 = " " + ((wx.daily_units && wx.daily_units.precipitation_sum) || "mm")
                var sr = d.sunrise && d.sunrise[di] ? d.sunrise[di].substr(11, 5) : "–"
                var ss = d.sunset && d.sunset[di] ? d.sunset[di].substr(11, 5) : "–"
                D = { title: di === 0 ? i18n("Today") : Qt.formatDate(new Date(dayStr + "T12:00:00"), "dddd, MMM d"),
                      value: fmt(d.temperature_2m_max[di]) + " / " + fmt(d.temperature_2m_min[di]),
                      color: hiColor,
                      summary: describe(d.weather_code[di]),
                      chart: dv.length >= 2 ? { v: dv, t: dt } : null,
                      unit: "°", nowLabel: false, highlightIndex: -1,
                      info: [[i18n("Precip. sum"), n1(d.precipitation_sum ? d.precipitation_sum[di] : null, 1) + pu2],
                             [i18n("Precip. chance"), (d.precipitation_probability_max ? d.precipitation_probability_max[di] || 0 : 0) + "%"],
                             [i18n("Max wind"), n1(d.wind_speed_10m_max ? d.wind_speed_10m_max[di] : null) + " " + windUnit],
                             [i18n("UV max"), n1(d.uv_index_max ? d.uv_index_max[di] : null, 1)],
                             [i18n("Sun"), sr + " – " + ss]] }
            }
        } else if (!D && detailKey.indexOf("hour:") === 0) {
            var hIdx = parseInt(detailKey.substring(5), 10)
            if (wx.hourly && hIdx >= 0 && hIdx < wx.hourly.time.length) {
                var hStart = hourIndex(wx.hourly.time)
                var pu3 = " " + ((wx.hourly_units && wx.hourly_units.precipitation) || "mm")
                D = { title: wx.hourly.time[hIdx].substring(11, 16),
                      value: fmt(wx.hourly.temperature_2m[hIdx]),
                      summary: describe(wx.hourly.weather_code[hIdx]),
                      chart: series("wx", "temperature_2m"),
                      unit: "°",
                      highlightIndex: Math.max(0, Math.min(24, hIdx - hStart)),
                      info: [[i18n("Precip. chance"), (wx.hourly.precipitation_probability[hIdx] || 0) + "%"],
                             [i18n("Precipitation"), n1(wx.hourly.precipitation ? wx.hourly.precipitation[hIdx] : null, 1) + pu3],
                             [i18n("Humidity"), n1(wx.hourly.relative_humidity_2m ? wx.hourly.relative_humidity_2m[hIdx] : null) + "%"],
                             [i18n("Wind"), n1(wx.hourly.wind_speed_10m ? wx.hourly.wind_speed_10m[hIdx] : null) + " " + windUnit],
                             [i18n("UV index"), n1(wx.hourly.uv_index ? wx.hourly.uv_index[hIdx] : null, 1)]] }
            }
        }
        return D
    }

    // =====================================================================
    // Auto text color: sample the wallpaper behind the widget
    // =====================================================================
    property string wallPath: ""
    property real wallLum: -1   // -1 = unknown

    readonly property bool autoText: cfg.textColorMode === 3 && !inPanel
    readonly property real effLum: {
        if (wallLum < 0) return -1
        var a = cfg.bgStyle === 0 ? cfg.bgOpacity / 100 : cfg.bgStyle === 1 ? 0.7 : 0
        var pc = cfg.bgStyle === 0 ? panelColor : Kirigami.Theme.backgroundColor
        return wallLum * (1 - a) + lum(pc) * a
    }
    property bool autoDark: false
    onEffLumChanged: {
        // small hysteresis so it does not flicker around the threshold
        if (effLum < 0) return
        if (!autoDark && effLum > 0.58) autoDark = true
        else if (autoDark && effLum < 0.50) autoDark = false
    }

    P5Support.DataSource {
        id: shell
        engine: "executable"
        connectedSources: []
        onNewData: function (source, data) {
            disconnectSource(source)
            var out = (data["stdout"] || "").trim()
            if (source.indexOf("#cfg") >= 0) {
                if (out === "") { root.wallPath = ""; return }
                var p = out.replace(/^file:\/\//, "")
                try { p = decodeURIComponent(p) } catch (e) {}
                // a wallpaper package is a folder: use its biggest image
                var q = "'" + p.replace(/'/g, "'\\''") + "'"
                connectSource("if [ -d " + q + " ]; then ls -S " + q + "/contents/images/* 2>/dev/null | head -n 1; else echo " + q + "; fi #pick")
            } else {
                if (out !== root.wallPath) root.wallPath = out
                root.sampleRequested()
            }
        }
    }
    signal sampleRequested()

    function findWallpaper() {
        if (!autoText) return
        var id = Plasmoid.containment ? Plasmoid.containment.id : -1
        if (id < 0) return
        shell.connectSource("kreadconfig6 --file plasma-org.kde.plasma.desktop-appletsrc --group Containments --group "
                            + id + " --group Wallpaper --group org.kde.image --group General --key Image #cfg")
    }
    onAutoTextChanged: findWallpaper()
    Timer {
        // wallpaper may change; re-check occasionally
        interval: 10000
        running: root.autoText
        repeat: true
        triggeredOnStart: true
        onTriggered: root.findWallpaper()
    }

    // ---------- panel (compact) ----------
    // true when the widget sits in a panel: the full view then opens as a popup
    readonly property bool inPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
                                    || Plasmoid.formFactor === PlasmaCore.Types.Vertical

    // what the panel shows next to the icon / temperature
    readonly property var panelChips: {
        if (!wx) return []
        var c = wx.current, d = wx.daily, out = []
        var dark = lum(Kirigami.Theme.textColor) < 0.5
        var col = cfg.panelColored
        var hi = dark ? "#c8510f" : "#ff9055", lo = dark ? "#1c64c4" : "#5eaeff"
        function paint(t, color) { return col && color ? "<font color=\"" + color + "\">" + t + "</font>" : t }
        if (cfg.panelShowCondition && cfg.panelLayout === 0) out.push(describe(c.weather_code))
        if (cfg.panelShowFeels) out.push(i18n("Feels %1", fmt(c.apparent_temperature)))
        if (cfg.panelShowHiLo) out.push(paint("▲" + fmt(d.temperature_2m_max[0]), hi) + " " + paint("▼" + fmt(d.temperature_2m_min[0]), lo))
        if (cfg.panelShowHumidity) out.push("💧" + c.relative_humidity_2m + "%")
        if (cfg.panelShowWind) {
            var arrows = ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"]
            out.push(Math.round(c.wind_speed_10m) + " " + windUnit + " "
                     + arrows[Math.round(((c.wind_direction_10m + 180) % 360) / 45) % 8])
        }
        if (cfg.panelShowRain && precipOdds) {
            var sc = dark ? "#3a78b0" : "#bfe6ff", po = precipOdds
            if (po.mode === "both") out.push(paint("☔" + po.rain + "%", lo) + " " + paint("❄" + po.snow + "%", sc))
            else if (po.mode === "snow") out.push(paint("❄" + po.snow + "%", sc))
            else out.push(paint("☔" + po.rain + "%", lo))
        }
        if (cfg.panelShowUv) out.push(paint("UV " + d.uv_index_max[0].toFixed(1), uvColor(d.uv_index_max[0]).toString()))
        if (cfg.panelShowAqi && aq && aq.current && aq.current.european_aqi !== undefined) {
            out.push(paint("AQI " + Math.round(aq.current.european_aqi), aqiInfo(aq.current.european_aqi).c.toString()))
        }
        return out
    }

    compactRepresentation: MouseArea {
        id: compact
        readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        readonly property real thick: Math.max(16, vertical ? width : height)
        readonly property real scaleF: root.cfg.panelFontScale / 100
        readonly property bool twoLine: root.cfg.panelLayout === 1 && !vertical
        readonly property int tempPx: Math.max(8, Math.round(thick * (twoLine ? 0.42 : 0.46) * scaleF))
        readonly property int smallPx: Math.max(7, Math.round(thick * (twoLine ? 0.28 : 0.36) * scaleF))
        readonly property color tfg: Kirigami.Theme.textColor

        Layout.minimumWidth: vertical ? -1 : hRow.implicitWidth
        Layout.preferredWidth: vertical ? -1 : hRow.implicitWidth
        Layout.minimumHeight: vertical ? vCol.implicitHeight : -1
        Layout.preferredHeight: vertical ? vCol.implicitHeight : -1

        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: function (mouse) {
            if (mouse.button === Qt.MiddleButton) root.refresh()
            else root.expanded = !root.expanded
        }

        // hover highlight
        Rectangle {
            anchors.fill: parent
            radius: Kirigami.Units.cornerRadius
            color: Qt.rgba(compact.tfg.r, compact.tfg.g, compact.tfg.b, compact.containsMouse ? 0.08 : 0)
            Behavior on color { enabled: root.cfg.animations; ColorAnimation { duration: 150 } }
        }

        // ----- horizontal panel -----
        RowLayout {
            id: hRow
            visible: !compact.vertical
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            spacing: Math.round(compact.thick * 0.18)

            Item { implicitWidth: Math.round(compact.thick * 0.05) }

            Kirigami.Icon {
                visible: root.cfg.panelShowIcon
                source: root.currentIcon
                fallback: "weather-none-available"
                Layout.preferredHeight: Math.round(compact.thick * 0.8 * Math.min(1.2, compact.scaleF))
                Layout.preferredWidth: Layout.preferredHeight
                Layout.alignment: Qt.AlignVCenter
            }

            ColumnLayout {
                visible: root.cfg.panelShowTemp || compact.twoLine
                spacing: 0
                Layout.alignment: Qt.AlignVCenter
                PlasmaComponents.Label {
                    visible: root.cfg.panelShowTemp
                    text: root.wx ? root.fmt(root.shownTemp) : "–"
                    color: compact.tfg
                    font.pixelSize: compact.tempPx
                    font.weight: Font.DemiBold
                }
                PlasmaComponents.Label {
                    visible: compact.twoLine && root.cfg.panelShowCondition
                    text: root.wx ? root.describe(root.wx.current.weather_code) : ""
                    color: compact.tfg
                    font.pixelSize: compact.smallPx
                }
            }

            Repeater {
                model: root.panelChips
                delegate: RowLayout {
                    required property var modelData
                    required property int index
                    spacing: Math.round(compact.thick * 0.18)
                    Layout.alignment: Qt.AlignVCenter
                    Rectangle {
                        visible: root.cfg.panelSeparators && (index > 0 || root.cfg.panelShowTemp || root.cfg.panelShowIcon)
                        implicitWidth: 1
                        implicitHeight: Math.round(compact.thick * 0.45)
                        color: Qt.rgba(compact.tfg.r, compact.tfg.g, compact.tfg.b, 0.25)
                    }
                    PlasmaComponents.Label {
                        text: modelData
                        textFormat: Text.StyledText
                        color: compact.tfg
                        font.pixelSize: compact.smallPx
                    }
                }
            }

            Item { implicitWidth: Math.round(compact.thick * 0.05) }
        }

        // ----- vertical panel: icon over temperature -----
        ColumnLayout {
            id: vCol
            visible: compact.vertical
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 0
            Kirigami.Icon {
                visible: root.cfg.panelShowIcon
                source: root.currentIcon
                fallback: "weather-none-available"
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Math.round(compact.thick * 0.7)
                Layout.preferredHeight: Layout.preferredWidth
            }
            PlasmaComponents.Label {
                visible: root.cfg.panelShowTemp
                Layout.alignment: Qt.AlignHCenter
                text: root.wx ? root.fmt(root.shownTemp) : "–"
                color: compact.tfg
                font.pixelSize: Math.max(8, Math.round(compact.thick * 0.3 * compact.scaleF))
                font.weight: Font.DemiBold
            }
        }
    }

    // ---------- desktop / popup (full) ----------
    fullRepresentation: Item {
        id: full
        Layout.preferredWidth: Kirigami.Units.gridUnit * (root.inPanel ? root.cfg.popupWidth : 19)
        Layout.preferredHeight: Kirigami.Units.gridUnit * (root.inPanel ? root.cfg.popupHeight : 17)
        Layout.minimumWidth: Kirigami.Units.gridUnit * 7
        Layout.minimumHeight: Kirigami.Units.gridUnit * 5
        clip: true

        readonly property bool wide: root.cfg.layoutMode === 2
                                     || (root.cfg.layoutMode === 0 && width > height * 1.6)
        readonly property real cols: wide ? 38 : 19
        property int fitPasses: 0
        // spare height handed to the sun/moon arc so it grows when the widget is made taller
        property real arcExtra: 0
        readonly property bool ownBg: root.cfg.bgStyle === 0 && !root.inPanel
        readonly property real pad: ownBg ? root.u * 1.4 : root.u * 0.4

        // Resize the scale unit until the content fills the box without overflowing.
        function fit() {
            if (width < 10 || height < 10 || content.width <= 0 || content.implicitHeight <= 0) return
            if (fitPasses > 8) return
            // size everything against the layout WITHOUT the arc's bonus height
            // (only the part of the bonus the arc actually used; it stops growing at full width)
            var used = arcBox.visible ? Math.max(0, arcBox.r - Math.max(root.u, Math.min(arcBox.maxR, arcBox.baseR))) : 0
            var base = content.implicitHeight - used
            var r = Math.min((width - pad) / (cols * root.u), (height - pad) / base)
            var target = Math.max(6, Math.min(140, root.u * r))
            if (Math.abs(target - root.u) / root.u > 0.015) {
                fitPasses++
                root.u = target
                return
            }
            // scale has settled: give whatever height is left over to the arc
            var spare = (!wide && arcBox.visible) ? Math.max(0, height - pad - base) : 0
            if (Math.abs(spare - arcExtra) > 1) arcExtra = spare
        }
        function refit() { fitPasses = 0; Qt.callLater(fit) }

        onXChanged: if (root.autoText) sampler.requestPaint()
        onYChanged: if (root.autoText) sampler.requestPaint()
        onWidthChanged: { refit(); if (root.autoText) sampler.requestPaint() }
        onHeightChanged: { refit(); if (root.autoText) sampler.requestPaint() }
        onWideChanged: refit()
        Connections {
            target: root.cfg
            function onValueChanged() { full.refit() }
        }

        // own background panel: opacity works with theme color or custom color
        Rectangle {
            id: panel
            visible: full.ownBg
            anchors.fill: parent
            anchors.margins: root.cfg.panelShadow ? Kirigami.Units.smallSpacing * 2 : 0
            radius: root.cfg.cornerRadius
            color: Qt.rgba(root.panelColor.r, root.panelColor.g, root.panelColor.b, root.cfg.bgOpacity / 100)
            border.width: root.cfg.panelBorder ? 1 : 0
            border.color: root.fgA(0.12)
            layer.enabled: root.cfg.panelShadow && root.cfg.bgOpacity > 0
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.8
                shadowOpacity: 0.5 * root.cfg.bgOpacity / 100
                shadowVerticalOffset: 3
                shadowColor: "#000000"
            }
        }

        Item {
            id: content
            anchors.centerIn: parent
            // never narrower than the base layout, but stretches to use spare width
            width: Math.max(full.cols * root.u, full.width - full.pad)
            height: grid.implicitHeight
            implicitHeight: grid.implicitHeight
            onImplicitHeightChanged: Qt.callLater(full.fit)
            opacity: root.wx || root.errorText !== "" ? 1 : 0
            Behavior on opacity { enabled: root.cfg.animations; NumberAnimation { duration: 400 } }

            layer.enabled: root.cfg.textShadow && !root.inPanel
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.35
                shadowOpacity: 0.75
                shadowHorizontalOffset: 1
                shadowVerticalOffset: 1
                shadowColor: root.lightBg ? "#ffffff" : "#000000"
            }

            GridLayout {
                id: grid
                anchors.left: parent.left
                anchors.right: parent.right
                columns: full.wide ? 2 : 1
                columnSpacing: root.u * 1.4
                rowSpacing: root.u * 0.5

                // ===== left / top: header, hero, tiles =====
                ColumnLayout {
                    Layout.preferredWidth: full.wide ? root.u * 19 : -1
                    Layout.fillWidth: !full.wide
                    Layout.alignment: Qt.AlignTop
                    spacing: root.u * 0.5

                    RowLayout {
                        visible: root.cfg.showLocation || root.cfg.showRefresh || root.loading
                        Layout.fillWidth: true
                        spacing: root.u * 0.3
                        Kirigami.Icon {
                            visible: root.cfg.showLocation
                            source: "mark-location"
                            color: root.fg
                            isMask: true
                            Layout.preferredWidth: root.px(0.85)
                            Layout.preferredHeight: root.px(0.85)
                        }
                        PlasmaComponents.Label {
                            text: root.cfg.showLocation ? root.place : ""
                            color: root.fg
                            font.pixelSize: root.px(0.8)
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Kirigami.Icon {
                            id: refreshIcon
                            visible: root.cfg.showRefresh || root.loading
                            source: "view-refresh"
                            RotationAnimator on rotation {
                                running: root.loading && root.cfg.animations
                                from: 0; to: 360; duration: 900
                                loops: Animation.Infinite
                                onRunningChanged: if (!running) refreshIcon.rotation = 0
                            }
                            color: root.fg
                            isMask: true
                                                        Layout.preferredWidth: root.px(0.95)
                            Layout.preferredHeight: root.px(0.95)
                            MouseArea {
                                id: refreshMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.refresh()
                            }
                        }
                    }

                    PlasmaComponents.Label {
                        visible: root.errorText !== "" && !root.wx
                        text: root.errorText
                        color: root.fg
                        font.pixelSize: root.px(0.75)
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }

                    // hero
                    RowLayout {
                        visible: root.wx !== null
                        Layout.fillWidth: true
                        spacing: root.u * 0.8

                        Kirigami.Icon {
                            source: root.currentIcon
                            fallback: "weather-none-available"
                            Layout.preferredWidth: root.px(3.6)
                            Layout.preferredHeight: root.px(3.6)
                            transform: Translate { id: heroFloat }
                            SequentialAnimation {
                                running: root.cfg.animations
                                loops: Animation.Infinite
                                NumberAnimation { target: heroFloat; property: "y"; from: 0; to: -root.u * 0.18; duration: 2200; easing.type: Easing.InOutSine }
                                NumberAnimation { target: heroFloat; property: "y"; from: -root.u * 0.18; to: 0; duration: 2200; easing.type: Easing.InOutSine }
                                onRunningChanged: if (!running) heroFloat.y = 0
                            }
                        }
                        ColumnLayout {
                            spacing: 0
                            Layout.fillWidth: true
                            PlasmaComponents.Label {
                                text: root.fmt(root.shownTemp)
                                color: root.fg
                                font.pixelSize: root.px(2.6)
                                font.weight: Font.Light
                            }
                            PlasmaComponents.Label {
                                visible: root.cfg.showCondition
                                text: root.wx ? root.describe(root.wx.current.weather_code) : ""
                                color: root.fg
                                font.pixelSize: root.px(0.85)
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            PlasmaComponents.Label {
                                visible: root.cfg.showFeelsLike
                                text: root.wx ? i18n("Feels like %1", root.fmt(root.wx.current.apparent_temperature)) : ""
                                color: root.sub
                                font.pixelSize: root.px(0.65)
                            }
                        }
                        ColumnLayout {
                            visible: root.cfg.showHiLo
                            spacing: root.u * 0.2
                            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                            PlasmaComponents.Label {
                                Layout.alignment: Qt.AlignRight
                                text: "▲ " + (root.wx ? root.fmt(root.wx.daily.temperature_2m_max[0]) : "")
                                color: root.hiColor
                                font.pixelSize: root.px(0.85)
                                font.weight: Font.DemiBold
                            }
                            PlasmaComponents.Label {
                                Layout.alignment: Qt.AlignRight
                                text: "▼ " + (root.wx ? root.fmt(root.wx.daily.temperature_2m_min[0]) : "")
                                color: root.loColor
                                font.pixelSize: root.px(0.85)
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    // detail tiles: laid out row by row so the last row stretches to full width.
                    // Columns and tile height adapt to how many are enabled, so turning more on
                    // makes tiles smaller instead of growing the widget.
                    ColumnLayout {
                        id: tiles
                        visible: root.wx !== null && root.cfg.showStats && n > 0
                        Layout.fillWidth: true
                        spacing: gap
                        readonly property int n: root.statList.length
                        readonly property int autoCols: n <= 3 ? Math.max(1, n) : n === 4 ? 4 : n <= 6 ? 3 : 4
                        readonly property int cols: root.cfg.tileColumns === 0 ? autoCols : root.cfg.tileColumns + 1
                        readonly property int rows: Math.ceil(n / Math.max(1, cols))
                        readonly property real gap: root.u * 0.3
                        readonly property bool compact: rows >= 3
                        readonly property real budget: root.u * 4.6
                        readonly property real tileH: compact
                                                      ? Math.max(root.u * 0.95, (budget - gap * (rows - 1)) / rows)
                                                      : root.u * 2.2
                        readonly property int labelPx: compact ? Math.max(6, Math.round(Math.min(root.u * 0.62, tileH * 0.55)))
                                                               : root.px(0.6)
                        readonly property int valuePx: compact ? labelPx : root.px(0.78)
                        readonly property var rowModel: {
                            var out = []
                            for (var i = 0; i < n; i += cols) out.push(root.statList.slice(i, i + cols))
                            return out
                        }

                        Repeater {
                            model: tiles.rowModel
                            delegate: RowLayout {
                                id: tileRow
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                spacing: tiles.gap

                                Repeater {
                                    model: tileRow.modelData
                                    delegate: Rectangle {
                                        id: tile
                                        required property var modelData
                                        required property int index
                                        readonly property int order: tileRow.index * tiles.cols + index
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        Layout.minimumWidth: 0
                                        Layout.preferredHeight: tiles.tileH
                                        radius: Math.min(root.u * 0.4, tiles.tileH / 3)
                                        clip: true
                                        color: root.fgA(root.tileA + (tileHover.hovered || activeFocus ? 0.06 : 0))
                                        scale: tileHover.hovered ? 1.04 : 1
                                        Behavior on color { enabled: root.cfg.animations; ColorAnimation { duration: 160 } }
                                        Behavior on scale { enabled: root.cfg.animations; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                                        activeFocusOnTab: true
                                        Accessible.role: Accessible.Button
                                        Accessible.name: tile.modelData.k + " " + tile.modelData.v
                                        function openTile() {
                                            var p = tile.mapToItem(full, 0, 0)
                                            root.detailFrom = Qt.rect(p.x, p.y, tile.width * tile.scale, tile.height * tile.scale)
                                            root.detailFromRadius = tile.radius
                                            root.detailKey = tile.modelData.key
                                        }
                                        Keys.onReturnPressed: openTile()
                                        Keys.onSpacePressed: openTile()
                                        HoverHandler { id: tileHover; cursorShape: Qt.PointingHandCursor }
                                        TapHandler { onTapped: tile.openTile() }

                                        opacity: root.cfg.animations ? 0 : 1
                                        transform: Translate { id: tileShift; y: root.cfg.animations ? root.u * 0.4 : 0 }
                                        Component.onCompleted: if (root.cfg.animations) tileIn.start()
                                        ParallelAnimation {
                                            id: tileIn
                                            SequentialAnimation {
                                                PauseAnimation { duration: tile.order * 35 }
                                                NumberAnimation { target: tile; property: "opacity"; to: 1; duration: 260 }
                                            }
                                            SequentialAnimation {
                                                PauseAnimation { duration: tile.order * 35 }
                                                NumberAnimation { target: tileShift; property: "y"; to: 0; duration: 320; easing.type: Easing.OutCubic }
                                            }
                                        }

                                        GridLayout {
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.leftMargin: root.u * 0.45
                                            anchors.rightMargin: root.u * 0.4
                                            columns: tiles.compact ? 2 : 1
                                            rowSpacing: 0
                                            columnSpacing: root.u * 0.3
                                            PlasmaComponents.Label {
                                                text: tile.modelData.k
                                                color: root.sub
                                                font.pixelSize: tiles.labelPx
                                                fontSizeMode: Text.HorizontalFit
                                                minimumPixelSize: Math.max(6, Math.round(tiles.labelPx * 0.75))
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                                Layout.minimumWidth: 0
                                            }
                                            RowLayout {
                                                spacing: root.u * 0.2
                                                Layout.fillWidth: true
                                                Layout.minimumWidth: 0
                                                // value shrinks to fit inside its tile instead of spilling out
                                                PlasmaComponents.Label {
                                                    text: tile.modelData.v
                                                    color: tile.modelData.c !== undefined ? tile.modelData.c : root.fg
                                                    font.pixelSize: tiles.valuePx
                                                    font.weight: Font.DemiBold
                                                    fontSizeMode: Text.HorizontalFit
                                                    minimumPixelSize: Math.max(6, Math.round(tiles.valuePx * 0.6))
                                                    elide: Text.ElideRight
                                                    horizontalAlignment: tiles.compact ? Text.AlignRight : Text.AlignLeft
                                                    Layout.fillWidth: true
                                                    Layout.minimumWidth: 0
                                                }
                                                PlasmaComponents.Label {
                                                    visible: tile.modelData.arrow !== undefined
                                                    text: "↑"
                                                    color: root.fg
                                                    font.pixelSize: tiles.valuePx
                                                    font.weight: Font.Bold
                                                    rotation: (tile.modelData.arrow || 0) + 180
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ===== right / bottom: sun, moon, forecast =====
                ColumnLayout {
                    visible: root.wx !== null && (root.cfg.showSun || root.cfg.showMoon
                                                  || root.cfg.showDaylight || root.cfg.showForecast)
                    Layout.fillWidth: true
                    Layout.alignment: full.wide ? Qt.AlignVCenter : Qt.AlignTop
                    spacing: root.u * 0.5

                    // sun / moon arc
                    SunArc {
                        id: arcBox
                        visible: root.cfg.showSun && root.cfg.sunStyle === 0 && root.sun !== null
                        sun: root.sun
                        moon: root.moon
                        showDaylight: root.cfg.showDaylight
                        showMoon: root.cfg.showMoon
                        u: root.u
                        arcExtra: full.arcExtra
                        fg: root.fg
                        sub: root.sub
                        hiColor: root.hiColor
                        sunColor: root.sunColor
                        animations: root.cfg.animations
                        pxFn: root.px
                    }

                    // simple bar alternative
                    RowLayout {
                        visible: root.cfg.showSun && root.cfg.sunStyle === 1 && root.sun !== null
                        Layout.fillWidth: true
                        spacing: root.u * 0.4
                        PlasmaComponents.Label {
                            text: (root.sun && root.sun.day ? "☀ " : "☾ ") + (root.sun ? root.sun.from : "")
                            color: root.sub
                            font.pixelSize: root.px(0.62)
                        }
                        Item {
                            id: barBox
                            Layout.fillWidth: true
                            Layout.preferredHeight: root.px(0.9)
                            property real shown: 0
                            readonly property real target: root.sun ? root.sun.progress : 0
                            Behavior on shown { enabled: root.cfg.animations; NumberAnimation { duration: 1200; easing.type: Easing.OutCubic } }
                            onTargetChanged: shown = target
                            Component.onCompleted: shown = target
                            Rectangle {
                                id: track
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: Math.max(2, root.u * 0.2)
                                radius: height / 2
                                color: root.fgA(0.14)
                            }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: track.width * barBox.shown
                                height: track.height
                                radius: height / 2
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: root.sun && root.sun.day ? root.hiColor : "#7aa2f7" }
                                    GradientStop { position: 1; color: root.sun && root.sun.day ? root.sunColor : "#bb9af7" }
                                }
                            }
                            PlasmaComponents.Label {
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, Math.min(track.width - width, track.width * barBox.shown - width / 2))
                                text: root.sun && root.sun.day ? "☀" : root.moon.emoji
                                color: root.sunColor
                                font.pixelSize: root.px(0.85)
                            }
                        }
                        PlasmaComponents.Label {
                            text: root.sun ? root.sun.to : ""
                            color: root.sub
                            font.pixelSize: root.px(0.62)
                        }
                    }

                    RowLayout {
                        visible: root.sun !== null && !(root.cfg.showSun && root.cfg.sunStyle === 0)
                                 && (bottomText.text !== "" || root.cfg.showMoon)
                        Layout.fillWidth: true
                        PlasmaComponents.Label {
                            id: bottomText
                            // the arc already shows these, the bar does not
                            text: !root.sun || (root.cfg.showSun && root.cfg.sunStyle === 0) ? ""
                                  : [root.cfg.showSun ? root.sun.text : "", root.cfg.showDaylight ? root.sun.span : ""]
                                    .filter(function (s) { return s !== "" }).join("  ·  ")
                            color: root.sub
                            font.pixelSize: root.px(0.62)
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        PlasmaComponents.Label {
                            visible: root.cfg.showMoon
                            text: root.moon.emoji + " " + root.moon.name + " · " + root.moon.illum + "%"
                            color: root.sub
                            font.pixelSize: root.px(0.62)
                        }
                    }

                    // forecast tabs
                    RowLayout {
                        visible: root.cfg.showForecast
                        Layout.fillWidth: true
                        spacing: root.u * 0.2
                        Repeater {
                            model: [i18n("Hourly"), i18n("%1 days", root.cfg.dayCount)]
                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                implicitWidth: tabLabel.implicitWidth + root.u * 0.8
                                implicitHeight: tabLabel.implicitHeight + root.u * 0.25
                                radius: root.u * 0.3
                                color: root.view === index ? root.fgA(Math.max(0.14, root.tileA * 2)) : root.fgA(0)
                                Behavior on color { enabled: root.cfg.animations; ColorAnimation { duration: 200 } }
                                activeFocusOnTab: true
                                Accessible.role: Accessible.Button
                                Accessible.name: modelData
                                Keys.onReturnPressed: root.view = index
                                Keys.onSpacePressed: root.view = index
                                PlasmaComponents.Label {
                                    id: tabLabel
                                    anchors.centerIn: parent
                                    text: modelData
                                    color: root.fg
                                    font.pixelSize: root.px(0.62)
                                    font.weight: root.view === index ? Font.DemiBold : Font.Normal
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.view = index
                                }
                            }
                        }
                        Item { Layout.fillWidth: true }
                    }

                    // forecast cells
                    RowLayout {
                        visible: root.cfg.showForecast
                        Layout.fillWidth: true
                        spacing: root.u * 0.3

                        Repeater {
                            model: root.view === 0 ? root.hours : root.days
                            delegate: Rectangle {
                                id: fcell
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: cell.implicitHeight + root.u * 0.5
                                radius: root.u * 0.4
                                color: root.fgA(root.tileA + (cellHover.hovered || activeFocus ? 0.06 : 0))
                                scale: cellHover.hovered ? 1.05 : 1
                                Behavior on color { enabled: root.cfg.animations; ColorAnimation { duration: 160 } }
                                Behavior on scale { enabled: root.cfg.animations; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                                activeFocusOnTab: true
                                Accessible.role: Accessible.Button
                                Accessible.name: fcell.modelData.label
                                function openCell() {
                                    var p = fcell.mapToItem(full, 0, 0)
                                    root.detailFrom = Qt.rect(p.x, p.y, fcell.width * fcell.scale, fcell.height * fcell.scale)
                                    root.detailFromRadius = fcell.radius
                                    root.detailKey = root.view === 0 ? ("hour:" + fcell.modelData.hourIndex) : ("day:" + fcell.modelData.dayIndex)
                                }
                                Keys.onReturnPressed: openCell()
                                Keys.onSpacePressed: openCell()
                                HoverHandler { id: cellHover; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: fcell.openCell() }

                                opacity: root.cfg.animations ? 0 : 1
                                transform: Translate { id: cellShift; y: root.cfg.animations ? root.u * 0.5 : 0 }
                                Component.onCompleted: if (root.cfg.animations) cellIn.start()
                                ParallelAnimation {
                                    id: cellIn
                                    SequentialAnimation {
                                        PauseAnimation { duration: fcell.index * 45 }
                                        NumberAnimation { target: fcell; property: "opacity"; to: 1; duration: 260 }
                                    }
                                    SequentialAnimation {
                                        PauseAnimation { duration: fcell.index * 45 }
                                        NumberAnimation { target: cellShift; property: "y"; to: 0; duration: 340; easing.type: Easing.OutBack }
                                    }
                                }

                                ColumnLayout {
                                    id: cell
                                    anchors.centerIn: parent
                                    spacing: root.u * 0.1
                                    PlasmaComponents.Label {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: fcell.modelData.label
                                        color: root.sub
                                        font.pixelSize: root.px(0.6)
                                    }
                                    Kirigami.Icon {
                                        Layout.alignment: Qt.AlignHCenter
                                        Layout.preferredWidth: root.px(1.3)
                                        Layout.preferredHeight: root.px(1.3)
                                        source: root.iconFor(fcell.modelData.code, root.view === 0 ? fcell.modelData.day : 1)
                                        fallback: "weather-none-available"
                                    }
                                    PlasmaComponents.Label {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: root.view === 0 ? root.fmt(fcell.modelData.temp) : root.fmt(fcell.modelData.hi)
                                        color: root.view === 0 ? root.fg : root.hiColor
                                        font.pixelSize: root.px(0.75)
                                        font.weight: Font.DemiBold
                                    }
                                    PlasmaComponents.Label {
                                        visible: root.view === 1
                                        Layout.alignment: Qt.AlignHCenter
                                        text: root.view === 1 ? root.fmt(fcell.modelData.lo) : ""
                                        color: root.loColor
                                        font.pixelSize: root.px(0.62)
                                    }
                                    PlasmaComponents.Label {
                                        visible: root.cfg.showForecastRain
                                        Layout.alignment: Qt.AlignHCenter
                                        text: fcell.modelData.pop > 0 ? root.kindIcon(fcell.modelData.kind) + fcell.modelData.pop + "%" : " "
                                        color: fcell.modelData.kind === "snow" ? root.snowColor : root.rainColor
                                        font.pixelSize: root.px(0.55)
                                    }
                                }
                            }
                        }
                    }
                }

                // footer: data source + last update
                RowLayout {
                    visible: root.cfg.showSource || (root.cfg.showUpdated && root.updatedText !== "")
                    Layout.columnSpan: full.wide ? 2 : 1
                    Layout.fillWidth: true
                    spacing: root.u * 0.3
                    PlasmaComponents.Label {
                        visible: root.cfg.showSource
                        text: i18n("Weather data: %1", "<a href=\"https://open-meteo.com/\">Open-Meteo.com</a>")
                        textFormat: Text.StyledText
                        linkColor: root.loColor
                        color: root.sub
                        font.pixelSize: root.px(0.58)
                        onLinkActivated: function (link) { Qt.openUrlExternally(link) }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                    Item { Layout.fillWidth: true }
                    PlasmaComponents.Label {
                        visible: root.cfg.showUpdated && root.updatedText !== ""
                        text: root.updatedText
                        color: root.sub
                        font.pixelSize: root.px(0.58)
                    }
                }
            }
        }

        // ---------------- wallpaper sampler (for Auto text color) ----------------
        Image {
            id: wallImg
            visible: false
            asynchronous: true
            cache: false
            sourceSize.width: 384
            source: root.autoText && root.wallPath !== "" ? "file://" + root.wallPath : ""
            onStatusChanged: if (status === Image.Ready) sampler.requestPaint()
        }
        Canvas {
            id: sampler
            // must be "visible" for onPaint to run; it is 1% opaque and sits behind everything
            visible: root.autoText
            opacity: 0.01
            z: -10
            width: 96
            height: Math.max(1, Math.round(96 * (full.Window.height > 0 ? full.Window.height / Math.max(1, full.Window.width) : 0.5625)))
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                if (wallImg.status !== Image.Ready || full.Window.width <= 0) return
                var W = width, H = height, iw = wallImg.implicitWidth, ih = wallImg.implicitHeight
                if (iw <= 0 || ih <= 0) return
                // assumes the default "Scaled and Cropped" fill mode
                var s = Math.max(W / iw, H / ih), dw = iw * s, dh = ih * s
                ctx.drawImage(wallImg, (W - dw) / 2, (H - dh) / 2, dw, dh)
                var p = full.mapToItem(null, 0, 0)
                var rx = Math.max(0, Math.floor(p.x / full.Window.width * W))
                var ry = Math.max(0, Math.floor(p.y / full.Window.height * H))
                var rw = Math.max(1, Math.min(W - rx, Math.ceil(full.width / full.Window.width * W)))
                var rh = Math.max(1, Math.min(H - ry, Math.ceil(full.height / full.Window.height * H)))
                var px = ctx.getImageData(rx, ry, rw, rh).data
                var sum = 0, n = 0
                for (var i = 0; i < px.length; i += 4) {
                    sum += (0.2126 * px[i] + 0.7152 * px[i + 1] + 0.0722 * px[i + 2]) / 255
                    n++
                }
                ctx.clearRect(0, 0, W, H)
                if (n > 0) root.wallLum = sum / n
            }
        }
        Connections {
            target: root
            function onSampleRequested() { sampler.requestPaint() }
        }


        // ---------------- detail panel (click a tile or forecast cell) ----------------
        DetailOverlay {
            id: overlay
            detail: root.detail
            detailFrom: root.detailFrom
            detailFromRadius: root.detailFromRadius
            u: root.u
            ownBg: full.ownBg
            panelColor: root.panelColor
            panelShadow: root.cfg.panelShadow
            cornerRadius: root.cfg.cornerRadius
            animations: root.cfg.animations
            loColor: root.loColor
            hiColor: root.hiColor
            fullWidth: full.width
            fullHeight: full.height
            wide: full.wide
            pxFn: root.px
            lumFn: root.lum
            cssFn: root.css
            onCloseRequested: root.detailKey = ""
        }
    }
}
