/*
    SPDX-FileCopyrightText: 2025 tusooa <tusooa@kazv.moe>
    SPDX-License-Identifier: LGPL-2.0-or-later
*/

#pragma once
#include "ion.h"
#include "locations.h"
#include "weather.h"

#include <memory>

/**
 * open-meteo.com
 */
class Q_DECL_EXPORT OpenMeteoIon : public Ion
{
    Q_OBJECT

public:
    explicit OpenMeteoIon(QObject *parent = nullptr);
    ~OpenMeteoIon() override;

    void findLocations(std::shared_ptr<QPromise<std::shared_ptr<Locations>>> promise, const QString &searchString) override;

    void fetchWeatherByPlaceInfo(std::shared_ptr<QPromise<std::shared_ptr<Weather>>> promise, const QString &placeInfo) override;

    void fetchWeatherByCoordinates(std::shared_ptr<QPromise<std::shared_ptr<Weather>>> promise, const QGeoCoordinate &coordinates) override;

private:
    void fetchWeatherInternal(std::shared_ptr<QPromise<std::shared_ptr<Weather>>> promise, const QGeoCoordinate &coordinates, const QString &stationPlace);

    void resolveStationAndFinish(std::shared_ptr<QPromise<std::shared_ptr<Weather>>> promise,
                                 std::shared_ptr<Weather> data,
                                 const QGeoCoordinate &coordinates,
                                 const QString &stationPlace);

    struct Private;
    std::unique_ptr<Private> d;
};
