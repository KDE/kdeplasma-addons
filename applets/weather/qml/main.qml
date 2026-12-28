/*
 * SPDX-FileCopyrightText: 2018 Friedrich W. H. Kossebau <kossebau@kde.org>
 * SPDX-FileCopyrightText: 2023 Ismael Asensio <isma.af@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
pragma ComponentBehavior: Bound

import QtQuick

import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root

    readonly property var backAction: Kirigami.Action {
        onTriggered: (root.fullRepresentationItem as FullRepresentation).popStack()
        enabled: (root.fullRepresentationItem as FullRepresentation)?.stackDepth > 1
    }

    WeatherPosition {
        id: weatherPosition

        active: root.autoPosition
        spatialResolution: root.spatialResolution

        onCoordinatesChanged: {
            if (!root.autoPosition || !coordinates.isValid) {
                return;
            }

            weatherControl.setUpdateInterval(root.updateInterval);
            weatherControl.setWeatherCoordinates(root.autoPositionProvider, coordinates);
        }
    }

    WeatherControl {
        id: weatherControl

        // If weather contains new placeInfo then save it.
        // Do not overwrite the manual location while autoposition is enabled.
        onWeatherChanged: {
            if (root.autoPosition) {
                return;
            }

            const station = weatherControl.weather?.station;
            if (!station?.newPlaceInfo) {
                return;
            }

            // Reset the old source property if present as it is not needed anymore.
            Plasmoid.configuration.source = "";
            Plasmoid.configuration.placeInfo = station.newPlaceInfo;
            Plasmoid.configuration.placeDisplayName = station.place;
        }
    }

    function configureWeather() {
        if (autoPosition) {
            weatherControl.setUpdateInterval(updateInterval);
            weatherControl.setWeatherCoordinates(autoPositionProvider, weatherPosition.coordinates);
        } else if (weatherPlaceInfo.length > 0) {
            weatherControl.setUpdateInterval(updateInterval);
            weatherControl.setWeatherLocation(weatherProvider, weatherPlaceInfo);
        } else if (Plasmoid.configuration.source.length > 0) {
            // If the old source property is present, try to fetch weather for it.
            const sourceDetails = Plasmoid.configuration.source.split('|');
            weatherControl.setUpdateInterval(updateInterval);
            Plasmoid.configuration.provider = sourceDetails[0];
            weatherControl.setWeatherLocation(sourceDetails[0], Plasmoid.configuration.source);
        }
    }

    onUpdateIntervalChanged: weatherControl.setUpdateInterval(updateInterval)

    Component.onCompleted: configureWeather()

    onAutoPositionChanged: configureWeather()

    onWeatherPlaceInfoChanged: configureWeather()

    onWeatherProviderChanged: configureWeather()

    onAutoPositionProviderChanged: configureWeather()

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground

    readonly property bool inPanel: [PlasmaCore.Types.TopEdge, PlasmaCore.Types.RightEdge, PlasmaCore.Types.BottomEdge, PlasmaCore.Types.LeftEdge,].includes(Plasmoid.location)

    readonly property bool autoPosition: Plasmoid.configuration.autoPosition
    readonly property string autoPositionProvider: Plasmoid.configuration.autoPositionProvider
    readonly property int spatialResolution: Plasmoid.configuration.spatialResolution
    readonly property string weatherProvider: Plasmoid.configuration.provider
    readonly property string weatherPlaceInfo: Plasmoid.configuration.placeInfo
    readonly property int updateInterval: Plasmoid.configuration.updateInterval
    readonly property int displayTemperatureUnit: Plasmoid.configuration.temperatureUnit || TemperatureUnitListModel.defaultUnit
    readonly property int displaySpeedUnit: Plasmoid.configuration.speedUnit || WindSpeedUnitListModel.defaultUnit
    readonly property int displayPressureUnit: Plasmoid.configuration.pressureUnit || PressureUnitListModel.defaultUnit
    readonly property int displayVisibilityUnit: Plasmoid.configuration.visibilityUnit || VisibilityUnitListModel.defaultUnit
    readonly property int displayPrecipitationUnit: Plasmoid.configuration.precipitationUnit || PrecipitationUnitListModel.defaultUnit

    property alias status: weatherControl.status

    readonly property int invalidUnit: -1 //TODO: make KUnitConversion::InvalidUnit usable here

    function symbolicizeIconName(iconName) {
        const symbolicSuffix = "-symbolic";
        if (iconName.endsWith(symbolicSuffix)) {
            return iconName;
        }

        return iconName + symbolicSuffix;
    }

    function windSpeedToString(windSpeed, windSpeedUnit) {
        let windSpeedText;
        if (windSpeed !== 0) {
            windSpeedText = Util.valueToDisplayString(displaySpeedUnit, windSpeed, windSpeedUnit, 1);
        } else {
            windSpeedText = i18nc("Wind condition", "Calm");
        }

        return windSpeedText;
    }

    Plasmoid.icon: {
        let iconName = Util.unknownWeatherIcon;
        if (status === WeatherControl.NeedsConfiguration) {
            iconName = "weather-clouds-symbolic";
        } else if (!!weatherControl.weather?.lastObservation?.conditionIcon && weatherControl.weather?.lastObservation?.conditionIcon !== Util.unknownWeatherIcon) {
            iconName = weatherControl.weather.lastObservation.conditionIcon || "";
        } else if (!!weatherControl.weather?.dayForecasts && weatherControl.weather.dayForecasts.daysNumber > 0) {
            iconName = weatherControl.weather?.dayForecasts.firstDayIcon || "";
        }

        if (inPanel) {
            iconName = symbolicizeIconName(iconName);
        }

        return iconName;
    }
    Plasmoid.title: status === WeatherControl.NeedsConfiguration ? i18nc("@info:usagetip Minimize the length of this string so it is as short as possible! Omitting or changing words is fine as long as the original meaning is retained.", "Set up Weather Report…") : null
    Plasmoid.busy: status === WeatherControl.Connecting
    Plasmoid.configurationRequired: status === WeatherControl.NeedsConfiguration
    Plasmoid.status: status === WeatherControl.NeedsConfiguration ? PlasmaCore.Types.PassiveStatus : PlasmaCore.Types.ActiveStatus

    toolTipMainText: !!weatherControl.weather?.station?.place || status === !WeatherControl.NeedsConfiguration ? weatherControl.weather.station.place : ""

    toolTipSubText: {
        if (status === WeatherControl.NeedsConfiguration) {
            return i18nc("@info:tooltip", "Click to choose a location and monitor the weather there");
        }

        if (Plasmoid.icon === symbolicizeIconName(Util.unknownWeatherIcon)) {
            return i18nc("@info:placeholder", "Unable to load weather forecast");
        }

        if (!weatherControl.weather?.station?.place) {
            return "";
        }

        const tooltips = [];

        let isTemperaturePresent = !isNaN(weatherControl.weather.lastObservation?.temperature) && !!weatherControl.weather.metaData?.temperatureUnit;
        if (Plasmoid.configuration.showTemperatureInTooltip && isTemperaturePresent) {
            let temperature = Util.temperatureToDisplayString(root.displayTemperatureUnit, weatherControl.weather.lastObservation.temperature, weatherControl.weather.metaData.temperatureUnit, true, false);
            if (!!weatherControl.weather.lastObservation?.currentConditions && temperature) {
                tooltips.push(i18nc("weather condition + temperature", "%1 %2", weatherControl.weather.lastObservation.currentConditions, temperature));
            } else if (!!weatherControl.weather.lastObservation?.currentConditions || temperature) {
                tooltips.push(weatherControl.weather.lastObservation.currentConditions || temperature);
            }
        }

        let isWindSpeedPresent = !!weatherControl.weather.lastObservation?.windSpeed && !!weatherControl.weather.metaData?.windSpeedUnit;
        if (Plasmoid.configuration.showWindInTooltip && isWindSpeedPresent) {
            let windSpeed = windSpeedToString(weatherControl.weather.lastObservation.windSpeed, weatherControl.weather.metaData.windSpeedUnit);
            if (!!weatherControl.weather.lastObservation?.windDirection && weatherControl.weather.lastObservation.windDirection !== "") {
                let windDirection = i18nc("wind direction", weatherControl.weather.lastObservation.windDirection);
                if (!!weatherControl.weather.lastObservation.windGust && weatherControl.weather.lastObservation.windGust !== 0.0) {
                    let windGust = Util.valueToDisplayString(root.displaySpeedUnit, weatherControl.weather.lastObservation.windGust, weatherControl.weather.metaData.windSpeedUnit, 1);
                    tooltips.push(i18nc("winddirection windspeed (windgust)", "%1 %2 (%3)", windDirection, windSpeed, windGust));
                } else {
                    tooltips.push(i18nc("winddirection windspeed", "%1 %2", windDirection, windSpeed));
                }
            } else {
                tooltips.push(windSpeed);
            }
        }

        let isPressurePresent = !!weatherControl.weather.lastObservation?.pressure && !!weatherControl.weather.metaData?.pressureUnit;
        if (Plasmoid.configuration.showPressureInTooltip && isPressurePresent) {
            const pressure = Util.valueToDisplayString(root.displayPressureUnit, weatherControl.weather.lastObservation.pressure, weatherControl.weather.metaData.pressureUnit, 2);
            if (!!weatherControl.weather.lastObservation?.pressureTendency) {
                tooltips.push(i18nc("pressure (tendency)", "%1 (%2)", pressure, weatherControl.weather.lastObservation.pressureTendency));
            } else {
                tooltips.push(pressure);
            }
        }

        let isHumidityPresent = !!weatherControl.weather.lastObservation?.humidity && !!weatherControl.weather.lastObservation?.humidityUnit;
        if (Plasmoid.configuration.showHumidityInTooltip && isHumidityPresent) {
            let humidity = Util.percentToDisplayString(weatherControl.weather.lastObservation.humidity);
            tooltips.push(i18nc("@info:tooltip fragment, %1 is humidity in configured unit", "Humidity: %1", humidity));
        }

        return tooltips.join("\n");
    }

    // Only exists because the default CompactRepresentation doesn't expose:
    // - Icon overlays, or a generic way to overlay something on top of the icon
    // - The ability to show text below or beside the icon
    // TODO remove once it gains those features.
    compactRepresentation: CompactRepresentation {
        metaData: weatherControl.weather?.metaData
        lastObservation: weatherControl.weather?.lastObservation
        displayTemperatureUnit: root.displayTemperatureUnit
        onToggleExpandedRequested: root.expanded = !root.expanded
    }

    fullRepresentation: FullRepresentation {
        status: root.status

        invalidUnit: root.invalidUnit
        displaySpeedUnit: root.displaySpeedUnit
        displayPressureUnit: root.displayPressureUnit
        displayTemperatureUnit: root.displayTemperatureUnit
        displayVisibilityUnit: root.displayVisibilityUnit
        displayPrecipitationUnit: root.displayPrecipitationUnit

        station: weatherControl.weather?.station
        hourlyForecasts: weatherControl.weather?.hourlyForecasts
        dayForecasts: weatherControl.weather?.dayForecasts
        warnings: weatherControl.weather?.warnings
        lastObservation: weatherControl.weather?.lastObservation
        metaData: weatherControl.weather?.metaData
    }
}
