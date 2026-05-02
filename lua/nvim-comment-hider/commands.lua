local M = {}

local registered = false
local PLUG_PREFIX = '<Plug>(CommentFolder'

local function cf()
  return require('nvim-comment-hider')
end

local function register_user_commands()
  vim.api.nvim_create_user_command('CommentFolderHide', function()
    cf().hide(0)
  end, {
    desc = 'Hide comments in the current buffer (Treesitter Comment Hider)',
  })
  vim.api.nvim_create_user_command('CommentFolderShow', function()
    cf().show(0)
  end, {
    desc = 'Show comments in the current buffer (Treesitter Comment Hider)',
  })
  vim.api.nvim_create_user_command('CommentFolderToggle', function()
    cf().toggle(0)
  end, {
    desc = 'Toggle comment visibility in the current buffer (Treesitter Comment Hider)',
  })
end

local function register_plug_mappings()
  vim.keymap.set('n', PLUG_PREFIX .. 'Hide)', function()
    cf().hide(0)
  end, { silent = true, desc = 'Hide comments' })
  vim.keymap.set('n', PLUG_PREFIX .. 'Show)', function()
    cf().show(0)
  end, { silent = true, desc = 'Show comments' })
  vim.keymap.set('n', PLUG_PREFIX .. 'Toggle)', function()
    cf().toggle(0)
  end, { silent = true, desc = 'Toggle comments' })
end

local function bind_buffer_keymaps(bufnr)
  local config = require('nvim-comment-hider.config')
  local cfg = config.current()
  if not cfg.default_keymaps then
    return
  end
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  if vim.bo[bufnr].buftype ~= '' then
    return
  end -- skip terminal/help/quickfix
  -- Bind unconditionally; cf.hide/show/toggle handle unsupported buffers
  -- with a single notify. This avoids silent failures when the highlight
  -- query isn't ready yet at FileType time.
  vim.keymap.set('n', cfg.keymaps.hide, function()
    cf().hide(bufnr)
  end, { buffer = bufnr, silent = true, desc = 'Hide comments' })
  vim.keymap.set('n', cfg.keymaps.show, function()
    cf().show(bufnr)
  end, { buffer = bufnr, silent = true, desc = 'Show comments' })
  vim.keymap.set('n', cfg.keymaps.toggle, function()
    cf().toggle(bufnr)
  end, { buffer = bufnr, silent = true, desc = 'Toggle comments' })
end

local function register_default_keymaps(group)
  -- Future buffers: bind on FileType (fires once per buffer when ft is set).
  vim.api.nvim_create_autocmd('FileType', {
    group = group,
    callback = function(args)
      bind_buffer_keymaps(args.buf)
    end,
  })

  -- Buffers already open at setup() time: FileType has already fired for
  -- them, so walk the list and bind directly.
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(bufnr) and vim.bo[bufnr].filetype ~= '' then
      bind_buffer_keymaps(bufnr)
    end
  end
end

function M.register(group)
  if registered then
    return
  end
  registered = true
  register_user_commands()
  register_plug_mappings()
  register_default_keymaps(group)
end

function M._reset_for_test()
  registered = false
  pcall(vim.api.nvim_del_user_command, 'CommentFolderHide')
  pcall(vim.api.nvim_del_user_command, 'CommentFolderShow')
  pcall(vim.api.nvim_del_user_command, 'CommentFolderToggle')
  pcall(vim.keymap.del, 'n', '<Plug>(CommentFolderHide)')
  pcall(vim.keymap.del, 'n', '<Plug>(CommentFolderShow)')
  pcall(vim.keymap.del, 'n', '<Plug>(CommentFolderToggle)')
end

return M
