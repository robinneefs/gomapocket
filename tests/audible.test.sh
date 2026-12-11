#!/bin/bash
# Run: bash tests/audible.test.sh
# audible.sh on invented streams. Real processes stand in for apps, so their
# parents can be followed.
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
sleep 30 & playing=$!     # a client that says its process on the client record only
sleep 30 & paused=$!      # one that is corked
sleep 30 & muted=$!       # one that is muted
sleep 30 & direct=$!      # one that says it on the stream itself
trap 'kill $playing $paused $muted $direct 2>/dev/null' EXIT

export AUDIBLE_CLIENTS="[{\"index\":7,\"properties\":{\"pipewire.sec.pid\":\"$playing\"}},{\"index\":8,\"properties\":{\"application.process.id\":\"$paused\"}},{\"index\":9,\"properties\":{\"application.process.id\":\"$muted\"}}]"
export AUDIBLE_STREAMS="[
  {\"client\":\"7\",\"corked\":false,\"mute\":false,\"properties\":{}},
  {\"client\":\"8\",\"corked\":true,\"mute\":false,\"properties\":{}},
  {\"client\":\"9\",\"corked\":false,\"mute\":true,\"properties\":{}},
  {\"client\":\"99\",\"corked\":false,\"mute\":false,\"properties\":{\"application.process.id\":\"$direct\"}}]"

out=" $(bash "$here/audible.sh") "
fail=0
check() { if [[ $2 == yes && $out == *" $1 "* ]] || [[ $2 == no && $out != *" $1 "* ]]; then echo "ok   $3"; else echo "FAIL $3 (got:$out)"; fail=1; fi; }
check "$playing" yes "a stream is found through its client"
check "$direct" yes "a stream that names its own process"
check "$paused" no "a paused stream is not sound"
check "$muted" no "a muted stream is not sound"
check "$$" yes "the parents of a playing process count too (this test's shell)"

AUDIBLE_STREAMS='[]' AUDIBLE_CLIENTS='[]' bash "$here/audible.sh" | grep -q . && { echo "FAIL nothing playing prints nothing"; fail=1; } || echo "ok   nothing playing prints nothing"
exit $fail
