# DSnes in-app emulator (phase 5.0, "Option A").
#
# bsnes (GPLv3, libretro fork, git submodule at third_party/bsnes) is built as a
# static library from the same source list as its own jni/Android.mk, then
# linked with the DSnes frontend (dsnes_emu.cpp) into libdsnes_emu.so.
# Snes9x is never linked: its non-commercial license conflicts with the GPL.
cmake_minimum_required(VERSION 3.22.1)
project(dsnes_emu C CXX)

# Core: bsnes (libretro fork) or bsnes-hd (DerKoun's fork, GPLv3, adds HD
# Mode 7 and widescreen). Same source layout and libretro API.
set(DSNES_CORE "bsnes-hd" CACHE STRING "bsnes or bsnes-hd")
set(BSNES ${CMAKE_CURRENT_SOURCE_DIR}/../../../../../third_party/${DSNES_CORE})

set(BSNES_SOURCES
  ${BSNES}/bsnes/target-libretro/libretro.cpp
  ${BSNES}/bsnes/emulator/emulator.cpp
  ${BSNES}/libco/libco.c
  ${BSNES}/bsnes/filter/filter.cpp
  ${BSNES}/bsnes/lzma/lzma.cpp
  ${BSNES}/bsnes/sfc/interface/interface.cpp
  ${BSNES}/bsnes/sfc/system/system.cpp
  ${BSNES}/bsnes/sfc/controller/controller.cpp
  ${BSNES}/bsnes/sfc/cartridge/cartridge.cpp
  ${BSNES}/bsnes/sfc/memory/memory.cpp
  ${BSNES}/bsnes/sfc/cpu/cpu.cpp
  ${BSNES}/bsnes/sfc/smp/smp.cpp
  ${BSNES}/bsnes/sfc/dsp/dsp.cpp
  ${BSNES}/bsnes/sfc/ppu/ppu.cpp
  ${BSNES}/bsnes/sfc/ppu-fast/ppu.cpp
  ${BSNES}/bsnes/sfc/expansion/expansion.cpp
  ${BSNES}/bsnes/sfc/coprocessor/coprocessor.cpp
  ${BSNES}/bsnes/sfc/slot/slot.cpp
  ${BSNES}/bsnes/gb/Core/apu.c
  ${BSNES}/bsnes/gb/Core/camera.c
  ${BSNES}/bsnes/gb/Core/display.c
  ${BSNES}/bsnes/gb/Core/gb.c
  ${BSNES}/bsnes/gb/Core/joypad.c
  ${BSNES}/bsnes/gb/Core/mbc.c
  ${BSNES}/bsnes/gb/Core/memory.c
  ${BSNES}/bsnes/gb/Core/printer.c
  ${BSNES}/bsnes/gb/Core/random.c
  ${BSNES}/bsnes/gb/Core/rewind.c
  ${BSNES}/bsnes/gb/Core/save_state.c
  ${BSNES}/bsnes/gb/Core/sgb.c
  ${BSNES}/bsnes/gb/Core/sm83_cpu.c
  ${BSNES}/bsnes/gb/Core/symbol_hash.c
  ${BSNES}/bsnes/gb/Core/timing.c
  ${BSNES}/bsnes/processor/arm7tdmi/arm7tdmi.cpp
  ${BSNES}/bsnes/processor/spc700/spc700.cpp
  ${BSNES}/bsnes/processor/wdc65816/wdc65816.cpp
)

# wram.cpp, top_clean.cpp and bg_tiles.cpp are ours: they expose
# SuperFamicom::cpu.wram to the frontend, redraw the top lines without a
# game's HUD and draw background tiles from VRAM for icons.
add_library(bsnes STATIC ${BSNES_SOURCES} wram.cpp top_clean.cpp bg_tiles.cpp)
target_include_directories(bsnes PUBLIC ${BSNES} ${BSNES}/bsnes)
target_compile_definitions(bsnes PUBLIC
  __LIBRETRO__ GB_INTERNAL DISABLE_DEBUGGER PLATFORM_ANDROID
  $<$<STREQUAL:${DSNES_CORE},bsnes-hd>:DSNES_BSNES_HD>)
#[[ bsnes-hd specializes std::is_signed for 128-bit integers; the libc++ of NDK 30 turns that into
    an error (-w does not hide it). The code is third party, so the check is switched off here. ]]
target_compile_options(bsnes PRIVATE -O3 -fomit-frame-pointer -ffast-math -w
  $<$<COMPILE_LANGUAGE:CXX>:-std=c++17 -fexceptions -frtti -Wno-invalid-specialization>)

#[[ Shaders for the top screen (cpp/shaders/): RetroArch Slang presets run by
    librashader, which is loaded at run time (librashader.so in jniLibs, built by
    tool/build_librashader.sh). Without it the module simply stays off. Turn the
    whole module off with -DDSNES_SHADERS=OFF; the JNI entry points stay, answering "off". ]]
option(DSNES_SHADERS "Build the shader module" ON)

add_library(dsnes_emu SHARED dsnes_emu.cpp)
target_compile_options(dsnes_emu PRIVATE -O2 -std=c++17 -Wall)
target_link_libraries(dsnes_emu bsnes android log aaudio)
target_sources(dsnes_emu PRIVATE shaders/shader_jni.cpp)
if(DSNES_SHADERS)
  target_sources(dsnes_emu PRIVATE shaders/shader_output.cpp)
  target_compile_definitions(dsnes_emu PRIVATE DSNES_SHADERS)
  target_link_libraries(dsnes_emu EGL GLESv3)
else()
  target_sources(dsnes_emu PRIVATE shaders/shader_off.cpp)
endif()
