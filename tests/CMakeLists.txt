set(TEST_SOURCES tst_videos.cpp)
foreach(source ${NYSHALE_VIDEOS_SOURCES})
    if(NOT source MATCHES "\\.rc$")
        list(APPEND TEST_SOURCES ${CMAKE_SOURCE_DIR}/${source})
    endif()
endforeach()

qt_add_executable(nyshale-videos-tests ${TEST_SOURCES})
target_include_directories(nyshale-videos-tests PRIVATE ${CMAKE_SOURCE_DIR}/src)
target_compile_definitions(nyshale-videos-tests PRIVATE NYSHALE_VIDEOS_VERSION="${PROJECT_VERSION}")
if(TARGET Qt6::DBus)
    target_compile_definitions(nyshale-videos-tests PRIVATE NYSHALE_HAVE_DBUS=1)
endif()
target_link_libraries(nyshale-videos-tests PRIVATE
    Qt6::Core Qt6::Gui Qt6::Widgets Qt6::OpenGL Qt6::Qml Qt6::Quick Qt6::QuickControls2 Qt6::Test
    MPV::mpv ZLIB::ZLIB
)
if(TARGET Qt6::DBus)
    target_link_libraries(nyshale-videos-tests PRIVATE Qt6::DBus)
endif()

add_test(NAME videos-core COMMAND nyshale-videos-tests)
if(TARGET Qt6::DBus)
    set_tests_properties(videos-core PROPERTIES ENVIRONMENT "LIBGL_ALWAYS_SOFTWARE=1")
endif()
