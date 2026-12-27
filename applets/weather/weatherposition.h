/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <QGeoPositionInfo>
#include <QGeoPositionInfoSource>
#include <QObject>
#include <QObjectBindableProperty>

#include <qqmlintegration.h>

/*!
 * \class WeatherPosition
 *
 * \brief Provides the device's geographic position.
 *
 * WeatherPosition uses Qt Positioning to retrieve geographic coordinates
 * and continuously monitors position updates while active.
 */
class WeatherPosition : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool available READ default NOTIFY availableChanged BINDABLE bindableAvailable)
    Q_PROPERTY(bool active READ default WRITE default NOTIFY activeChanged BINDABLE bindableActive)
    Q_PROPERTY(QGeoCoordinate coordinates READ default NOTIFY coordinatesChanged BINDABLE bindableCoordinates)
    Q_PROPERTY(int spatialResolution READ default WRITE default NOTIFY spatialResolutionChanged BINDABLE bindableSpatialResolution)

public:
    explicit WeatherPosition(QObject *parent = nullptr);
    ~WeatherPosition() override;

private:
    QBindable<bool> bindableAvailable();
    QBindable<bool> bindableActive();
    QBindable<QGeoCoordinate> bindableCoordinates();
    QBindable<int> bindableSpatialResolution();

Q_SIGNALS:
    void availableChanged();
    void activeChanged();
    void coordinatesChanged();
    void spatialResolutionChanged();

private Q_SLOTS:
    void onPositionUpdated(const QGeoPositionInfo &info);
    void onErrorOccurred(QGeoPositionInfoSource::Error error);

private:
    QGeoPositionInfoSource *m_source = nullptr;

    Q_OBJECT_BINDABLE_PROPERTY_WITH_ARGS(WeatherPosition, bool, m_available, false, &WeatherPosition::availableChanged)
    Q_OBJECT_BINDABLE_PROPERTY_WITH_ARGS(WeatherPosition, bool, m_active, false, &WeatherPosition::activeChanged)
    Q_OBJECT_BINDABLE_PROPERTY_WITH_ARGS(WeatherPosition, QGeoCoordinate, m_coordinates, QGeoCoordinate{}, &WeatherPosition::coordinatesChanged)
    Q_OBJECT_BINDABLE_PROPERTY_WITH_ARGS(WeatherPosition, int, m_spatialResolution, 0, &WeatherPosition::spatialResolutionChanged)
};
