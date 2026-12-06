<!-- zeroshot-brand-header:start -->
<div align="center">
  <a href="https://zeroshot.now">
    <img src="https://zeroshot.now/logo-512.png" alt="Zero Shot" width="88" height="88" />
  </a>
  <h1>zeroshot.nvim</h1>
  <p>
    <a href="https://zeroshot.now"><img src="https://api.zeroshot.now/badge/lenses.svg" alt="Zero Shot 996 Lenses" /></a>
    <a href="https://zeroshot.now/demo"><img src="https://img.shields.io/badge/Try_Live_Demo-zeroshot.now-00e5ff?style=flat&labelColor=0b0f17" alt="Try Live Demo" /></a>
    <a href="https://api.zeroshot.now/mcp"><img src="https://img.shields.io/badge/MCP-Streamable_HTTP-ff2bd6?style=flat&labelColor=0b0f17" alt="Zero Shot MCP" /></a>
  </p>
  <p>
    <a href="https://zeroshot.now"><strong>zeroshot.now</strong></a> ·
    <a href="https://zeroshot.now/demo">Live Demo</a> ·
    <a href="https://zeroshot.now/lenses">996 Lenses</a> ·
    <a href="https://zeroshot.now/setup">Setup</a> ·
    <a href="https://zeroshot.now/agents">MCP &amp; Agents</a>
  </p>
  <p>
    <a href="https://zeroshot.now">
      <img src="https://zeroshot.now/og-zeroshot.png" alt="Zero Shot — Transform text anywhere with one hotkey (Alt+Shift+Z)" width="760" />
    </a>
  </p>
</div>
<!-- zeroshot-brand-header:end -->

Lightweight Neovim plugin for **[Zero Shot](https://zeroshot.now)** — rewrite visual selections, docstrings, PR notes, and prose in-place across **996 specialized lenses** with Telescope, `fzf-lua`, or `vim.ui.select` picking and optional **$0 local Ollama mode**.

## Features

- **Visual-selection in-place rewrite (`<leader>zs`)** preserving indentation and Neovim undo history
- **996-lens fuzzy picker (`<leader>zl`)** with automatic **Telescope → `fzf-lua` → `vim.ui.select`** support
- **Smart lens suggestions (`<leader>zS`)** powered by `zs suggest --json`
- **Zero-friction CLI bootstrap:** uses `zs` on `PATH` if installed, or automatically downloads `https://zeroshot.now/download/zs.mjs` on first use (requires Node.js 18+)
- **Built-in `:checkhealth zeroshot`** diagnostics
- **100% offline Ollama mode** (`local_mode = true`)

## Install (`lazy.nvim`)

```lua
{
  "MikeClintonAI/zeroshot.nvim",
  opts = {
    lens = "polish",
    -- local_mode = true,     -- Uncomment for $0 offline Ollama
    -- model = "qwen2.5:7b",
  },
}
```

## Commands & Default Keymaps

| Keymap | Command | Action |
|---|---|---|
| `<leader>zs` (Visual / Normal) | `:ZeroShot [lens]` | Rewrite selection or current line in-place |
| `<leader>zl` (Visual / Normal) | `:ZeroShotLenses` | Open 996-lens picker (Telescope / fzf-lua / `vim.ui.select`) |
| `<leader>zS` (Visual / Normal) | `:ZeroShotSuggest` | Suggest best lenses for the selected text |
| — | `:ZeroShotAsk <instruction>` | Rewrite with a one-shot custom instruction |
| — | `:checkhealth zeroshot` | Verify Node, `zs` CLI, and picker integrations |

## CLI Authentication

For 50 free transforms and synced Voice DNA:

```bash
curl -fsSL https://zeroshot.now/install.sh | ZEROSHOT_CLI_ONLY=1 sh
zs login
```

Or enable `local_mode = true` in `setup()` to run completely offline through Ollama (`http://127.0.0.1:11434/v1`).

## License

MIT — see [LICENSE](./LICENSE).
