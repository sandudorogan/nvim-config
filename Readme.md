# ✨ Sandu's Neovim Setup ✨

Welcome! I'm glad you've found your way here. This Neovim configuration is something I've put together to make coding feel effortless and enjoyable. It blends speed, functionality, and a clean aesthetic to keep you productive without distractions. If you like your coding environment fast, smart, and stylish, this setup might just become your favorite.

## 🚀 What You'll Find

- 🧩 **Clear and Simple Organization** - Modular setup that's easy to adjust
- ⚡ **Instant Performance** - Plugins that load on-demand, keeping things swift
- 🔍 **Intelligent Code Assistance** - Language Server Protocol (LSP) for deep, contextual code understanding
- 🌲 **Enhanced Syntax Highlighting** - Treesitter for clear, accurate visuals even in complex files
- 🐙 **Integrated Git Workflow** - Manage your code effortlessly within the editor
- ✨ **Automatic Code Formatting** - Keeps your code clean automatically, letting you focus on coding
- 🛠️ **Efficient Text Editing** - Handy tools to make text manipulation smooth and intuitive
- 🎨 **Visual Comfort** - A thoughtfully designed UI that's pleasant for long coding sessions

## 📸 See It in Action

Take a quick peek at how it looks:

<div align="center">
  <div style="display: flex; flex-wrap: wrap; gap: 10px; justify-content: center">
    <img src="./images/SCR-20250228-cbxt.png" width="49%" alt="Editor in action" />
    <img src="./images/SCR-20250228-cdey.png" width="49%" alt="LSP features" />
    <img src="./images/SCR-20250228-caxp.png" width="49%" alt="File navigation" />
    <img src="./images/SCR-20250228-cbkf.png" width="49%" alt="Terminal integration" />
  </div>
</div>

> _Function meets aesthetics for the ultimate coding experience!_

## Getting Started

1. Clone this repo into your Neovim configuration folder:

```bash
git clone git@github.com:sandudorogan/nvim-config.git ~/.config/nvim
```

2. Follow dependency instructions listed in [init.lua](./lua/sandu/core/init.lua).

3. Launch Neovim—plugins will install automatically on your first run.

## Configuration Structure

- `init.lua`: The main configuration entry point
- `lua/sandu/core/`: Core settings like options, key mappings, and autocommands
  - `options.lua`: Customize Neovim settings
  - `keymaps.lua`: Set your preferred shortcuts
  - `groups.lua`: Organize automated commands
- `lua/sandu/ai/`: Agent review flow (`:AiReview` and the per-repo socket hooks talk to)
- `lua/sandu/plugins/`: Plugin-specific configurations
- `after/queries/`: Custom queries for Treesitter

## 💎 Plugin Highlights

These plugins really elevate the experience:

- 🧠 **LSP** - Smart, contextual coding assistance
- 🌳 **Treesitter** - Accurate and advanced syntax highlighting
- 🔭 **Telescope** - Lightning-fast search capabilities
- 🤖 **Copilot & CodeCompanion** - AI-powered coding support
- ✨ **Conform.nvim** - Effortless code formatting across many languages
- 🧰 **Mini.nvim Toolkit**:
  - Powerful text-editing features
  - Intelligent bracket auto-pairing
  - Quick text wrapping and surrounding
  - AI-driven text manipulation

## 🤖 Reviewing an Agent's Changes

When Claude Code finishes a turn it nudges Neovim to open what it touched: a tab per changed file with the cursor on the first hunk, plus a quickfix list of every hunk so `]q` walks the whole changeset. `<leader>ar` opens it on demand.

```
  SessionStart hook ──▶ ai-review-base        git stash create, so your own
                        ai-review-untracked   uncommitted work stays out
  Stop hook ──────────▶ ai-review.sock-path ──▶ socket ──▶ :AiReview
```

### Worktrees

Those stamp files live in the repo's git dir, which for a worktree is its own `.git/worktrees/<name>/`, so every worktree reviews itself and nothing leaks between them. The socket sits in Neovim's run directory rather than the git dir, because worktree paths run past the 104-byte limit on unix socket paths; `ai-review.sock-path` names it.

Reviews use the current repo by default. An explicit worktree review uses its stamped base or the commit it forked from, so the diff includes committed and uncommitted changes.

`:AiReview {dir}` targets a worktree explicitly and `:AiReview!` rebuilds a changeset that has not moved.

Ask about what you're reading with `<leader>ams` (selection → CodeCompanion), or `/ai_changes` in a chat to hand over the whole diff. That chat answers questions; it cannot touch the agent's branch.

To make the agent fix something, comment on it instead. `<leader>an` asks for a note and sends it straight into the running Claude terminal:

```
  ]q            jump to the change
  <leader>an    write the note        (or select lines first for a range)

  claude receives:
    review comment on /w/iprally/api/core.clj:143 — this swallows the error
```

The agent fixes it on its own branch, the Stop hook fires, and the review reopens with the fix.

The Neovim side is agent-agnostic, so another agent only needs one more trigger script:

| Agent | Where its hooks live |
| --- | --- |
| Claude Code | `~/.claude/settings.json` — `SessionStart`, `Stop` |
| Codex | `~/.codex/config.toml` — `notify`, a single slot, so chain rather than replace |
| Cursor | `~/.cursor/hooks.json` |

## ✏️ Make It Yours

This setup is intended as your starting point—feel free to personalize it:

- Adjust core settings in `lua/sandu/core/`
- Add or remove plugins in `lua/sandu/plugins/`
- Customize the visual theme to fit your style

The best coding environment feels natural, like an extension of your own thought process. Enjoy creating yours! 💻✨
