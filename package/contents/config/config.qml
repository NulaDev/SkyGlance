import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("Location")
        icon: "mark-location"
        source: "configGeneral.qml"
    }
    ConfigCategory {
        name: i18n("Appearance")
        icon: "preferences-desktop-color"
        source: "configAppearance.qml"
    }
    ConfigCategory {
        name: i18n("Panel")
        icon: "dashboard-show"
        source: "configPanel.qml"
    }
    ConfigCategory {
        name: i18n("Display")
        icon: "view-visible"
        source: "configDisplay.qml"
    }
}
