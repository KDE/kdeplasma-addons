set_source_files_properties(ContextMenu.qml
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

plasma_add_applet(org.kde.plasma.quicklaunch
    QML_SOURCES
        ConfigGeneral.qml
        ContextMenu.qml
        config.qml
        IconItem.qml
        main.qml
        Popup.qml
        QuickLaunchDropArea.qml
        layout.js
    CPP_SOURCES
        quicklaunch_p.cpp
    RESOURCES
        main.xml
    GENERATE_APPLET_CLASS
)

target_link_libraries(org.kde.plasma.quicklaunch PRIVATE KF6::KIOWidgets KF6::JobWidgets)
