#!/usr/bin/env bash

set -euxo pipefail

LAST_GAP=${1:-5000}

echo "Testing gaps <= $LAST_GAP"

sqlite3 gaps.db "select PRINTF('%s%c%s+%d%c',startprime,char(10),startprime,gapsize) FROM gaps WHERE gapsize <= $LAST_GAP AND gapcert != 'C' ORDER BY gapsize" > tmp/endpoints.txt

NUMS=$(wc -l < tmp/endpoints.txt)
[ -s tmp/endpoints.txt ]

# Check that pfwg64 exists
command -v pfgw64

# Preprocess to decimal form (for sage)
rm -f pfgw.ini pfgw.log pfgw.out tmp/endpoints_ints.txt
pfgw64 -od tmp/endpoints.txt | grep ':' | cut -d':' -f2 > tmp/endpoints_ints.txt

# Check that ecpp exists
command -v ecpp
ecpp -help | head -n 3

set +x
echo "Testing $NUMS with CM/ecpp (no output)"
time cat "tmp/endpoints_ints.txt" | tqdm --total $NUMS | xargs -P 8 -I {} ecpp -n "{}"

# Check that ecpp-dj exists
# See https://github.com/danaj/Math-Prime-Util-GMP
command -v ecpp-dj
ecpp-dj -help || true | head -n 3

set -x
echo "Testing $NUMS with ecpp-dj"
time cat "tmp/endpoints.txt" | tqdm --total $NUMS | xargs -P 8 -I {} ecpp-dj -q "{}"

# Third check, slowest.
#sage script/endpoint_test.sage
