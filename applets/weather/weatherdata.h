/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <QDateTime>
#include <QGeoCoordinate>
#include <QObject>

#include "weather.h"

/*!
 * \class WeatherData
 *
 * \brief Manages weather data for a specific location
 *
 * Provides access to weather data and additional weather information.
 * Emits the \c weatherUpdated signal whenever the weather is updated.
 * Instances are created exclusively by \c WeatherDataMonitor.
 */
class WeatherData : public QObject
{
    Q_OBJECT

    friend class WeatherDataMonitor;
    friend class IonControl;

    using WeatherLocation = std::variant<QString, QGeoCoordinate>;

public:
    /*!
     * Returns whether geographic coordinates are used to retrieve weather data.
     */
    bool hasCoordinates() const;
    /*!
     * Returns the provider for which this WeatherData is used.
     */
    QString provider() const;
    /*!
     * Returns the provider-specific place information used to retrieve weather data.
     * Returns an empty string if weather data is retrieved using geographic coordinates.
     */
    QString placeInfo() const;
    /*!
     * Returns the geographic coordinates used to retrieve weather data.
     * Returns an invalid coordinate if weather data is retrieved using place information.
     */
    QGeoCoordinate coordinates() const;
    /*!
     * Returns the last time the weather data was updated.
     */
    QDateTime lastUpdateTime() const;
    /*!
     * Returns the weather data. Returns an empty shared pointer if no weather is available.
     */
    const std::shared_ptr<Weather> &weather() const;

    ~WeatherData() override;

private:
    explicit WeatherData(const QString &provider, const WeatherLocation &location);

    /*!
     * Sets the weather data. Used only by \c IonControl.
     */
    void setWeather(const std::shared_ptr<Weather> &weather);

Q_SIGNALS:
    /*!
     * Emitted whenever the weather data is updated.
     */
    void weatherUpdated();
    /*!
     * Emitted when the WeatherData is about to be removed.
     */
    void weatherDataRemoved(const QString &provider, const WeatherLocation &location);

private:
    QDateTime m_lastUpdateTime;

    QString m_provider;
    WeatherLocation m_location;

    std::shared_ptr<Weather> m_weather;
};
