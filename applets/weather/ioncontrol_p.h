/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <QFuture>
#include <QFutureWatcher>
#include <QGeoCoordinate>
#include <QNetworkInformation>
#include <QObject>
#include <QQueue>
#include <QThread>

#include "locationsdata.h"
#include "weatherdata.h"

#include "ion.h"

class QTimer;

/*!
 * \class IonControl
 *
 * \brief Coordinates weather data updates for a provider
 *
 * Manages updates to weather-related data (\c LocationsData and
 * \c WeatherData) and handles asynchronous requests to retrieve this data
 * through the provider's object.
 *
 * One instance is created per provider by \c WeatherDataMonitor.
 */
class IonControl : public QObject
{
    Q_OBJECT

    friend class WeatherDataMonitor;

public:
    /*!
     * Used to request a locations update
     */
    void updateLocations(const std::shared_ptr<LocationsData> &locationData);
    /*!
     * Used to request a weather update
     */
    void updateWeather(const std::shared_ptr<WeatherData> &weatherData);

    ~IonControl() override;

private:
    explicit IonControl(const QString &name, const std::shared_ptr<Ion> &ion, const std::shared_ptr<QThread> &ionThread, QObject *parent = nullptr);

    /*!
     * Checks whether there are any pending location or weather update requests.
     * If so, calls \c updateLocations or \c updateWeather, respectively.
     */
    void checkQueues();

Q_SIGNALS:
    /*!
     * Used to request a locations update from a provider(ion).
     */
    void fetchLocationsRequest(std::shared_ptr<QPromise<std::shared_ptr<Locations>>> promise, const QString &searchString);
    /*!
     * Used to request a weather update from a provider(ion).
     */
    void fetchWeatherByPlaceInfoRequest(std::shared_ptr<QPromise<std::shared_ptr<Weather>>> promise, const QString &place);
    /*!
     * Used to request a weather update from a provider(ion).
     */
    void fetchWeatherByCoordinatesRequest(std::shared_ptr<QPromise<std::shared_ptr<Weather>>> promise, const QGeoCoordinate &coordinates);

private Q_SLOTS:
    /*!
     * Whenever networking changes, take action
     */
    void onOnlineStateChanged(QNetworkInformation::Reachability reachability);

    /*!
     * Called when provider(ion) ended locations update
     */
    void onFetchLocationsEnded();
    /*!
     * Called, if for some reason, locations update was cancelled
     */
    void onFetchLocationsCancelled();

    /*!
     * Called when provider(ion) ended weather update
     */
    void onFetchWeatherEnded();
    /*!
     * Called, if for some reason, weather update was cancelled
     */
    void onFetchWeatherCancelled();

private:
    QQueue<std::shared_ptr<LocationsData>> m_locationQueue;
    QQueue<std::shared_ptr<WeatherData>> m_weatherQueue;

    std::shared_ptr<LocationsData> m_currentLocationUpdate;
    std::shared_ptr<WeatherData> m_currentWeatherUpdate;

    std::shared_ptr<QFutureWatcher<std::shared_ptr<Locations>>> m_locationsFutureWatcher;
    std::shared_ptr<QFutureWatcher<std::shared_ptr<Weather>>> m_weatherFutureWatcher;

    std::shared_ptr<Ion> m_ion;
    std::shared_ptr<QThread> m_fetchThread;

    QTimer *m_reconnectTimer;

    bool m_searchStringChanged = false;

    bool m_isBusy = false;

    QString m_ionName;
};
