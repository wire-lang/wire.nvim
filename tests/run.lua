-- The plugin's tests. Run from the repository root:
--
--   nvim --headless --clean --cmd 'set rtp^=.' -c 'luafile tests/run.lua'
--
-- They build the parser with the tree-sitter CLI into `parser/`, replacing
-- one built before. The language server tests need `wire` on PATH. With
-- WIRE_NVIM_TREESITTER and WIRE_NVIM_TEXTOBJECTS naming checkouts of the main
-- branches of nvim-treesitter and nvim-treesitter-textobjects, the tests for
-- indentation, registration and text objects run too.

local root = vim.fn.getcwd()
local fixture = vim.fs.joinpath(root, 'tests', 'fixtures', 'spool', 'src', 'root.wire')
local failures, skipped = 0, 0

local function test(name, fn)
  local ok, err = xpcall(fn, debug.traceback)
  if ok then
    io.write('ok    ', name, '\n')
  else
    failures = failures + 1
    io.write('FAIL  ', name, '\n', err, '\n')
  end
end

local function skip(name, reason)
  skipped = skipped + 1
  io.write('skip  ', name, ': ', reason, '\n')
end

local function eq(want, got, what)
  if not vim.deep_equal(want, got) then
    error(('%s: want %s, got %s'):format(what, vim.inspect(want), vim.inspect(got)), 2)
  end
end

--- Opens `file` in a fresh buffer and returns it.
local function open(file)
  vim.cmd('silent! %bwipeout!')
  vim.cmd.edit(vim.fn.fnameescape(file))
  return vim.api.nvim_get_current_buf()
end

--- Returns the 0-based row and column of the first `text` in the buffer.
local function find(buf, text)
  for row, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    local col = line:find(text, 1, true)
    if col then
      return row - 1, col - 1
    end
  end
  error(('%q is not in the buffer'):format(text))
end

--- Returns the capture that colours the first `text` in the buffer: the last
--- one there that is a highlight group.
local function capture_at(buf, text)
  local row, col = find(buf, text)
  local winner
  for _, capture in ipairs(vim.treesitter.get_captures_at_pos(buf, row, col)) do
    if not capture.capture:match('^_') and capture.capture ~= 'spell' then
      winner = capture.capture
    end
  end
  return winner
end

--- Runs the health check and returns what it reports, as `level: message`
--- lines. It calls the check directly, since how and when `:checkhealth`
--- fills its buffer differs between Neovim versions.
local function health_report()
  local report = {}
  local saved = {}
  for _, level in ipairs({ 'start', 'ok', 'info', 'warn', 'error' }) do
    saved[level] = vim.health[level]
    vim.health[level] = function(message)
      report[#report + 1] = level .. ': ' .. message
    end
  end
  local ok, err = pcall(require('wire.health').check)
  for level, fn in pairs(saved) do
    vim.health[level] = fn
  end
  assert(ok, err)
  assert(#report > 0, 'the health check reported nothing')
  return report
end

vim.fn.delete(vim.fs.joinpath(root, 'parser'), 'rf')
vim.fn.delete(vim.fs.joinpath(root, 'parser-info'), 'rf')

test('a .wire file gets the filetype wire', function()
  local buf = open(fixture)
  eq('wire', vim.bo[buf].filetype, 'filetype')
end)

test('the ftplugin sets comments and indentation', function()
  local buf = open(fixture)
  eq('// %s', vim.bo[buf].commentstring, 'commentstring')
  eq('s1:/*,mb:*,ex:*/,:///,://', vim.bo[buf].comments, 'comments')
  eq(true, vim.bo[buf].expandtab, 'expandtab')
  eq(4, vim.bo[buf].shiftwidth, 'shiftwidth')
end)

test('without a parser, a buffer opens with no highlighter and no error', function()
  local buf = open(fixture)
  eq(nil, vim.treesitter.highlighter.active[buf], 'highlighter')
  eq('', vim.v.errmsg, 'v:errmsg')
end)

test('the health check reports a missing parser as an error', function()
  local report = health_report()
  assert(vim.list_contains(report, 'error: No parser for `wire` is installed'), table.concat(report, '\n'))
end)

test(':WireInstallParser builds the pinned grammar without nvim-treesitter', function()
  require('wire').install_parser({ wait = true })
  eq(1, vim.fn.filereadable(vim.fs.joinpath(root, 'parser', 'wire.so')), 'parser/wire.so')
  local revision = vim.fn.readfile(vim.fs.joinpath(root, 'parser-info', 'wire.revision'))
  eq({ require('wire').grammar.revision }, revision, 'recorded revision')
end)

test('with a parser, a buffer gets highlighting and folds', function()
  local buf = open(fixture)
  assert(vim.treesitter.highlighter.active[buf], 'no highlighter')
  eq('v:lua.vim.treesitter.foldexpr()', vim.wo.foldexpr, 'foldexpr')
  vim.wo.foldmethod = 'expr'
  local row = find(buf, 'reg c')
  assert(vim.fn.foldlevel(row + 1) > 0, 'the module body is not in a fold')
end)

test('the fixture parses without errors', function()
  local buf = open(fixture)
  local tree = vim.treesitter.get_parser(buf, 'wire'):parse()[1]
  eq(false, tree:root():has_error(), 'has_error')
end)

test('every shipped query parses', function()
  for _, name in ipairs(require('wire').queries) do
    assert(vim.treesitter.query.get('wire', name), 'no ' .. name .. ' query')
  end
end)

test('highlights use the expected captures', function()
  local buf = open(fixture)
  local cases = {
    { 'const', 'keyword.modifier' },
    { 'WIDTH', 'constant' },
    { 'uint', 'type.builtin' },
    { '/// The', 'comment.documentation' },
    { 'enum', 'keyword.type' },
    { 'Up,', 'constructor' },
    { 'Pair', 'type' },
    { 'first', 'variable.member' },
    { 'top', 'attribute' },
    { 'module', 'keyword.function' },
    { 'en:', 'variable.parameter' },
    { 'in bool', 'keyword.modifier' },
    { 'reg', 'keyword' },
    { 'next', 'variable.member' },
    { 'if', 'keyword.conditional' },
    { 'Op::Up', 'type' },
    { 'Up {', 'constructor' },
    { '+%', 'operator' },
    { 'assert', 'keyword.debug' },
    { '"wrap', 'string' },
    { 'double', 'function' },
    { '255', 'number' },
  }
  for _, case in ipairs(cases) do
    eq(case[2], capture_at(buf, case[1]), case[1])
  end
end)

if vim.fn.executable('wire') == 1 then
  --- Opens `file`, waits for `wire lsp` to attach and returns the client.
  local function attach(file)
    vim.lsp.enable('wire')
    local buf = open(file)
    local client
    vim.wait(10000, function()
      client = vim.lsp.get_clients({ bufnr = buf, name = 'wire' })[1]
      return client ~= nil and client.initialized
    end, 50)
    assert(client and client.initialized, 'wire lsp did not attach')
    return client, buf
  end

  test('wire lsp attaches with the spool as its root', function()
    local client = attach(fixture)
    eq(vim.fs.dirname(vim.fs.dirname(fixture)), client.root_dir, 'root_dir')
  end)

  test('wire lsp answers hover', function()
    local client, buf = attach(fixture)
    local row, col = find(buf, 'WIDTH>')
    local response = client:request_sync('textDocument/hover', {
      textDocument = vim.lsp.util.make_text_document_params(buf),
      position = { line = row, character = col },
    }, 10000, buf)
    assert(response and response.result, vim.inspect(response))
  end)

  test('wire lsp attaches with no root to a file outside any project', function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir, 'p')
    local loose = vim.fs.joinpath(dir, 'loose.wire')
    vim.fn.writefile(vim.fn.readfile(fixture), loose)
    local client = attach(loose)
    eq(nil, client.root_dir, 'root_dir')
    client:stop(true)
    vim.cmd('silent! %bwipeout!')
    vim.fn.delete(dir, 'rf')
  end)

  test('the health check reports no errors', function()
    vim.lsp.enable('wire')
    local report = health_report()
    for _, line in ipairs(report) do
      assert(not vim.startswith(line, 'error:'), table.concat(report, '\n'))
    end
  end)
else
  skip('language server', '`wire` is not on PATH')
end

local treesitter = vim.env.WIRE_NVIM_TREESITTER
local textobjects = vim.env.WIRE_NVIM_TEXTOBJECTS
if treesitter and treesitter ~= '' and vim.fn.has('nvim-0.12') == 1 then
  vim.opt.runtimepath:append(treesitter)
  vim.cmd.runtime({ 'plugin/nvim-treesitter.lua', bang = true })

  test('the grammar is registered with nvim-treesitter', function()
    vim.api.nvim_exec_autocmds('User', { pattern = 'TSUpdate' })
    local wire = require('nvim-treesitter.parsers').wire
    eq(require('wire').grammar.revision, wire and wire.install_info.revision, 'revision')
  end)

  test(':WireInstallParser installs through nvim-treesitter when it is present', function()
    -- lazy.nvim runs the build before plugin/wire.lua has registered the grammar.
    pcall(vim.api.nvim_del_augroup_by_name, 'wire')
    local dir = vim.fn.tempname()
    require('nvim-treesitter').setup({ install_dir = dir })
    require('wire').install_parser({ wait = true })
    eq(1, vim.fn.filereadable(vim.fs.joinpath(dir, 'parser', 'wire.so')), 'parser/wire.so')
    local revision = vim.fn.readfile(vim.fs.joinpath(dir, 'parser-info', 'wire.revision'))
    eq({ require('wire').grammar.revision }, revision, 'recorded revision')
  end)

  test('reindenting the fixture changes nothing', function()
    local buf = open(fixture)
    eq("v:lua.require'nvim-treesitter'.indentexpr()", vim.bo[buf].indentexpr, 'indentexpr')
    local before = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    vim.cmd('silent normal! gg=G')
    eq(before, vim.api.nvim_buf_get_lines(buf, 0, -1, false), 'lines')
  end)

  test('typing a module indents its body', function()
    vim.cmd('silent! %bwipeout!')
    vim.cmd('enew')
    vim.bo.filetype = 'wire'
    vim.api.nvim_feedkeys(
      vim.keycode('imodule Top() -> (y: out bool) {<CR>y = true;<CR>}<Esc>'),
      'xt',
      false
    )
    eq({ 'module Top() -> (y: out bool) {', '    y = true;', '}' }, vim.api.nvim_buf_get_lines(0, 0, -1, false), 'lines')
  end)

  if textobjects and textobjects ~= '' then
    vim.opt.runtimepath:append(textobjects)
    vim.cmd.runtime({ 'plugin/nvim-treesitter-textobjects.lua', bang = true })

    test('text objects select a function and a parameter', function()
      local select = require('nvim-treesitter-textobjects.select')
      local buf = open(fixture)

      local row, col = find(buf, 'x * 2')
      vim.api.nvim_win_set_cursor(0, { row + 1, col })
      select.select_textobject('@function.outer', 'textobjects', 'v')
      vim.cmd('normal! \27')
      eq({ row - 1, 0 }, { vim.fn.line("'<") - 1, vim.fn.col("'<") - 1 }, 'start of @function.outer')
      eq(row + 1, vim.fn.line("'>") - 1, 'end row of @function.outer')

      row, col = find(buf, 'op: in Op')
      vim.api.nvim_win_set_cursor(0, { row + 1, col })
      select.select_textobject('@parameter.inner', 'textobjects', 'v')
      vim.cmd('normal! \27')
      local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
      eq('op: in Op', line:sub(vim.fn.col("'<"), vim.fn.col("'>")), '@parameter.inner')
    end)
  else
    skip('text objects', 'WIRE_NVIM_TEXTOBJECTS is not set')
  end
else
  skip('nvim-treesitter', 'WIRE_NVIM_TREESITTER is not set, or Neovim is older than 0.12')
end

io.write(('\n%d failed, %d skipped\n'):format(failures, skipped))
vim.cmd(failures == 0 and 'qall!' or 'cquit! 1')
