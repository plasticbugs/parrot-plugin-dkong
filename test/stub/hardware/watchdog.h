// test/stub/hardware/watchdog.h -- the pico-sdk's watchdog, for the kit's
// model of the console (test/dips.sh): it does nothing there.
#pragma once
#include <stdbool.h>
#include <stdint.h>
static inline void watchdog_enable(uint32_t ms, bool pause) { (void)ms; (void)pause; }
static inline void watchdog_update(void) {}
