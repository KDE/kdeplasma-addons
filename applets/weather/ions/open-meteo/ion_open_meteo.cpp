/*
    SPDX-FileCopyrightText: 2025 tusooa <tusooa@kazv.moe>
    SPDX-License-Identifier: LGPL-2.0-or-later
*/

#include "ion_open_meteo.h"

#include "ion_open_meteodebug.h"

#include <KIO/StoredTransferJob>
#include <KLocalizedString>
#include <KPluginFactory>
#include <KUnitConversion/Value>

#include <QDate>
#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocale>
#include <QTimeZone>
#include <QUrl>
#include <QUrlQuery>

#include <optional>

using namespace Qt::StringLiterals;

static const QString SEARCH_ENDPOINT = u"https://geocoding-api.open-meteo.com/v1/search"_s;
static const QString WEATHER_ENDPOINT = u"https://api.open-meteo.com/v1/forecast"_s;
static const QString CREDIT_URL = u"https://open-meteo.com"_s;
static const QString GEONAMES_NEARBY_ENDPOINT = u"https://api.geonames.org/findNearbyJSON"_s;
static const QString GEONAMES_USERNAME = QString(); // TODO: fill in GeoNames username

static const QUrlQuery WEATHER_QUERY{
    {u"hourly"_s, u"weather_code,temperature_2m,precipitation_probability"_s},
    {u"daily"_s, u"weather_code,temperature_2m_max,temperature_2m_min,wind_direction_10m_dominant,precipitation_probability_mean"_s},
    {u"current"_s,
     u"temperature_2m,weather_code,wind_speed_10m,wind_direction_10m,relative_humidity_2m,apparent_temperature,is_day,wind_speed_10m,wind_direction_10m,wind_gusts_10m,surface_pressure,relative_humidity_2m"_s},
    {u"timezone"_s, u"auto"_s},
    {u"timeformat"_s, u"unixtime"_s}};
static const QStringList ADMIN_AREA_KEYS{
    u"name"_s,
    u"admin4"_s,
    u"admin3"_s,
    u"admin2"_s,
    u"admin1"_s,
    u"country"_s,
};
static const QString PLACE_NAME_JOINER = u", "_s;
// taken from ion_noaa
static const QStringList WIND_DIRECTION_STRS{
    u"N"_s,
    u"NNE"_s,
    u"NE"_s,
    u"ENE"_s,
    u"E"_s,
    u"SSE"_s,
    u"SE"_s,
    u"S"_s,
    u"SSW"_s,
    u"SW"_s,
    u"WSW"_s,
    u"W"_s,
    u"WNW"_s,
    u"NW"_s,
    u"NNW"_s,
};

// https://www.geonames.org/export/web-services.html
static QUrl getGeoNamesNearbyUrl(const QGeoCoordinate &coordinates)
{
    QUrl url(GEONAMES_NEARBY_ENDPOINT);
    QUrlQuery urlQuery{
        {u"lat"_s, QString::number(coordinates.latitude(), 'g', 8)},
        {u"lng"_s, QString::number(coordinates.longitude(), 'g', 8)},
        {u"featureClass"_s, u"P"_s},
        {u"radius"_s, u"25"_s},
        {u"maxRows"_s, u"1"_s},
        {u"username"_s, GEONAMES_USERNAME},
    };
    url.setQuery(urlQuery);
    return url;
}

static QString formatCoordinateFallback(const QGeoCoordinate &coordinates)
{
    return u"%1, %2"_s.arg(coordinates.latitude(), 0, 'f', 3).arg(coordinates.longitude(), 0, 'f', 3);
}

// https://open-meteo.com/en/docs/geocoding-api
static QUrl searchPlacesUrl(const QString &placeQuery)
{
    QUrl url(SEARCH_ENDPOINT);
    QUrlQuery urlQuery{
        {u"name"_s, placeQuery},
    };
    url.setQuery(urlQuery);
    return url;
}

// https://open-meteo.com/en/docs
static QUrl getWeatherUrl(const QString &latitude, const QString &longitude)
{
    QUrl url(WEATHER_ENDPOINT);
    QUrlQuery urlQuery = WEATHER_QUERY;
    urlQuery.addQueryItem(u"latitude"_s, latitude);
    urlQuery.addQueryItem(u"longitude"_s, longitude);
    url.setQuery(urlQuery);
    return url;
}

static std::optional<QJsonObject> validateJob(KJob *job)
{
    auto jobCast = qobject_cast<KIO::StoredTransferJob *>(job);
    if (!jobCast) {
        return std::nullopt;
    }
    if (jobCast->error()) {
        return std::nullopt;
    }
    auto jd = QJsonDocument::fromJson(jobCast->data());
    if (!jd.isObject()) {
        return std::nullopt;
    }
    return jd.object();
}

// This is only displayed in the place search list. It is needed because
// multiple places across the world can share the same name, and we need
// to differentiate between them.
static QString formatPlaceName(const QJsonObject &place)
{
    QStringList names;

    for (const auto &k : ADMIN_AREA_KEYS) {
        auto adminAreaName = place[k].toString();
        if (!adminAreaName.isEmpty()) {
            names.append(adminAreaName);
        }
    }

    return names.join(PLACE_NAME_JOINER);
}

/// Returns the name to be displayed as the title of the applet.
/// Currently, this just returns the name of the smallest area.
/// Since this is what we get directly from the Open-Meteo API,
/// it is supposed to only include natural language.
static QString titleNameFromFormattedPlaceName(const QString &formatted)
{
    return formatted.split(PLACE_NAME_JOINER).first();
}

// https://en.wikipedia.org/wiki/Wind_direction
// open-meteo returns the direction in degrees, but
// weather applet expects a string direction
static QString windDirectionToStr(double dir)
{
    auto index = qRound(dir / 22.5) % 16;
    return WIND_DIRECTION_STRS[index];
}

QDateTime parseTimestamp(const qint64 &unixTimestamp, const QTimeZone &timezone)
{
    // 1. Instantiate QDateTime directly from the Unix epoch seconds in UTC
    QDateTime utcDateTime = QDateTime::fromMSecsSinceEpoch(unixTimestamp * 1000, QTimeZone::UTC);

    // 2. Convert the UTC time to the DST-aware target local timezone
    return utcDateTime.toTimeZone(timezone);
}

template<class T>
static void resolvePromise(QPromise<std::decay_t<T>> &promise, T &&result)
{
    promise.addResult(std::forward<T>(result));
    promise.finish();
}

template<class T>
static void cancelPromise(QPromise<std::decay_t<T>> &promise)
{
    promise.cancel();
}

struct OpenMeteoIon::Private {
    QHash<int, QString> weatherCodeToStrMapCommon;
    QHash<int, QString> weatherCodeToStrMapDay;
    QHash<int, QString> weatherCodeToStrMapNight;
    QHash<int, ConditionIcons> weatherCodeToIconMapCommon{
        {3, Overcast},
        {30, Overcast},
        {4, Haze},
        {40, Haze},
        {45, Haze},
        {48, Haze},
        {49, Haze},
        {5, Mist},
        {50, Mist},
        {51, Mist},
        {53, Mist},
        {55, Mist},
        {56, FreezingDrizzle},
        {57, FreezingDrizzle},
        {6, Rain},
        {60, LightRain},
        {61, LightRain},
        {63, Rain},
        {65, Rain},
        {66, FreezingRain},
        {67, FreezingRain},
        {68, RainSnow},
        {69, RainSnow},
        {7, Snow},
        {70, LightSnow},
        {71, LightSnow},
        {73, Snow},
        {75, Flurries},
        {8, Showers},
        {81, Showers},
        {82, Showers},
        {83, RainSnow},
        {84, RainSnow},
        {85, Snow},
        {86, Snow},
        {9, Thunderstorm},
        {90, Thunderstorm},
        {96, Thunderstorm},
        {999, NotAvailable},
    };
    QHash<int, ConditionIcons> weatherCodeToIconMapDay{
        {0, ClearDay},
        {1, FewCloudsDay},
        {10, FewCloudsDay},
        {2, PartlyCloudyDay},
        {20, PartlyCloudyDay},
        {80, ChanceShowersDay},
        {95, ChanceThunderstormDay},
    };
    QHash<int, ConditionIcons> weatherCodeToIconMapNight{
        {0, ClearNight},
        {1, FewCloudsNight},
        {10, FewCloudsNight},
        {2, PartlyCloudyNight},
        {20, PartlyCloudyNight},
        {80, ChanceShowersNight},
        {95, ChanceThunderstormNight},
    };

    Private()
        : weatherCodeToStrMapCommon{
              {1, i18nc("weather condition", "few clouds")},
              {10, i18nc("weather condition", "few clouds")},
              {2, i18nc("weather condition", "cloudy")},
              {20, i18nc("weather condition", "cloudy")},
              {3, i18nc("weather condition", "overcast")},
              {30, i18nc("weather condition", "overcast")},
              {4, i18nc("weather condition", "haze")},
              {40, i18nc("weather condition", "haze")},
              {45, i18nc("weather condition", "haze")},
              {48, i18nc("weather condition", "fog with icing")},
              {49, i18nc("weather condition", "fog with icing")},
              {5, i18nc("weather condition", "drizzle")},
              {50, i18nc("weather condition", "drizzle")},
              {51, i18nc("weather condition", "light drizzle")},
              {53, i18nc("weather condition", "drizzle")},
              {55, i18nc("weather condition", "heavy drizzle")},
              {56, i18nc("weather condition", "freezing drizzle")},
              {57, i18nc("weather condition", "heavy freezing drizzle")},
              {6, i18nc("weather condition", "rain")},
              {60, i18nc("weather condition", "light rain")},
              {61, i18nc("weather condition", "light rain")},
              {63, i18nc("weather condition", "moderate rain")},
              {65, i18nc("weather condition", "heavy rain")},
              {66, i18nc("weather condition", "light freezing rain")},
              {67, i18nc("weather condition", "freezing rain")},
              {68, i18nc("weather condition", "light rain snow")},
              {69, i18nc("weather condition", "heavy rain snow")},
              {7, i18nc("weather condition", "snow")},
              {70, i18nc("weather condition", "light snow")},
              {71, i18nc("weather condition", "light snow")},
              {73, i18nc("weather condition", "moderate snow")},
              {75, i18nc("weather condition", "heavy snow")},
              {8, i18nc("weather condition", "showers")},
              {80, i18nc("weather condition", "light showers")},
              {81, i18nc("weather condition", "showers")},
              {82, i18nc("weather condition", "heavy showers")},
              {83, i18nc("weather condition", "light snow rain showers")},
              {84, i18nc("weather condition", "heavy snow rain showers")},
              {85, i18nc("weather condition", "light snow showers")},
              {86, i18nc("weather condition", "snow showers")},
              {9, i18nc("weather condition", "thunderstorm")},
              {90, i18nc("weather condition", "thunderstorm")},
              {95, i18nc("weather condition", "light thunderstorm")},
              {96, i18nc("weather condition", "heavy thunderstorm")},
              {999, i18nc("weather condition", "n/a")},
          }
          , weatherCodeToStrMapDay{
        {0, i18nc("weather condition", "sunny")},
    }
          , weatherCodeToStrMapNight{
        {0, i18nc("weather condition", "clear sky")},
    }
    {
        weatherCodeToStrMapDay.insert(weatherCodeToStrMapCommon);
        weatherCodeToStrMapNight.insert(weatherCodeToStrMapCommon);
        weatherCodeToIconMapDay.insert(weatherCodeToIconMapCommon);
        weatherCodeToIconMapNight.insert(weatherCodeToIconMapCommon);
    }

    QString weatherCodeToStr(int code, bool isDay) const
    {
        if (isDay) {
            return weatherCodeToStrMapDay.contains(code) ? weatherCodeToStrMapDay[code] : i18nc("weather condition", "n/a");
        } else {
            return weatherCodeToStrMapNight.contains(code) ? weatherCodeToStrMapNight[code] : i18nc("weather condition", "n/a");
        }
    }

    ConditionIcons weatherCodeToIconCode(int code, bool isDay) const
    {
        if (isDay) {
            return weatherCodeToIconMapDay.contains(code) ? weatherCodeToIconMapDay[code] : NotAvailable;
        } else {
            return weatherCodeToIconMapNight.contains(code) ? weatherCodeToIconMapNight[code] : NotAvailable;
        }
    }
};

OpenMeteoIon::OpenMeteoIon(QObject *parent)
    : Ion(parent)
    , d(std::make_unique<Private>())
{
    qCDebug(IONENGINE_OPEN_METEO) << "loaded OpenMeteo";
}

OpenMeteoIon::~OpenMeteoIon() = default;

void OpenMeteoIon::findLocations(std::shared_ptr<QPromise<std::shared_ptr<Locations>>> promise, const QString &query)
{
    promise->start();
    auto job = KIO::storedGet(searchPlacesUrl(query), KIO::Reload, KIO::HideProgressInfo);
    connect(
        job,
        &KJob::result,
        this,
        [job, promise, query]() {
            auto res = validateJob(job);
            const auto locations = std::make_shared<Locations>();
            if (!res.has_value()) {
                resolvePromise(*promise, locations);
                return;
            }
            qCDebug(IONENGINE_OPEN_METEO) << "validated" << res.value();
            const QJsonArray places = std::move(res).value()[u"results"_s].toArray();

            for (const auto &place : places) {
                const QJsonObject o = place.toObject();
                const double latitude = o[u"latitude"_s].toDouble();
                const double longitude = o[u"longitude"_s].toDouble();
                const QString name = formatPlaceName(o);
                Location location;
                location.setDisplayName(name);
                location.setStation(name);
                location.setCoordinates(QPointF(latitude, longitude));
                location.setPlaceInfo(u"%1||%2||%3"_s.arg(name).arg(latitude).arg(longitude));
                locations->addLocation(location);
            }
            resolvePromise(*promise, locations);
        },
        Qt::SingleShotConnection);
}

void OpenMeteoIon::fetchWeatherByPlaceInfo(std::shared_ptr<QPromise<std::shared_ptr<Weather>>> promise, const QString &placeInfo)
{
    const auto coords = placeInfo.split(u"||"_s);
    if (coords.size() != 3) {
        promise->start();
        promise->finish();
        return;
    }

    bool latOk = false;
    bool lonOk = false;
    const double lat = coords[1].toDouble(&latOk);
    const double lon = coords[2].toDouble(&lonOk);
    if (!latOk || !lonOk) {
        promise->start();
        promise->finish();
        return;
    }

    fetchWeatherInternal(promise, QGeoCoordinate(lat, lon), titleNameFromFormattedPlaceName(coords[0]));
}

void OpenMeteoIon::fetchWeatherByCoordinates(std::shared_ptr<QPromise<std::shared_ptr<Weather>>> promise, const QGeoCoordinate &coordinates)
{
    fetchWeatherInternal(promise, coordinates, {});
}

void OpenMeteoIon::fetchWeatherInternal(std::shared_ptr<QPromise<std::shared_ptr<Weather>>> promise,
                                        const QGeoCoordinate &coordinates,
                                        const QString &stationPlace)
{
    qDebug() << "COORDINATES: " << coordinates;
    promise->start();
    if (!coordinates.isValid()) {
        promise->finish();
        return;
    }

    const QString latStr = QString::number(coordinates.latitude(), 'g', 8);
    const QString lonStr = QString::number(coordinates.longitude(), 'g', 8);
    auto url = getWeatherUrl(latStr, lonStr);
    if (url.isEmpty()) {
        promise->finish();
        return;
    }
    auto job = KIO::storedGet(url, KIO::Reload, KIO::HideProgressInfo);
    qCDebug(IONENGINE_OPEN_METEO) << "get weather for" << url;
    connect(
        job,
        &KJob::result,
        this,
        [job, promise, coordinates, stationPlace, this]() {
            const auto locale = QLocale::system();
            auto res = validateJob(job);
            if (!res.has_value()) {
                promise->finish();
                return;
            }

            const auto data = std::make_shared<Weather>();
            qCDebug(IONENGINE_OPEN_METEO) << "validated" << res.value();
            const QJsonObject j = std::move(res).value();
            const QJsonObject current = j[u"current"_s].toObject();
            const auto timezone = QTimeZone(j[u"timezone"_s].toString().toLocal8Bit());
            auto time = parseTimestamp(current[u"time"_s].toInteger(), timezone);
            const int curWeatherCode = current[u"weather_code"_s].toInt();
            const int currentIsDay = !!current[u"is_day"_s].toInt();
            MetaData metaData;
            metaData.setTemperatureUnit(KUnitConversion::Celsius);
            metaData.setWindSpeedUnit(KUnitConversion::KilometerPerHour);
            metaData.setPressureUnit(KUnitConversion::Hectopascal);
            metaData.setHumidityUnit(KUnitConversion::Percent);
            metaData.setCredit(i18nc("weather credit", "Weather data by Open-Meteo"));
            metaData.setCreditURL(CREDIT_URL);
            data->setMetadata(metaData);
            LastObservation lastObservation;
            lastObservation.setCurrentConditions(d->weatherCodeToStr(curWeatherCode, currentIsDay));
            lastObservation.setConditionIcon(getWeatherIcon(d->weatherCodeToIconCode(curWeatherCode, currentIsDay)));
            lastObservation.setTemperature(current[u"temperature_2m"_s].toDouble());
            lastObservation.setObservationTimestamp(time);
            lastObservation.setWindchill(current[u"apparent_temperature"_s].toDouble());
            lastObservation.setWindSpeed(current[u"wind_speed_10m"_s].toDouble());
            lastObservation.setWindGust(current[u"wind_gusts_10m"_s].toDouble());
            lastObservation.setWindDirection(windDirectionToStr(current[u"wind_direction"_s].toDouble()));
            lastObservation.setPressure(current[u"surface_pressure"_s].toDouble());
            lastObservation.setHumidity(current[u"relative_humidity_2m"_s].toDouble());
            data->setLastObservation(lastObservation);

            const auto hourlyForecasts = std::make_shared<HourlyForecasts>();

            const QJsonObject hourlyObject = j[u"hourly"_s].toObject();
            const qsizetype numHours = hourlyObject[u"time"_s].toArray().size();
            for (qsizetype hour = 0; hour < numHours; ++hour) {
                auto forecastDate = parseTimestamp(hourlyObject[u"time"_s].toArray()[hour].toInteger(), timezone);
                HourlyForecast hourlyForecast(forecastDate);
                const bool isDay = true;
                const int weatherCode = hourlyObject[u"weather_code"_s].toArray()[hour].toInt();
                hourlyForecast.setConditionIcon(getWeatherIcon(d->weatherCodeToIconCode(weatherCode, isDay)));
                hourlyForecast.setCondition(d->weatherCodeToStr(weatherCode, isDay));
                hourlyForecast.setTemperature(hourlyObject[u"temperature_2m"_s].toArray()[hour].toDouble());
                hourlyForecast.setConditionProbability(hourlyObject[u"precipitation_probability"_s].toArray()[hour].toDouble());
                hourlyForecasts->addHour(hourlyForecast);
            }
            data->setHourlyForecasts(hourlyForecasts);

            const auto dayForecasts = std::make_shared<DayForecasts>();

            const QJsonObject dailyForecast = j[u"daily"_s].toObject();
            const qsizetype numDays = dailyForecast[u"time"_s].toArray().size();
            for (qsizetype day = 0; day < numDays; ++day) {
                auto forecastDate = parseTimestamp(dailyForecast[u"time"_s].toArray()[day].toInteger(), timezone);
                DayForecast dayForecast(forecastDate);
                const bool isDay = true;
                const int weatherCode = dailyForecast[u"weather_code"_s].toArray()[day].toInt();
                dayForecast.setConditionIcon(getWeatherIcon(d->weatherCodeToIconCode(weatherCode, isDay)));
                dayForecast.setCondition(d->weatherCodeToStr(weatherCode, isDay));
                dayForecast.setHighTemp(dailyForecast[u"temperature_2m_max"_s].toArray()[day].toDouble());
                dayForecast.setLowTemp(dailyForecast[u"temperature_2m_min"_s].toArray()[day].toDouble());
                dayForecast.setConditionProbability(dailyForecast[u"precipitation_probability_mean"_s].toArray()[day].toDouble());
                dayForecasts->addDay(dayForecast);
            }
            data->setDayForecasts(dayForecasts);

            resolveStationAndFinish(promise, data, coordinates, stationPlace);
        },
        Qt::SingleShotConnection);
}

void OpenMeteoIon::resolveStationAndFinish(std::shared_ptr<QPromise<std::shared_ptr<Weather>>> promise,
                                           std::shared_ptr<Weather> data,
                                           const QGeoCoordinate &coordinates,
                                           const QString &stationPlace)
{
    Station station;
    station.setCoordinates(coordinates.latitude(), coordinates.longitude());

    if (!stationPlace.isEmpty()) {
        station.setPlace(stationPlace);
        data->setStation(station);
        resolvePromise(*promise, data);
        return;
    }

    const QString fallbackName = formatCoordinateFallback(coordinates);
    if (GEONAMES_USERNAME.isEmpty()) {
        station.setPlace(fallbackName);
        data->setStation(station);
        resolvePromise(*promise, data);
        return;
    }

    auto *geoJob = KIO::storedGet(getGeoNamesNearbyUrl(coordinates), KIO::Reload, KIO::HideProgressInfo); //
    qCDebug(IONENGINE_OPEN_METEO) << "reverse geocode station via GeoNames findNearbyJSON for" << coordinates;
    connect(
        geoJob,
        &KJob::result,
        this,
        [geoJob, promise, data, coordinates, station, fallbackName]() mutable {
            if (auto geoRes = validateJob(geoJob); geoRes.has_value()) {
                const QJsonArray places = geoRes->value(u"geonames"_s).toArray();
                if (!places.isEmpty()) {
                    const QString name = places.first().toObject().value(u"name"_s).toString();
                    if (!name.isEmpty()) {
                        station.setPlace(name);
                    } else {
                        station.setPlace(fallbackName);
                    }
                    data->setStation(station);
                }
            }
            resolvePromise(*promise, data);
        },
        Qt::SingleShotConnection);
}

K_PLUGIN_CLASS_WITH_JSON(OpenMeteoIon, "metadata.json")

#include "ion_open_meteo.moc"
