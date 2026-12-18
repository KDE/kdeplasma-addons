/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <QDateTime>
#include <QObject>
#include <QTimer>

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

public:
    /*!
     * Return provider for which this WeatherData is related
     */
    QString provider() const;
    /*!
     * Return placeInfo by which weather is updated
     */
    QString placeInfo() const;
    /*!
     * Return the last time there was an update of weather
     */
    QDateTime lastUpdateTime() const;
    /*!
     * Return the weather. If the weather is empty return \c nullptr
     */
    const std::shared_ptr<Weather> &weather() const;

    ~WeatherData() override;

private:
    explicit WeatherData(const QString &provider, const QString &place);

    /*!
     * Set the weather. Used only by \c IonControl.
     */
    void setWeather(const std::shared_ptr<Weather> &weather);

Q_SIGNALS:
    /*!
     * Emitted whenever the weather data is updated.
     */
    void weatherUpdated();
    /*!
     * Emitted when the WeatherData is about to be removed
     */
    void weatherDataRemoved(const QString &provider, const QString &place);

private:
    QDateTime m_lastUpdateTime;

    QString m_provider;

    QString m_placeInfo;

    std::shared_ptr<Weather> m_weather;
};
