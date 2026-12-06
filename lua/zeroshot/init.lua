-- zeroshot.nvim — Instant AI text rewriting inside Neovim across 996 lenses.
-- https://zeroshot.now

local M = {}

M.config = {
  lens = "polish",
  local_mode = false,
  model = nil,
  voice = nil,
  app = "neovim",
  api = nil,
  zs_bin = nil,
  auto_bootstrap = true,
  picker = "auto", -- "auto" | "telescope" | "fzf-lua" | "select"
  keymap = "<leader>zs",
  picker_keymap = "<leader>zl",
  suggest_keymap = "<leader>zS",
  timeout_ms = 30000,
}

local DOWNLOAD_URL = "https://zeroshot.now/download/zs.mjs"

local function cache_script_path()
  local data_dir = vim.fn.stdpath("data") .. "/zeroshot.nvim"
  return data_dir .. "/zs.mjs"
end

function M.resolve_cmd()
  if M.config.zs_bin and vim.fn.executable(M.config.zs_bin) == 1 then
    return { M.config.zs_bin }, nil
  end
  if vim.fn.executable("zs") == 1 then
    return { "zs" }, nil
  end

  local home = vim.env.HOME or ""
  for _, candidate in ipairs({ home .. "/.zeroshot/bin/zs", home .. "/.local/bin/zs" }) do
    if candidate ~= "" and vim.fn.executable(candidate) == 1 then
      return { candidate }, nil
    end
  end

  if vim.fn.executable("node") ~= 1 then
    return nil, "Node.js (>=18) is required. Install Node or run: curl -fsSL https://zeroshot.now/install.sh | ZEROSHOT_CLI_ONLY=1 sh"
  end

  local script = cache_script_path()
  if vim.fn.filereadable(script) == 1 then
    return { "node", script }, nil
  end

  if not M.config.auto_bootstrap then
    return nil, "Zero Shot CLI (`zs`) not found and auto_bootstrap is disabled."
  end

  local dir = vim.fn.fnamemodify(script, ":h")
  vim.fn.mkdir(dir, "p")
  local tmp = script .. ".tmp"
  local curl_out = vim.fn.system({ "curl", "-fsSL", DOWNLOAD_URL, "-o", tmp })
  if vim.v.shell_error ~= 0 then
    pcall(vim.fn.delete, tmp)
    return nil, "Failed to bootstrap zs.mjs from " .. DOWNLOAD_URL .. ": " .. curl_out
  end
  vim.fn.rename(tmp, script)
  return { "node", script }, nil
end

function M.build_args(opts)
  opts = opts or {}
  local args = {}
  if opts.instruction and opts.instruction ~= "" then
    table.insert(args, "-i")
    table.insert(args, opts.instruction)
  else
    table.insert(args, "-l")
    table.insert(args, opts.lens or M.config.lens or "polish")
  end

  table.insert(args, "--app")
  table.insert(args, opts.app or M.config.app or "neovim")

  if opts.local_mode ~= nil then
    if opts.local_mode then
      table.insert(args, "--local")
    end
  elseif M.config.local_mode then
    table.insert(args, "--local")
  end

  local model = opts.model or M.config.model
  if model and model ~= "" then
    table.insert(args, "--model")
    table.insert(args, model)
  end

  local voice = opts.voice or M.config.voice
  if voice and voice ~= "" then
    table.insert(args, "--voice")
    table.insert(args, voice)
  end

  local api = opts.api or M.config.api
  if api and api ~= "" then
    table.insert(args, "--api")
    table.insert(args, api)
  end

  return args
end

local function run_async(full_cmd, stdin_text, callback)
  if vim.system then
    vim.system(full_cmd, { stdin = stdin_text, text = true, timeout = M.config.timeout_ms }, function(res)
      vim.schedule(function()
        callback(res.code, res.stdout or "", res.stderr or "")
      end)
    end)
    return
  end

  local stdout_chunks = {}
  local stderr_chunks = {}
  local job = vim.fn.jobstart(full_cmd, {
    stdout_buffered = true,
    stderr_buffered = true,
    on_stdout = function(_, data)
      if data then
        stdout_chunks = data
      end
    end,
    on_stderr = function(_, data)
      if data then
        stderr_chunks = data
      end
    end,
    on_exit = function(_, code)
      vim.schedule(function()
        callback(code, table.concat(stdout_chunks, "\n"), table.concat(stderr_chunks, "\n"))
      end)
    end,
  })
  if job <= 0 then
    callback(1, "", "Failed to start job for Zero Shot CLI")
    return
  end
  vim.fn.chansend(job, stdin_text)
  vim.fn.chanclose(job, "stdin")
end

local function common_indent(lines)
  local min_indent = nil
  for _, line in ipairs(lines) do
    if line:match("%S") then
      local ws = line:match("^(%s*)") or ""
      if min_indent == nil or #ws < #min_indent then
        min_indent = ws
      end
    end
  end
  return min_indent or ""
end

local function strip_trailing_newlines(text)
  return (text:gsub("\r\n", "\n"):gsub("\n+$", ""))
end

function M.rewrite_range(bufnr, line1, line2, opts)
  opts = opts or {}
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local lines = vim.api.nvim_buf_get_lines(bufnr, line1 - 1, line2, false)
  if #lines == 0 then
    vim.notify("[zeroshot] Selection is empty.", vim.log.levels.WARN)
    return
  end

  local base_cmd, err = M.resolve_cmd()
  if not base_cmd then
    vim.notify("[zeroshot] " .. err, vim.log.levels.ERROR)
    return
  end

  local indent = common_indent(lines)
  local stripped = {}
  for _, l in ipairs(lines) do
    if #indent > 0 and l:sub(1, #indent) == indent then
      table.insert(stripped, l:sub(#indent + 1))
    else
      table.insert(stripped, l)
    end
  end
  local input_text = table.concat(stripped, "\n")

  local full_cmd = vim.list_extend(vim.deepcopy(base_cmd), M.build_args(opts))
  local label = opts.instruction and "custom instruction" or (opts.lens or M.config.lens)
  local initial_tick = vim.api.nvim_buf_get_changedtick(bufnr)
  vim.notify("[zeroshot] Rewriting with '" .. label .. "'...", vim.log.levels.INFO)

  run_async(full_cmd, input_text, function(code, stdout, stderr)
    if code ~= 0 then
      local msg = (stderr ~= "" and stderr) or ("zs exited with code " .. tostring(code))
      vim.notify("[zeroshot] Rewrite failed: " .. msg, vim.log.levels.ERROR)
      return
    end

    local cleaned = strip_trailing_newlines(stdout)
    if cleaned == "" then
      vim.notify("[zeroshot] Empty response from Zero Shot.", vim.log.levels.WARN)
      return
    end

    if not vim.api.nvim_buf_is_valid(bufnr) then
      return
    end
    if vim.api.nvim_buf_get_changedtick(bufnr) ~= initial_tick then
      vim.notify("[zeroshot] Buffer changed while rewrite was in flight; skipped overwrite to avoid corrupting lines.", vim.log.levels.WARN)
      return
    end

    local out_lines = vim.split(cleaned, "\n", { plain = true })
    if #indent > 0 then
      for i, l in ipairs(out_lines) do
        if l ~= "" then
          out_lines[i] = indent .. l
        end
      end
    end

    vim.api.nvim_buf_set_lines(bufnr, line1 - 1, line2, false, out_lines)
    vim.notify("[zeroshot] Replaced lines " .. line1 .. "-" .. line2 .. " (" .. label .. ")", vim.log.levels.INFO)
  end)
end

function M.rewrite_visual(opts)
  local start_line = vim.fn.line("'<")
  local end_line = vim.fn.line("'>")
  if start_line <= 0 or end_line <= 0 then
    start_line = vim.fn.line(".")
    end_line = start_line
  end
  if start_line > end_line then
    start_line, end_line = end_line, start_line
  end
  M.rewrite_range(vim.api.nvim_get_current_buf(), start_line, end_line, opts)
end

function M.pick_lens(opts)
  require("zeroshot.picker").pick_lens(opts)
end

function M.suggest_for_range(line1, line2)
  require("zeroshot.picker").suggest_for_range(line1, line2)
end

function M.setup(opts)
  M.config = vim.tbl_deep_extend("force", M.config, opts or {})

  if M.config.keymap and M.config.keymap ~= false then
    vim.keymap.set("v", M.config.keymap, ":ZeroShot<CR>", { desc = "Zero Shot: Rewrite selection", silent = true })
    vim.keymap.set("n", M.config.keymap, "<cmd>ZeroShot<CR>", { desc = "Zero Shot: Rewrite current line", silent = true })
  end

  if M.config.picker_keymap and M.config.picker_keymap ~= false then
    vim.keymap.set({ "n", "v" }, M.config.picker_keymap, ":ZeroShotLenses<CR>", { desc = "Zero Shot: Pick from 996 lenses", silent = true })
  end

  if M.config.suggest_keymap and M.config.suggest_keymap ~= false then
    vim.keymap.set({ "n", "v" }, M.config.suggest_keymap, ":ZeroShotSuggest<CR>", { desc = "Zero Shot: Suggest best lenses", silent = true })
  end
end

return M
