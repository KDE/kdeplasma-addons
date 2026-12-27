/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriuchuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <QAbstractListModel>
#include <QObjectBindableProperty>

#include <qqmlintegration.h>

class WeatherDataMonitor;

/*!
 * \class ProviderModel
 *
 * \brief Provides a model of available weather providers.
 *
 * A list model that exposes available weather providers and their metadata
 * to QML. It can list all available providers or restrict the model to
 * providers that support retrieving weather data using geographic coordinates.
 */
class ProviderControl : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool hasProviders READ hasProviders CONSTANT)
    Q_PROPERTY(int count READ default NOTIFY countChanged BINDABLE bindableCount)

public:
    enum ProviderRoles {
        Name = Qt::UserRole + 1,
        DisplayName,
        Quality,
        SupportsCoordinates,
        SpatialResolution,
    };
    Q_ENUM(ProviderRoles)

    explicit ProviderControl(QObject *parent = nullptr);

    ~ProviderControl() override;

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    /*!
     * Returns the approximate spatial resolution of the provider's weather data,
     * in meters.
     *
     * \a providerName The internal name identifying the provider.
     */
    Q_INVOKABLE int spatialResolution(const QString &providerName) const;

    /*!
     * Returns whether the provider supports retrieving weather data using
     * geographic coordinates.
     *
     * \a providerName The internal name identifying the provider.
     */
    Q_INVOKABLE bool supportsCoordinates(const QString &providerName) const;

    /*!
     * Returns the quality of the provider. A higher value indicates
     * a higher provider quality.
     *
     * \a providerName The internal name identifying the provider.
     */
    Q_INVOKABLE int providerQuality(const QString &providerName) const;

    /*!
     * Returns the display name of the provider.
     *
     * \a providerName The internal name identifying the provider.
     */
    Q_INVOKABLE QString providerDisplayName(const QString &providerName) const;

    /*!
     * Populates the model with all available weather providers.
     */
    Q_INVOKABLE void loadAvailableProviders();

    /*!
     * Populates the model with weather providers that support retrieving
     * weather data using geographic coordinates.
     */
    Q_INVOKABLE void loadCoordinateProviders();

private:
    bool hasProviders() const;

    void loadProviders(bool coordinateOnly);

    QBindable<int> bindableCount();

Q_SIGNALS:
    void countChanged();

private:
    struct Provider {
        QString name;
        QString displayName;
        int quality = 0;
        bool supportsCoordinates = false;
        int spatialResolution = 0;
    };

    QList<Provider> m_providers;

    std::shared_ptr<WeatherDataMonitor> m_weatherDataMonitor;

    Q_OBJECT_BINDABLE_PROPERTY_WITH_ARGS(ProviderControl, int, m_count, 0, &ProviderControl::countChanged)
};
