#!/bin/sh
# Launcher for the Sage Advice assistant bridge (kitchen-mcp).
#
# The plugin's MCP server entry runs this script. It finds the Sage Advice Mac app,
# starts the app in the background if it is installed but not running, then replaces
# itself (exec) with the app's own helper, Contents/Helpers/kitchen-mcp, passing every
# argument and the whole environment through unchanged. It never downloads or installs
# anything, and it never reads inside ~/Library/Containers (only the helper does that).
#
# Launcher-only options (recognised only as the FIRST argument, never passed on):
#   --where    print the app bundle path that would be used, then exit; starts nothing
#   --status   print installed / running / path / found-by, then exit; starts nothing
#
# Environment (read by this script only, none is exported to the helper):
#   SAGE_ADVICE_APP          path of a Sage Advice.app bundle; overrides the search and
#                            is never launched for you (meant for tests and other builds)
#   SAGE_ADVICE_LAUNCH_WAIT  seconds to wait for the app after starting it (default 8)

BUNDLE_ID="com.lantermanlabs.kitchen.mac"
HELPER_REL="Contents/Helpers/kitchen-mcp"
WAIT="${SAGE_ADVICE_LAUNCH_WAIT:-8}"

fail() {
    printf '%s\n' "Sage Advice is not installed on this Mac, or its helper program is missing, so the assistant cannot reach your recipes: run the Sage Advice plugin's setup command (/sage-advice:setup in Claude Code, the setup skill in Codex) to see what to do next." >&2
    exit 1
}

has_helper() { [ -n "$1" ] && [ -x "$1/$HELPER_REL" ]; }

# Bundle path of a running copy of the app (LaunchServices knows it only while it runs), or
# nothing. If several copies run, the first one that has the helper is used.
running_path() {
    for asn in $(lsappinfo find "bundleid=$BUNDLE_ID" 2>/dev/null); do
        p=$(lsappinfo info -only bundlepath "$asn" 2>/dev/null |
            sed -n '1s/^"LSBundlePath"="\(.*\)"$/\1/p')
        if has_helper "$p"; then printf '%s\n' "$p"; return 0; fi
    done
}

# First Spotlight result for the bundle id that has the helper (skips the Trash).
spotlight_path() {
    mdfind "kMDItemCFBundleIdentifier == '$BUNDLE_ID'" 2>/dev/null |
        while IFS= read -r p; do
            case "$p" in */.Trash/*) continue ;; esac
            if has_helper "$p"; then printf '%s\n' "$p"; break; fi
        done
}

APP=""
FOUND_BY="none"
RUN_NOW=$(running_path)

if [ -n "${SAGE_ADVICE_APP:-}" ]; then
    if has_helper "$SAGE_ADVICE_APP"; then APP="$SAGE_ADVICE_APP"; FOUND_BY="override"; fi
else
    if has_helper "$RUN_NOW"; then
        APP="$RUN_NOW"; FOUND_BY="running"
    else
        # The normal install places first, so a stray copy elsewhere (a backup, a build folder) is never preferred.
        if has_helper "/Applications/Sage Advice.app"; then
            APP="/Applications/Sage Advice.app"; FOUND_BY="applications"
        elif has_helper "$HOME/Applications/Sage Advice.app"; then
            APP="$HOME/Applications/Sage Advice.app"; FOUND_BY="applications"
        else
            p=$(spotlight_path)
            if has_helper "$p"; then APP="$p"; FOUND_BY="spotlight"; fi
        fi
    fi
fi

case "${1:-}" in
    --where)
        [ -n "$APP" ] || fail
        printf '%s\n' "$APP"
        exit 0
        ;;
    --status)
        if [ -n "$APP" ]; then echo "installed: yes"; else echo "installed: no"; fi
        if [ -n "$RUN_NOW" ]; then echo "running: yes"; else echo "running: no"; fi
        echo "path: $APP"
        echo "found-by: $FOUND_BY"
        exit 0
        ;;
esac

[ -n "$APP" ] || fail

# Installed but not running: start it in the background (not brought to the front).
# An explicit SAGE_ADVICE_APP is never launched here.
if [ -z "$RUN_NOW" ] && [ "$FOUND_BY" != "override" ]; then
    # By path, so the copy that was found is the copy that starts (several copies can share the bundle id).
    open -g "$APP" >/dev/null 2>&1 || open -g -b "$BUNDLE_ID" >/dev/null 2>&1
    i=0
    while [ "$i" -lt "$WAIT" ]; do
        [ -n "$(running_path)" ] && break
        sleep 1
        i=$((i + 1))
    done
fi

# If the app still is not up, the helper itself answers "host_unavailable" on every call.
exec "$APP/$HELPER_REL" "$@"
