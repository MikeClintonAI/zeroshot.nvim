-- zeroshot.nvim lens picker supporting Telescope, fzf-lua, and vim.ui.select.

local M = {}
local cached_lenses = nil

local function format_lens(lens)
  local id = lens.id or lens.lens_id or "polish"
  local label = lens.label or id
  local category = lens.category or "General"
  local desc = lens.description or ""
  return string.format("%-24s [%s] %s — %s", id, category, label, desc)
end

local function fetch_lenses_sync()
  if cached_lenses and #cached_lenses > 0 then
    return cached_lenses, nil
  end
  local zs = require("zeroshot")
  local base_cmd, err = zs.resolve_cmd()
  if not base_cmd then
    return nil, err
  end
  local cmd = vim.list_extend(vim.deepcopy(base_cmd), { "lenses", "--json", "--limit", "1000" })
  local raw = vim.fn.system(cmd)
  if vim.v.shell_error ~= 0 then
    return nil, "Failed to load Zero Shot lens catalog: " .. raw
  end
  local ok, decoded = pcall(vim.json.decode, raw)
  if not ok or type(decoded) ~= "table" then
    return nil, "Invalid JSON from `zs lenses --json`"
  end
  local list = vim.islist and vim.islist(decoded) and decoded or (decoded.lenses or decoded)
  cached_lenses = list
  return list, nil
end

local function open_picker(lenses, title, on_select)
  local zs = require("zeroshot")
  local pref = zs.config.picker or "auto"

  -- 1. Telescope
  if pref == "auto" or pref == "telescope" then
    local ok_pickers, pickers = pcall(require, "telescope.pickers")
    if ok_pickers then
      local finders = require("telescope.finders")
      local conf = require("telescope.config").values
      local actions = require("telescope.actions")
      local action_state = require("telescope.actions.state")

      pickers.new({}, {
        prompt_title = title,
        finder = finders.new_table({
          results = lenses,
          entry_maker = function(lens)
            local display = format_lens(lens)
            return {
              value = lens,
              display = display,
              ordinal = (lens.id or "") .. " " .. (lens.label or "") .. " " .. (lens.category or "") .. " " .. (lens.description or ""),
            }
          end,
        }),
        sorter = conf.generic_sorter({}),
        attach_mappings = function(prompt_bufnr)
          actions.select_default:replace(function()
            actions.close(prompt_bufnr)
            local selection = action_state.get_selected_entry()
            if selection and selection.value then
              on_select(selection.value)
            end
          end)
          return true
        end,
      }):find()
      return
    end
  end

  -- 2. fzf-lua
  if pref == "auto" or pref == "fzf-lua" then
    local ok_fzf, fzf = pcall(require, "fzf-lua")
    if ok_fzf then
      local map = {}
      local entries = {}
      for _, lens in ipairs(lenses) do
        local line = format_lens(lens)
        map[line] = lens
        table.insert(entries, line)
      end
      fzf.fzf_exec(entries, {
        prompt = title .. "> ",
        actions = {
          ["default"] = function(selected)
            if selected and selected[1] and map[selected[1]] then
              on_select(map[selected[1]])
            end
          end,
        },
      })
      return
    end
  end

  -- 3. Built-in vim.ui.select fallback
  vim.ui.select(lenses, {
    prompt = title,
    format_item = format_lens,
  }, function(choice)
    if choice then
      on_select(choice)
    end
  end)
end

function M.pick_lens(opts)
  opts = opts or {}
  local lenses, err = fetch_lenses_sync()
  if not lenses then
    vim.notify("[zeroshot] " .. err, vim.log.levels.ERROR)
    return
  end

  local bufnr = opts.bufnr or vim.api.nvim_get_current_buf()
  local line1 = opts.line1
  local line2 = opts.line2

  open_picker(lenses, "Zero Shot Lenses (996)", function(lens)
    local id = lens.id or lens.lens_id
    local zs = require("zeroshot")
    if line1 and line2 then
      zs.rewrite_range(bufnr, line1, line2, { lens = id })
    else
      zs.config.lens = id
      vim.notify("[zeroshot] Active lens set to '" .. id .. "'", vim.log.levels.INFO)
    end
  end)
end

function M.suggest_for_range(line1, line2)
  local zs = require("zeroshot")
  local bufnr = vim.api.nvim_get_current_buf()
  local lines = vim.api.nvim_buf_get_lines(bufnr, line1 - 1, line2, false)
  local text = table.concat(lines, "\n")
  if text == "" then
    vim.notify("[zeroshot] Selection is empty.", vim.log.levels.WARN)
    return
  end

  local base_cmd, err = zs.resolve_cmd()
  if not base_cmd then
    vim.notify("[zeroshot] " .. err, vim.log.levels.ERROR)
    return
  end

  local cmd = vim.list_extend(vim.deepcopy(base_cmd), { "suggest", "--json", text })
  local raw = vim.fn.system(cmd)
  if vim.v.shell_error ~= 0 then
    vim.notify("[zeroshot] Suggest failed: " .. raw, vim.log.levels.ERROR)
    return
  end

  local ok, decoded = pcall(vim.json.decode, raw)
  if not ok or type(decoded) ~= "table" or not decoded.suggestions then
    vim.notify("[zeroshot] Could not parse suggestions.", vim.log.levels.ERROR)
    return
  end

  open_picker(decoded.suggestions, "Zero Shot Suggested Lenses", function(lens)
    zs.rewrite_range(bufnr, line1, line2, { lens = lens.id or lens.lens_id })
  end)
end

return M
