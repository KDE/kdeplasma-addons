/*
 * SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <QGeoCoordinate>
#include <QObject>
#include <QObjectBindableProperty>
#include <QVariant>

#include <qqmlintegration.h>

/*!
 * \class PositionControl
 *
 * \brief Exposes the current position to QML
 *
 * Provides a bindable \c position property that can be read and updated
 * from QML and C++. The property is stored as a QVariant and notifies
 * observers when its value changes.
 *
 * Also provides a convenience method for setting the position from
 * geographic coordinates.
 */
class PositionControl : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QVariant position READ position WRITE setPosition NOTIFY positionChanged BINDABLE bindablePosition)

public:
    explicit PositionControl(QObject *parent = nullptr);
    ~PositionControl() override = default;

    QVariant position() const;
    QBindable<QVariant> bindablePosition();

    Q_INVOKABLE void setPosition(const QVariant &position);
    void setCoordinate(const QGeoCoordinate &coordinate);

Q_SIGNALS:
    void positionChanged();

private:
    Q_OBJECT_BINDABLE_PROPERTY(PositionControl, QVariant, m_position, &PositionControl::positionChanged)
};
