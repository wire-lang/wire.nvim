if vim.g.loaded_wire then
  return
end
vim.g.loaded_wire = true

-- nvim-treesitter fires TSUpdate each time it reads its list of parsers.
vim.api.nvim_create_autocmd('User', {
  pattern = 'TSUpdate',
  group = vim.api.nvim_create_augroup('wire', { clear = true }),
  callback = function()
    require('wire').register()
  end,
})

vim.api.nvim_create_user_command('WireInstallParser', function()
  require('wire').install_parser()
end, { desc = 'Install the tree-sitter parser for Wire' })
