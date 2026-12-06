-- :checkhealth zeroshot

local M = {}

local health = vim.health or require("health")
local ok = health.ok or health.report_ok
local warn = health.warn or health.report_warn
local err = health.error or health.report_error
local start = health.start or health.report_start
local info = health.info or health.report_info

function M.check()
  start("zeroshot.nvim")

  if vim.fn.has("nvim-0.9") == 1 then
    ok("Neovim >= 0.9 detected")
  else
    warn("Neovim < 0.9 detected; upgrade recommended for vim.system async execution")
  end

  if vim.fn.executable("zs") == 1 then
    local ver = vim.trim(vim.fn.system({ "zs", "--version" }))
    ok("Found `zs` CLI on PATH (" .. ver .. ")")
  elseif vim.fn.executable("node") == 1 then
    local node_ver = vim.trim(vim.fn.system({ "node", "--version" }))
    ok("Found Node.js (" .. node_ver .. ") — auto-bootstrap of https://zeroshot.now/download/zs.mjs is ready")
    local cached = vim.fn.stdpath("data") .. "/zeroshot.nvim/zs.mjs"
    if vim.fn.filereadable(cached) == 1 then
      ok("Cached zs.mjs present at " .. cached)
    else
      info("zs.mjs will be downloaded automatically on first rewrite")
    end
  else
    err("Neither `zs` nor `node` found on PATH. Install Node.js 18+ or run: curl -fsSL https://zeroshot.now/install.sh | ZEROSHOT_CLI_ONLY=1 sh")
  end

  if vim.fn.executable("curl") == 1 then
    ok("curl available for CLI bootstrap")
  else
    warn("curl not found; automatic zs.mjs download requires curl")
  end

  local has_telescope = pcall(require, "telescope")
  local has_fzf = pcall(require, "fzf-lua")
  if has_telescope then
    ok("telescope.nvim detected (used for 996-lens picker)")
  elseif has_fzf then
    ok("fzf-lua detected (used for 996-lens picker)")
  else
    info("Using built-in vim.ui.select (install telescope.nvim or fzf-lua for fuzzy lens picking)")
  end

  local zs = require("zeroshot")
  if zs.config.local_mode then
    info("Local Ollama mode enabled (http://127.0.0.1:11434/v1)")
  end
end

return M
