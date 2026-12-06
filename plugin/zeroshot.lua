if vim.g.loaded_zeroshot then
  return
end
vim.g.loaded_zeroshot = 1

vim.api.nvim_create_user_command("ZeroShot", function(cmd_opts)
  local zs = require("zeroshot")
  local lens = (cmd_opts.args ~= "" and cmd_opts.args) or nil
  zs.rewrite_range(vim.api.nvim_get_current_buf(), cmd_opts.line1, cmd_opts.line2, { lens = lens })
end, {
  range = true,
  nargs = "?",
  desc = "Rewrite visual selection or line in-place with Zero Shot",
})

vim.api.nvim_create_user_command("ZeroShotAsk", function(cmd_opts)
  local zs = require("zeroshot")
  if cmd_opts.args == "" then
    vim.ui.input({ prompt = "Zero Shot instruction: " }, function(input)
      if input and input ~= "" then
        zs.rewrite_range(vim.api.nvim_get_current_buf(), cmd_opts.line1, cmd_opts.line2, { instruction = input })
      end
    end)
    return
  end
  zs.rewrite_range(vim.api.nvim_get_current_buf(), cmd_opts.line1, cmd_opts.line2, { instruction = cmd_opts.args })
end, {
  range = true,
  nargs = "*",
  desc = "Rewrite selection with a one-shot custom instruction",
})

vim.api.nvim_create_user_command("ZeroShotLenses", function(cmd_opts)
  local zs = require("zeroshot")
  local has_range = cmd_opts.range > 0
  zs.pick_lens({
    bufnr = vim.api.nvim_get_current_buf(),
    line1 = has_range and cmd_opts.line1 or nil,
    line2 = has_range and cmd_opts.line2 or nil,
  })
end, {
  range = true,
  desc = "Pick from 996 Zero Shot lenses (Telescope / fzf-lua / vim.ui.select)",
})

vim.api.nvim_create_user_command("ZeroShotSuggest", function(cmd_opts)
  require("zeroshot").suggest_for_range(cmd_opts.line1, cmd_opts.line2)
end, {
  range = true,
  desc = "Suggest the best Zero Shot lenses for the current selection",
})

vim.keymap.set("v", "<Plug>(ZeroShotRewrite)", ":ZeroShot<CR>", { silent = true })
vim.keymap.set("v", "<Plug>(ZeroShotPicker)", ":ZeroShotLenses<CR>", { silent = true })
