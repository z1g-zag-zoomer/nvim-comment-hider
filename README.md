# nvim-comment-hider

Hide or fold comments in any Treesitter-supported buffer with a single keypress.

- Treesitter-driven: works for any language whose grammar exposes `@comment` captures (no per-language config).
- Two visual modes: `fold` (default, collapse each comment block to a one-line marker) or `hide` (vanish entirely via `conceal_lines` extmarks).
- Per-buffer state. Auto-refreshes when you edit. Never modifies buffer text.

## Install

Requires Neovim **0.11+**.

### Neovim 0.12 pack

```lua
vim.pack.add({
  'https://github.com/z1g-zag-zoomer/nvim-comment-hider',
})
```

### lazy.nvim

```lua
{
  'z1g-zag-zoomer/nvim-comment-hider',
  config = function()
    require('nvim-comment-hider').setup({})
  end,
}
```

### packer.nvim

```lua
use {
  'z1g-zag-zoomer/nvim-comment-hider',
  config = function() require('nvim-comment-hider').setup({}) end,
}
```

## Configure

All fields are optional, defaults shown:

```lua
require('nvim-comment-hider').setup({
  mode = 'hide',                  -- 'fold' | 'hide'
  default_keymaps = true,         -- set to false to bind <Plug> mappings yourself
  keymaps = {
    hide   = '<leader>ch',
    show   = '<leader>cs',
    toggle = '<leader>ct',
  },
  fold_text = '+--  %d lines: comment ', -- printf format; %d = line count
  debounce_ms = 30,               -- refresh debounce while editing
  notify_unsupported = true,      -- show one-line notice on unsupported buffers
})
```

## Commands

| Command                | Action                                      |
| ---------------------- | ------------------------------------------- |
| `:CommentFolderHide`   | Suppress all comments in the current buffer |
| `:CommentFolderShow`   | Restore the buffer view to normal           |
| `:CommentFolderToggle` | Flip between hidden and visible             |

## Keymaps

Defaults (active when `default_keymaps = true`):

| LHS          | Mode | Action |
| ------------ | ---- | ------ |
| `<leader>ch` | n    | hide   |
| `<leader>cs` | n    | show   |
| `<leader>ct` | n    | toggle |

Custom binding without defaults:

```lua
require('nvim-comment-hider').setup({ default_keymaps = false })
vim.keymap.set('n', '<F2>', '<Plug>(CommentFolderToggle)')
```

## Lua API

```lua
local cf = require('nvim-comment-hider')
cf.setup(opts)            -- once
cf.hide(bufnr)            -- bufnr defaults to current
cf.show(bufnr)
cf.toggle(bufnr)
cf.status(bufnr)          -- 'visible' | 'hidden' | 'unsupported'
cf.is_supported(bufnr)    -- boolean
```

`hide` / `show` / `toggle` return `(true, nil)` on success or `(false, reason)` on failure. `reason` is one of `"no_parser"`, `"no_capture"`, `"unsupported_nvim"`, `"invalid_buffer"`.

## Troubleshooting

Run `:checkhealth nvim-comment-hider` for a runtime diagnostic.

See `:help nvim-comment-hider` for the full reference.

## Development

Launch Neovim with this checkout on the runtimepath:

```bash
nvim --cmd "set rtp+=$(pwd)" -c "lua require('nvim-comment-hider').setup({
  mode = 'hide',
  default_keymaps = true,
  keymaps = {
    hide   = '<leader>ch',
    show   = '<leader>cs',
    toggle = '<leader>ct',
  },
  fold_text = '+--  %d lines: comment ', -- printf format; %d = line count
  debounce_ms = 30,               -- refresh debounce while editing
  notify_unsupported = true,      -- show one-line notice on unsupported buffers
})"
```

### Tests

Requires [plenary.nvim](https://github.com/nvim-lua/plenary.nvim) on the runtimepath (set `PLENARY_PATH` if it is not in a standard location) and Treesitter parsers for `lua`, `python`, `rust`, `javascript`, `html`.

Run the full suite headless:

```bash
nvim --headless --noplugin -u tests/minimal_init.lua \
  -c "PlenaryBustedDirectory tests/ {minimal_init = 'tests/minimal_init.lua'}" \
  -c "qa!"
```

Run a single spec file:

```bash
nvim --headless --noplugin -u tests/minimal_init.lua \
  -c "PlenaryBustedFile tests/unit/detect_spec.lua" \
  -c "qa!"
```

## License

[MIT](./LICENSE)
