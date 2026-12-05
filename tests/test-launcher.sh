#!/bin/bash
# Tests the launcher with fake bundles and PATH shims. Never touches the real app or helper.
HERE=$(cd "$(dirname "$0")" && pwd); L="$HERE/../sage-advice/scripts/sage-advice-mcp.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; failn=0
ok(){ if [ "$2" = "$3" ]; then echo "PASS $1"; pass=$((pass+1)); else echo "FAIL $1: expected [$2] got [$3]"; failn=$((failn+1)); fi; }

mkbundle(){ mkdir -p "$1/Contents/Helpers"; cat > "$1/Contents/Helpers/kitchen-mcp" <<'HELPER'
#!/bin/sh
echo "FAKE-HELPER argc=$#"; for a in "$@"; do echo "arg=[$a]"; done; env | sort
HELPER
chmod +x "$1/Contents/Helpers/kitchen-mcp"; }

FAKE="$T/fake dir/Sage Advice.app"; mkbundle "$FAKE"
BASE="env -i PATH=/usr/bin:/bin HOME=$T/home"
filt(){ grep -vE '^(_|PWD|SHLVL|OLDPWD)='; }

echo "== 1 passthrough of args and environment (override)"
exp=$($BASE FOO=bar "SAGE_ADVICE_APP=$FAKE" "$FAKE/Contents/Helpers/kitchen-mcp" --client "My Bot" "x y" | filt)
got=$($BASE FOO=bar "SAGE_ADVICE_APP=$FAKE" sh "$L" --client "My Bot" "x y" | filt)
ok "args+env identical to calling helper directly" "$exp" "$got"
echo "$got" | head -4

echo "== 2 app not installed (override to missing path)"
out=$($BASE "SAGE_ADVICE_APP=$T/nope.app" sh "$L" --client x 2>"$T/err"); rc=$?
ok "exit non-zero" 1 $rc; ok "stdout empty" "" "$out"; ok "one line on stderr" 1 "$(wc -l <"$T/err" | tr -d ' ')"; cat "$T/err"

echo "== 3 helper missing"
mkdir -p "$T/nohelper/Sage Advice.app/Contents"
$BASE "SAGE_ADVICE_APP=$T/nohelper/Sage Advice.app" sh "$L" 2>"$T/err" >/dev/null; ok "exit 1" 1 $?; ok "one line" 1 "$(wc -l <"$T/err" | tr -d ' ')"
mkbundle "$T/noexec/Sage Advice.app"; chmod -x "$T/noexec/Sage Advice.app/Contents/Helpers/kitchen-mcp"
$BASE "SAGE_ADVICE_APP=$T/noexec/Sage Advice.app" sh "$L" 2>/dev/null >/dev/null; ok "non-executable helper -> exit 1" 1 $?

echo "== 4 --where and --status with override"
ok "--where prints path" "$FAKE" "$($BASE "SAGE_ADVICE_APP=$FAKE" sh "$L" --where)"
echo "status: $($BASE "SAGE_ADVICE_APP=$FAKE" sh "$L" --status | tr '\n' '|')"
$BASE "SAGE_ADVICE_APP=$T/nope.app" sh "$L" --where >/dev/null 2>&1; ok "--where missing -> 1" 1 $?

echo "== 5 shims: fake lsappinfo / mdfind / open (the real ones are never used)"
SH="$T/shims"; mkdir -p "$SH" "$T/state" "$T/home/Applications"
cat > "$SH/lsappinfo" <<SHIM
#!/bin/sh
if [ "\$1" = find ]; then [ -f "$T/state/running" ] && echo 'ASN:0x0-0x1-"Fake":'; exit 0; fi
if [ "\$1" = info ]; then [ -f "$T/state/running" ] && echo '"LSBundlePath"="'"\$(cat $T/state/runpath)"'"'; exit 0; fi
SHIM
cat > "$SH/open" <<SHIM
#!/bin/sh
echo "\$*" >> "$T/state/open.log"
[ -f "$T/state/openworks" ] && touch "$T/state/running"
exit 0
SHIM
cat > "$SH/mdfind" <<SHIM
#!/bin/sh
cat "$T/state/mdfind" 2>/dev/null
SHIM
chmod +x "$SH"/*
SB="env -i PATH=$SH:/usr/bin:/bin HOME=$T/home SAGE_ADVICE_LAUNCH_WAIT=2"
openlog(){ cat "$T/state/open.log" 2>/dev/null; }

# 5a running app found first
echo "$FAKE" > "$T/state/runpath"; touch "$T/state/running"
ok "5a running path wins" "$FAKE" "$($SB sh "$L" --where)"
ok "5a status running" "running: yes" "$($SB sh "$L" --status | sed -n 2p)"
ok "5a helper exec'd with args" "FAKE-HELPER argc=2" "$($SB sh "$L" a b | head -1)"
ok "5a no open call when running" "" "$(openlog)"
rm "$T/state/running"

# 5b spotlight: skips Trash, skips a bundle without helper, takes the first with a helper
mkbundle "$T/trash/.Trash/Sage Advice.app"; mkdir -p "$T/empty/Sage Advice.app"
printf '%s\n%s\n%s\n' "$T/trash/.Trash/Sage Advice.app" "$T/empty/Sage Advice.app" "$FAKE" > "$T/state/mdfind"
ok "5b spotlight pick" "$FAKE" "$($SB sh "$L" --where)"
ok "5b status not running" "running: no" "$($SB sh "$L" --status | sed -n 2p)"
ok "5b --where/--status start nothing" "" "$(openlog)"

# 5c installed, not running -> open -g <the bundle that was found>, wait, exec (open "works")
touch "$T/state/openworks"; echo "$FAKE" > "$T/state/runpath"
out=$($SB sh "$L" --client t | head -3 | tr '\n' ' ')
ok "5c open called as specified" "-g $FAKE" "$(openlog)"
echo "5c exec output: $out"; rm -f "$T/state/running" "$T/state/open.log"

# 5d open does nothing: waits WAIT seconds, still execs the helper
rm "$T/state/openworks"; s=$(date +%s)
out=$($SB sh "$L" z | head -1); e=$(date +%s)
ok "5d helper still exec'd" "FAKE-HELPER argc=1" "$out"; echo "5d waited $((e-s))s (limit 2)"; rm -f "$T/state/open.log"

# 5e nothing from Spotlight: fallback to ~/Applications
: > "$T/state/mdfind"; mkbundle "$T/home/Applications/Sage Advice.app"
ok "5e ~/Applications fallback" "$T/home/Applications/Sage Advice.app" "$($SB sh "$L" --where)"
rm -rf "$T/home/Applications/Sage Advice.app"

# 5f nothing anywhere (skipped if a real /Applications copy exists)
if [ ! -e "/Applications/Sage Advice.app" ]; then
  $SB sh "$L" --where 2>"$T/err" >/dev/null; ok "5f not installed -> 1" 1 $?; cat "$T/err"
  ok "5f status" "installed: no" "$($SB sh "$L" --status | sed -n 1p)"
  $SB sh "$L" >/dev/null 2>&1; ok "5f run -> 1" 1 $?
  ok "5f no open call when not installed" "" "$(openlog)"
else echo "SKIP 5f: /Applications copy exists"; fi

# 5g an override is never launched for you
rm -f "$T/state/running"; touch "$T/state/openworks"
$SB "SAGE_ADVICE_APP=$FAKE" sh "$L" >/dev/null; ok "5g override never launches" "" "$(openlog)"
echo; echo "passed=$pass failed=$failn"
