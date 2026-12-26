# SPDX-FileCopyrightText: 2025 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
# SPDX-License-Identifier: BSD-3-Clause

qt_add_library(plasmaweatherdata SHARED ${weatherdata_SRCS})

ecm_add_qml_module(plasmaweatherdata
    URI "org.kde.plasma.weatherdata"
    VERSION 1.0
    GENERATE_PLUGIN_SOURCE
)

target_sources(plasmaweatherdata PRIVATE
    currentday.h
    currentday.cpp
    lastday.h
    lastday.cpp
    lastobservation.h
    lastobservation.cpp
    metadata.h
    metadata.cpp
    hourlyforecasts.h
    hourlyforecasts.cpp
    dayforecasts.h
    dayforecasts.cpp
    station.h
    station.cpp
    warnings.h
    warnings.cpp
    weather.h
    weather.cpp
    locations.h
    locations.cpp
    position.h
    position.cpp
)

generate_export_header(plasmaweatherdata)

target_link_libraries(plasmaweatherdata PRIVATE
    Qt::Core
    KF6::I18n
    KF6::UnitConversion
    Qt::Qml
    Qt::Positioning
)

set_target_properties(plasmaweatherdata PROPERTIES
    VERSION     ${PROJECT_VERSION}
    SOVERSION   ${PROJECT_VERSION_MAJOR}
    EXPORT_NAME Weather::Data
)

ecm_finalize_qml_module(plasmaweatherdata DESTINATION ${KDE_INSTALL_QMLDIR})

install(TARGETS plasmaweatherdata ${KDE_INSTALL_TARGETS_DEFAULT_ARGS})
install(TARGETS plasmaweatherdata EXPORT plasmaweatherTargets DESTINATION ${KDE_INSTALL_LIBDIR} INCLUDES DESTINATION include/plasma/weather)
install(FILES
        currentday.h
        lastday.h
        lastobservation.h
        metadata.h
        dayforecasts.h
        hourlyforecasts.h
        station.h
        warnings.h
        weather.h
        locations.h
        ${CMAKE_CURRENT_BINARY_DIR}/plasmaweatherdata_export.h
    DESTINATION ${KDE_INSTALL_INCLUDEDIR}/plasma/weather
    COMPONENT Devel
)
