import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_showLocation: b1.checked
    property alias cfg_showRefresh: b2.checked
    property alias cfg_showUpdated: b3.checked
    property alias cfg_showSource: b7.checked
    property alias cfg_showCondition: b4.checked
    property alias cfg_showFeelsLike: b5.checked
    property alias cfg_showHiLo: b6.checked
    property alias cfg_showStats: s0.checked
    property alias cfg_showHumidity: s1.checked
    property alias cfg_showWind: s2.checked
    property alias cfg_showGusts: s3.checked
    property alias cfg_showPressure: s4.checked
    property alias cfg_showDewPoint: s5.checked
    property alias cfg_showVisibility: s6.checked
    property alias cfg_showClouds: s7.checked
    property alias cfg_showPrecipNow: s8.checked
    property alias cfg_showRainChance: s9.checked
    property alias cfg_showUv: s10.checked
    property alias cfg_showAqi: s11.checked
    property alias cfg_showPollen: s12.checked
    property alias cfg_showSun: m1.checked
    property alias cfg_showMoon: m2.checked
    property alias cfg_sunStyle: sunCombo.currentIndex
    property alias cfg_showDaylight: m3.checked
    property alias cfg_showForecast: f0.checked
    property alias cfg_showForecastRain: f1.checked
    property alias cfg_defaultForecast: fCombo.currentIndex
    property alias cfg_hourCount: fHours.value
    property alias cfg_hourStep: fStep.value
    property alias cfg_dayCount: fDays.value

    Kirigami.FormLayout {
        QQC2.CheckBox { id: b1; Kirigami.FormData.label: i18n("Header:"); text: i18n("Location name") }
        QQC2.CheckBox { id: b2; text: i18n("Refresh button") }
        QQC2.CheckBox { id: b3; Kirigami.FormData.label: i18n("Footer:"); text: i18n("“Updated … ago” text") }
        QQC2.CheckBox { id: b7; text: i18n("Weather data source (Open-Meteo)") }

        Kirigami.Separator { Kirigami.FormData.isSection: true }

        QQC2.CheckBox { id: b4; Kirigami.FormData.label: i18n("Current:"); text: i18n("Condition text") }
        QQC2.CheckBox { id: b5; text: i18n("Feels like") }
        QQC2.CheckBox { id: b6; text: i18n("Today's high / low") }

        Kirigami.Separator { Kirigami.FormData.isSection: true }

        QQC2.CheckBox { id: s0; Kirigami.FormData.label: i18n("Detail tiles:"); text: i18n("Show detail tiles") }
        GridLayout {
            enabled: s0.checked
            columns: 2
            QQC2.CheckBox { id: s1; text: i18n("Humidity") }
            QQC2.CheckBox { id: s2; text: i18n("Wind") }
            QQC2.CheckBox { id: s3; text: i18n("Wind gusts") }
            QQC2.CheckBox { id: s4; text: i18n("Pressure") }
            QQC2.CheckBox { id: s5; text: i18n("Dew point") }
            QQC2.CheckBox { id: s6; text: i18n("Visibility") }
            QQC2.CheckBox { id: s7; text: i18n("Cloud cover") }
            QQC2.CheckBox { id: s8; text: i18n("Precipitation now") }
            QQC2.CheckBox { id: s9; text: i18n("Rain / snow chance") }
            QQC2.CheckBox { id: s10; text: i18n("UV index") }
            QQC2.CheckBox { id: s11; text: i18n("Air quality") }
            QQC2.CheckBox { id: s12; text: i18n("Pollen") }
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true }

        QQC2.CheckBox { id: m1; Kirigami.FormData.label: i18n("Sky:"); text: i18n("Sun / moon path") }
        QQC2.ComboBox {
            id: sunCombo
            enabled: m1.checked
            Kirigami.FormData.label: i18n("Path style:")
            model: [i18n("Arc"), i18n("Bar")]
        }
        QQC2.CheckBox { id: m2; text: i18n("Moon phase") }
        QQC2.CheckBox { id: m3; text: i18n("Daylight / night length") }

        Kirigami.Separator { Kirigami.FormData.isSection: true }

        QQC2.CheckBox { id: f0; Kirigami.FormData.label: i18n("Forecast:"); text: i18n("Show forecast") }
        QQC2.CheckBox { id: f1; enabled: f0.checked; text: i18n("Show chance of rain") }
        QQC2.ComboBox {
            id: fCombo
            enabled: f0.checked
            Kirigami.FormData.label: i18n("Open on:")
            model: [i18n("Hourly"), i18n("Daily")]
        }
        QQC2.SpinBox { id: fHours; enabled: f0.checked; Kirigami.FormData.label: i18n("Hours shown:"); from: 3; to: 12 }
        QQC2.SpinBox { id: fStep; enabled: f0.checked; Kirigami.FormData.label: i18n("Hour step:"); from: 1; to: 3 }
        QQC2.SpinBox { id: fDays; enabled: f0.checked; Kirigami.FormData.label: i18n("Days shown:"); from: 3; to: 7 }
    }
}
