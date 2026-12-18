// Gives the DSnes frontend a pointer to the console's 128 KiB work RAM.
//
// The bsnes libretro build returns null from retro_get_memory_data and sets
// no memory map, but its CPU object (and its wram array) is a public global.
// Compiled into the bsnes static library so it gets the same flags and
// headers; the submodule itself is not modified.
#include <sfc/sfc.hpp>

extern "C" const unsigned char* dsnes_wram() {
  return SuperFamicom::cpu.wram;
}

// Writable view, for the emulation thread only (see the write queue in
// dsnes_emu.cpp).
extern "C" unsigned char* dsnes_wram_mut() {
  return SuperFamicom::cpu.wram;
}

extern "C" unsigned dsnes_wram_size() {
  return sizeof(SuperFamicom::cpu.wram);
}

// SA-1 cartridges only: the chip's 2 KiB I-RAM ($00:3000-37FF), null for any
// other game. SMRPG keeps its party there.
extern "C" const unsigned char* dsnes_iram() {
  if (!SuperFamicom::cartridge.has.SA1) return nullptr;
  return SuperFamicom::sa1.iram.data();
}

extern "C" unsigned dsnes_iram_size() {
  return SuperFamicom::cartridge.has.SA1 ? SuperFamicom::sa1.iram.size() : 0;
}
