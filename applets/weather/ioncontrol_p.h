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
#include "positiondata.h"
#include "weatherdata.h"

#include "ion.h"

class QTimer;

/*!
 * \class IonControl
 *
 * \brief Coordinates data updates for a weather provider
 *
 * Manages location, position, and weather data updates and handles
 * asynchronous requests to retrieve this data through the provider's object.
 *
 * One instance is created per provider by \c WeatherDataMonitor.
 */
class IonControl : public QObject
{
    Q_OBJECT

    friend class WeatherDataMonitor;

public:
    /*!
     * Used to request a locations update.
     */
    void updateLocations(const std::shared_ptr<LocationsData> &locationData);

    /*!
     * Used to request a position update.
     */
    void updatePosition(const std::shared_ptr<PositionData> &positionData);

    /*!
     * Used to request a weather update.
     */
    void updateWeather(const std::shared_ptr<WeatherData> &weatherData);

    ~IonControl() override;

private:
    explicit IonControl(const QString &name, const std::shared_ptr<Ion> &ion, const std::shared_ptr<QThread> &ionThread, QObject *parent = nullptr);

    /*!
     * Checks whether there are any pending location, position, or weather
     * update requests. If so, starts the next request.
     */
    void checkQueues();

Q_SIGNALS:
    /*!
     * Used to request a locations update from a provider (ion).
     */
    void fetchLocationsRequest(std::shared_ptr<QPromise<std::shared_ptr<Locations>>> promise, const QString &searchString);

    /*!
     * Used to request a position update from a provider (ion).
     */
    void fetchPositionRequest(std::shared_ptr<QPromise<std::shared_ptr<Position>>> promise, const QGeoCoordinate &coordinates);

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
     * Whenever networking changes, take action.
     */
    void onOnlineStateChanged(QNetworkInformation::Reachability reachability);

    /*!
     * Called when the provider (ion) ends a locations update.
     */
    void onFetchLocationsEnded();

    /*!
     * Called if, for some reason, a locations update is cancelled.
     */
    void onFetchLocationsCancelled();

    /*!
     * Called when the provider (ion) ends a position update.
     */
    void onFetchPositionEnded();

    /*!
     * Called if, for some reason, a position update is cancelled.
     */
    void onFetchPositionCancelled();

    /*!
     * Called when the provider (ion) ends a weather update.
     */
    void onFetchWeatherEnded();

    /*!
     * Called if, for some reason, a weather update is cancelled.
     */
    void onFetchWeatherCancelled();

private:
    QQueue<std::shared_ptr<LocationsData>> m_locationQueue;
    QQueue<std::shared_ptr<PositionData>> m_positionQueue;
    QQueue<std::shared_ptr<WeatherData>> m_weatherQueue;

    std::shared_ptr<LocationsData> m_currentLocationUpdate;
    std::shared_ptr<PositionData> m_currentPositionUpdate;
    std::shared_ptr<WeatherData> m_currentWeatherUpdate;

    std::shared_ptr<QFutureWatcher<std::shared_ptr<Locations>>> m_locationsFutureWatcher;
    std::shared_ptr<QFutureWatcher<std::shared_ptr<Position>>> m_positionFutureWatcher;
    std::shared_ptr<QFutureWatcher<std::shared_ptr<Weather>>> m_weatherFutureWatcher;

    std::shared_ptr<Ion> m_ion;
    std::shared_ptr<QThread> m_fetchThread;

    QTimer *m_reconnectTimer;

    bool m_searchStringChanged = false;

    bool m_isBusy = false;

    QString m_ionName;
};
