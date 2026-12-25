/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <QAbstractItemModel>
#include <QLineSeries>
#include <QList>
#include <QPointF>
#include <QQmlEngine>

/*!
 * \class MonotoneSplineSeries
 * \qmltype MonotoneSplineSeries
 * \inherits LineSeries
 * \brief A monotone cubic spline series that prevents curve overshoot.
 *
 * Standard natural cubic splines (such as \l SplineSeries) enforce
 * second-derivative continuity globally, which causes the curve to bulge
 * past local extrema on flat plateaus or steep drops (for example, exceeding
 * 0%–100% bounds on probability charts).
 *
 * MonotoneSplineSeries subclasses \l QLineSeries and computes a piecewise
 * cubic Hermite spline using the Fritsch–Carlson monotone interpolation
 * algorithm:
 * \list 1
 *     \li Computes secant slopes between adjacent control points.
 *     \li Sets tangents to zero at local extrema and flat plateaus so the
 *         curve cannot wind up before a sudden change, averaging adjacent
 *         slopes elsewhere.
 *     \li Scales down tangent magnitudes where needed
 *         (\c{alpha^2 + beta^2 <= 9}) to guarantee strict monotonicity
 *         within every segment.
 *     \li Subdivides each segment into \l subdivisions linear steps,
 *         optionally blending the cubic curve with straight-line
 *         interpolation via \l tension (\c 0.0 for a smooth spline,
 *         \c 1.0 for linear segments).
 * \endlist
 *
 * Data is read horizontally from \l model (\l xSection row for X values,
 * \l ySection row for Y values). Unavailable points are bridged smoothly
 * while preserving column index alignment via \l rawPointAt() and
 * \l selectPoint().
 */
class MonotoneSplineSeries : public QLineSeries
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QAbstractItemModel *model READ model WRITE setModel NOTIFY modelChanged)
    Q_PROPERTY(int xSection READ xSection WRITE setXSection NOTIFY xSectionChanged)
    Q_PROPERTY(int ySection READ ySection WRITE setYSection NOTIFY ySectionChanged)
    Q_PROPERTY(int subdivisions READ subdivisions WRITE setSubdivisions NOTIFY subdivisionsChanged)

public:
    explicit MonotoneSplineSeries(QObject *parent = nullptr);

    QAbstractItemModel *model() const;
    void setModel(QAbstractItemModel *model);

    int xSection() const;
    void setXSection(int section);

    int ySection() const;
    void setYSection(int section);

    int subdivisions() const;
    void setSubdivisions(int subdivisions);

    Q_INVOKABLE QPointF rawPointAt(int index) const;
    Q_INVOKABLE int rawPointCount() const;
    Q_INVOKABLE bool selectPoint(int index);

Q_SIGNALS:
    void modelChanged();
    void xSectionChanged();
    void ySectionChanged();
    void subdivisionsChanged();
    void pointSelected(qreal x, qreal y);

private Q_SLOTS:
    void rebuildFromModel();

private:
    void interpolateAndReplace(const QList<QPointF> &pts);

    QAbstractItemModel *m_model = nullptr;
    int m_xSection = -1;
    int m_ySection = -1;
    int m_subdivisions = 12;
    QList<QPointF> m_rawPoints;
    QList<QPointF> m_validPoints;
};
