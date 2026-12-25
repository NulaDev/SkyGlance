import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_panelLayout: layoutCombo.currentIndex
    property alias cfg_panelFontScale: scaleSlider.value
    property alias cfg_panelShowIcon: c1.checked
    property alias cfg_panelShowTemp: c2.checked
    property alias cfg_panelShowCondition: c3.checked
    property alias cfg_panelShowFeels: c4.checked
    property alias cfg_panelShowHiLo: c5.checked
    property alias cfg_panelShowHumidity: c6.checked
    property alias cfg_panelShowWind: c7.checked
    property alias cfg_panelShowRain: c8.checked
    property alias cfg_panelShowUv: c9.checked
    property alias cfg_panelShowAqi: c10.checked
    property alias cfg_panelColored: colorBox.checked
    property alias cfg_panelSeparators: sepBox.checked
    property alias cfg_popupWidth: popW.value
    property alias cfg_popupHeight: popH.value

    Kirigami.FormLayout {
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.WordWrap
            opacity: 0.8
            text: i18n("These settings apply when the widget is placed in a panel. Clicking it opens the full weather view, which uses the Display and Appearance settings.")
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true }

        QQC2.ComboBox {
            id: layoutCombo
            Kirigami.FormData.label: i18n("Layout:")
            model: [i18n("One line"), i18n("Two lines (temperature over condition)")]
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Text size:")
            QQC2.Slider {
                id: scaleSlider
                from: 60
                to: 150
                stepSize: 5
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
            }
            QQC2.Label { text: Math.round(scaleSlider.value) + "%" }
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true }

        QQC2.CheckBox { id: c1; Kirigami.FormData.label: i18n("Show in panel:"); text: i18n("Weather icon") }
        QQC2.CheckBox { id: c2; text: i18n("Temperature") }
        QQC2.CheckBox { id: c3; text: i18n("Condition (e.g. “Clear”)") }
        QQC2.CheckBox { id: c4; text: i18n("Feels like") }
        QQC2.CheckBox { id: c5; text: i18n("Today's high / low") }
        QQC2.CheckBox { id: c6; text: i18n("Humidity") }
        QQC2.CheckBox { id: c7; text: i18n("Wind with direction") }
        QQC2.CheckBox { id: c8; text: i18n("Rain / snow chance (shows whichever is expected)") }
        QQC2.CheckBox { id: c9; text: i18n("UV index") }
        QQC2.CheckBox { id: c10; text: i18n("Air quality") }

        Kirigami.Separator { Kirigami.FormData.isSection: true }

        QQC2.CheckBox { id: colorBox; Kirigami.FormData.label: i18n("Style:"); text: i18n("Colored values (high/low, rain, UV, AQI)") }
        QQC2.CheckBox { id: sepBox; text: i18n("Thin separators between items") }
    
        Kirigami.Separator { Kirigami.FormData.isSection: true }

        QQC2.SpinBox { id: popW; Kirigami.FormData.label: i18n("Popup width:"); from: 14; to: 40 }
        QQC2.SpinBox { id: popH; Kirigami.FormData.label: i18n("Popup height:"); from: 14; to: 50 }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.WordWrap
            opacity: 0.8
            text: i18n("In grid units. Plasma centers the popup under the widget; a popup wider than the widget hangs out evenly on both sides.")
        }
    }
}
