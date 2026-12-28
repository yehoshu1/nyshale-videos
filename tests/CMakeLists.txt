set(TEST_SOURCES tst_videos.cpp)
foreach(source ${NYSHALE_VIDEOS_SOURCES})
    list(APPEND TEST_SOURCES ${CMAKE_SOURCE_DIR}/${source})
endforeach()

qt_add_executable(nyshale-videos-tests ${TEST_SOURCES})
target_include_directories(nyshale-videos-tests PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_compile_definitions(nyshale-videos-tests PRIVATE NYSHALE_VIDEOS_VERSION="${PROJECT_VERSION}")
target_link_libraries(nyshale-videos-tests PRIVATE
    Qt6::Core Qt6::Gui Qt6::Widgets Qt6::DBus Qt6::OpenGL Qt6::Qml Qt6::Quick Qt6::QuickControls2 Qt6::Test
    PkgConfig::MPV ZLIB::ZLIB
)
# Needs an X display (Xvfb in CI) for the hidden VideoOutput window.
add_test(NAME videos-core COMMAND nyshale-videos-tests)
set_tests_properties(videos-core PROPERTIES ENVIRONMENT "LIBGL_ALWAYS_SOFTWARE=1")
