cmake_minimum_required(VERSION 3.25)
project(nyshale-videos VERSION 0.3.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
include(GNUInstallDirs)

# Nyshale Videos: an IINA-inspired video player built on libmpv/FFmpeg.
# Qt Quick draws the interface; libmpv decodes and renders the picture into
# the scene through mpv's OpenGL render API.

set(NYSHALE_QT_COMPONENTS Core Gui Widgets OpenGL Qml Quick QuickControls2)
if(UNIX AND NOT APPLE)
    list(APPEND NYSHALE_QT_COMPONENTS DBus)
endif()
find_package(Qt6 6.8 REQUIRED COMPONENTS ${NYSHALE_QT_COMPONENTS})
find_package(PkgConfig REQUIRED)
pkg_check_modules(MPV REQUIRED mpv>=2.0)
# Resolve only libmpv's own header and library. The pkg-config module pulls in
# every FFmpeg and codec include path, and MSYS2 emits some as Unix paths that
# CMake cannot use as Windows include directories.
find_path(MPV_INCLUDE_DIR NAMES mpv/client.h HINTS ${MPV_INCLUDEDIR} ${MPV_INCLUDE_DIRS})
find_library(MPV_LIBRARY NAMES mpv libmpv HINTS ${MPV_LIBDIR} ${MPV_LIBRARY_DIRS})
if(NOT MPV_INCLUDE_DIR OR NOT MPV_LIBRARY)
    message(FATAL_ERROR "libmpv development files were not found (mpv/client.h and libmpv)")
endif()
add_library(MPV::mpv UNKNOWN IMPORTED)
set_target_properties(MPV::mpv PROPERTIES
    IMPORTED_LOCATION "${MPV_LIBRARY}"
    INTERFACE_INCLUDE_DIRECTORIES "${MPV_INCLUDE_DIR}"
)
find_package(ZLIB REQUIRED)

qt_standard_project_setup(REQUIRES 6.8)

set(NYSHALE_VIDEOS_SOURCES
    src/appsettings.h src/appsettings.cpp
    src/paths.h
    src/platform.h
    src/prefs.h src/prefs.cpp
    src/positions.cpp src/positions.h
    src/thumbnails.cpp src/thumbnails.h
    src/library.cpp src/library.h
    src/player.cpp src/player.h
    src/videooutput.cpp src/videooutput.h
    src/inhibitor.h
    src/videosapp.cpp src/videosapp.h
)

if(TARGET Qt6::DBus)
    list(APPEND NYSHALE_VIDEOS_SOURCES
        src/mpris.cpp src/mpris.h
        src/inhibitor_dbus.cpp
        src/platform_linux.cpp
    )
elseif(WIN32)
    list(APPEND NYSHALE_VIDEOS_SOURCES
        src/inhibitor_win.cpp
        src/platform_win.cpp
    )
else()
    list(APPEND NYSHALE_VIDEOS_SOURCES
        src/inhibitor_fallback.cpp
        src/platform_fallback.cpp
    )
endif()

qt_add_executable(nyshale-videos src/main.cpp)
if(WIN32)
    target_sources(nyshale-videos PRIVATE data/windows/nyshale-videos.rc)
endif()
target_compile_definitions(nyshale-videos PRIVATE NYSHALE_VIDEOS_VERSION="${PROJECT_VERSION}" QT_NO_KEYWORDS)
if(TARGET Qt6::DBus)
    target_compile_definitions(nyshale-videos PRIVATE NYSHALE_HAVE_DBUS=1)
endif()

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
    Qt6::Core Qt6::Gui Qt6::Widgets Qt6::OpenGL Qt6::Qml Qt6::Quick Qt6::QuickControls2
    MPV::mpv ZLIB::ZLIB
)
if(TARGET Qt6::DBus)
    target_link_libraries(nyshale-videos PRIVATE Qt6::DBus)
endif()

if(WIN32)
    install(TARGETS nyshale-videos RUNTIME DESTINATION .)
else()
    install(TARGETS nyshale-videos RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
endif()
if(UNIX AND NOT APPLE)
    install(FILES data/org.nyshale.videos.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
    install(FILES data/org.nyshale.videos.metainfo.xml DESTINATION ${CMAKE_INSTALL_DATADIR}/metainfo)
    install(FILES data/nyshale-videos.svg DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/scalable/apps)
    install(FILES data/nyshale-videos.svg DESTINATION ${CMAKE_INSTALL_DATADIR}/pixmaps)
elseif(WIN32)
    install(FILES data/nyshale-videos.svg data/README-Windows.txt DESTINATION .)
    install(FILES LICENSE README.md CHANGELOG.md DESTINATION .)
endif()

# ---- Tests ------------------------------------------------------------------
include(CTest)
if (BUILD_TESTING)
    find_package(Qt6 6.8 REQUIRED COMPONENTS Test)
    add_subdirectory(tests)
endif()
