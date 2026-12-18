/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <QObject>

#include <QDBusInterface>
#include <QHash>
#include <QObjectBindableProperty>
#include <QTimer>

#include <qqmlintegration.h>

#include "weatherdata.h"

class WeatherDataMonitor;

/*!
 * \class WeatherControl
 *
 * \brief Request a weather from a provider with specific placeInfo
 *
 * The WeatherControl class is used from qml to retrieve weather and the status of update.
 * Also sets a timer to periodic update.
 */
class WeatherControl : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(Status status READ default WRITE default NOTIFY statusChanged BINDABLE bindableStatus)

    Q_PROPERTY(QVariant weather READ weather NOTIFY weatherChanged)

public:
    enum Status {
        Normal = 0,
        Connecting,
        NeedsConfiguration,
        Timeout,
    };
    Q_ENUM(Status);

    explicit WeatherControl(QObject *parent = nullptr);

    ~WeatherControl() override;

    /*!
     * Sets the interval at which the weather will be updated
     *
     * \a minutes interval in minutes
     */
    Q_INVOKABLE void setUpdateInterval(int minutes);
    /*!
     * Set the provider and placeInfo by which weather will be retrieved
     *
     * \a provider A provider name
     * \a placeInfo A specific string by which the provider understand the location for which the weather can be received
     */
    Q_INVOKABLE bool setWeatherLocation(const QString &provider, const QString &placeInfo);

private:
    /*!
     * Return \c true if weather is outdated and false otherwise
     */
    bool isDataOutdated() const;

    QBindable<Status> bindableStatus();

    QVariant weather();

    /*!
     * Called whenever weather need to be updated
     */
    void updateWeatherInfo();

Q_SIGNALS:
    /*!
     * Emitted when weather was updated
     */
    void weatherChanged();
    void statusChanged();

private Q_SLOTS:
    void onWeatherDataUpdated();
    void onSleepStateChanged(bool active);

private:
    QTimer *m_updateTimer;

    std::shared_ptr<WeatherData> m_weatherData;

    std::shared_ptr<WeatherDataMonitor> m_weatherDataMonitor;

    std::unique_ptr<QDBusInterface> m_login1Interface;

    Q_OBJECT_BINDABLE_PROPERTY_WITH_ARGS(WeatherControl, Status, m_status, NeedsConfiguration, &WeatherControl::statusChanged);
};
