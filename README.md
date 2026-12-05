# Sage Advice assistant plugin

A plugin for Claude Code and OpenAI Codex that connects your AI assistant to **Sage Advice**, a cookbook app for Mac, iPhone and iPad. With it, an assistant on your Mac can save a recipe you worked out together straight into your cookbook, with a picture, and it shows up on your phone.

**Status:** Sage Advice is not publicly available yet. This plugin does nothing without the Mac app.

## What it does

- Adds the Sage Advice tools to your assistant: search and read recipes, check a recipe before saving, create and revise recipes, add notes, add or change a recipe's picture, and ask the app to sync.
- Adds a skill that teaches the assistant the recipe format and how to report honestly whether a change has reached your other devices.
- Adds a setup skill that checks whether the app is installed, running and allowed, and tells you what to do next.

## What it does not do

- It holds no recipes, no password and no secret, and it never downloads or installs anything.
- It cannot connect on its own. **The first time an assistant connects, Sage Advice asks you to Allow it** and you choose what it may do: Read, Write, Publish. You can revoke it at any time on the app's Assistants page.
- An assistant can never delete or archive recipes, change favorites, shopping lists or cooking sessions, or mark a recipe as tested. Everything it writes is kept in the recipe's history under its name, and any earlier version can be restored.

## Requirements

- A Mac with the Sage Advice app installed. The app must be running; the plugin starts it in the background if it is closed.
- Claude Code or OpenAI Codex.

## Install in Claude Code

```
claude plugin marketplace add LantermanL/sage-advice-plugin
claude plugin install sage-advice@sage-advice-plugins
```

Start a new session (sessions that were already open do not see the plugin), then run `/sage-advice:setup`.

Remove it: `claude plugin uninstall sage-advice@sage-advice-plugins`, then `claude plugin marketplace remove sage-advice-plugins`.

## Install in Codex

```
codex plugin marketplace add LantermanL/sage-advice-plugin
codex plugin add sage-advice@sage-advice-plugins
```

Then **start a new chat** and ask it to run the Sage Advice setup skill. Chats that were already open when the plugin was installed do not get its tools; restart Codex or the ChatGPT desktop app if a new chat does not see them either.

Remove it: `codex plugin remove sage-advice@sage-advice-plugins`, then `codex plugin marketplace remove sage-advice-plugins`.

## Or just ask your assistant

Paste this to an assistant that can run commands:

> Please install the Sage Advice plugin from the GitHub repository LantermanL/sage-advice-plugin (marketplace `sage-advice-plugins`, plugin `sage-advice`), then tell me to start a new chat, because chats that were already open will not see the new tools. In the new chat, run its setup. I will click Allow in the Sage Advice app.

## How it finds the app

The plugin's connection runs a small script, `sage-advice/scripts/sage-advice-mcp.sh`, which looks for a running copy of Sage Advice, then in Applications, then anywhere on the Mac, and hands over to the helper program inside the app. Nothing in it depends on where the app is installed.

## License

MIT. See `LICENSE`. The license covers this plugin, not the Sage Advice app.
