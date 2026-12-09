# wire.nvim

The Neovim plugin for Wire, a hardware description language. It needs Neovim 0.11 or later.

## Setup

With [lazy.nvim](https://lazy.folke.io), add a file to your plugins directory, such as
`lua/plugins/wire.lua`:

```lua
return {
  'wire-lang/wire.nvim',
  config = function()
    vim.lsp.enable('wire')
  end,
}
```

If you list your plugins in the call to `require('lazy').setup` instead, add the table there, without
the `return`.

The plugin never starts the language server on its own, so `vim.lsp.enable('wire')` turns it on.
Without lazy.nvim, put that line anywhere in your `init.lua`.

That is all, as long as you have two things installed:

- `wire`, the Wire compiler, on your `PATH`. The language server is part of it. See
  [Install](https://github.com/wire-lang/wire#install).
- Either the `main` branch of [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter),
  or the [tree-sitter CLI](https://github.com/tree-sitter/tree-sitter/tree/master/crates/cli) with
  `git` and a C compiler. lazy.nvim uses one of them to install the parser, which highlighting needs.

If something doesn't work, `:checkhealth wire` says what is missing.

## What you get

- The `wire` filetype for `.wire` files, with comment settings and 4-space indentation.
- Highlighting and folds.
- Indentation as you type, if you have nvim-treesitter.
- Text objects, if you have
  [nvim-treesitter-textobjects](https://github.com/nvim-treesitter/nvim-treesitter-textobjects).
- Diagnostics, hover, go to definition, references and completion from the language server.

Folds need `vim.o.foldmethod = 'expr'`, which the plugin leaves to you.

## Other plugin managers

With `vim.pack` in Neovim 0.12, add this before the plugin, so that the parser is installed with it:

```lua
vim.api.nvim_create_autocmd('PackChanged', {
  callback = function(ev)
    local data = ev.data
    if data.spec.name == 'wire.nvim' and (data.kind == 'install' or data.kind == 'update') then
      if not data.active then
        vim.cmd.packadd('wire.nvim')
      end
      require('wire').install_parser()
    end
  end,
})

vim.pack.add({ 'https://github.com/wire-lang/wire.nvim' })
```

With any other plugin manager, run `:WireInstallParser` after installing or updating the plugin.

## Details

The plugin pins a commit of the [tree-sitter-wire](https://github.com/wire-lang/tree-sitter-wire)
grammar, the one its queries are written for. With nvim-treesitter, `:TSInstall wire` and
`:TSUpdate` install that commit too. If you list `wire` among the parsers nvim-treesitter installs at
startup, load wire.nvim first, by making it a dependency of nvim-treesitter:

```lua
{
  'nvim-treesitter/nvim-treesitter',
  branch = 'main',
  dependencies = { 'wire-lang/wire.nvim' },
}
```

To run a `wire` that is not on your `PATH`, such as one you built:

```lua
vim.lsp.config('wire', { cmd = { '/path/to/wire', 'lsp' } })
```

The language server's root is the nearest directory with a `wire.toml`, else the nearest with `.git`.

## Developing

Run the tests from the repository root:

```sh
nvim --headless --clean --cmd 'set rtp^=.' -c 'luafile tests/run.lua'
```

They build the parser into `parser/`. The language server tests need `wire` on `PATH`. Set
`WIRE_NVIM_TREESITTER` and `WIRE_NVIM_TEXTOBJECTS` to checkouts of the `main` branches of
nvim-treesitter and nvim-treesitter-textobjects to run their tests too.

To try a newer grammar, change `revision` in `lua/wire/init.lua` and run `:WireInstallParser`.
