/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "ioncontrol_p.h"

#include "weathercontroller_debug.h"
#include "weatherdatamonitor_p.h"

#include <QPromise>
#include <QTimer>

IonControl::IonControl(const QString &name, const std::shared_ptr<Ion> &ion, const std::shared_ptr<QThread> &ionThread, QObject *parent)
    : QObject(parent)
    , m_ion(ion)
    , m_fetchThread(ionThread)
    , m_ionName(name)
{
    QNetworkInformation::loadBackendByFeatures(QNetworkInformation::Feature::Reachability);
    if (const auto instance = QNetworkInformation::instance())
        connect(instance, &QNetworkInformation::reachabilityChanged, this, &IonControl::onOnlineStateChanged);

    qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": The worker thread is: " << m_fetchThread.get();

    // used for start weather update after the network becomes online
    m_reconnectTimer = new QTimer(this);
    m_reconnectTimer->setSingleShot(true);
    m_reconnectTimer->setInterval(std::chrono::seconds(1));
    connect(m_reconnectTimer, &QTimer::timeout, this, [this]() {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": ReconnectTimer: start updating weather info";
        checkQueues();
    });

    connect(this, &IonControl::fetchLocationsRequest, ion.get(), &Ion::findLocations);
    connect(this, &IonControl::fetchPositionRequest, ion.get(), &Ion::findPositionByCoordinates);
    connect(this, &IonControl::fetchWeatherByPlaceInfoRequest, ion.get(), &Ion::fetchWeatherByPlaceInfo);
    connect(this, &IonControl::fetchWeatherByCoordinatesRequest, ion.get(), &Ion::fetchWeatherByCoordinates);
    qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": Initialized";
}

IonControl::~IonControl()
{
    qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": destroying";

    m_currentLocationUpdate.reset();
    m_currentWeatherUpdate.reset();
    m_currentPositionUpdate.reset();

    if (m_locationsFutureWatcher) {
        m_locationsFutureWatcher->cancel();
        m_locationsFutureWatcher.reset();
    }

    if (m_weatherFutureWatcher) {
        m_weatherFutureWatcher->cancel();
        m_weatherFutureWatcher.reset();
    }

    if (m_positionFutureWatcher) {
        m_positionFutureWatcher->cancel();
        m_positionFutureWatcher.reset();
    }

    if (m_fetchThread) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": remove fetch thread";
        m_fetchThread->quit();
        m_fetchThread->wait();
        m_fetchThread.reset();
    }

    qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": destroyed";
}

void IonControl::updateLocations(const std::shared_ptr<LocationsData> &locationData)
{
    qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": get locations request";

    // skip update and add locations to the queue if the network is offline
    const auto instance = QNetworkInformation::instance();
    if (instance && instance->reachability() != QNetworkInformation::Reachability::Online) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": Network connection is unavailable. Skip update weather";
        auto errorLocations = std::make_shared<Locations>();
        errorLocations->setError();
        locationData->setLocations(errorLocations);
        m_locationQueue.enqueue(locationData);
        return;
    }

    if (m_locationQueue.contains(locationData)) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": locationData already in queue. Don't add another one";
        return;
    }

    if (m_currentLocationUpdate == locationData) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": restart locationData update with new search string";
        m_searchStringChanged = true;
        m_locationsFutureWatcher->cancel();
        return;
    }

    // if busy then some weather data already updating. Just locationData to queue.
    if (m_isBusy) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": control is busy. Add locationData to queue";
        m_locationQueue.enqueue(locationData);
        return;
    }

    qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": start search for " << locationData->searchString();
    m_isBusy = true;

    m_currentLocationUpdate = locationData;

    if (m_fetchThread && !m_fetchThread->isRunning()) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": start fetch thread";
        m_fetchThread->start();
    }

    if (!m_locationsFutureWatcher) {
        m_locationsFutureWatcher = std::make_shared<QFutureWatcher<std::shared_ptr<Locations>>>();
        connect(m_locationsFutureWatcher.get(), &QFutureWatcher<std::shared_ptr<Locations>>::finished, this, &IonControl::onFetchLocationsEnded);
        connect(m_locationsFutureWatcher.get(), &QFutureWatcher<std::shared_ptr<Locations>>::canceled, this, &IonControl::onFetchLocationsCancelled);
    }

    const auto promise = std::make_shared<QPromise<std::shared_ptr<Locations>>>();

    m_locationsFutureWatcher->setFuture(promise->future());

    Q_EMIT fetchLocationsRequest(promise, m_currentLocationUpdate->searchString());
}

void IonControl::onFetchLocationsEnded()
{
    if (m_currentLocationUpdate && m_currentLocationUpdate.use_count() > 1) {
        if (m_locationsFutureWatcher->future().resultCount()) {
            qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName
                                         << ": fetch locations ended for search string:" << m_currentLocationUpdate->searchString();
            m_currentLocationUpdate->setLocations(m_locationsFutureWatcher->result());
        } else {
            auto errorLocations = std::make_shared<Locations>();
            errorLocations->setError();
            qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName
                                         << ": fetch locations error for search string:" << m_currentLocationUpdate->searchString();
            m_currentLocationUpdate->setLocations(errorLocations);
        }
    }

    m_currentLocationUpdate = nullptr;

    m_isBusy = false;

    const auto instance = QNetworkInformation::instance();
    if (instance && instance->reachability() == QNetworkInformation::Reachability::Online) {
        checkQueues();
    }
}

void IonControl::onFetchLocationsCancelled()
{
    if (m_currentLocationUpdate && m_currentLocationUpdate.use_count() > 1) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": fetch locations cancelled";
        if (m_searchStringChanged) {
            qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": restart search for searchstring: " << m_currentLocationUpdate->searchString();
            m_locationQueue.enqueue(m_currentLocationUpdate);
            m_searchStringChanged = false;
        }
    }
}

void IonControl::updateWeather(const std::shared_ptr<WeatherData> &weatherData)
{
    qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": get weather request";

    // Skip the update and queue the weather data if the network is offline.
    const auto instance = QNetworkInformation::instance();
    if (instance && instance->reachability() != QNetworkInformation::Reachability::Online) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": Network connection is unavailable. Skip update weather";
        auto errorWeather = std::make_shared<Weather>();
        errorWeather->setError();
        weatherData->setWeather(errorWeather);
        m_weatherQueue.enqueue(weatherData);
        return;
    }

    if (m_currentWeatherUpdate == weatherData) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": weather data is already being updated. Don't add another one to queue";
        return;
    }

    // If busy, queue the weather data until the current update finishes.
    if (m_isBusy) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": control is busy. Add WeatherData to queue";
        m_weatherQueue.enqueue(weatherData);
        return;
    }

    if (weatherData->hasCoordinates()) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": start update for coordinates:" << weatherData->coordinates();
    } else {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": start update for place:" << weatherData->placeInfo();
    }

    m_isBusy = true;
    m_currentWeatherUpdate = weatherData;

    if (m_fetchThread && !m_fetchThread->isRunning()) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": start fetch thread: " << m_fetchThread.get();
        m_fetchThread->start();
    }

    if (!m_weatherFutureWatcher) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": create new weather watcher";
        m_weatherFutureWatcher = std::make_shared<QFutureWatcher<std::shared_ptr<Weather>>>();
        connect(m_weatherFutureWatcher.get(), &QFutureWatcher<std::shared_ptr<Weather>>::finished, this, &IonControl::onFetchWeatherEnded);
        connect(m_weatherFutureWatcher.get(), &QFutureWatcher<std::shared_ptr<Weather>>::canceled, this, &IonControl::onFetchWeatherCancelled);
    }

    const auto promise = std::make_shared<QPromise<std::shared_ptr<Weather>>>();
    m_weatherFutureWatcher->setFuture(promise->future());

    if (m_currentWeatherUpdate->hasCoordinates()) {
        Q_EMIT fetchWeatherByCoordinatesRequest(promise, m_currentWeatherUpdate->coordinates());
    } else {
        Q_EMIT fetchWeatherByPlaceInfoRequest(promise, m_currentWeatherUpdate->placeInfo());
    }
}

void IonControl::onFetchWeatherEnded()
{
    if (m_currentWeatherUpdate && m_currentWeatherUpdate.use_count() > 1) {
        if (m_weatherFutureWatcher->future().resultCount()) {
            qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": fetch weather ended";
            m_currentWeatherUpdate->setWeather(m_weatherFutureWatcher->result());
        } else {
            qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": fetch weather error";
            auto errorWeather = std::make_shared<Weather>();
            errorWeather->setError();
            m_currentWeatherUpdate->setWeather(errorWeather);
        }
    }

    m_currentWeatherUpdate.reset();
    m_isBusy = false;

    const auto instance = QNetworkInformation::instance();
    if (instance && instance->reachability() == QNetworkInformation::Reachability::Online) {
        checkQueues();
    }
}

void IonControl::onFetchWeatherCancelled()
{
    if (m_currentWeatherUpdate) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": fetch weather cancelled";
    }
}

void IonControl::updatePosition(const std::shared_ptr<PositionData> &positionData)
{
    qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": get position request";

    // Skip update and add position to the queue if the network is offline.
    const auto instance = QNetworkInformation::instance();
    if (instance && instance->reachability() != QNetworkInformation::Reachability::Online) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": Network connection is unavailable. Skip update position";
        auto errorPosition = std::make_shared<Position>();
        errorPosition->setError();
        positionData->setPosition(errorPosition);
        m_positionQueue.enqueue(positionData);
        return;
    }

    if (m_positionQueue.contains(positionData)) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": positionData already in queue. Don't add another one";
        return;
    }

    if (m_currentPositionUpdate == positionData) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": positionData is already being updated. Don't add another one";
        return;
    }

    // If busy then some other data is already updating. Just add positionData to the queue.
    if (m_isBusy) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": control is busy. Add positionData to queue";
        m_positionQueue.enqueue(positionData);
        return;
    }

    qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": start position update for " << positionData->coordinates();
    m_isBusy = true;

    m_currentPositionUpdate = positionData;

    if (m_fetchThread && !m_fetchThread->isRunning()) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": start fetch thread: " << m_fetchThread.get();
        m_fetchThread->start();
    }

    if (!m_positionFutureWatcher) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": create new position watcher";
        m_positionFutureWatcher = std::make_shared<QFutureWatcher<std::shared_ptr<Position>>>();
        connect(m_positionFutureWatcher.get(), &QFutureWatcher<std::shared_ptr<Position>>::finished, this, &IonControl::onFetchPositionEnded);
        connect(m_positionFutureWatcher.get(), &QFutureWatcher<std::shared_ptr<Position>>::canceled, this, &IonControl::onFetchPositionCancelled);
    }

    const auto promise = std::make_shared<QPromise<std::shared_ptr<Position>>>();

    m_positionFutureWatcher->setFuture(promise->future());

    Q_EMIT fetchPositionRequest(promise, m_currentPositionUpdate->coordinates());
}

void IonControl::onFetchPositionEnded()
{
    if (m_currentPositionUpdate && m_currentPositionUpdate.use_count() > 1) {
        if (m_positionFutureWatcher->future().resultCount()) {
            qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": fetch position ended for coordinates:" << m_currentPositionUpdate->coordinates();
            m_currentPositionUpdate->setPosition(m_positionFutureWatcher->result());
        } else {
            auto errorPosition = std::make_shared<Position>();
            errorPosition->setError();
            qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": fetch position error for coordinates:" << m_currentPositionUpdate->coordinates();
            m_currentPositionUpdate->setPosition(errorPosition);
        }
    }

    m_currentPositionUpdate = nullptr;

    m_isBusy = false;

    const auto instance = QNetworkInformation::instance();
    if (instance && instance->reachability() == QNetworkInformation::Reachability::Online) {
        checkQueues();
    }
}

void IonControl::onFetchPositionCancelled()
{
    if (m_currentPositionUpdate) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": fetch position cancelled for coordinates:" << m_currentPositionUpdate->coordinates();
    }
}

void IonControl::checkQueues()
{
    while (!m_locationQueue.isEmpty()) {
        const auto locationData = m_locationQueue.dequeue();

        if (locationData.use_count() > 1) {
            updateLocations(locationData);
            return;
        }
    }

    m_locationsFutureWatcher.reset();

    while (!m_positionQueue.isEmpty()) {
        const auto positionData = m_positionQueue.dequeue();

        if (positionData.use_count() > 1) {
            updatePosition(positionData);
            return;
        }
    }

    m_positionFutureWatcher.reset();

    while (!m_weatherQueue.isEmpty()) {
        const auto weatherData = m_weatherQueue.dequeue();

        if (weatherData.use_count() > 1) {
            updateWeather(weatherData);
            return;
        }
    }

    m_weatherFutureWatcher.reset();

    qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": all queues are empty. Stop fetch thread";

    if (m_fetchThread && m_fetchThread->isRunning()) {
        m_fetchThread->quit();
    }
}

void IonControl::onOnlineStateChanged(QNetworkInformation::Reachability reachability)
{
    if (reachability == QNetworkInformation::Reachability::Online) {
        qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": Network connection is available. Start reconnect timer";
        m_reconnectTimer->start();
        return;
    }

    qCDebug(WEATHER::CONTROLLER) << "IonControl " << m_ionName << ": Network connection is unavailable. Stop fetch thread";

    m_reconnectTimer->stop();

    if (m_fetchThread && m_fetchThread->isRunning()) {
        m_fetchThread->quit();
    }

    if (m_currentLocationUpdate) {
        m_locationQueue.enqueue(m_currentLocationUpdate);
        m_currentLocationUpdate.reset();
    }

    if (m_currentPositionUpdate) {
        m_positionQueue.enqueue(m_currentPositionUpdate);
        m_currentPositionUpdate.reset();
    }

    if (m_currentWeatherUpdate) {
        m_weatherQueue.enqueue(m_currentWeatherUpdate);
        m_currentWeatherUpdate.reset();
    }

    m_isBusy = false;
}
