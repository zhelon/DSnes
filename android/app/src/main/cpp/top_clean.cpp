// Redraws the top lines of the last frame without parts of a game's HUD, for
// the advanced view of a split-screen game (e.g. SMK, whose
// time, item box, lives, coins and place are on the bottom screen panel).
//
// Compiled into the bsnes static library like wram.cpp; the submodule is not
// modified. bsnes keeps the per-line PPU state it renders from (ppu-fast
// Line::io) private, hence the access macros below.
#define private public
#define protected public
#include <sfc/sfc.hpp>

using namespace SuperFamicom;

// lines: last scanline to redraw (1-based, as the PPU counts them).
// hideBg: background (1-4) to hide, 0 for none, on lines whose BG mode is in
// bgModes (bit n = mode n; SMK's HUD is BG2 on mode 0 lines, Super
// Castlevania IV's a layer of its mode 1 status bar).
// objPalette / objNameselect: sprites using both are hidden (-1: none).
// objTiles: 512-bit set of sprite tiles (nameselect * 256 + character) to
// hide, for HUD sprites that share their palette with the game's (ISS
// Deluxe's radar dots); null for none.
// mathOffModes: color math is turned off on lines whose BG mode is in it
// (bit n = mode n): SMK's mode 7 lines, ISS Deluxe's tinted radar box.
extern "C" void dsnes_clean_top(int lines, int hideBg, int bgModes, int objPalette,
                                int objNameselect, const uint64_t* objTiles, int mathOffModes) {
  if (lines <= 0 || lines > 224 || ppufast.latch.hd || ppufast.latch.ss) return;
  uint8 savedY[128];
  for (int i = 0; i < 128; ++i) {
    auto& o = ppufast.objects[i];
    savedY[i] = o.y;
    if (objPalette >= 0 && o.palette == objPalette && o.nameselect == objNameselect) o.y = 240;
    unsigned tile = (o.nameselect ? 256u : 0u) | o.character;
    if (objTiles && (objTiles[tile >> 6] >> (tile & 63) & 1)) o.y = 240;
  }
  for (int y = 1; y <= lines; ++y) {
    auto& line = ppufast.lines[y];
    if (line.y != (uint)y || line.io.displayDisable) continue;
    auto saved = line.io;
    if ((bgModes >> line.io.bgMode & 1) && hideBg >= 1 && hideBg <= 4) {
      auto& bg = hideBg == 1 ? line.io.bg1 : hideBg == 2 ? line.io.bg2 : hideBg == 3 ? line.io.bg3 : line.io.bg4;
      bg.aboveEnable = false;
      bg.belowEnable = false;
    }
    if (mathOffModes >> line.io.bgMode & 1) {
      for (auto& e : line.io.col.enable) e = false;
    }
    line.render(0);
    line.io = saved;
  }
  for (int i = 0; i < 128; ++i) ppufast.objects[i].y = savedY[i];
}
