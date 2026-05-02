local config = require('nvim-comment-hider.config')
local log = require('nvim-comment-hider.log')
local state = require('nvim-comment-hider.state')

local M = {}

M.ns = nil
local AUGROUP_NAME = 'nvim-comment-hider'
local augroup_id = nil
local did_setup = false

local function ensure_ns()
  if not M.ns then
    M.ns = vim.api.nvim_create_namespace('nvim-comment-hider')
  end
  return M.ns
end

local function check_nvim_version()
  if vim.fn.has('nvim-0.11') == 1 then
    return true
  end
  log.error('requires Neovim 0.11+')
  return false
end

local function resolve_buf(bufnr)
  if bufnr == nil or bufnr == 0 then
    return vim.api.nvim_get_current_buf()
  end
  return bufnr
end

local REASON_MESSAGES = {
  no_parser = function(bufnr)
    return ('no Treesitter parser for filetype %q'):format(vim.bo[bufnr].filetype or '')
  end,
  no_capture = function(bufnr)
    return ('parser for %q has no @comment captures'):format(vim.bo[bufnr].filetype or '')
  end,
  unsupported_nvim = function()
    return 'requires Neovim 0.11+'
  end,
  invalid_buffer = function()
    return 'buffer is invalid'
  end,
}

local function notify_reason(bufnr, reason)
  if not config.current().notify_unsupported then
    return
  end
  local maker = REASON_MESSAGES[reason]
  if not maker then
    return
  end
  log.info(maker(bufnr))
end

function M.setup(opts)
  if not check_nvim_version() then
    return
  end
  config.merge(opts)
  ensure_ns()
  augroup_id = vim.api.nvim_create_augroup(AUGROUP_NAME, { clear = true })
  state.register_autocmds(augroup_id)
  require('nvim-comment-hider.commands').register(augroup_id)
  did_setup = true
end

function M.is_supported(bufnr)
  bufnr = resolve_buf(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return false
  end
  local ft = vim.bo[bufnr].filetype
  if not ft or ft == '' then
    return false
  end
  local lang = vim.treesitter.language.get_lang(ft) or ft
  if not lang then
    return false
  end
  local detect = require('nvim-comment-hider.detect')
  return detect.has_comment_capture(lang)
end

function M.status(bufnr)
  bufnr = resolve_buf(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return 'unsupported'
  end
  if not M.is_supported(bufnr) then
    return 'unsupported'
  end
  local s = state.peek(bufnr)
  if s and s.status == 'hidden' then
    return 'hidden'
  end
  return 'visible'
end

function M.hide(bufnr)
  if not check_nvim_version() then
    return false, 'unsupported_nvim'
  end
  bufnr = resolve_buf(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return false, 'invalid_buffer'
  end

  local s = state.get(bufnr)
  if s.status == 'hidden' then
    return true, nil
  end

  local detect = require('nvim-comment-hider.detect')
  local ranges, err = detect.collect(bufnr)
  if err then
    notify_reason(bufnr, err)
    return false, err
  end

  local apply = require('nvim-comment-hider.apply')
  local mode = config.current().mode
  if mode == 'hide' then
    apply.apply_hide(bufnr, ranges or {})
  else
    apply.apply_fold(bufnr, ranges or {})
  end

  s.status = 'hidden'

  -- Always attach refresh, even when ranges is empty: a future edit might add comments
  local refresh = require('nvim-comment-hider.refresh')
  refresh.attach(bufnr)

  return true, nil
end

function M.show(bufnr)
  bufnr = resolve_buf(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return false, 'invalid_buffer'
  end

  local s = state.peek(bufnr)
  if not s or s.status == 'visible' then
    return true, nil
  end

  local refresh = require('nvim-comment-hider.refresh')
  refresh.detach(bufnr)

  local apply = require('nvim-comment-hider.apply')
  apply.clear(bufnr)
  s.status = 'visible'
  return true, nil
end

function M.toggle(bufnr)
  bufnr = resolve_buf(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return false, 'invalid_buffer'
  end
  local s = state.peek(bufnr)
  if s and s.status == 'hidden' then
    return M.show(bufnr)
  else
    return M.hide(bufnr)
  end
end

function M._augroup()
  return augroup_id
end

return M
