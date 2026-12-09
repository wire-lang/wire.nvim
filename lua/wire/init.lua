--- The pinned grammar, its registration with nvim-treesitter, and the parser
--- installer.
local M = {}

--- The grammar commit the queries are written for.
M.grammar = {
  url = 'https://github.com/wire-lang/tree-sitter-wire',
  revision = '67ff4537700018564240364fa413da8d3f63b5b6',
}

--- The query files the plugin ships.
M.queries = { 'highlights', 'folds', 'indents', 'textobjects' }

--- Returns the plugin's root directory.
---@return string
function M.root()
  local source = debug.getinfo(1, 'S').source:sub(2)
  return vim.fn.fnamemodify(source, ':p:h:h:h')
end

--- Returns nvim-treesitter if its main branch is installed. The frozen master
--- branch has no `install`.
---@return table?
local function treesitter()
  local ok, module = pcall(require, 'nvim-treesitter')
  if ok and type(module.install) == 'function' then
    return module
  end
end

--- Adds the pinned grammar to nvim-treesitter's parsers as `wire`.
function M.register()
  if not treesitter() then
    return
  end
  require('nvim-treesitter.parsers').wire = {
    install_info = { url = M.grammar.url, revision = M.grammar.revision },
    tier = 2,
  }
end

--- Registers the grammar each time nvim-treesitter reads its parsers, which
--- it does before each install and update.
function M.register_on_update()
  vim.api.nvim_create_autocmd('User', {
    pattern = 'TSUpdate',
    group = vim.api.nvim_create_augroup('wire', { clear = true }),
    callback = M.register,
  })
end

--- Runs `cmd` in `cwd` from inside a coroutine and waits for it.
---@param cmd string[]
---@param cwd string?
---@return string? err
local function run(cmd, cwd)
  local co = coroutine.running()
  vim.system(cmd, { cwd = cwd, text = true }, function(result)
    vim.schedule(function()
      coroutine.resume(co, result)
    end)
  end)
  local result = coroutine.yield()
  if result.code ~= 0 then
    local output = vim.trim(result.stderr ~= '' and result.stderr or result.stdout)
    return ('`%s` failed:\n%s'):format(table.concat(cmd, ' '), output)
  end
end

--- Returns the first tool the build needs that is not on PATH.
---@return string?
local function missing_tool()
  local compiler = vim.env.CC or 'cc'
  for _, tool in ipairs({ 'git', 'tree-sitter', compiler }) do
    if vim.fn.executable(tool) == 0 then
      return tool
    end
  end
end

--- Builds the pinned grammar into the plugin's `parser` directory and records
--- its commit in `parser-info`. Runs inside a coroutine.
---@return string? err
local function build()
  local tool = missing_tool()
  if tool then
    return ('building the parser needs `%s` on PATH'):format(tool)
  end

  local source = vim.fs.joinpath(vim.fn.stdpath('cache'), 'wire.nvim', 'tree-sitter-wire')
  vim.fn.delete(source, 'rf')
  vim.fn.mkdir(source, 'p')

  local steps = {
    { 'git', 'init', '--quiet' },
    { 'git', 'fetch', '--quiet', '--depth', '1', M.grammar.url, M.grammar.revision },
    { 'git', '-c', 'advice.detachedHead=false', 'checkout', '--quiet', 'FETCH_HEAD' },
  }
  for _, step in ipairs(steps) do
    local err = run(step, source)
    if err then
      return err
    end
  end

  local root = M.root()
  local parser_dir = vim.fs.joinpath(root, 'parser')
  local info_dir = vim.fs.joinpath(root, 'parser-info')
  vim.fn.mkdir(parser_dir, 'p')
  vim.fn.mkdir(info_dir, 'p')

  -- Built under another name and renamed, so a parser already loaded stays
  -- intact until the rename.
  local target = vim.fs.joinpath(parser_dir, 'wire.so')
  local staged = target .. '.new'
  local err = run({ 'tree-sitter', 'build', '--output', staged }, source)
  if err then
    return err
  end
  local ok, rename_err = vim.uv.fs_rename(staged, target)
  if not ok then
    return rename_err
  end

  vim.fn.writefile({ M.grammar.revision }, vim.fs.joinpath(info_dir, 'wire.revision'))
  vim.fn.delete(source, 'rf')
end

--- Starts highlighting in each loaded `wire` buffer.
local function start_buffers()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == 'wire' then
      pcall(vim.treesitter.start, buf)
    end
  end
end

--- Installs the pinned grammar: through nvim-treesitter when it is present,
--- else by building it with the tree-sitter CLI. With `opts.wait`, returns
--- once the install has finished and raises its error.
---@param opts? { wait?: boolean }
function M.install_parser(opts)
  opts = opts or {}

  local ts = treesitter()
  if ts then
    -- lazy.nvim runs the build before it loads the plugin, so plugin/wire.lua
    -- may not have registered the grammar yet.
    M.register_on_update()
    local task = ts.install({ 'wire' }, { force = true, summary = true })
    if opts.wait then
      task:wait(300000)
      local installed = require('nvim-treesitter.config').get_installed('parsers')
      if not vim.list_contains(installed, 'wire') then
        error('wire.nvim: nvim-treesitter did not install the parser', 0)
      end
    end
    return
  end

  local done, failure = false, nil
  coroutine.wrap(function()
    failure = build()
    done = true
    if failure then
      if not opts.wait then
        vim.notify('wire.nvim: ' .. failure, vim.log.levels.ERROR)
      end
    else
      start_buffers()
      vim.notify(('wire.nvim: installed the parser at %s'):format(M.grammar.revision:sub(1, 7)))
    end
  end)()

  if opts.wait then
    vim.wait(300000, function()
      return done
    end, 50)
    if not done then
      error('wire.nvim: building the parser timed out')
    end
    if failure then
      error('wire.nvim: ' .. failure, 0)
    end
  end
end

return M
