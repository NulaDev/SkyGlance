import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page

    property alias cfg_locationName: nameField.text
    property alias cfg_latitude: latField.text
    property alias cfg_longitude: lonField.text
    property alias cfg_useFahrenheit: fahrBox.checked
    property alias cfg_updateMinutes: intervalSpin.value

    property var results: []
    property string searchStatus: ""

    function doSearch() {
        var q = searchField.text.trim()
        if (q.length < 2) return
        searchStatus = i18n("Searching…")
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.status === 200) {
                try {
                    var d = JSON.parse(x.responseText)
                    page.results = d.results || []
                    page.searchStatus = page.results.length ? "" : i18n("No places found")
                } catch (e) {
                    page.searchStatus = i18n("Bad response")
                }
            } else {
                page.searchStatus = i18n("Search failed (%1)", x.status)
            }
        }
        x.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=6&language=" + encodeURIComponent(Qt.locale().name.substring(0, 2) || "en") + "&format=json&name="
               + encodeURIComponent(q))
        x.send()
    }

    Kirigami.FormLayout {
        RowLayout {
            Kirigami.FormData.label: i18n("Find city:")
            QQC2.TextField {
                id: searchField
                placeholderText: i18n("e.g. Vienna")
                Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                onAccepted: page.doSearch()
            }
            QQC2.Button {
                icon.name: "search"
                text: i18n("Search")
                onClicked: page.doSearch()
            }
        }

        ColumnLayout {
            visible: page.results.length > 0 || page.searchStatus !== ""
            Kirigami.FormData.label: i18n("Results:")
            QQC2.Label {
                visible: page.searchStatus !== ""
                text: page.searchStatus
                opacity: 0.7
            }
            Repeater {
                model: page.results
                delegate: QQC2.Button {
                    required property var modelData
                    flat: true
                    icon.name: "mark-location"
                    text: modelData.name
                          + (modelData.admin1 ? ", " + modelData.admin1 : "")
                          + (modelData.country ? ", " + modelData.country : "")
                    onClicked: {
                        nameField.text = modelData.name + (modelData.country ? ", " + modelData.country : "")
                        latField.text = String(modelData.latitude)
                        lonField.text = String(modelData.longitude)
                        page.results = []
                        page.searchStatus = i18n("Selected: %1", nameField.text)
                    }
                }
            }
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true }

        QQC2.TextField {
            id: nameField
            Kirigami.FormData.label: i18n("Display name:")
        }
        QQC2.TextField {
            id: latField
            Kirigami.FormData.label: i18n("Latitude:")
        }
        QQC2.TextField {
            id: lonField
            Kirigami.FormData.label: i18n("Longitude:")
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: fahrBox
            Kirigami.FormData.label: i18n("Units:")
            text: i18n("Fahrenheit and mph")
        }
        QQC2.SpinBox {
            id: intervalSpin
            Kirigami.FormData.label: i18n("Update every (min):")
            from: 5
            to: 180
            stepSize: 5
        }

    }
}
