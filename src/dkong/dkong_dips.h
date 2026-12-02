// dkong_dips.h -- made by tools/mkdips.py from MAME 0.288's dkong (Donkey Kong (US set 1)); don't edit.
// Its ports: 0 DSW0.
// Command: tools/mkdips.py dkong --title 'DONKEY KONG' -o src/dkong/dkong_dips.h
#pragma once
#include "dips/dips.h"

static const dips_switch_t dkong_dips_sw[] = {
    {"LIVES", 0, 0x03, 0, 4},   // DSW0 Lives
    {"BONUS LIFE", 0, 0x0c, 4, 4},   // DSW0 Bonus Life
    {"COINAGE", 0, 0x70, 8, 8},   // DSW0 Coinage
};

static const dips_option_t dkong_dips_opt[] = {
    {0x00, DIPS_ALWAYS, 0, 0, "3"},
    {0x01, DIPS_ALWAYS, 0, 0, "4"},
    {0x02, DIPS_ALWAYS, 0, 0, "5"},
    {0x03, DIPS_ALWAYS, 0, 0, "6"},
    {0x00, DIPS_ALWAYS, 0, 0, "7000"},
    {0x04, DIPS_ALWAYS, 0, 0, "10000"},
    {0x08, DIPS_ALWAYS, 0, 0, "15000"},
    {0x0c, DIPS_ALWAYS, 0, 0, "20000"},
    {0x70, DIPS_ALWAYS, 0, 0, "5 COINS/1 CREDIT"},
    {0x50, DIPS_ALWAYS, 0, 0, "4 COINS/1 CREDIT"},
    {0x30, DIPS_ALWAYS, 0, 0, "3 COINS/1 CREDIT"},
    {0x10, DIPS_ALWAYS, 0, 0, "2 COINS/1 CREDIT"},
    {0x00, DIPS_ALWAYS, 0, 0, "1 COIN/1 CREDIT"},
    {0x20, DIPS_ALWAYS, 0, 0, "1 COIN/2 CREDITS"},
    {0x40, DIPS_ALWAYS, 0, 0, "1 COIN/3 CREDITS"},
    {0x60, DIPS_ALWAYS, 0, 0, "1 COIN/4 CREDITS"},
};

static const dips_game_t dkong_dips = {
    "DONKEY KONG", "dkong", 1, 3, 0,
    {0x80},
    {0x7f},
    dkong_dips_sw, dkong_dips_opt,
};
