if vim.b.did_indent then
  return
end
vim.b.did_indent = 1

-- nvim-treesitter's main branch indents from the indents query. Without it,
-- or without a parser, 'autoindent' keeps the previous line's indentation.
local ok, treesitter = pcall(require, 'nvim-treesitter')
if ok and type(treesitter.indentexpr) == 'function' and vim.treesitter.language.add('wire') then
  vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  vim.b.undo_indent = 'setlocal indentexpr<'
end
