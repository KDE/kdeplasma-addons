/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "weatherdatamonitor_p.h"

#include "weathercontroller_debug.h"

#include <QCoreApplication>
#include <QDir>
#include <QLibraryInfo>
#include <QPluginLoader>

#include <KPluginFactory>
#include <KPluginMetaData>

#include "ioncontrol_p.h"

using namespace Qt::StringLiterals;

inline constexpr int MAX_SPATIAL_RESOLUTION = 50'000;
inline constexpr int MAX_POSITION_RESOLUTION = 25'000;

std::shared_ptr<WeatherDataMonitor> WeatherDataMonitor::instance()
{
    static std::weak_ptr<WeatherDataMonitor> s_clip;
    if (s_clip.expired()) {
        std::shared_ptr<WeatherDataMonitor> ptr{new WeatherDataMonitor};
        s_clip = ptr;
        return ptr;
    }
    return s_clip.lock();
}

WeatherDataMonitor::WeatherDataMonitor(QObject *parent)
    : QObject(parent)
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: start initializing";

    const auto plugins = KPluginMetaData::findPlugins(u"plasma/weather_ions"_s, {}, KPluginMetaData::AllowEmptyMetaData);

    for (const auto &plugin : plugins) {
        m_providers << plugin.pluginId();
        m_ions.insert(plugin.pluginId(), plugin);
        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: plugin " << plugin.pluginId() << " added";
    }

    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: initialized";
}

WeatherDataMonitor::~WeatherDataMonitor()
{
    m_isShuttingDown = true;
    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: destroyed";
}

QStringList WeatherDataMonitor::getProviders() const
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: get providers request";
    return m_providers;
}

int WeatherDataMonitor::spatialResolution(const QString &providerName) const
{
    if (auto it = m_ions.constFind(providerName); it != m_ions.cend()) {
        const QJsonObject &metaData = it.value().rawData();
        return metaData.value("SpatialResolution"_L1).toInt(MAX_SPATIAL_RESOLUTION);
    }
    return MAX_SPATIAL_RESOLUTION;
}

bool WeatherDataMonitor::supportsCoordinates(const QString &providerName) const
{
    if (auto it = m_ions.constFind(providerName); it != m_ions.cend()) {
        const QJsonObject &metaData = it.value().rawData();
        return metaData.value("SupportsCoordinates"_L1).toBool(false);
    }
    return false;
}

int WeatherDataMonitor::providerQuality(const QString &providerName) const
{
    if (auto it = m_ions.constFind(providerName); it != m_ions.cend()) {
        const QJsonObject &metaData = it.value().rawData();
        auto qualityIt = metaData.constFind("Quality"_L1);
        if (qualityIt == metaData.constEnd()) {
            qCWarning(WEATHER::CONTROLLER) << "WeatherDataMonitor: quality not found for plugin: " << it.key();
            return -2;
        }
        return qualityIt->toInt();
    }
    return -2;
}

QString WeatherDataMonitor::providerDisplayName(const QString &providerName) const
{
    if (auto it = m_ions.constFind(providerName); it != m_ions.cend()) {
        return it->name();
    }
    return {};
}

int WeatherDataMonitor::positionResolution(const QString &providerName) const
{
    if (auto it = m_ions.constFind(providerName); it != m_ions.cend()) {
        const QJsonObject &metaData = it.value().rawData();
        return metaData.value("PositionResolution"_L1).toInt(MAX_POSITION_RESOLUTION);
    }
    return MAX_POSITION_RESOLUTION;
}

std::shared_ptr<LocationsData> WeatherDataMonitor::getLocationData(const QString &providerName)
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: get location request for provider: " << providerName;

    // If there is no IonInfo with such name then create a new
    if (auto it = m_ionControls.find(providerName); it == m_ionControls.end()) {
        if (!createIonControl(providerName)) {
            qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: can't find provider: " << providerName;
            return nullptr;
        }
    }

    std::shared_ptr<LocationsData> locationData{new LocationsData(providerName)};

    ++m_ionControls[providerName].locationCount;

    connect(locationData.get(), &LocationsData::locationDataRemoved, this, &WeatherDataMonitor::onLocationDataRemoved);

    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: LocationData successfully created. Return locationData";
    return locationData;
}

std::shared_ptr<WeatherData> WeatherDataMonitor::getWeatherData(const QString &providerName, const QString &placeInfo)
{
    return getOrCreateWeatherData(providerName, WeatherData::WeatherLocation{placeInfo});
}

std::shared_ptr<WeatherData> WeatherDataMonitor::getWeatherData(const QString &providerName, const QGeoCoordinate &coordinates)
{
    if (!coordinates.isValid() || !supportsCoordinates(providerName)) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: invalid coordinates or provider does not support coordinate-based weather retrieval";
        return nullptr;
    }

    return getOrCreateWeatherData(providerName, WeatherData::WeatherLocation{coordinates});
}

std::shared_ptr<WeatherData> WeatherDataMonitor::getOrCreateWeatherData(const QString &providerName, const WeatherData::WeatherLocation &location)
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: get weather request for provider:" << providerName;

    if (providerName.isEmpty()) {
        return nullptr;
    }

    auto it = m_ionControls.find(providerName);
    if (it == m_ionControls.end()) {
        if (!createIonControl(providerName)) {
            qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: can't find provider:" << providerName;
            return nullptr;
        }

        it = m_ionControls.find(providerName);
    }

    const auto requestedCoordinates = std::get_if<QGeoCoordinate>(&location);
    const int resolution = requestedCoordinates ? spatialResolution(providerName) : 0;

    std::shared_ptr<WeatherData> matchingWeatherData;
    qreal closestDistance = std::numeric_limits<qreal>::max();

    // Find an existing WeatherData for the requested location.
    for (auto listIt = it->weatherDataList.begin(); listIt != it->weatherDataList.end();) {
        auto weatherData = listIt->second.lock();

        if (!weatherData) {
            // Remove expired entries.
            listIt = it->weatherDataList.erase(listIt);
            continue;
        }

        if (requestedCoordinates) {
            // Prefer the closest matching location if multiple entries are within the resolution.
            if (const auto existingCoordinates = std::get_if<QGeoCoordinate>(&listIt->first)) {
                const qreal distance = requestedCoordinates->distanceTo(*existingCoordinates);

                if (distance <= resolution && distance < closestDistance) {
                    closestDistance = distance;
                    matchingWeatherData = std::move(weatherData);
                }
            }
        } else if (listIt->first == location) {
            // Place-based requests require an exact match.
            return weatherData;
        }

        ++listIt;
    }

    if (matchingWeatherData) {
        return matchingWeatherData;
    }

    auto weatherData = std::shared_ptr<WeatherData>{new WeatherData(providerName, location)};
    connect(weatherData.get(), &WeatherData::weatherDataRemoved, this, &WeatherDataMonitor::onWeatherDataRemoved);
    it->weatherDataList.append({location, weatherData});

    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: WeatherData successfully created";
    return weatherData;
}

std::shared_ptr<PositionData> WeatherDataMonitor::getPositionData(const QString &providerName, const QGeoCoordinate &coordinates)
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: get position request for provider:" << providerName;

    if (providerName.isEmpty() || !coordinates.isValid()) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: invalid provider name or coordinates";
        return nullptr;
    }

    auto it = m_ionControls.find(providerName);
    if (it == m_ionControls.end()) {
        if (!createIonControl(providerName)) {
            qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: can't find provider:" << providerName;
            return nullptr;
        }

        it = m_ionControls.find(providerName);
    }

    const int resolution = positionResolution(providerName);

    std::shared_ptr<PositionData> matchingPositionData;
    qreal closestDistance = std::numeric_limits<qreal>::max();

    // Find an existing PositionData within the provider's position resolution.
    for (auto listIt = it->positionDataList.begin(); listIt != it->positionDataList.end();) {
        auto positionData = listIt->second.lock();

        if (!positionData) {
            // Remove expired entries.
            listIt = it->positionDataList.erase(listIt);
            continue;
        }

        const qreal distance = coordinates.distanceTo(listIt->first);

        // Prefer the closest matching position if multiple entries are within the resolution.
        if (distance <= resolution && distance < closestDistance) {
            closestDistance = distance;
            matchingPositionData = std::move(positionData);
        }

        ++listIt;
    }

    if (matchingPositionData) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: matching position data for provider:" << providerName << "and coordinates:" << coordinates
                                     << "already exists. Return it";
        return matchingPositionData;
    }

    auto positionData = std::shared_ptr<PositionData>{new PositionData(providerName, coordinates)};
    connect(positionData.get(), &PositionData::positionDataRemoved, this, &WeatherDataMonitor::onPositionDataRemoved);

    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: add new position data to position data list";
    it->positionDataList.append({coordinates, positionData});

    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: PositionData successfully created. Return";
    return positionData;
}

void WeatherDataMonitor::updateWeatherData(const std::shared_ptr<WeatherData> &weatherData)
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: update weatherData request";
    if (auto it = m_ionControls.find(weatherData->provider()); it != m_ionControls.end()) {
        it->ionControl->updateWeather(weatherData);
        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: update weatherData successful";
        return;
    }
    qCWarning(WEATHER::CONTROLLER) << "WeatherDataMonitor: weatherData don't exist";
}

void WeatherDataMonitor::updateLocationData(const std::shared_ptr<LocationsData> &locationData, const QString &searchString)
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: update locationData request";
    if (auto it = m_ionControls.find(locationData->provider()); it != m_ionControls.end()) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: update locationData successful";
        // Update searchString of LocationData. Only WeatherDataMonitor can update searchString which prevents situations where
        // LocationData contains unrelated locations and searchString.
        locationData->setSearchString(searchString);
        it->ionControl->updateLocations(locationData);
        return;
    }
    qCWarning(WEATHER::CONTROLLER) << "WeatherDataMonitor: locationData don't exist";
}

void WeatherDataMonitor::updatePositionData(const std::shared_ptr<PositionData> &positionData)
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: update positionData request";

    if (auto it = m_ionControls.find(positionData->provider()); it != m_ionControls.end()) {
        it->ionControl->updatePosition(positionData);
        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: update positionData successful";
        return;
    }

    qCWarning(WEATHER::CONTROLLER) << "WeatherDataMonitor: positionData doesn't exist";
}

void WeatherDataMonitor::onWeatherDataRemoved(const QString &provider, const WeatherData::WeatherLocation &location)
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: weatherData remove signal arrived for provider:" << provider;

    if (m_isShuttingDown) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: ignoring weatherData remove signal during shutdown";
        return;
    }

    if (auto it = m_ionControls.find(provider); it != m_ionControls.end()) {
        for (auto listIt = it->weatherDataList.begin(); listIt != it->weatherDataList.end(); ++listIt) {
            if (listIt->second.expired() && listIt->first == location) {
                qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: remove weather data from weather data list. List size:" << it->weatherDataList.size();
                it->weatherDataList.erase(listIt);
                break;
            }
        }

        finishRemoving(provider);
    }
}

void WeatherDataMonitor::onLocationDataRemoved(const QString &provider)
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: locationsData remove signal arrived for provider: " << provider;

    if (m_isShuttingDown) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: ignoring locationData remove signal during shutdown";
        return;
    }

    if (auto it = m_ionControls.find(provider); it != m_ionControls.end()) {
        --it->locationCount;
        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: update locations counter: " << it->locationCount;
        finishRemoving(provider);
    }
}

void WeatherDataMonitor::onPositionDataRemoved(const QString &provider, const QGeoCoordinate &coordinates)
{
    if (m_isShuttingDown) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: ignoring positionData remove signal";
        return;
    }

    if (auto it = m_ionControls.find(provider); it != m_ionControls.end()) {
        for (auto listIt = it->positionDataList.begin(); listIt != it->positionDataList.end();) {
            if (listIt->first == coordinates && listIt->second.expired()) {
                listIt = it->positionDataList.erase(listIt);
            } else {
                ++listIt;
            }
        }
        finishRemoving(provider);
    }
}

void WeatherDataMonitor::finishRemoving(const QString &providerName)
{
    if (auto it = m_ionControls.find(providerName); it != m_ionControls.end()) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: update check plugin for provider: " << providerName;

        if (it->locationCount != 0 || !it->weatherDataList.isEmpty() || it->positionDataList.isEmpty()) {
            qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: ion is in use. Skip removing";
            return;
        }

        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: ion controller is not needed any more. Remove it";

        // If ionInfo isn't used by LocationData and WeatherData then remove it
        m_ionControls.erase(it);
    }
}

bool WeatherDataMonitor::createIonControl(const QString &providerName)
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: ion control is not exists. Create new";

    auto it = m_ions.find(providerName);

    if (it == m_ions.end()) {
        qCWarning(WEATHER::CONTROLLER) << "WeatherDataMonitor: ion loader " << providerName << " not found";
        return false;
    }

    auto result = KPluginFactory::instantiatePlugin<Ion>(it.value());

    if (!result) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: failed to retrieve ion";
        return false;
    }
    std::shared_ptr<Ion> ion(result.plugin);

    std::shared_ptr<QThread> workerThread{new QThread()};

    // Plugin is moved to another thread to isolate potentially blocking operations
    if (!ion->moveToThread(workerThread.get())) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: failed to move to thread ion: " << providerName;
        return false;
    }

    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: Ion moved to thread: " << ion->thread();

    const IonInfo info{
        .ionControl = std::shared_ptr<IonControl>{new IonControl(providerName, ion, workerThread)},
    };
    m_ionControls.insert(providerName, info);
    qCDebug(WEATHER::CONTROLLER) << "WeatherDataMonitor: successfully created";

    return true;
}

#include "moc_weatherdatamonitor_p.cpp"
