/*
 * SPDX-FileCopyrightText: 2018 Friedrich W. H. Kossebau <kossebau@kde.org>
 * SPDX-FileCopyrightText: 2023 Ismael Asensio <isma.af@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: weatherStationConfigPage

    ProviderControl {
        id: providerListModel
    }

    LocationsControl {
        id: locationListModel

        onLocationSearchDone: {
            weatherStationConfigPage.isSearching = false;
        }
    }

    property bool cfg_autoPosition
    property string cfg_autoPositionProvider
    property int cfg_spatialResolution: cfg_autoPosition ? providerListModel.spatialResolution(cfg_autoPositionProvider) : 0

    property string cfg_provider
    property string cfg_placeInfo
    property string cfg_placeDisplayName

    property alias cfg_updateInterval: updateIntervalSpin.value

    property Kirigami.SearchField __searchField

    property bool isSearching: false

    readonly property bool hasSource: cfg_provider !== "" && cfg_placeInfo !== ""
    readonly property bool canSearch: !!__searchField?.text && providerListModel.hasProviders

    readonly property string selectedProvider: cfg_autoPosition ? cfg_autoPositionProvider : cfg_provider

    readonly property bool manualMode: !cfg_autoPosition || providerListModel.count <= 0

    ColumnLayout {
        id: pageLayout

        width: parent.width
        // Give ColumnLayout a concrete height equal to the visible KCM viewport
        // so Layout.fillHeight on ListView has a real ceiling to expand into.
        height: Math.max(implicitHeight, weatherStationConfigPage.availableHeight)
        spacing: Kirigami.Units.largeSpacing

        Kirigami.InlineMessage {
            Layout.fillWidth: true

            visible: weatherStationConfigPage.selectedProvider !== "" && providerListModel.providerQuality(weatherStationConfigPage.selectedProvider) < 2

            text: i18nc("@label:info. %1 is the name of a weather service", "“%1” may not offer the current temperature or other weather conditions for this location.", providerListModel.providerDisplayName(weatherStationConfigPage.selectedProvider))
        }

        Kirigami.Form {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop

            Kirigami.FormGroup {
                Kirigami.FormEntry {
                    title: i18nc("@label:spinbox", "Update every:")

                    contentItem: QQC2.SpinBox {
                        id: updateIntervalSpin

                        textFromValue: function (value) {
                            return i18np("%1 minute", "%1 minutes", value);
                        }

                        valueFromText: function (text) {
                            return parseInt(text);
                        }

                        from: 30
                        to: 3600
                        editable: true
                    }
                }
            }

            Kirigami.FormGroup {
                QQC2.ButtonGroup {
                    id: locationModeGroup
                }

                Kirigami.FormEntry {
                    title: i18nc("@label", "Location:")

                    contentItem: QQC2.RadioButton {
                        QQC2.ButtonGroup.group: locationModeGroup
                        text: i18nc("@option:radio", "Automatic")
                        checked: weatherStationConfigPage.cfg_autoPosition
                        enabled: providerListModel.count > 0

                        onToggled: {
                            if (checked) {
                                weatherStationConfigPage.cfg_autoPositionProvider = autoPositionProviderCombo.currentValue;
                                weatherStationConfigPage.cfg_autoPosition = true;
                            }
                        }
                    }
                }

                Kirigami.FormEntry {
                    visible: weatherStationConfigPage.cfg_autoPosition

                    contentItem: RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: Kirigami.Units.largeSpacing * 2

                        QQC2.Label {
                            text: i18nc("@label", "Weather provider:")
                        }

                        QQC2.ComboBox {
                            id: autoPositionProviderCombo

                            Layout.fillWidth: true

                            model: providerListModel
                            textRole: "displayName"
                            valueRole: "name"

                            currentIndex: {
                                const index = indexOfValue(weatherStationConfigPage.cfg_autoPositionProvider);
                                return index >= 0 ? index : 0;
                            }

                            onActivated: {
                                if (!currentValue) {
                                    weatherStationConfigPage.cfg_autoPositionProvider = "";
                                    return;
                                }

                                weatherStationConfigPage.cfg_autoPositionProvider = currentValue;
                            }
                        }
                    }
                }

                Kirigami.FormEntry {
                    contentItem: QQC2.RadioButton {
                        QQC2.ButtonGroup.group: locationModeGroup
                        text: i18nc("@option:radio", "Manual")
                        checked: weatherStationConfigPage.manualMode

                        onToggled: {
                            if (checked) {
                                weatherStationConfigPage.cfg_autoPosition = false;
                                searchStringEdit.forceActiveFocus();
                            }
                        }
                    }
                }

                Kirigami.FormEntry {
                    visible: weatherStationConfigPage.manualMode && weatherStationConfigPage.hasSource

                    contentItem: ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: Kirigami.Units.largeSpacing * 2
                        spacing: 0

                        QQC2.Label {
                            Layout.fillWidth: true

                            text: weatherStationConfigPage.cfg_placeDisplayName !== "" ? weatherStationConfigPage.cfg_placeDisplayName : weatherStationConfigPage.cfg_placeInfo

                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }

                        QQC2.Label {
                            Layout.fillWidth: true

                            text: locationListModel.getProviderDisplayName(weatherStationConfigPage.cfg_provider)

                            opacity: 0.7
                            font: Kirigami.Theme.smallFont
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                    }
                }
            }
        }

        Kirigami.SearchField {
            id: searchStringEdit

            Layout.fillWidth: true

            visible: weatherStationConfigPage.manualMode
            enabled: providerListModel.hasProviders

            placeholderText: weatherStationConfigPage.hasSource ? i18nc("@info:placeholder", "Enter new location") : i18nc("@info:placeholder", "Enter location")

            Binding {
                weatherStationConfigPage.__searchField: searchStringEdit
            }

            Timer {
                id: searchDelayTimer

                interval: 500

                onTriggered: {
                    if (!weatherStationConfigPage.canSearch) {
                        locationListModel.clear();
                        return;
                    }

                    locationListModel.searchLocations(searchStringEdit.text);
                }
            }

            onTextChanged: {
                weatherStationConfigPage.isSearching = text.length > 0;
                searchDelayTimer.restart();
            }

            Keys.onUpPressed: event => {
                if (locationListView.currentIndex > 0) {
                    locationListView.currentIndex--;
                }
                event.accepted = true;
            }

            Keys.onDownPressed: event => {
                if (locationListView.currentIndex < locationListView.count - 1) {
                    locationListView.currentIndex++;
                }
                event.accepted = true;
            }

            Keys.onEscapePressed: event => {
                if (searchStringEdit.text.length === 0) {
                    event.accepted = false;
                    return;
                }

                searchStringEdit.clear();
                event.accepted = true;
            }
        }

        // Fill remaining dialog height and scroll inside the list instead of the outer KCM page.
        ListView {
            id: locationListView

            Layout.fillWidth: true
            Layout.fillHeight: visible
            Layout.minimumHeight: visible ? Kirigami.Units.gridUnit * 8 : 0
            Layout.maximumHeight: visible ? Math.max(Kirigami.Units.gridUnit * 8, pageLayout.height - y - Kirigami.Units.largeSpacing) : 0

            visible: weatherStationConfigPage.manualMode

            clip: true
            interactive: contentHeight > height
            reuseItems: true

            QQC2.ScrollBar.vertical: QQC2.ScrollBar {
                id: locationScrollBar
                policy: locationListView.contentHeight > locationListView.height ? QQC2.ScrollBar.AsNeeded : QQC2.ScrollBar.AlwaysOff
            }

            model: locationListModel
            focus: true
            activeFocusOnTab: true
            keyNavigationEnabled: true

            delegate: QQC2.ItemDelegate {
                id: delegateItem

                required property int index
                required property string displayName
                required property string station

                readonly property string provider: locationListModel.getProviderByIndex(index)
                readonly property string providerName: locationListModel.getProviderDisplayName(provider)

                width: ListView.view.width - (locationScrollBar.visible ? locationScrollBar.width : 0)
                implicitHeight: Math.max(Kirigami.Units.gridUnit * 2, contentItem.implicitHeight + topPadding + bottomPadding)

                text: i18nc("A weather station location and the weather service it comes from", "%1 (%2)", displayName || station, providerName)

                highlighted: ListView.isCurrentItem

                onClicked: {
                    locationListView.forceActiveFocus();
                    locationListView.currentIndex = index;
                }
            }

            Keys.forwardTo: searchStringEdit

            onCurrentIndexChanged: {
                if (currentIndex < 0) {
                    return;
                }

                const provider = locationListModel.getProviderByIndex(currentIndex);
                const placeInfo = locationListModel.getPlaceInfoByIndex(currentIndex);
                const placeDisplayName = locationListModel.getPlaceDisplayNameByIndex(currentIndex) || "";

                if (!provider || !placeInfo) {
                    return;
                }

                if (weatherStationConfigPage.cfg_provider !== provider) {
                    weatherStationConfigPage.cfg_provider = provider;
                }
                if (weatherStationConfigPage.cfg_placeInfo !== placeInfo) {
                    weatherStationConfigPage.cfg_placeInfo = placeInfo;
                }
                if (weatherStationConfigPage.cfg_placeDisplayName !== placeDisplayName) {
                    weatherStationConfigPage.cfg_placeDisplayName = placeDisplayName;
                }
            }

            Kirigami.PlaceholderMessage {
                anchors.centerIn: parent

                width: parent.width - Kirigami.Units.largeSpacing * 4

                visible: locationListView.count === 0 && !weatherStationConfigPage.isSearching

                text: {
                    if (weatherStationConfigPage.canSearch) {
                        return i18nc("@info", "No weather stations found for '%1'", weatherStationConfigPage.__searchField.text);
                    }

                    return weatherStationConfigPage.hasSource ? i18nc("@info", "Search for a weather station to change your location") : i18nc("@info", "Search for a weather station to set your location");
                }

                explanation: weatherStationConfigPage.canSearch ? i18nc("@info:usagetip", "If you've used this weather station in the past, it's possible that a server outage at the weather station provider has made it temporarily unavailable. Try again later.") : ""
            }

            QQC2.BusyIndicator {
                anchors.centerIn: parent

                visible: weatherStationConfigPage.isSearching && locationListView.count === 0
            }
        }
    }

    Component.onCompleted: {
        providerListModel.loadCoordinateProviders();

        if (!manualMode) {
            if (cfg_autoPositionProvider === "" && autoPositionProviderCombo.count > 0) {
                cfg_autoPositionProvider = autoPositionProviderCombo.currentValue;
            }

            // Keep the configured provider if it is still available.
            // Otherwise, reset the automatic positioning configuration.
            if (autoPositionProviderCombo.indexOfValue(cfg_autoPositionProvider) < 0) {
                cfg_autoPositionProvider = "";
            }
        }

        if (manualMode) {
            searchStringEdit.forceActiveFocus();
        }
    }
}
