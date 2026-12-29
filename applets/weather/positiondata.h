/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <QGeoCoordinate>
#include <QObject>

#include "position.h"

/*!
 * \class PositionData
 *
 * \brief Manages geographic position data for a weather provider
 *
 * Used to manage coordinates, provide additional info about the position.
 * Created only by \c WeatherDataMonitor.
 */
class PositionData : public QObject
{
    Q_OBJECT

    friend class WeatherDataMonitor;
    friend class IonControl;

public:
    /*!
     * Return provider for which this PositionData is related.
     */
    QString provider() const;

    /*!
     * Return the coordinates of the Position info
     */
    QGeoCoordinate coordinates() const;

    /*!
     * Return the current geographic coordinates.
     */
    std::shared_ptr<Position> position() const;

    ~PositionData() override;

private:
    explicit PositionData(const QString &provider, const QGeoCoordinate &coordinates);

    /*!
     * Set the position. Used only by \c IonControl.
     */
    void setPosition(const std::shared_ptr<Position> &position);

Q_SIGNALS:

    /*!
     * Emitted when the PositionData is about to be removed.
     */
    void positionDataRemoved(const QString &provider, const QGeoCoordinate &coordinates);

private:
    QString m_provider;

    int m_quality = 0;

    QGeoCoordinate m_coordinates;

    std::shared_ptr<Position> m_position;
};
