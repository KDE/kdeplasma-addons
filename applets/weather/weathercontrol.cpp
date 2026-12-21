/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "weathercontrol.h"

#include "weathercontroller_debug.h"

#include <QDBusConnection>
#include <QDBusConnectionInterface>

#include "weatherdatamonitor_p.h"

using namespace Qt::StringLiterals;

inline constexpr QLatin1StringView LOGIN1_SERVICE("org.freedesktop.login1");
inline constexpr QLatin1StringView CONSOLEKIT2_SERVICE("org.freedesktop.ConsoleKit");

// Constructor
WeatherControl::WeatherControl(QObject *parent)
    : QObject(parent)
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherControl: start initializing";
    m_updateTimer = new QTimer(this);
    m_updateTimer->setSingleShot(false);
    connect(m_updateTimer, &QTimer::timeout, this, [this]() {
        qCDebug(WEATHER::CONTROLLER) << "WeatherControl: UpdateTimer: start updating weather info";
        updateWeatherInfo();
    });

    if (QDBusConnection::systemBus().interface()->isServiceRegistered(LOGIN1_SERVICE)) {
        m_login1Interface = std::make_unique<QDBusInterface>(LOGIN1_SERVICE,
                                                             u"/org/freedesktop/login1"_s,
                                                             u"org.freedesktop.login1.Manager"_s,
                                                             QDBusConnection::systemBus(),
                                                             this);
    }

    // if login1 isn't available, try using the same interface with ConsoleKit2
    if (!m_login1Interface && QDBusConnection::systemBus().interface()->isServiceRegistered(CONSOLEKIT2_SERVICE)) {
        m_login1Interface = std::make_unique<QDBusInterface>(CONSOLEKIT2_SERVICE,
                                                             u"/org/freedesktop/ConsoleKit/Manager"_s,
                                                             u"org.freedesktop.ConsoleKit.Manager"_s,
                                                             QDBusConnection::systemBus(),
                                                             this);
    }

    // "resuming" signal. Used to update the weather if it is outdated when system wakes up from sleep
    if (m_login1Interface) {
        connect(m_login1Interface.get(), SIGNAL(PrepareForSleep(bool)), this, SLOT(onSleepStateChanged(bool)));
    }

    qCDebug(WEATHER::CONTROLLER) << "WeatherControl: get instance of WeatherDataMonitor";
    m_weatherDataMonitor = WeatherDataMonitor::instance();
    qCDebug(WEATHER::CONTROLLER) << "WeatherControl: successfully initialized";
}

QVariant WeatherControl::weather()
{
    if (m_weatherData && m_weatherData->weather()) {
        return QVariant::fromValue(*m_weatherData->weather());
    }
    return {};
}

// Destructor
WeatherControl::~WeatherControl()
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherControl: destroying";
}

QBindable<WeatherControl::Status> WeatherControl::bindableStatus()
{
    return &m_status;
}

void WeatherControl::onWeatherDataUpdated()
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherControl: weatherDataUpdated signal received";
    if (!m_weatherData->weather() || m_weatherData->weather()->isError()) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherControl: weather data didn't updated due to error";
        m_status = Timeout;
        Q_EMIT weatherChanged();
        return;
    }

    m_status = Normal;

    Q_EMIT weatherChanged();

    qCDebug(WEATHER::CONTROLLER) << "WeatherControl: weatherDataUpdated successfully updated";
}

void WeatherControl::onSleepStateChanged(bool active)
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherControl: sleepStateChanged signal received";
    if (!active && m_weatherData) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherControl: try to update weather";
        updateWeatherInfo();
        m_updateTimer->start();
    }
}

void WeatherControl::setUpdateInterval(int minutes)
{
    // stop weather update if minutes is zero
    if (minutes == 0) {
        if (m_updateTimer->isActive()) {
            qCDebug(WEATHER::CONTROLLER) << "WeatherControl: stop active timer";
            m_updateTimer->stop();
        }
        return;
    }

    qCDebug(WEATHER::CONTROLLER) << "WeatherControl: set new update interval";
    m_updateTimer->setInterval(std::chrono::minutes(minutes));
    m_updateTimer->start();
}

bool WeatherControl::setWeatherLocation(const QString &provider, const QString &place)
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherControl: set new weather location";
    if (m_weatherData) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherControl: remove old weather location";
        m_weatherData.reset();
    }

    if (provider.isEmpty() || place.isEmpty()) {
        m_status = NeedsConfiguration;
        return false;
    }

    m_weatherData = m_weatherDataMonitor->getWeatherData(provider, place);

    if (!m_weatherData) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherControl: error when receiving new WeatherData from weatherDataMonitor";
        m_status = Timeout;
        return false;
    }

    connect(m_weatherData.get(), &WeatherData::weatherUpdated, this, &WeatherControl::onWeatherDataUpdated);

    updateWeatherInfo();

    qCDebug(WEATHER::CONTROLLER) << "WeatherControl: weather data successfully updated";

    return true;
}

void WeatherControl::updateWeatherInfo()
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherControl: begin update weather info";

    m_status = Connecting;

    if (!m_weatherData) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherControl: error: weatherData is empty";
        m_status = Timeout;
        return;
    }

    // Check is weather is outdated before request update. It is possible that the weather
    // was update from another applet instance.
    if (!isDataOutdated()) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherControl: weather is not outdated. Skipping";
        m_status = Normal;
        Q_EMIT weatherChanged();
        return;
    }

    m_weatherDataMonitor->updateWeatherData(m_weatherData);

    qCDebug(WEATHER::CONTROLLER) << "WeatherControl: successfully updated";

    Q_EMIT weatherChanged();
}

bool WeatherControl::isDataOutdated() const
{
    qCDebug(WEATHER::CONTROLLER) << "WeatherControl: check if weather data is outdated";

    QDateTime lastUpdate = m_weatherData->lastUpdateTime();

    if (!lastUpdate.isValid()) {
        qCDebug(WEATHER::CONTROLLER) << "WeatherControl: WeatherData contains invalid update time! Updating";
        return true;
    }

    lastUpdate = lastUpdate.addMSecs(m_updateTimer->interval());

    return lastUpdate <= QDateTime::currentDateTime();
}

#include "moc_weathercontrol.cpp"
