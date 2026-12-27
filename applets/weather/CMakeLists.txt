# SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
# SPDX-License-Identifier: BSD-3-Clause

add_definitions(-DTRANSLATION_DOMAIN=\"plasma_applet_org.kde.plasma.weather\")

add_subdirectory(weatherdata)
add_subdirectory(ions)

write_basic_package_version_file(${CMAKE_CURRENT_BINARY_DIR}/PlasmaWeatherConfigVersion.cmake
    VERSION "${PROJECT_VERSION}"
    COMPATIBILITY SameMajorVersion
)

set(CMAKECONFIG_INSTALL_DIR ${KDE_INSTALL_CMAKEPACKAGEDIR}/PlasmaWeather)
configure_package_config_file(PlasmaWeather.cmake.in
        "${CMAKE_CURRENT_BINARY_DIR}/PlasmaWeatherConfig.cmake"
    INSTALL_DESTINATION ${CMAKECONFIG_INSTALL_DIR}
)

install(FILES
        ${CMAKE_CURRENT_BINARY_DIR}/PlasmaWeatherConfig.cmake
        ${CMAKE_CURRENT_BINARY_DIR}/PlasmaWeatherConfigVersion.cmake
    DESTINATION ${CMAKECONFIG_INSTALL_DIR}
    COMPONENT Devel
)

install(EXPORT plasmaweatherTargets
    NAMESPACE Plasma::
    DESTINATION ${CMAKECONFIG_INSTALL_DIR}
    FILE PlasmaWeatherTargets.cmake
    COMPONENT Devel
)

plasma_add_applet(org.kde.plasma.weather
    QML_SOURCES
        qml/CompactRepresentation.qml
        qml/HourlyForecastGraph.qml
        qml/DayForecastCards.qml
        qml/FullRepresentation.qml
        qml/IconAndTextItem.qml
        qml/main.qml
        qml/WeatherPage.qml
        qml/WarningsPage.qml
        qml/HourlyGraphPage.qml
        qml/FullView.qml
        qml/CompactView.qml
        qml/LocationHeader.qml
        qml/TopPanel.qml
        qml/config/ConfigAppearance.qml
        qml/config/ConfigUnits.qml
        qml/config/ConfigWeatherStation.qml
        qml/config/config.qml
        qml/current/DetailsView.qml
        qml/current/SummaryView.qml
        qml/cards/ForecastDelegate.qml
        qml/graph/ForecastGraph.qml
        qml/graph/ForecastGraphLine.qml
        qml/graph/ForecastGraphLabels.qml
        qml/graph/ForecastGraphLegend.qml
        qml/graph/ForecastGraphGrid.qml
        qml/graph/ForecastGraphSeries.qml
        qml/graph/ForecastEmptyPlaceholder.qml
    CPP_SOURCES
        util.cpp
        abstractunitlistmodel.cpp
        locationscontrol.cpp
        weathercontrol.cpp
        providercontrol.cpp
        weatherdatamonitor_p.cpp
        abstractunitlistmodel.cpp
        ioncontrol_p.cpp
        weatherdata.cpp
        locationsdata.cpp
        weatherposition.cpp
        types.h
        monotonesplineseries.cpp
    RESOURCES
        main.xml
    GENERATE_APPLET_CLASS
    QML_ARGS
        NO_LINT # https://qt-project.atlassian.net/browse/QTBUG-145572
)

ecm_qt_declare_logging_category(org.kde.plasma.weather
    HEADER weathercontroller_debug.h
    IDENTIFIER WEATHER::CONTROLLER
    CATEGORY_NAME org.kde.applets.weather.controller
    DEFAULT_SEVERITY Info
    DESCRIPTION "Weather controller"
    EXPORT PLASMAWORKSPACE
)

target_link_libraries(org.kde.plasma.weather PRIVATE
    KF6::UnitConversion
    KF6::I18n
    Qt::Core
    Qt::DBus
    Qt::Qml
    Qt::Network
    Qt::Positioning
    Qt::Gui
    Qt::Graphs
    KF6::KIOCore
    plasmaweatherion
    plasmaweatherdata
)
