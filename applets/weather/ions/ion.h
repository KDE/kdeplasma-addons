/*
    SPDX-FileCopyrightText: 2007-2009 Shawn Starr <shawn.starr@rogers.com>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

#pragma once

#include <plasmaweatherion_export.h>

#include <QGeoCoordinate>
#include <QList>
#include <QPromise>
#include <QString>
#include <QThread>
#include <QtPlugin>

#include "locations.h"
#include "position.h"
#include "weather.h"

/*!
 * \class Ion
 *
 * \brief Interface for implementing weather providers
 *
 * The base class for weather providers. It is used to retrieve available locations
 * and weather data for those locations.
 *
 * Derived classes must implement the \c findLocations and \c fetchWeather methods
 * to retrieve locations and weather data, respectively.
 *
 * The derived class must be installed as a KPlugin to be loaded and used. Its
 * metadata must be provided through \c K_PLUGIN_CLASS_WITH_JSON and include the
 * following entries:
 * * \c Quality: the quality of the provider, as an integer. If not provided,
 *   the provider is considered to have low quality and may be skipped when
 *   searching for locations.
 * * \c SupportsCoordinates: whether the provider supports retrieving weather
 *   data using geographic coordinates. Defaults to \c false if not provided.
 * * \c SpatialResolution: the approximate spatial resolution of the provider's
 *   weather data, in meters. Used to avoid unnecessary weather requests when
 *   the device position changes by less than this distance. Defaults to the
 *   application-wide threshold if not provided.
 */
class PLASMAWEATHERION_EXPORT Ion : public QObject
{
    Q_OBJECT

public:
    enum ConditionIcons {
        ClearDay = 1,
        ClearWindyDay,
        FewCloudsDay,
        FewCloudsWindyDay,
        PartlyCloudyDay,
        PartlyCloudyWindyDay,
        Overcast,
        OvercastWindy,
        Rain,
        LightRain,
        Showers,
        ChanceShowersDay,
        Thunderstorm,
        Hail,
        Snow,
        LightSnow,
        Flurries,
        FewCloudsNight,
        FewCloudsWindyNight,
        ChanceShowersNight,
        PartlyCloudyNight,
        PartlyCloudyWindyNight,
        ClearNight,
        ClearWindyNight,
        Mist,
        Haze,
        FreezingRain,
        RainSnow,
        FreezingDrizzle,
        ChanceThunderstormDay,
        ChanceThunderstormNight,
        ChanceSnowDay,
        ChanceSnowNight,
        NotAvailable,
        Smoke,
    };

    enum WindDirections {
        N,
        NNE,
        NE,
        ENE,
        E,
        SSE,
        SE,
        ESE,
        S,
        NNW,
        NW,
        WNW,
        W,
        SSW,
        SW,
        WSW,
        VR,
    };

    /*!
     * Constructor for the ion
     * \a parent The parent object.
     */
    explicit Ion(QObject *parent = nullptr);
    /*!
     * Destructor for the ion
     */
    ~Ion() override;

public Q_SLOTS:
    /*!
     * Slot which is used to request locations.
     *
     * \a promise the promise which is used to return the locations
     * \a searchString search string to search for location
     */
    virtual void findLocations(std::shared_ptr<QPromise<std::shared_ptr<Locations>>> promise, const QString &searchString) = 0;

    /*!
     * Slot which is used to request weather
     *
     * \a promise the promise which is used to return the weather
     * \a placeInfo a specific string which is used to request a weather
     */
    virtual void fetchWeatherByPlaceInfo(std::shared_ptr<QPromise<std::shared_ptr<Weather>>> promise, const QString &placeInfo) = 0;

    /*!
     * Requests location matching the given geographic \a coordinates.
     *
     * \a promise The promise used to return the matching location.
     * \a coordinates The geographic coordinates to search near.
     */
    virtual void findPositionByCoordinates(std::shared_ptr<QPromise<std::shared_ptr<Position>>> promise, const QGeoCoordinate &coordinates);

    /*!
     * Slot which is used to request weather. Can be not implemented
     *
     * \a promise The promise used to return the weather.
     * \a latitude The latitude of the location.
     * \a longitude The longitude of the location.
     */
    virtual void fetchWeatherByCoordinates(std::shared_ptr<QPromise<std::shared_ptr<Weather>>> promise, const QGeoCoordinate &coordinates);

protected:
    /*!
     * Returns weather icon filename to display in applet.
     *
     * \a condition the current condition being reported.
     */
    QString getWeatherIcon(ConditionIcons condition) const;

    /*!
     * Returns weather icon filename to display in applet.
     *
     * \a conditionList a QList map pair of icons mapped to a enumeration of conditions.
     * \a condition the current condition being reported.
     */
    QString getWeatherIcon(const QMap<QString, ConditionIcons> &conditionList, const QString &condition) const;

    /*!
     * Returns wind icon element to display in applet.
     *
     * \a windDirList a QList map pair of wind directions mapped to a enumeration of directions.
     * \a windDirection the current wind direction.
     */
    QString getWindDirectionIcon(WindDirections windDirection) const;

    /*!
     * Returns wind icon element to display in applet.
     *
     * \a windDirList a QList map pair of wind directions mapped to a enumeration of directions.
     * \a windDirection the current wind direction.
     */
    QString getWindDirectionIcon(const QMap<QString, WindDirections> &windDirList, const QString &windDirection) const;

    /*!
     * Returns whether a location name \a text matches \a searchString,
     * ignoring case and non-alphanumeric characters.
     */
    bool matchesSearchString(const QString &location, const QString &searchString) const;

    static bool isNightTime(const QDateTime &dateTime, double latitude, double longitude);
};
