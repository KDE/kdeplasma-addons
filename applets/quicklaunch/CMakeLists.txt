set_source_files_properties(qml/ContextMenu.qml
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

plasma_add_applet(org.kde.plasma.quicklaunch
    QML_SOURCES
        qml/ConfigGeneral.qml
        qml/ContextMenu.qml
        qml/config.qml
        qml/IconItem.qml
        qml/main.qml
        qml/Popup.qml
        qml/QuickLaunchDropArea.qml
        qml/code/layout.js
    CPP_SOURCES
        quicklaunch_p.cpp
    RESOURCES
        main.xml
    GENERATE_APPLET_CLASS
)

target_link_libraries(org.kde.plasma.quicklaunch PRIVATE KF6::KIOWidgets KF6::JobWidgets)
