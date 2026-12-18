/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include "locationsdata.h"
#include "weatherdata.h"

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
     * Return the \c std::shared_ptr to \c WeatherData associated with given provider and place info.
     * If provider with such name does not exist return shared pointer with \c nullptr.
     *
     * \a providerName The name of a provider.
     * \a placeInfo A Specific \c QString which is used by provider to retrieve weather. Сan be obtained from LocationsData.
     */
    std::shared_ptr<WeatherData> getWeatherData(const QString &providerName, const QString &placeInfo);

    /*!
     * updates the \c WeatherData with a new weather
     *
     * \a weatherData The \c std::shared_ptr which points to \c weatherData which needs to be updated.
     */
    void updateWeatherData(const std::shared_ptr<WeatherData> &weatherData);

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

public Q_SLOTS:
    /*!
     * Called whenever \c getWeatherData is destroyed to manage the usages of the plugin
     */
    void onWeatherDataRemoved(const QString &providerName, const QString &place);

    /*!
     * Called whenever \c LocationsData is destroyed to manage the usages of the plugin
     */
    void onLocationDataRemoved(const QString &provider);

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
        QList<std::pair<QString, std::weak_ptr<WeatherData>>> weatherDataList;
    };

    QHash<QString, IonInfo> m_ionControls;
    QHash<QString, KPluginMetaData> m_ions;

    QStringList m_providers;

    bool m_isShuttingDown = false;
};
