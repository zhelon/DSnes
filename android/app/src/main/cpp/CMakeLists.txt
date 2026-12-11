# DSnes in-app emulator (phase 5.0, "Option A").
#
# bsnes (GPLv3, libretro fork, git submodule at third_party/bsnes) is built as a
# static library from the same source list as its own jni/Android.mk, then
# linked with the DSnes frontend (dsnes_emu.cpp) into libdsnes_emu.so.
# Snes9x is never linked: its non-commercial license conflicts with the GPL.
cmake_minimum_required(VERSION 3.22.1)
project(dsnes_emu C CXX)

set(BSNES ${CMAKE_CURRENT_SOURCE_DIR}/../../../../../third_party/bsnes)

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

# wram.cpp and top_clean.cpp are ours: they expose SuperFamicom::cpu.wram to
# the frontend and redraw the top lines without a game's HUD.
add_library(bsnes STATIC ${BSNES_SOURCES} wram.cpp top_clean.cpp)
target_include_directories(bsnes PUBLIC ${BSNES} ${BSNES}/bsnes)
target_compile_definitions(bsnes PUBLIC
  __LIBRETRO__ GB_INTERNAL DISABLE_DEBUGGER PLATFORM_ANDROID)
target_compile_options(bsnes PRIVATE -O3 -fomit-frame-pointer -ffast-math -w
  $<$<COMPILE_LANGUAGE:CXX>:-std=c++17 -fexceptions -frtti>)

add_library(dsnes_emu SHARED dsnes_emu.cpp)
target_compile_options(dsnes_emu PRIVATE -O2 -std=c++17 -Wall)
target_link_libraries(dsnes_emu bsnes android log aaudio)
