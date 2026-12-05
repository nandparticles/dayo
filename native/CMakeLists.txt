cmake_minimum_required(VERSION 3.16)
project(DayoMpvMapper C)

add_library(dayo_mpv_mapper STATIC mpv_option_mapper.c)
target_include_directories(dayo_mpv_mapper PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})

enable_testing()
add_executable(mpv_option_mapper_test mpv_option_mapper_test.c)
target_link_libraries(mpv_option_mapper_test PRIVATE dayo_mpv_mapper)
add_test(NAME mpv_option_mapper_test COMMAND mpv_option_mapper_test)
