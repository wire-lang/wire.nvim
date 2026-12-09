---@brief
--- `wire lsp`, the language server built into the Wire compiler:
--- https://github.com/wire-lang/wire
---
--- The root is the nearest directory with a `wire.toml`, which marks a spool,
--- else the nearest with `.git`. A file outside both starts a server with no
--- root of its own.

---@type vim.lsp.Config
return {
  cmd = { 'wire', 'lsp' },
  filetypes = { 'wire' },
  root_markers = { 'wire.toml', '.git' },
}
