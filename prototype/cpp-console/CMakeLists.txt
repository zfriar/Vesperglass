cmake_minimum_required(VERSION 3.16)
project(jewel4d LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Debug)
endif()

# The 4D model: shared by the console game and the learning-track lessons.
add_library(jewel4d_core STATIC game.cpp level.cpp)
target_include_directories(jewel4d_core PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})
target_compile_options(jewel4d_core PUBLIC -Wall -Wextra -pedantic)
# CPP-1: CI builds with warnings as errors; a learner's half-done exercise
# still builds by default.
option(JEWEL4D_WERROR "Treat warnings as errors" OFF)
if(JEWEL4D_WERROR)
  target_compile_options(jewel4d_core PUBLIC -Werror)
endif()

add_executable(jewel4d main.cpp)
target_link_libraries(jewel4d PRIVATE jewel4d_core)

option(JEWEL4D_LESSONS "Build the Catch2 learning-track lessons" ON)
if(JEWEL4D_LESSONS)
  find_package(Catch2 3 QUIET)
  if(NOT Catch2_FOUND)
    include(FetchContent)
    FetchContent_Declare(Catch2
      GIT_REPOSITORY https://github.com/catchorg/Catch2.git
      GIT_TAG v3.7.1
      GIT_SHALLOW TRUE)
    FetchContent_MakeAvailable(Catch2)
    list(APPEND CMAKE_MODULE_PATH ${catch2_SOURCE_DIR}/extras)
  endif()

  add_executable(lessons
    tests/lessons/lesson_01_vectors.cpp
    tests/lessons/lesson_02_rotation.cpp
    tests/lessons/lesson_03_slices.cpp
    tests/lessons/lesson_04_hypersphere.cpp
    tests/lessons/lesson_05_collision.cpp
    tests/lessons/lesson_06_level.cpp
    tests/lessons/lesson_07_properties.cpp
    tests/lessons/lesson_08_value_iteration.cpp
    tests/lessons/lesson_09_belief.cpp
    tests/lessons/lesson_10_drift_and_shear.cpp)
  target_link_libraries(lessons PRIVATE jewel4d_core Catch2::Catch2WithMain)
  # Lesson 10 checks the same golden values as the Godot unit test.
  target_compile_definitions(lessons PRIVATE
    GOLDEN_MOTION_FILE="${CMAKE_CURRENT_SOURCE_DIR}/../../tests/golden/motion.txt")

  enable_testing()
  include(Catch)
  # Pinned seed: property tests generate the same cases every run, so a failure reproduces.
  catch_discover_tests(lessons EXTRA_ARGS --rng-seed 20261201)
endif()
