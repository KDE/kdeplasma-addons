/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami

Kirigami.Page {
    id: root

    property int invalidUnit: 0
    property int displayTemperatureUnit: 0
    property int displayPrecipitationUnit: 0

    property var hourlyForecasts: null
    property var metaData: null

    readonly property bool hasHourlyForecast: !!hourlyForecasts && hourlyForecasts.totalHours > 0

    property int pendingIndex: -1

    background: null

    topPadding: Kirigami.Units.smallSpacing
    bottomPadding: Kirigami.Units.smallSpacing
    rightPadding: Kirigami.Units.smallSpacing
    leftPadding: Kirigami.Units.smallSpacing

    function scrollToIndex(index) {
        if (hourlyGraphLoader.status === Loader.Ready) {
            hourlyGraphLoader.item.scrollToIndex(index);
        } else {
            pendingIndex = index;
        }
    }

    Loader {
        id: hourlyGraphLoader

        anchors.fill: parent
        visible: status === Loader.Ready
        active: root.hasHourlyForecast

        onLoaded: {
            if (root.pendingIndex >= 0) {
                item.scrollToIndex(root.pendingIndex);
                root.pendingIndex = -1;
            }
        }

        sourceComponent: Component {
            HourlyForecastGraph {
                Layout.fillWidth: true
                Layout.fillHeight: true

                hourlyForecasts: root.hourlyForecasts
                metaData: root.metaData

                invalidUnit: root.invalidUnit
                displayTemperatureUnit: root.displayTemperatureUnit
                displayPrecipitationUnit: root.displayPrecipitationUnit
            }
        }
    }
}
