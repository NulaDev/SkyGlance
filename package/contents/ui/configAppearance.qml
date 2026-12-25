import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQControls

KCM.SimpleKCM {
    property alias cfg_layoutMode: layoutCombo.currentIndex
    property alias cfg_tileColumns: colsCombo.currentIndex
    property alias cfg_animations: animBox.checked
    property alias cfg_bgStyle: styleCombo.currentIndex
    property alias cfg_bgColorMode: colorModeCombo.currentIndex
    property alias cfg_bgColor: colorButton.color
    property alias cfg_bgOpacity: opacitySlider.value
    property alias cfg_cornerRadius: radiusSpin.value
    property alias cfg_panelBorder: borderBox.checked
    property alias cfg_panelShadow: shadowPanelBox.checked
    property alias cfg_tileOpacity: tileSlider.value
    property alias cfg_textColorMode: textCombo.currentIndex
    property alias cfg_textShadow: shadowBox.checked
    property alias cfg_dimSecondary: dimBox.checked
    property alias cfg_secondaryOpacity: dimSlider.value

    readonly property bool ownPanel: styleCombo.currentIndex === 0

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: layoutCombo
            Kirigami.FormData.label: i18n("Layout:")
            model: [i18n("Automatic (wide when stretched)"), i18n("Stacked"), i18n("Wide (side by side)")]
        }
        QQC2.ComboBox {
            id: colsCombo
            Kirigami.FormData.label: i18n("Detail tile columns:")
            model: [i18n("Automatic (fit to tiles shown)"), "2", "3", "4"]
        }
        QQC2.CheckBox {
            id: animBox
            Kirigami.FormData.label: i18n("Motion:")
            text: i18n("Animations")
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Background") }

        QQC2.ComboBox {
            id: styleCombo
            Kirigami.FormData.label: i18n("Style:")
            model: [i18n("Widget panel (adjustable opacity)"), i18n("Plasma theme frame (blurred)"), i18n("None")]
        }
        QQC2.ComboBox {
            id: colorModeCombo
            enabled: ownPanel
            Kirigami.FormData.label: i18n("Color:")
            model: [i18n("Plasma theme color"), i18n("Custom color")]
        }
        KQControls.ColorButton {
            id: colorButton
            visible: colorModeCombo.currentIndex === 1
            enabled: ownPanel
            Kirigami.FormData.label: i18n("Custom color:")
            showAlphaChannel: false
        }
        RowLayout {
            enabled: ownPanel
            Kirigami.FormData.label: i18n("Opacity:")
            QQC2.Slider {
                id: opacitySlider
                from: 0
                to: 100
                stepSize: 1
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
            }
            QQC2.Label { text: Math.round(opacitySlider.value) + "%" }
        }
        QQC2.SpinBox {
            id: radiusSpin
            enabled: ownPanel
            Kirigami.FormData.label: i18n("Corner radius:")
            from: 0
            to: 40
        }
        QQC2.CheckBox {
            id: borderBox
            enabled: ownPanel
            text: i18n("Thin border")
        }
        QQC2.CheckBox {
            id: shadowPanelBox
            enabled: ownPanel
            text: i18n("Drop shadow")
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Tile background:")
            QQC2.Slider {
                id: tileSlider
                from: 0
                to: 30
                stepSize: 1
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
            }
            QQC2.Label { text: Math.round(tileSlider.value) + "%" }
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Text") }

        QQC2.ComboBox {
            id: textCombo
            Kirigami.FormData.label: i18n("Text color:")
            model: [i18n("Follow Plasma theme"), i18n("Always light"), i18n("Always dark"), i18n("Auto (match wallpaper)")]
        }
        QQC2.CheckBox {
            id: shadowBox
            text: i18n("Text shadow (helps on bright wallpapers)")
        }
        QQC2.CheckBox {
            id: dimBox
            text: i18n("Dim secondary text (labels, times)")
        }
        RowLayout {
            enabled: dimBox.checked
            Kirigami.FormData.label: i18n("Secondary text opacity:")
            QQC2.Slider {
                id: dimSlider
                from: 30
                to: 100
                stepSize: 1
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
            }
            QQC2.Label { text: Math.round(dimSlider.value) + "%" }
        }
    }
}
