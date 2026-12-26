/*
 * SPDX-FileCopyrightText: 2018 Friedrich W. H. Kossebau <kossebau@kde.org>
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

RowLayout {
    id: root

    property var metaData: null
    property var lastObservation: null
    property var dayForecasts: null

    property date updateTime: new Date(NaN)

    property bool hasDetails: false

    property int displayTemperatureUnit: 0

    signal detailsRequested

    readonly property bool isTemperaturePresent: !isNaN(root.lastObservation?.temperature) && root.lastObservation?.temperature !== null && !!root.metaData?.temperatureUnit

    readonly property bool isUpdateTimeValid: !isNaN(root.updateTime.getTime())

    readonly property var currentFeelsLike: {
        if (!root.isTemperaturePresent) {
            return null;
        }
        const candidates = [root.lastObservation?.windchill, root.lastObservation?.heatIndex, root.lastObservation?.humidex];
        for (const value of candidates) {
            if (!isNaN(value)) {
                return value;
            }
        }
        return null;
    }

    spacing: Kirigami.Units.largeSpacing

    RowLayout {
        id: restingPage

        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter

        spacing: Kirigami.Units.largeSpacing

        Rectangle {
            id: summaryPanel

            readonly property bool isInteractive: root.hasDetails
            readonly property bool isHovered: isInteractive && summaryHover.hovered

            Layout.alignment: Qt.AlignVCenter

            implicitWidth: summaryContent.implicitWidth + Kirigami.Units.smallSpacing * 2
            implicitHeight: summaryContent.implicitHeight + Kirigami.Units.smallSpacing * 2

            radius: Kirigami.Units.cornerRadius
            color: isHovered ? Qt.alpha(Kirigami.Theme.hoverColor, 0.15) : "transparent"
            border.color: isHovered ? Kirigami.Theme.hoverColor : "transparent"

            RowLayout {
                id: summaryContent

                anchors.centerIn: parent
                spacing: Kirigami.Units.smallSpacing

                Kirigami.Icon {
                    id: conditionIcon

                    visible: !!root.lastObservation?.conditionIcon || !!root.dayForecasts?.firstDayIcon

                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: Kirigami.Units.iconSizes.huge
                    Layout.preferredHeight: Kirigami.Units.iconSizes.huge

                    fallback: Util.unknownWeatherIcon
                    source: {
                        if (!!root.lastObservation?.conditionIcon && root.lastObservation.conditionIcon !== Util.unknownWeatherIcon) {
                            return root.lastObservation.conditionIcon;
                        }

                        if (!!root.dayForecasts?.firstDayIcon) {
                            return root.dayForecasts.firstDayIcon;
                        }

                        return Util.unknownWeatherIcon;
                    }
                }

                ColumnLayout {
                    id: dataLabels

                    Layout.alignment: Qt.AlignVCenter
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 10

                    spacing: 0

                    PlasmaComponents.Label {
                        id: tempLabel

                        Layout.fillWidth: true

                        visible: root.isTemperaturePresent

                        font.pixelSize: Kirigami.Units.gridUnit
                        font.bold: true

                        wrapMode: Text.NoWrap
                        textFormat: Text.PlainText

                        text: root.isTemperaturePresent ? Util.temperatureToDisplayString(root.displayTemperatureUnit, root.lastObservation.temperature, root.metaData.temperatureUnit, true, false) : ""
                    }

                    PlasmaComponents.Label {
                        id: feelsLikeLabel

                        Layout.fillWidth: true

                        visible: root.currentFeelsLike !== null && root.currentFeelsLike !== root.lastObservation.temperature

                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                        opacity: 0.75

                        text: {
                            if (!visible) {
                                return "";
                            }

                            const feelsTemperatureString = Util.temperatureToDisplayString(root.displayTemperatureUnit, root.currentFeelsLike, root.metaData.temperatureUnit, true, false);

                            return i18nc("@label %1 is the perceived temperature due to conditions like wind or humidity. Use the common phrasing for this concept and keep it short, adding a colon if necessary", "Feels like %1", feelsTemperatureString);
                        }
                    }

                    PlasmaComponents.Label {
                        id: conditionLabel

                        Layout.fillWidth: true

                        visible: !!root.lastObservation?.currentConditions

                        text: visible ? root.lastObservation.currentConditions : ""

                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                        opacity: 0.75
                    }
                }
            }

            HoverHandler {
                id: summaryHover
                enabled: summaryPanel.isInteractive
            }

            TapHandler {
                enabled: summaryPanel.isInteractive
                onTapped: root.detailsRequested()
            }
        }

        // Push updateTimeColumn to the right edge of restingPage.
        Item {
            Layout.fillWidth: true
        }

        ColumnLayout {
            id: updateTimeColumn

            visible: root.isUpdateTimeValid

            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight

            spacing: 0

            PlasmaComponents.Label {
                Layout.alignment: Qt.AlignRight

                text: i18nc("@label", "Updated")
                textFormat: Text.PlainText
                opacity: 0.75
            }

            PlasmaComponents.Label {
                Layout.alignment: Qt.AlignRight

                text: Qt.locale().toString(root.updateTime, Qt.locale().timeFormat(Locale.ShortFormat))

                textFormat: Text.PlainText
                wrapMode: Text.NoWrap
            }

            PlasmaComponents.Label {
                Layout.alignment: Qt.AlignRight

                text: Qt.locale().toString(root.updateTime, Qt.locale().dateFormat(Locale.ShortFormat))

                textFormat: Text.PlainText
                wrapMode: Text.NoWrap
                opacity: 0.75
            }
        }
    }
}
