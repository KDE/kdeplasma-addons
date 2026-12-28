/*
 * SPDX-FileCopyrightText: 2018 Friedrich W. H. Kossebau <kossebau@kde.org>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick

import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.plasma.plasmoid
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

PlasmaExtras.Representation {
    id: root

    property int status: 0

    property int invalidUnit: 0
    property int displaySpeedUnit: 0
    property int displayPressureUnit: 0
    property int displayTemperatureUnit: 0
    property int displayVisibilityUnit: 0
    property int displayPrecipitationUnit: 0

    property var station: null
    property var hourlyForecasts: null
    property var dayForecasts: null
    property var warnings: null
    property var lastObservation: null
    property var metaData: null

    readonly property alias stackDepth: stack.depth

    property var warningsPageItem: null
    property var hourlyGraphPageItem: null

    function popStack(): void {
        stack.pop(null);
        warningsPageItem = null;
        hourlyGraphPageItem = null;
    }

    // Return to the weather page when the forecast is no longer available.
    onStatusChanged: {
        if (status === WeatherControl.Timeout || root.status === WeatherControl.NeedsConfiguration) {
            stack.pop(null);
            warningsPageItem = null;
            hourlyGraphPageItem = null;
        }
    }

    // Close the warnings page when warnings are no longer available.
    onWarningsChanged: {
        if (!warnings && warningsPageItem) {
            stack.removePage(warningsPageItem);
            warningsPageItem = null;
        }
    }

    // Close the hourly graph page when hourly forecast data is no longer available.
    onHourlyForecastsChanged: {
        if (!hourlyForecasts || hourlyForecasts.totalHours === 0) {
            if (hourlyGraphPageItem) {
                stack.removePage(hourlyGraphPageItem);
                hourlyGraphPageItem = null;
            }
        }
    }

    // Ensure the applet is large enough to display the weather forecast in compact mode.
    Layout.minimumWidth: Math.max(Kirigami.Units.gridUnit * 24, stack.implicitWidth + rightPadding + leftPadding)
    Layout.minimumHeight: Math.max(Kirigami.Units.gridUnit * 14, stack.implicitHeight + topPadding + bottomPadding)
    Layout.margins: Kirigami.Units.smallSpacing

    header: PlasmaExtras.PlasmoidHeading {
        focus: true

        visible: stack.depth > 1 && Plasmoid.containment.pluginName !== "org.kde.plasma.systemtray"
        contentItem: RowLayout {
            Layout.fillWidth: true

            PlasmaComponents.ToolButton {
                icon.name: mirrored ? "go-previous-rtl-symbolic" : "go-previous-symbolic"
                text: i18nc("@action:button", "Return to Weather Forecast")
                visible: stack.depth > 1 && Plasmoid.containment.pluginName !== "org.kde.plasma.systemtray"

                onClicked: {
                    stack.removePage(stack.lastItem);
                }
            }
        }
    }

    PlasmaExtras.PlaceholderMessage {
        id: placeholderLocation
        anchors.centerIn: parent
        anchors.margins: Kirigami.Units.gridUnit
        // when not in panel, a configure button is already shown for needsConfiguration
        visible: (root.status === WeatherControl.NeedsConfiguration) && (Plasmoid.formFactor === PlasmaCore.Types.Vertical || Plasmoid.formFactor === PlasmaCore.Types.Horizontal)
        iconName: "mark-location"
        text: i18nc("@info PlaceholderMessage text", "Please set your location")
        helpfulAction: QQC2.Action {
            icon.name: "configure"
            text: i18nc("@action:button PlaceholderMessage helpfulAction", "Set location…")

            onTriggered: {
                Plasmoid.internalAction("configure").trigger();
            }
        }
    }

    PlasmaExtras.PlaceholderMessage {
        anchors.centerIn: parent
        anchors.margins: Kirigami.Units.largeSpacing * 4
        width: Math.min(parent.width, Kirigami.Units.gridUnit * 20)
        visible: root.status === WeatherControl.Timeout
        iconName: "network-disconnect"
        text: !!root.station?.place ? i18nc("@info:status PlaceholderMessage text", "Unable to retrieve weather information for %1", root.station.place) : i18nc("@info:status PlaceholderMessage text", "Unable to retrieve weather information")
        explanation: i18nc("@info:usagetip", "The network request timed out, possibly due to a server outage at the weather station provider. Check again later.")
    }

    PlasmaExtras.PlaceholderMessage {
        visible: !stack.visible && root.status === WeatherControl.Normal
        anchors.centerIn: parent
        anchors.margins: Kirigami.Units.largeSpacing * 4
        width: Math.min(parent.width, Kirigami.Units.gridUnit * 20)

        text: i18nc("@info:placeholder", "Unable to load weather forecast")
        explanation: xi18nc("@info:usagetip", "There may be a technical issue with the weather provider. If the issue persists for longer than a day, <link url='https://bugs.kde.org/enter_bug.cgi?product=plasmashell&component=Weather widget'>submit a bug report</link>.")

        onLinkActivated: link => Qt.openUrlExternally(link)
    }

    PlasmaExtras.PlaceholderMessage {
        visible: !stack.visible && root.status === WeatherControl.InvalidCoordinates
        anchors.centerIn: parent
        anchors.margins: Kirigami.Units.largeSpacing * 4
        width: Math.min(parent.width, Kirigami.Units.gridUnit * 20)

        iconName: "mark-location-symbolic"
        text: i18nc("@info:placeholder", "Unable to determine your location")
        explanation: i18nc("@info:usagetip", "Automatic location detection could not determine your location. Check your location services or select a weather station manually in the widget settings.")

        onLinkActivated: link => Qt.openUrlExternally(link)
    }

    QQC2.BusyIndicator {
        id: busy
        anchors.centerIn: parent
        visible: root.status === WeatherControl.Connecting
    }

    Kirigami.PageRow {
        id: stack

        anchors.fill: parent

        visible: root.status === WeatherControl.Normal && ((!!root.dayForecasts && root.dayForecasts.daysNumber > 0) || (!!root.hourlyForecasts && root.hourlyForecasts.totalHours > 0))

        implicitWidth: items[0].implicitWidth + items[0].rightPadding + items[0].leftPadding
        implicitHeight: items[0].implicitHeight + items[0].topPadding + items[0].bottomPadding

        onPageRemoved: page => {
            if (page === root.warningsPageItem) {
                root.warningsPageItem = null;
            }
            if (page === root.hourlyGraphPageItem) {
                root.hourlyGraphPageItem = null;
            }
        }

        initialPage: WeatherPage {
            id: weatherPage

            status: root.status

            invalidUnit: root.invalidUnit
            displaySpeedUnit: root.displaySpeedUnit
            displayPressureUnit: root.displayPressureUnit
            displayTemperatureUnit: root.displayTemperatureUnit
            displayVisibilityUnit: root.displayVisibilityUnit
            displayPrecipitationUnit: root.displayPrecipitationUnit

            station: root.station
            hourlyForecasts: root.hourlyForecasts
            dayForecasts: root.dayForecasts
            warnings: root.warnings
            lastObservation: root.lastObservation
            metaData: root.metaData

            onOpenWarnings: {
                root.warningsPageItem = stack.push(warningsPage);
            }

            onOpenHourlyGraph: index => {
                root.hourlyGraphPageItem = stack.push(graphPage);
                root.hourlyGraphPageItem.scrollToIndex(index);
            }
        }

        Component {
            id: warningsPage

            WarningsPage {
                model: root.warnings
            }
        }

        Component {
            id: graphPage

            HourlyGraphPage {
                invalidUnit: root.invalidUnit
                displayTemperatureUnit: root.displayTemperatureUnit
                displayPrecipitationUnit: root.displayPrecipitationUnit

                hourlyForecasts: root.hourlyForecasts
                metaData: root.metaData
            }
        }
    }
}
