#!/usr/bin/env bash

set -euo pipefail

LAST_GAP=${1:-5000}

echo "Testing gaps <= $LAST_GAP"

sqlite3 gaps.db "select PRINTF('%s%c%s+%d%c',startprime,char(10),startprime,gapsize) FROM gaps WHERE gapsize <= $LAST_GAP AND gapcert != 'C' ORDER BY gapsize" > tmp/endpoints.txt

NUMS=$(wc -l < tmp/endpoints.txt)
echo "Found $NUMS 'D' gaps <= $LAST_GAP"
[ -s tmp/endpoints.txt ]

# Check that pfwg64 exists
echo "Checking for pfgw64"
command -v pfgw64

# Preprocess to decimal form (for sage)
rm -f pfgw.ini pfgw.log pfgw.out tmp/endpoints_ints.txt
pfgw64 -od tmp/endpoints.txt | grep ':' | cut -d':' -f2 > tmp/endpoints_ints.txt

# Check that ecpp exists
echo "Checking for ecpp"
command -v ecpp
ecpp -help | head -n 3

echo "Testing $NUMS with CM/ecpp (no output)"
time cat "tmp/endpoints_ints.txt" | xargs -P 8 -I {} sh -c "ecpp -n '{}' && echo 'PRIME'" | tqdm --total $NUMS | wc

# Check that ecpp-dj exists
# See https://github.com/danaj/Math-Prime-Util-GMP
echo "Checking for ecpp-dj"
command -v ecpp-dj
(ecpp-dj -help || true) | head -n 3

set -x
echo "Testing $NUMS with ecpp-dj"
time cat "tmp/endpoints.txt" | xargs -P 8 -I {} ecpp-dj "{}" | tqdm --total $NUMS | wc

# Third check, slowest.
#sage script/endpoint_test.sage

echo "VERIFIED"

LAST_LINE=$(sed -n "/VALUES($LAST_GAP/{=;q}" allgaps.sql)
echo "Would edit up to $LAST_LINE";
if [[ -z "$LAST_LINE" ]]; then
    echo "Didn't find last line make edit manually"
    exit 1;
fi

if (( 2 * $LAST_LINE < $LAST_GAP || $LAST_LINE > $LAST_GAP)); then
    echo "$LAST_LINE seems sus";
    exit 1;
fi

echo "Modifying allgaps.sql inplace"
sed -i "1,${LAST_LINE}s/'D','/'C','/" allgaps.sql
git diff --stat allgaps.sql
