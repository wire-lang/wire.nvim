--- `:checkhealth wire`.
local M = {}

local wire = require('wire')

local function check_neovim()
  vim.health.start('Neovim')
  local version = tostring(vim.version())
  if vim.fn.has('nvim-0.11') == 1 then
    vim.health.ok('Neovim ' .. version)
  else
    vim.health.error('Neovim ' .. version .. ' is too old', 'wire.nvim needs Neovim 0.11 or later')
  end
end

--- Returns whether the configuration `wire` is enabled.
---@return boolean
local function lsp_enabled()
  if vim.lsp.is_enabled then
    return vim.lsp.is_enabled('wire')
  end
  -- Neovim 0.11 keeps the enabled configurations in a private table.
  local enabled = rawget(vim.lsp, '_enabled_configs')
  return enabled ~= nil and enabled.wire ~= nil
end

local function check_server()
  vim.health.start('Language server')

  local config = vim.lsp.config.wire
  local cmd = config and config.cmd
  if type(cmd) == 'function' then
    vim.health.info('`cmd` of the configuration `wire` is a function, so its executable is unknown')
  elseif type(cmd) ~= 'table' then
    vim.health.error('No configuration `wire` is on the runtimepath', 'Is wire.nvim installed?')
  else
    local executable = cmd[1]
    local path = vim.fn.exepath(executable)
    if path == '' then
      vim.health.error(('`%s` is not on PATH'):format(executable), {
        'Install wire: https://github.com/wire-lang/wire#install',
        "Or name one: vim.lsp.config('wire', { cmd = { '/path/to/wire', 'lsp' } })",
      })
    else
      local result = vim.system({ path, '--version' }, { text = true }):wait(5000)
      local version = vim.trim(result.stdout or '')
      if result.code == 0 and version ~= '' then
        vim.health.ok(('%s (%s)'):format(path, version))
      else
        vim.health.error(('`%s --version` failed'):format(path), vim.trim(result.stderr or ''))
      end
    end
  end

  if lsp_enabled() then
    vim.health.ok('The configuration `wire` is enabled')
  else
    vim.health.warn('The configuration `wire` is not enabled', "Enable it: vim.lsp.enable('wire')")
  end
end

local function check_parser()
  vim.health.start('Parser')

  local path = vim.api.nvim_get_runtime_file('parser/wire.*', false)[1]
  if not path then
    vim.health.error('No parser for `wire` is installed', 'Install it: :WireInstallParser')
    return
  end

  local loaded, err = vim.treesitter.language.add('wire')
  if not loaded then
    vim.health.error(('%s does not load: %s'):format(path, err))
    return
  end
  vim.health.ok(path)

  local info = vim.fs.joinpath(vim.fn.fnamemodify(path, ':h:h'), 'parser-info', 'wire.revision')
  local revision = vim.fn.filereadable(info) == 1 and vim.trim(vim.fn.readfile(info)[1] or '') or nil
  if not revision then
    vim.health.info('The installer recorded no commit for this parser')
  elseif revision == wire.grammar.revision then
    vim.health.ok('Built from the pinned commit ' .. revision:sub(1, 7))
  else
    vim.health.warn(
      ('Built from %s, but the queries are written for %s'):format(revision:sub(1, 7), wire.grammar.revision:sub(1, 7)),
      'Reinstall it: :WireInstallParser'
    )
  end

  for _, name in ipairs(wire.queries) do
    local ok, query = pcall(vim.treesitter.query.get, 'wire', name)
    if not ok then
      vim.health.error(('The %s query does not parse: %s'):format(name, query))
    elseif not query then
      vim.health.error(('No %s query for `wire` is on the runtimepath'):format(name))
    else
      vim.health.ok(('The %s query parses'):format(name))
    end
  end
end

function M.check()
  check_neovim()
  check_server()
  check_parser()
end

return M
