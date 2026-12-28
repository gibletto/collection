#!/bin/bash
# Capcom vs. SNK 2's and Capcom vs. SNK Pro's install rules, on made-up files: "Capcom vs. SNK" is in both names, and in
# the first game's, which Pro's port plays too, so each takes its own files alone. The arcade's files by their MAME
# names; a Dreamcast disc's .gdi or .cue of Pro or the first game by its header whatever its name, a .chd or .iso by its
# name; the translation patches each for its own game; two discs whose tracks have the same names never mixed.
set -eu
cd "$(dirname "$0")/.."
T=$(mktemp -d "${TMPDIR:-/tmp}/cvsproinst.XXXXXX")
trap 'rm -rf "$T"' EXIT
${CC:-cc} -O1 -w -o "$T/insttest" tests/insttest.c tr1psx.c -lpthread
mkdir -p "$T/tools"
fresh() { rm -rf "$T/install" "$T/cvs2" "$T/cvspro"; mkdir -p "$T/install"; }
plan() { local g=$1; shift; "$T/insttest" "$T" "$g" "$g" "$T/tools" "$@" > "$T/plan"; }
files() { grep -q "^plan: $1 files" "$T/plan" || { echo "expected $1 files:"; cat "$T/plan"; exit 1; }; }
# a track whose first sector (raw, 2352 bytes: the data 16 bytes in) holds a disc header: PRODUCT, VERSION
track() {
    python3 -c '
import sys
h = b"SEGA SEGAKATANA SEGA ENTERPRISES".ljust(0x40) + sys.argv[2].encode().ljust(10) + sys.argv[3].encode()
open(sys.argv[1], "wb").write(bytes(16) + h.ljust(2048) + bytes(288))' "$1" "$2" "$3"
}
# a disc: FOLDER, the sheet's name, PRODUCT; three tracks
gdi() {
    mkdir -p "$1"
    printf '3\n1 0 4 2352 track01.bin 0\n2 450 0 2352 track02.raw 0\n3 45000 4 2352 track03.bin 0\n' > "$1/$2"
    touch "$1/track01.bin" "$1/track02.raw"
    track "$1/track03.bin" "$3" V1.001
}

# the arcade: each game's GD-ROM and zip, the names in any case
fresh
touch "$T/install/GDL-0004.CHD" "$T/install/cvsgd.zip" "$T/install/gdl-0007a.chd" "$T/install/gdl-0008.chd" \
      "$T/install/cvs2gd.zip" "$T/install/CAPSNK.zip"
plan cvspro install
files 3
test -f "$T/cvspro/roms/cvs/capsnk.zip"
test -f "$T/cvspro/roms/cvs/gdl-0004.chd" && test -f "$T/cvspro/roms/cvs/cvsgd.zip"
test -f "$T/install/gdl-0007a.chd" && test -f "$T/install/cvs2gd.zip"
plan cvs2 install
files 3
test -f "$T/cvs2/roms/cvs2/gdl-0007a.chd" && test -f "$T/cvs2/roms/cvs2/gdl-0008.chd" && test -f "$T/cvs2/roms/cvs2/cvs2gd.zip"

# the three games' images as .chd, and the two patches: each to its own game, the first game's three to Pro's port
fresh
P="Capcom vs. SNK - Millennium Fight 2000 Pro (Japan)"
F="Capcom vs. SNK - Millennium Fight 2000 (Japan)"
U="Capcom vs. SNK (USA)"
E="Capcom vs. SNK (Europe)"
S="Capcom vs. SNK 2 - Millionaire Fighting 2001 (Japan)"
touch "$T/install/$P.chd" "$T/install/$F.chd" "$T/install/$S.chd" "$T/install/cvsproE.xdelta" \
      "$T/install/$U.chd" "$T/install/$E.chd" "$T/install/Another game.chd" "$T/install/Capcom vs. SNK 2 (USA).chd" \
      "$T/install/Capcom.vs.SNK.2.-.Millionaire.Fighting.2001.English.v1.2.dcp"
plan cvs2
files 3
plan cvspro install
files 5
test -f "$T/cvspro/disc/$P.chd" && test -f "$T/cvspro/disc/cvsproE.xdelta"
test -f "$T/cvspro/disc/$F.chd" && test -f "$T/cvspro/disc/$U.chd" && test -f "$T/cvspro/disc/$E.chd"
plan cvs2 install
files 3
test -f "$T/cvs2/disc/$S.chd" && test -f "$T/cvs2/disc/Capcom.vs.SNK.2.-.Millionaire.Fighting.2001.English.v1.2.dcp"
test -f "$T/install/Another game.chd"

# Pro's dump as a .cue with its tracks, named as the Redump set has them
fresh
{
    printf 'REM SINGLE-DENSITY AREA\nFILE "%s (Track 1).bin" BINARY\n  TRACK 01 MODE1/2352\n    INDEX 01 00:00:00\n' "$P"
    printf 'FILE "%s (Track 2).bin" BINARY\n  TRACK 02 AUDIO\n    INDEX 00 00:00:00\n    INDEX 01 00:02:00\n' "$P"
    printf 'REM HIGH-DENSITY AREA\nFILE "%s (Track 3).bin" BINARY\n  TRACK 03 MODE1/2352\n    INDEX 01 00:00:00\n' "$P"
} > "$T/install/$P.cue"
touch "$T/install/$P (Track 1).bin" "$T/install/$P (Track 2).bin"
track "$T/install/$P (Track 3).bin" T1247M V1.001
plan cvs2
files 0
plan cvspro install
files 4
test -f "$T/cvspro/disc/$P.cue" && test -f "$T/cvspro/disc/$P (Track 1).bin" &&
    test -f "$T/cvspro/disc/$P (Track 2).bin" && test -f "$T/cvspro/disc/$P (Track 3).bin"

# a .gdi of Pro with a name that says nothing, or names the other game's: by its header; another game's stays
fresh
gdi "$T/install/a" disc.gdi T1247M
gdi "$T/install/other" "$P.gdi" T1211N
plan cvs2
files 0
plan cvspro install
files 4
test -f "$T/cvspro/disc/disc.gdi" && test -f "$T/cvspro/disc/track03.bin"
test -f "$T/install/other/$P.gdi"
fresh
gdi "$T/install/a" "Capcom vs SNK.gdi" T1247M
plan cvs2
files 0
plan cvspro
files 4

# Capcom vs. SNK 2's .gdi and tracks, beside Pro's in a folder of its own: as before
fresh
gdi "$T/install/2" "$S.gdi" T1249M
gdi "$T/install/pro" "$P.gdi" T1247M
plan cvs2 install
files 4
test -f "$T/cvs2/disc/$S.gdi" && test -f "$T/cvs2/disc/track03.bin"
plan cvspro install
files 4
test -f "$T/cvspro/disc/$P.gdi" && test -f "$T/cvspro/disc/track03.bin"

# the first game's discs by their headers, one at a time (T-7017D's has its number's end after it); not Capcom vs. SNK 2's
for h in T1217M T1218N "T7017D  50"; do
    fresh
    gdi "$T/install/a" "$F.gdi" "$h"
    plan cvs2
    files 0
    plan cvspro install
    files 4
    test -f "$T/cvspro/disc/track03.bin"
done

# two discs whose tracks have the same names: one goes in, the other stays whole, in one install and after it, with the
# same sheet's name too
fresh
gdi "$T/install/one" pro.gdi T1247M
gdi "$T/install/two" usa.gdi T1218N
plan cvspro install
files 4
a=$(ls "$T/cvspro/disc")
[ -f "$T/install/one/pro.gdi" ] && left=one || left=two
test "$(ls "$T/install/$left" | wc -l)" = 4
plan cvspro install
files 0
test "$a" = "$(ls "$T/cvspro/disc")"
fresh
gdi "$T/install/one" disc.gdi T1247M
plan cvspro install
gdi "$T/install/two" disc.gdi T1218N
plan cvspro install
files 0
test "$(ls "$T/install/two" | wc -l)" = 4
grep -q T1247M "$T/cvspro/disc/track03.bin"
