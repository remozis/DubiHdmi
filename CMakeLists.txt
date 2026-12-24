cmake_minimum_required(VERSION 3.20)
project(DubiHdmi VERSION 0.1.0 LANGUAGES CXX)

add_library(dubihdmi_video INTERFACE)
target_compile_features(dubihdmi_video INTERFACE cxx_std_20)
target_include_directories(dubihdmi_video INTERFACE "${CMAKE_CURRENT_SOURCE_DIR}/include")

option(DUBIHDMI_WITH_NATIVE_TESTS "Build native unit tests" ON)
if(DUBIHDMI_WITH_NATIVE_TESTS)
    enable_testing()
    add_executable(dubihdmi_video_mode_tests tests/video_mode_tests.cpp)
    target_link_libraries(dubihdmi_video_mode_tests PRIVATE dubihdmi_video)
    add_test(NAME dubihdmi_video_mode_tests COMMAND dubihdmi_video_mode_tests)
endif()
