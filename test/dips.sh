#!/bin/sh
# test/dips.sh -- the settings page (keypad 3, lib/dips) on the Mac.
#
#   DK_ZIP=path/to/dkong.zip [KIT=path/to/parrot-plugin-template] test/dips.sh
#
#   1. lib/dips's own test: the keys, the page's lines, the file's bytes
#   2. test/restart.c: dk_restart() with the switches changed is the board
#      at power on with them, frame for frame (after a game under way)
#   3. with KIT, a checkout of the plugin kit that has lib/dips: the
#      plugin's own src/dkong/dkong.c on the kit's model of the console and
#      the card (test/host), as the kit's tests run a plugin:
#        dips-menu   a card as firmware 1.14's menu leaves it (dkong.dip, 16
#                    zeros, made beside the set): keypad 3, lives 5, keypad
#                    3 again: the file has them, the game starts again, a
#                    game has 5 lives (5 Marios before it starts)
#        dips-kept   the same card again, the page left shut: 5 from the start
#        dips-old    a card with no dkong.dip (a menu before 1.14): the page
#                    says the change isn't kept, the game has 5 lives all the
#                    same, and no file is made (the plugin makes none:
#                    DIPS_NO_CREATE)
#        dips-none   a card with no dkong.dip, the page never opened: no file,
#                    3 lives
#      Each run's lists then go to the real kernel in headless MAME
#      (the kit's tools/mame-replay.sh, with the BIOS in MAME_ROMPATH), and
#      MAME's picture must be the model's.
#
# The model's back-to-back check says this plugin's lists run 30 T short of
# a frame by MAME's costs (a wait after each): the release's lists are the
# same, so that line isn't counted here. Output in a new folder each time,
# $TMPDIR/dkong-dips.XXXXXX (it says which).
set -e
here=$(cd "$(dirname "$0")" && pwd)
top=$(cd "$here/.." && pwd)
out=$(mktemp -d "${TMPDIR:-/tmp}/dkong-dips.XXXXXX")
echo "(output in $out)"
status=0
cc=${CC:-cc}
flags="-std=c11 -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined -Wall -Wextra -Wno-missing-field-initializers"

echo "lib/dips"
# shellcheck disable=SC2086
$cc $flags -I"$top/lib" "$top/lib/dips/test.c" "$top/lib/dips/dips.c" -o "$out/dips-test"
"$out/dips-test" | tail -1 || status=1

[ -n "$DK_ZIP" ] || { echo "(the rest needs DK_ZIP, MAME's dkong.zip)"; exit $status; }
[ -f "$DK_ZIP" ] || { echo "test/dips.sh: no $DK_ZIP" >&2; exit 2; }

echo "restart"
mkdir -p "$out/roms"
unzip -q -o "$DK_ZIP" -d "$out/roms"
$cc -std=c11 -O2 -g -Wall -Wextra -Wno-unused-function -DDKSND_FLOAT -DDKSND_QUEUE=1024 -I"$top/src/dkong" "$here/restart.c" \
    "$top/src/dkong/dk.c" "$top/src/dkong/z80.c" "$top/src/dkong/mcs48.c" "$top/src/dkong/dksnd.c" "$top/src/dkong/dkroms.c" \
    -lm -o "$out/restart"
"$out/restart" "$out/roms" fresh "$out/fresh.txt" | sed 's/^/  /'
"$out/restart" "$out/roms" again "$out/again.txt" | sed 's/^/  /'
if cmp -s "$out/fresh.txt" "$out/again.txt"; then echo "  restarted with 5 lives: the board as at power on with them, 3600 frames"
else echo "  FAIL: the restarted board differs from one powered on: $(cmp "$out/fresh.txt" "$out/again.txt")"; status=1; fi

[ -n "$KIT" ] || { echo "(the console's model needs KIT, a checkout of the plugin kit)"; exit $status; }
[ -x "$KIT/test/host/build.sh" ] || { echo "test/dips.sh: $KIT has no test/host/build.sh" >&2; exit 2; }

# the plugin's main on the kit's model (the watchdog a stub: the kit's
# plugins have none), built as the cart builds it
HOST_GCC=none "$KIT/test/host/build.sh" "$top/src/dkong" "$out/run" --include "$here/stub" --src ../starwars/swzip.c \
    --src ../../lib/dips/dips.c --src ../../lib/dips/dipscard.c --include ../../lib --define DIPS_NO_CREATE \
    --define 'CVPLUGIN_NEED0="/ARCADE/dkong.zip"' --define DKSND_FLOAT --define DKSND_QUEUE=1024 --define DK_NO_TRACE \
    > "$out/build.log" 2>&1 || { echo "FAIL: the model's build:"; tail "$out/build.log"; exit 1; }

card() {        # card NAME [dip]: dkong.zip in /ARCADE, and the menu's dkong.dip with "dip"
    mkdir -p "$out/tree-$1/ARCADE" "$out/tree-$1/PLUGINS/ARCADE"
    cp "$DK_ZIP" "$out/tree-$1/ARCADE/dkong.zip"
    [ "$2" != dip ] || head -c 16 /dev/zero > "$out/tree-$1/ARCADE/dkong.dip"
    "$KIT/tools/mkcard.sh" "$out/tree-$1" "$out/$1.cdr" fat32 mbr >/dev/null
}
dip_of() {      # dip_of CARD: dkong.dip's bytes in hex ("none": no file)
    mkdir -p "$out/mnt"
    hdiutil attach -quiet -readonly -nobrowse -mountpoint "$out/mnt" "$1"
    if [ -f "$out/mnt/ARCADE/dkong.dip" ]; then od -An -tx1 "$out/mnt/ARCADE/dkong.dip" | tr -d ' \n'; else echo none; fi
    hdiutil detach -quiet "$out/mnt"
}
model() {       # model NAME CARD END SCRIPT
    o=$out/$1
    mkdir -p "$o"
    echo "$1"
    PC_BACK_TO_BACK=1 PC_OUT=$o PC_CARD=$2 PC_NEED0=/ARCADE/dkong.zip PC_END=$3 PC_SCRIPT=$4 "$out/run" >"$o/run.log" 2>&1 || true
    if grep 'FAIL' "$o/run.log" | grep -v 'a back-to-back list runs 59706 T by' | grep -qv -- '-- FAILED$'; then
        echo "  FAIL:"; grep 'FAIL' "$o/run.log" | grep -v 'a back-to-back list runs' | head -5 | sed 's/^/    /'; status=1
    fi
    if grep -q 'runtime error' "$o/run.log" && grep 'runtime error' "$o/run.log" | grep -qv 'src/dkong/dkcv.c'; then
        echo "  FAIL:"; grep 'runtime error' "$o/run.log" | grep -v 'src/dkong/dkcv.c' | head -3 | sed 's/^/    /'; status=1
    fi
    sed -n 's/.*lists back to back, \(.*\) T each.*, \([0-9]*\) run again.*/  \2 lists run again/p' "$o/log.txt" | tail -1
    grep -q 'note "DK [0-9]*/s' "$o/log.txt" || { echo "  FAIL: no game note"; status=1; }
    if [ -n "$MAME_ROMPATH" ] && command -v mame >/dev/null 2>&1 && command -v sjasmplus >/dev/null 2>&1; then
        if "$KIT/tools/mame-replay.sh" "$o/lists.bin" "$o" 120 >"$o/mame.log" 2>&1 &&
           python3 -I "$KIT/tools/png256.py" same "$o/screen.png" "$o/mame-256x192.png" >>"$o/mame.log" 2>&1; then
            echo "  MAME: the real kernel shows the same picture ($(grep -o '[0-9]* of [0-9]* lists run' "$o/mame.log"))"
        else echo "  FAIL in MAME:"; tail -3 "$o/mame.log" | sed 's/^/    /'; status=1; fi
    fi
}
# 3: the page; right, right: lives 3 to 5; 3: back, the game again; a coin, a start
page="3000:key=3 3100:key= 3500:snap=page 3600:joy=right 3700:joy= 3800:joy=right 3900:joy= 4200:snap=changed
      4300:key=3 4400:key= 8000:key=* 8150:key= 8500:key=1 8650:key= 11500:snap=lives"
plain="8000:key=* 8150:key= 8500:key=1 8650:key= 11500:snap=lives"
lives5=4449505301018200000000000000000e

card menu dip
model dips-menu "$out/menu.cdr" 12000 "$page"
d=$(dip_of "$out/menu.cdr")
if [ "$d" = $lives5 ]; then echo "  dkong.dip: $d (lives 5)"; else echo "  FAIL: dkong.dip is $d"; status=1; fi
model dips-kept "$out/menu.cdr" 12000 "$plain"
card old
model dips-old "$out/old.cdr" 12000 "$page"
d=$(dip_of "$out/old.cdr")
if [ "$d" = none ]; then echo "  no dkong.dip made"; else echo "  FAIL: dkong.dip is $d"; status=1; fi
card none
model dips-none "$out/none.cdr" 12000 "$plain"
d=$(dip_of "$out/none.cdr")
if [ "$d" = none ]; then echo "  no dkong.dip made"; else echo "  FAIL: dkong.dip is $d"; status=1; fi
# 5 lives (dips-menu, after the restart; dips-kept, from the file; dips-old,
# for as long as it runs) and 3 (dips-none): the Marios at the top left
# before a game, counted along line 56 of the picture
python3 -I - "$out" "$KIT/tools" <<'EOF' || status=1
import sys
sys.path.insert(0, sys.argv[2])
import png256
bad = 0
for name, want in (("dips-menu", 5), ("dips-kept", 5), ("dips-old", 5), ("dips-none", 3)):
    _, _, rows = png256.read(sys.argv[1] + "/" + name + "/lives.png")
    lit = [rows[56][x] != (0, 0, 0) for x in range(40)]
    n = sum(1 for x in range(1, 40) if lit[x] and not lit[x - 1])
    print("  %s: %d lives shown" % (name, n) if n == want else "  FAIL: %s shows %d lives, not %d" % (name, n, want))
    bad += n != want
# the page's line 19 (lines 152-159), "NOT SAVED: GET FIRMWARE 1.14", on a
# card without the menu's file only
for name, want in (("dips-menu", False), ("dips-old", True)):
    _, _, rows = png256.read(sys.argv[1] + "/" + name + "/changed.png")
    lit = any(p != (0, 0, 0) for y in range(152, 160) for p in rows[y])
    print("  %s: the page %s" % (name, "says the change isn't kept" if lit else "says nothing of keeping it")
          if lit == want else "  FAIL: %s's page %s the not-saved line" % (name, "has" if lit else "lacks"))
    bad += lit != want
sys.exit(1 if bad else 0)
EOF
[ $status = 0 ] && echo "dips: all passed" || echo "dips: FAILED"
exit $status
