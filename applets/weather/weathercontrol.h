/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <QObject>

#include <QDBusInterface>
#include <QGeoCoordinate>
#include <QObjectBindableProperty>
#include <QTimer>

#include <qqmlintegration.h>

#include "weatherdata.h"

class WeatherDataMonitor;

/*!
 * \class WeatherControl
 *
 * \brief Provides weather data and update status to QML.
 *
 * The WeatherControl class retrieves weather data from a provider using
 * either provider-specific place information or geographic coordinates.
 * It also handles periodic updates and updates after the system resumes
 * from sleep.
 */
class WeatherControl : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(Status status READ default WRITE default NOTIFY statusChanged BINDABLE bindableStatus)
    Q_PROPERTY(int updateInterval READ default WRITE setUpdateInterval NOTIFY updateIntervalChanged BINDABLE bindableUpdateInterval)

    Q_PROPERTY(QVariant weather READ weather NOTIFY weatherChanged)

public:
    enum Status {
        Normal = 0,
        Connecting,
        NeedsConfiguration,
        Timeout,
        InvalidCoordinates,
    };
    Q_ENUM(Status);

    explicit WeatherControl(QObject *parent = nullptr);

    ~WeatherControl() override;

    /*!
     * Sets the provider and provider-specific place information used to
     * retrieve weather data.
     *
     * \a provider The name of the weather provider.
     * \a placeInfo The provider-specific string identifying the location.
     */
    Q_INVOKABLE bool setWeatherLocation(const QString &provider, const QString &placeInfo);

    /*!
     * Sets the provider and geographic coordinates used to retrieve weather data.
     *
     * \a provider The name of the weather provider.
     * \a coordinates The geographic coordinates of the location.
     */
    Q_INVOKABLE bool setWeatherCoordinates(const QString &provider, const QGeoCoordinate &coordinates);

private:
    /*!
     * Returns whether the current weather data is outdated.
     */
    bool isDataOutdated() const;

    /*!
     * Returns the current weather data as a QVariant.
     */
    QVariant weather();

    /*!
     * Clears the current weather data and disconnects its update signal.
     */
    void clearWeatherData();

    /*!
     * Sets the current weather data, connects its update signal, and
     * requests an update if necessary.
     *
     * \a weatherData The weather data to use.
     */
    bool setWeatherData(const std::shared_ptr<WeatherData> &weatherData);

    /*!
     * Requests a weather update if the current data is outdated.
     */
    void updateWeatherInfo();

    /*!
     * Sets the interval at which weather data is updated.
     *
     * \a minutes The update interval in minutes. A value of zero disables
     * periodic updates.
     */
    void setUpdateInterval(int minutes);

    QBindable<Status> bindableStatus();
    QBindable<int> bindableUpdateInterval();

Q_SIGNALS:
    /*!
     * Emitted when the weather property changes.
     */
    void weatherChanged();

    /*!
     * Emitted when the status property changes.
     */
    void statusChanged();

    /*!
     * Emitted when the updateInterval property changes.
     */
    void updateIntervalChanged();

private Q_SLOTS:
    void onWeatherDataUpdated();
    void onSleepStateChanged(bool active);

private:
    QTimer *m_updateTimer = nullptr;

    std::shared_ptr<WeatherData> m_weatherData;

    std::shared_ptr<WeatherDataMonitor> m_weatherDataMonitor;

    std::unique_ptr<QDBusInterface> m_login1Interface;

    Q_OBJECT_BINDABLE_PROPERTY_WITH_ARGS(WeatherControl, Status, m_status, NeedsConfiguration, &WeatherControl::statusChanged);
    Q_OBJECT_BINDABLE_PROPERTY_WITH_ARGS(WeatherControl, int, m_updateInterval, 0, &WeatherControl::updateIntervalChanged);
};
