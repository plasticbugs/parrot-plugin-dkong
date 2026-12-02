// dkcard.h -- the ROMs on the card, through fsro: MAME's dkong.zip as it
// is, or its files loose, where the menu found it (NEEDS, firmware 1.11),
// or in /ARCADE, /DKONG or /DKONG.ZIP. Portable: the plugin and the Mac
// test (test/card.sh, on disk images) share it.
// (Pac-Man's pmcard.c, from Q*bert's qbcard.c.)
#pragma once
#include <stdbool.h>
#include <stdint.h>

#include "../sdplayer/fsro.h"
#include "dkroms.h"

#define DKCARD_HOME "/DKONG"
#define DKCARD_ZIP  "/DKONG.ZIP"

// Every file in DKCARD_HOME, then DKCARD_ZIP, until all are found: each
// ROM to its place in dk_rom_store. A zip is never read whole: its
// directory, then each wanted entry's packed bytes into buf and unpacked
// after them. buf: max bytes (the directory, and a packed ROM with the ROM
// after it, must fit); tick: called between sectors (the plugin serves the
// console), or NULL. Returns dkroms' found bits.
uint32_t dkcard_load_roms(fs_t *fs, uint8_t *buf, uint32_t max, void (*tick)(void));

// The set from the plugin's need (cvplugin's NEEDS: /ARCADE/dkong.zip):
// path and f as the menu found it (cvsd_need), that file first, then the
// other files in its folder (f left out by its first cluster), until all
// are found. path NULL (an older menu): dflt (CVPLUGIN_NEED0) and its
// folder if it's there, then DKCARD_HOME and DKCARD_ZIP as
// dkcard_load_roms has them. No ROM is taken twice. Returns dkroms' found
// bits.
uint32_t dkcard_load_need(fs_t *fs, const char *path, const fs_file_t *f, const char *dflt, uint8_t *buf, uint32_t max,
                          void (*tick)(void));
