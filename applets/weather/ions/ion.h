/*
    SPDX-FileCopyrightText: 2007-2009 Shawn Starr <shawn.starr@rogers.com>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

#pragma once

#include <plasmaweatherion_export.h>

#include <QFuture>
#include <QList>
#include <QPromise>
#include <QString>
#include <QThread>
#include <QtPlugin>

#include "forecast.h"
#include "locations.h"

class QNetworkAccessManager;
class QNetworkRequest;

/*!
 * \class Ion
 *
 * \brief Interface to implement weather provider
 *
 * The main class to create a weather ion. The ion is a class that is used to request
 * locations and forecast on the locations. When inherit the main methods must be implemented:
 * \c findPlaces and \c fetchForecast to receive locations and forecasts respectively. The created
 * class must be installed as KPlugin to be properly loaded and used. Also, the plugin must have
 * metadata added through \c K_PLUGIN_CLASS_WITH_JSON with next additional values:
 * * Quality: the quality of the class, int.
 * Without metadata a class is considered low quality and can be skipped when searching for locations.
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
     * Constructs an ion.
     * \a providerUrl The URL used to check whether the provider is reachable.
     * \a parent The parent object.
     */
    explicit Ion(const QUrl &providerUrl, QObject *parent = nullptr);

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
    virtual void findPlaces(std::shared_ptr<QPromise<std::shared_ptr<Locations>>> promise, const QString &searchString) = 0;

    /*!
     * Slot which is used to request forecast
     *
     * \a promise the promise which is used to return the forecast
     * \a placeInfo a specific string which is used to request a forecast
     */
    virtual void fetchForecast(std::shared_ptr<QPromise<std::shared_ptr<Forecast>>> promise, const QString &placeInfo) = 0;

    /*!
     * Checks whether the provider is available. If the provider URL is empty,
     * always returns \c true.
     */
    virtual void checkProviderAvailability(std::shared_ptr<QPromise<bool>> promise);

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

private:
    QUrl m_providerUrl;

    std::unique_ptr<QNetworkAccessManager> m_manager;
};
