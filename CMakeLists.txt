cmake_minimum_required(VERSION 3.25)
project(nyshale-videos VERSION 0.2.2 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
include(GNUInstallDirs)

# Nyshale Videos: an IINA-inspired video player built on the Wild OS Videos
# libmpv engine. Qt Quick draws the interface; libmpv/FFmpeg decode and render
# the picture into the scene through mpv's OpenGL render API.

find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui Widgets DBus OpenGL Qml Quick QuickControls2)
find_package(PkgConfig REQUIRED)
pkg_check_modules(MPV REQUIRED IMPORTED_TARGET mpv>=2.0)
find_package(ZLIB REQUIRED)

qt_standard_project_setup(REQUIRES 6.8)

set(NYSHALE_VIDEOS_SOURCES
    src/paths.h
    src/prefs.h src/prefs.cpp
    src/positions.cpp src/positions.h
    src/thumbnails.cpp src/thumbnails.h
    src/library.cpp src/library.h
    src/player.cpp src/player.h
    src/videooutput.cpp src/videooutput.h
    src/inhibitor.cpp src/inhibitor.h
    src/mpris.cpp src/mpris.h
    src/videosapp.cpp src/videosapp.h
)

qt_add_executable(nyshale-videos src/main.cpp)
target_compile_definitions(nyshale-videos PRIVATE NYSHALE_VIDEOS_VERSION="${PROJECT_VERSION}" QT_NO_KEYWORDS)

file(GLOB QML_SOURCES RELATIVE ${CMAKE_CURRENT_SOURCE_DIR} qml/*.qml)
set(QML_SINGLETONS qml/Theme.qml qml/Ui.qml)
set_source_files_properties(${QML_SINGLETONS} PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
foreach(file ${QML_SOURCES})
    get_filename_component(name ${file} NAME)
    set_source_files_properties(${file} PROPERTIES QT_RESOURCE_ALIAS ${name})
endforeach()

qt_add_qml_module(nyshale-videos
    URI Nyshale.Videos
    VERSION 1.0
    QML_FILES ${QML_SOURCES}
    RESOURCES data/nyshale-videos.svg data/nyshale-logo.png
    SOURCES ${NYSHALE_VIDEOS_SOURCES}
)

target_include_directories(nyshale-videos PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/src)
target_link_libraries(nyshale-videos PRIVATE
    Qt6::Core Qt6::Gui Qt6::Widgets Qt6::DBus Qt6::OpenGL Qt6::Qml Qt6::Quick Qt6::QuickControls2
    PkgConfig::MPV ZLIB::ZLIB
)

install(TARGETS nyshale-videos RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES data/org.nyshale.videos.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
install(FILES data/org.nyshale.videos.metainfo.xml DESTINATION ${CMAKE_INSTALL_DATADIR}/metainfo)
install(FILES data/nyshale-videos.svg DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/scalable/apps)
install(FILES data/nyshale-videos.svg DESTINATION ${CMAKE_INSTALL_DATADIR}/pixmaps)

# ---- Tests ------------------------------------------------------------------
include(CTest)
if (BUILD_TESTING)
    find_package(Qt6 6.8 REQUIRED COMPONENTS Test)
    add_subdirectory(tests)
endif()
