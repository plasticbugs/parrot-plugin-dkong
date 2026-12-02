// test/restart.c -- dk_restart() is the board at power on: the settings
// page (keypad 3) starts the board again with its DIP switches changed, and
// a restart must leave nothing of the run before it. Not for the cart.
//
//   restart ROMDIR fresh|again OUT
//
// ROMDIR holds MAME's dkong set, unzipped (test/dips.sh makes one). "fresh"
// powers the board on with DSW0 0x82 (5 lives) and plays a scripted coin,
// start and walk; "again" powers it on with MAME's 0x80, runs a game for a
// while, then restarts it with 0x82 and plays the same script. Each writes
// a line a frame (the RAM's, video and sprite RAM's hash, the CPUs'
// cycles, the 8257's state) to OUT: the two files must be the same.
#include <dirent.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "dk.h"
#include "dkroms.h"
#include "dksnd.h"

static uint8_t gfx_copy[DK_ROWS_BYTES] __attribute__((aligned(4)));

static uint32_t fnv(uint32_t h, const uint8_t *p, size_t n) {
    while (n--) h = (h ^ *p++) * 16777619u;
    return h;
}

static void roms(const char *dir) {
    DIR *d = opendir(dir);
    if (!d) { perror(dir); exit(2); }
    uint32_t found = 0;
    static uint8_t buf[0x10000];
    for (struct dirent *e; (e = readdir(d));) {
        char path[2048];
        snprintf(path, sizeof path, "%s/%s", dir, e->d_name);
        FILE *f = fopen(path, "rb");
        if (!f) continue;
        size_t n = fread(buf, 1, sizeof buf, f);
        fclose(f);
        int i = dkroms_wanted((uint32_t)n, dk_crc32(0, buf, (uint32_t)n), found);
        if (i < 0) continue;
        dkroms_put(i, buf);
        found |= 1u << i;
    }
    closedir(d);
    if (found != DKROMS_ALL) { fprintf(stderr, "restart: %s isn't MAME's dkong set\n", dir); exit(2); }
}

// a coin at 60, a start at 120, then left and right in turns, a jump now and then
static void inputs(uint32_t f) {
    dk_in.in2 = (f >= 60 && f < 66) ? 0x80 : (f >= 120 && f < 126) ? 0x04 : 0;
    uint8_t in0 = 0;
    if (f >= 400) in0 = (f / 90) & 1 ? 0x01 : 0x02;
    if (f >= 400 && f % 150 < 4) in0 |= 0x10;
    dk_in.in0 = in0;
}

static void play(FILE *out, uint32_t frames) {
    for (uint32_t f = 0; f < frames; f++) {
        inputs(f);
        dk_frame();
        static int16_t pcm[4096];
        while (dksnd_take(pcm, 4096) == 4096) {}
        uint8_t dma[16];
        dk_regs_8257(dma);
        uint32_t h = fnv(2166136261u, dk_ram, sizeof dk_ram);
        h = fnv(h, dk_videoram, sizeof dk_videoram);
        h = fnv(h, dk_spriteram, sizeof dk_spriteram);
        h = fnv(h, dma, sizeof dma);
        fprintf(out, "%u %08x %llu %llu %u %u\n", f, h, (unsigned long long)dk_cycles(), (unsigned long long)dk_snd_cycles(),
                dk_frames, dk_resets);
    }
}

int main(int argc, char **argv) {
    if (argc != 4 || (strcmp(argv[2], "fresh") && strcmp(argv[2], "again"))) {
        fprintf(stderr, "usage: restart ROMDIR fresh|again OUT\n");
        return 2;
    }
    roms(argv[1]);
    dk_roms_t r;
    dkroms_roms(&r, gfx_copy);
    FILE *out = fopen(argv[3], "w");
    if (!out) { perror(argv[3]); return 2; }
    dksnd_init(48000u << 8, 1);
    if (!strcmp(argv[2], "fresh")) {
        dk_in.dsw0 = 0x82;
        dk_init(&r);
    } else {
        dk_in.dsw0 = 0x80;
        dk_init(&r);
        FILE *null = fopen("/dev/null", "w");
        play(null, 3000);                   // a game, under way
        fclose(null);
        dk_in.dsw0 = 0x82;
        dksnd_init(48000u << 8, 1);         // (the plugin: dkrun_sound_init)
        dk_restart();
    }
    play(out, 3600);
    fclose(out);
    printf("restart %s: %d frames, lives %u at the end\n", argv[2], 3600, dk_peek(0x6228));
    return 0;
}
