/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include "locationsdata.h"
#include "positiondata.h"
#include "weatherdata.h"

#include <QGeoCoordinate>

#include <KPluginMetaData>

class IonControl;

/*!
 * \class WeatherDataMonitor
 *
 * \brief Provides access to weather data and manages weather data providers
 *
 * A singleton that manages weather data providers. It loads providers as
 * Qt plugins, uses them to retrieve available locations and weather data
 * for selected locations, and monitors their lifecycle.
 */
class WeatherDataMonitor : public QObject
{
    Q_OBJECT

    using WeatherDataList = QList<std::pair<WeatherData::WeatherLocation, std::weak_ptr<WeatherData>>>;
    using PositionDataList = QList<std::pair<QGeoCoordinate, std::weak_ptr<PositionData>>>;

public:
    /*!
     * Return the instance of WeatherDataMonitor.
     */
    static std::shared_ptr<WeatherDataMonitor> instance();

    /*!
     * Return the names of available providers.
     */
    QStringList getProviders() const;

    /*!
     * Returns the approximate spatial resolution of the provider's weather data,
     * in meters.
     *
     * \a providerName The name of the provider.
     */
    int spatialResolution(const QString &providerName) const;

    /*!
     * Returns the approximate spatial resolution of the provider's position data,
     * in meters. Used to determine whether an existing position lookup can be
     * reused for nearby coordinates.
     *
     * \a providerName The name of a provider.
     */
    int positionResolution(const QString &providerName) const;

    /*!
     * Returns whether the provider supports retrieving weather data using
     * geographic coordinates.
     *
     * \a providerName The name of the provider.
     */
    bool supportsCoordinates(const QString &providerName) const;

    /*!
     * Return the quality of provider as \c int (the higher the number the better).
     *
     * \a providerName The name of a provider.
     */
    int providerQuality(const QString &providerName) const;

    /*!
     * Return the display name of a provider.
     *
     * \a providerName The name of a provider.
     */
    QString providerDisplayName(const QString &providerName) const;

    /*!
     * Return the \c LocationData associated with given provider. If provider with
     * such name does not exist return  \c nullptr.
     *
     * \a providerName The name of a provider.
     */
    std::shared_ptr<LocationsData> getLocationData(const QString &providerName);

    /*!
     * updates \c LocationsData with new locations according to \c searchString
     *
     * \a locationData \c std::shared_ptr which points to \c LocationsData which needs to be updated.
     * \a searchString \c QString name by which locations will be searched.
     */
    void updateLocationData(const std::shared_ptr<LocationsData> &locationData, const QString &searchString);

    /*!
     * Returns the \c std::shared_ptr to the \c WeatherData associated with the
     * given provider and place information.
     *
     * Returns an empty shared pointer if no provider with the given name exists.
     *
     * \a providerName The name of the provider.
     * \a placeInfo The provider-specific \c QString used to retrieve weather data.
     * Can be obtained from \c LocationsData.
     */
    std::shared_ptr<WeatherData> getWeatherData(const QString &providerName, const QString &placeInfo);

    /*!
     * Returns the \c std::shared_ptr to the \c WeatherData associated with the
     * given provider and geographic coordinates.
     *
     * Returns an empty shared pointer if no provider with the given name exists
     * or the provider does not support coordinate-based weather retrieval.
     *
     * \a providerName The name of the provider.
     * \a coordinates The geographic coordinates of the location.
     */
    std::shared_ptr<WeatherData> getWeatherData(const QString &providerName, const QGeoCoordinate &coordinates);

    /*!
     * Updates the \c WeatherData with the latest weather information.
     *
     * \a weatherData The shared pointer to the \c WeatherData to update.
     */
    void updateWeatherData(const std::shared_ptr<WeatherData> &weatherData);

    /*!
     * Return the \c std::shared_ptr to \c PositionData associated with the given
     * provider and coordinates.
     * If no provider with such a name exists, return a shared pointer containing
     * \c nullptr.
     *
     * \a providerName The name of a provider.
     * \a coordinates The geographic coordinates used by the provider to request
     * position data.
     */
    std::shared_ptr<PositionData> getPositionData(const QString &providerName, const QGeoCoordinate &coordinates);

    /*!
     * Updates \c positionData with new position data.
     *
     * \a positionData The \c std::shared_ptr pointing to the \c PositionData
     * instance to update.
     */
    void updatePositionData(const std::shared_ptr<PositionData> &positionData);

    ~WeatherDataMonitor() override;

private:
    explicit WeatherDataMonitor(QObject *parent = nullptr);

    /*!
     * Used whenever \c LocationsData or \c WeatherData is removed to clear unneeded data and unload plugin
     */
    void finishRemoving(const QString &providerName);

    /*!
     * Used by \c getLocationData or \c getWeatherData, if needed, to create IonInfo and load plugin
     */
    bool createIonControl(const QString &providerName);

    /*!
     * Returns the existing WeatherData for the given provider and location,
     * or creates a new one if none exists.
     */
    std::shared_ptr<WeatherData> getOrCreateWeatherData(const QString &providerName, const WeatherData::WeatherLocation &location);

public Q_SLOTS:
    /*!
     * Called whenever \c getWeatherData is destroyed to manage the usages of the plugin
     */
    void onWeatherDataRemoved(const QString &provider, const WeatherData::WeatherLocation &location);

    /*!
     * Called whenever \c LocationsData is destroyed to manage the usages of the plugin
     */
    void onLocationDataRemoved(const QString &provider);

    /*!
     * Called whenever \c PositionData is destroyed to manage the usages of the plugin
     */
    void onPositionDataRemoved(const QString &provider, const QGeoCoordinate &coordinates);

private:
    /*!
     * \class IonInfo
     *
     * Internal struct used to monitor the usages of a plugin.
     *
     */
    struct IonInfo {
        std::shared_ptr<IonControl> ionControl;
        int locationCount = 0;
        WeatherDataList weatherDataList;
        PositionDataList positionDataList;
    };

    QHash<QString, IonInfo> m_ionControls;
    QHash<QString, KPluginMetaData> m_ions;

    QStringList m_providers;

    bool m_isShuttingDown = false;
};
