#!/bin/bash
# Usage: _assets/dump.sh <js file> <seconds> [launch args...]  — prints what the page script returned.
SIM=${SIM:-booted}
JS="0, $(cat "$1")"; WAIT=$2; shift 2
DIR=$(xcrun simctl get_app_container $SIM ${FEEDOM_BUNDLE:-app.feedom.ios.team} data)
rm -f "$DIR/tmp/feedom-dump.txt"
xcrun simctl terminate $SIM ${FEEDOM_BUNDLE:-app.feedom.ios.team} 2>/dev/null
xcrun simctl launch $SIM ${FEEDOM_BUNDLE:-app.feedom.ios.team} "$@" -feedomDump "$JS" -feedomDumpDelay $((WAIT-3)) >/dev/null
sleep $WAIT
cat "$DIR/tmp/feedom-dump.txt" 2>/dev/null || echo "(no dump)"
