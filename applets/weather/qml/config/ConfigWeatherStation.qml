/*
 * SPDX-FileCopyrightText: 2016, 2018 Friedrich W. H. Kossebau <kossebau@kde.org>
 * SPDX-FileCopyrightText: 2022 Ismael Asensio <isma.af@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.kcmutils as KCM

KCM.ScrollViewKCM {
    id: weatherStationConfigPage

    LocationsControl {
        id: locationListModel
        onLocationSearchDone: {
            weatherStationConfigPage.isSearching = false;
        }
    }

    property string cfg_provider
    property string cfg_placeInfo
    property string cfg_placeDisplayName

    property alias cfg_updateInterval: updateIntervalSpin.value

    property Kirigami.SearchField __searchField // bound from header

    readonly property bool hasSource: cfg_provider !== "" && cfg_placeInfo !== ""
    readonly property bool canSearch: !!__searchField.text && locationListModel.hasProviders

    // The model property `isValidatingInput` doesn't account for the timer delay
    // We use a custom property to provide a more responsive feedback
    property bool isSearching: false

    // Plasmoid config pages don't offer this functionality built-in; manufacture it here
    function resetLocation() : void {
        weatherStationConfigPage.cfg_provider = Plasmoid.configuration.provider;
        weatherStationConfigPage.cfg_placeInfo = Plasmoid.configuration.placeInfo;
        weatherStationConfigPage.cfg_placeDisplayName = Plasmoid.configuration.placeDisplayName;
    }

    headerPaddingEnabled: false
    forceFooterSeparator: true

    header: ColumnLayout {
        spacing: Kirigami.Units.smallSpacing

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            position: Kirigami.InlineMessage.Position.Header
            visible: ['wettercom', 'dwd'].includes(weatherStationConfigPage.cfg_provider)
            text: i18nc("@label:info. %1 is the name of a weather service",
                        "“%1” may not offer the current temperature or other weather conditions for this location.",
                        locationListModel.getProviderDisplayName(weatherStationConfigPage.cfg_provider))
        }

        Kirigami.Form {
            Layout.topMargin: weatherStationConfigPage.margins
            Layout.bottomMargin: weatherStationConfigPage.margins
            Layout.fillWidth: true
            Kirigami.FormGroup {
                Kirigami.FormEntry {
                    title: i18nc("@label:spinbox", "Update every:")
                    contentItem: QQC2.SpinBox {
                        id: updateIntervalSpin


                        textFromValue: function(value) {
                            return (i18np("%1 minute", "%1 minutes", value));
                        }
                        valueFromText: function(text) {
                            return parseInt(text);
                        }

                        from: 30
                        to: 3600
                        editable: true
                    }
                }
                Kirigami.FormEntry {
                    contentItem: QQC2.Label {
                        Kirigami.FormData.label: i18nc("@label", "Location:")

                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        opacity: weatherStationConfigPage.hasSource ? 1 : 0.75

                        text: {
                            if (weatherStationConfigPage.hasSource) {
                                if (weatherStationConfigPage.cfg_placeDisplayName !== "") {
                                    return weatherStationConfigPage.cfg_placeDisplayName;
                                }
                                return weatherStationConfigPage.cfg_placeInfo;
                            }
                            return i18nc("No location is currently selected", "None selected");
                        }
                        textFormat: Text.PlainText
                    }
                }
                Kirigami.FormEntry {
                    contentItem: QQC2.Label {
                        Kirigami.FormData.label: weatherStationConfigPage.hasSource ? i18nc("@label", "Provider:") : ""

                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        // Keep it visible to avoid height changes which can confuse AppletConfigurationPage
                        opacity: weatherStationConfigPage.hasSource ? 1 : 0

                        text: {
                            if (weatherStationConfigPage.hasSource) {
                                return locationListModel.getProviderDisplayName(weatherStationConfigPage.cfg_provider);
                            }
                            return "";
                        }
                        textFormat: Text.PlainText
                    }
                }
            }
        }
    }

    view: ListView {
        id: locationListView
        model: locationListModel
        focus: true
        activeFocusOnTab: true
        keyNavigationEnabled: true
        enabled: locationListModel.hasProviders

        headerPositioning: ListView.OverlayHeader
        header: Kirigami.InlineViewHeader {
            id: viewHeader
            width: locationListView.width
            actions: [
                Kirigami.Action {
                    displayComponent: Kirigami.SearchField {
                        id: searchStringEdit

                        width: viewHeader.availableWidth

                        focus: true
                        enabled: locationListModel.hasProviders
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
                            weatherStationConfigPage.isSearching = text.length > 0
                            searchDelayTimer.restart();
                        }

                        Keys.onUpPressed: event => {
                            if (locationListView.currentIndex != 0) {
                                locationListView.currentIndex--;
                            }
                            event.accepted = true;
                        }
                        Keys.onDownPressed: event => {
                            if (locationListView.currentIndex != locationListView.count - 1) {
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
                }
            ]
        }

        onCurrentIndexChanged: {
            if (locationListView.currentIndex === -1) {
                weatherStationConfigPage.resetLocation();
                return;
            }

            const provider = locationListModel.getProviderByIndex(locationListView.currentIndex);
            const placeInfo = locationListModel.getPlaceInfoByIndex(locationListView.currentIndex);
            if (provider && placeInfo) {
                weatherStationConfigPage.cfg_provider = provider;
                weatherStationConfigPage.cfg_placeInfo = placeInfo;
                const placeDisplayName = locationListModel.getPlaceDisplayNameByIndex(locationListView.currentIndex);
                if (!!placeDisplayName && placeDisplayName !== "") {
                    weatherStationConfigPage.cfg_placeDisplayName = placeDisplayName
                } else {
                    weatherStationConfigPage.cfg_placeDisplayName = "";
                }
            }
        }

        delegate: QQC2.ItemDelegate {
            required property int index
            required property string displayName
            required property string station

            readonly property string provider: locationListModel.getProviderByIndex(index)
            readonly property string providerName: locationListModel.getProviderDisplayName(provider)

            width: ListView.view.width
            text: i18nc("A weather station location and the weather service it comes from",
                "%1 (%2)", displayName || station, providerName);
            highlighted: ListView.isCurrentItem

            onClicked: {
                locationListView.forceActiveFocus();
                locationListView.currentIndex = index;
            }
        }

        onCountChanged: {
            if (count === 0) {
                // ensure there's no hidden item selected while nothing is visible
                currentIndex = -1;
            } else {
                // pre-select first item to facilitate fast keyboard navigation
                currentIndex = 0;
            }

            // search results are async; emit the changed signal as the final action
            currentIndexChanged();
        }

        Keys.forwardTo: weatherStationConfigPage.__searchField

        Kirigami.PlaceholderMessage {
            id: listViewPlaceholder
            anchors.centerIn: parent
            width: parent.width - (Kirigami.Units.largeSpacing * 4)
            visible: locationListView.count === 0 && !weatherStationConfigPage.isSearching
            text: {
                if (weatherStationConfigPage.canSearch) {    // There is a search text
                    return i18nc("@info", "No weather stations found for '%1'", weatherStationConfigPage.__searchField.text);
                } else if (weatherStationConfigPage.hasSource) {
                    return i18nc("@info", "Search for a weather station to change your location");
                } else {
                    return i18nc("@info", "Search for a weather station to set your location");
                }
            }
            explanation: weatherStationConfigPage.canSearch ? i18nc("@info:usagetip", "If you've used this weather station in the past, it's possible that a server outage at the weather station provider has made it temporarily unavailable. Try again later.") : ""

        }

        QQC2.BusyIndicator {
            id: busy
            anchors.centerIn: parent
            visible: locationListView.count === 0 && weatherStationConfigPage.isSearching
        }
    }

    Component.onCompleted: weatherStationConfigPage.__searchField.forceActiveFocus()
}
