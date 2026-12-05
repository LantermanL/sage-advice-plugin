---
name: setup
description: Check whether Sage Advice is installed, running and reachable by the assistant, and tell the person in plain words what to do next. Use when the person asks to set up, connect or check Sage Advice, or when the Sage Advice tools are missing, fail to connect, or ask for permission. In Claude Code run it as /sage-advice:setup.
---

# Set up Sage Advice for this assistant

Check three things in order and stop at the first one that is not ready. Say plainly what to do next. You never install, download or change anything yourself.

```
# ---- MAINTAINERS: set this when Sage Advice has a Mac App Store id ----
APP_STORE_ID=
# (digits only, for example 1234567890). Leave empty until the app is listed.
# ------------------------------------------------------------------------
```

## 1. Is it installed?
Run the plugin's launcher in report mode (it starts nothing):
`"${CLAUDE_PLUGIN_ROOT}/scripts/sage-advice-mcp.sh" --status`
If that text shows up unexpanded, use the same script two folders above this SKILL.md, in `scripts/`. It prints `installed:`, `running:`, `path:` and `found-by:` lines.

If `installed: no`:
- While `APP_STORE_ID` above is empty, say exactly: "Install Sage Advice from the Mac App Store, then run this again." Do not open anything and do not make up a link.
- Once `APP_STORE_ID` is set, tell the person you are opening the app's Mac App Store page, run `open "macappstore://apps.apple.com/app/id<APP_STORE_ID>"`, and say: "Install Sage Advice from the Mac App Store, then run this again."
Then stop.

## 2. Is it running?
If `running: no`: tell the person to open Sage Advice on this Mac and keep it open (the assistant connection only works while the app runs; the plugin also tries to start it in the background when it connects). Then stop and ask them to run this again.

## 3. Is it reachable and allowed?
Call the `search_recipes` tool with `{ "limit": 1 }` (read only; it changes nothing). The first call from a new assistant makes the app show an Allow prompt. Read the answer:
- **Recipes or an empty list came back:** ready. Say so, and mention that saving recipes needs the Write permission and making them live needs Publish; if a later write fails with `forbidden_scope`, they can change the permissions on the Assistants page.
- **"waiting for the person to allow this assistant":** tell them to open Sage Advice and click Allow on the prompt, or on the Assistants page, choosing Read, Write and Publish as they wish (Write is needed to save recipes). Then ask them to run this again. Do not retry in a loop.
- **declined:** they said no earlier. They can allow it on the Assistants page; do not ask again or work around it.
- **Assistant access is switched off / not accepting assistants (`access_off`):** ask them to turn on "Allow assistant access" in Sage Advice. If the message says new assistants are not being accepted, ask them to turn on "Allow assistants to ask to connect".
- **`host_unavailable`:** the app is not running; go back to step 2.
- **`unauthorized` or `revoked`:** access was reset; they should click Allow again when the app asks.
- **Busy or rate limited:** wait a few minutes and run this again.
- **The Sage Advice tools are not available at all, or the server failed to start:** a chat that was already open when the plugin was installed usually cannot see its tools. Tell the person to **start a new chat** (or a new session) and ask again there; this is the most common cause right after installing. If a new chat does not help, the plugin may not be enabled or loaded: ask them to restart the assistant (in Claude Code, `/reload-plugins`; check `/mcp` for `plugin:sage-advice:kitchen`). If a one-line message about Sage Advice not being installed appears, go back to step 1.

Finish with one sentence saying what is ready and what, if anything, the person must do next.
