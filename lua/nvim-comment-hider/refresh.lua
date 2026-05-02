local config = require('nvim-comment-hider.config')
local state = require('nvim-comment-hider.state')
local detect = require('nvim-comment-hider.detect')
local apply = require('nvim-comment-hider.apply')

local M = {}

local function ranges_equal(a, b)
  if #a ~= #b then
    return false
  end
  for i = 1, #a do
    if
      a[i].start_row ~= b[i].start_row
      or a[i].end_row ~= b[i].end_row
      or a[i].start_col ~= b[i].start_col
      or a[i].end_col ~= b[i].end_col
    then
      return false
    end
  end
  return true
end

local function fire_refresh(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  local s = state.peek(bufnr)
  if not s or s.status ~= 'hidden' or not s.attached then
    return
  end

  local ranges, err = detect.collect(bufnr)
  if err or not ranges then
    return
  end

  if ranges_equal(ranges, s.applied_ranges) then
    return
  end

  local mode = s.mode
  apply.clear(bufnr)
  -- clear() resets s.mode; restore for the re-apply
  s.mode = mode
  s.status = 'hidden'
  s.attached = true
  if mode == 'fold' then
    apply.apply_fold(bufnr, ranges)
  else
    apply.apply_hide(bufnr, ranges)
  end
end

local function schedule_refresh(bufnr)
  local s = state.peek(bufnr)
  if not s or not s.attached then
    return
  end

  local delay = (config.current().debounce_ms or 30)
  if s.debounce_timer then
    pcall(function()
      s.debounce_timer:stop()
    end)
  else
    s.debounce_timer = vim.loop.new_timer()
  end
  s.debounce_timer:start(
    delay,
    0,
    vim.schedule_wrap(function()
      fire_refresh(bufnr)
    end)
  )
end

function M.attach(bufnr)
  local s = state.get(bufnr)
  if s.attached then
    return
  end
  s.attached = true
  vim.api.nvim_buf_attach(bufnr, false, {
    on_lines = function()
      local cur = state.peek(bufnr)
      if not cur or not cur.attached then
        return true
      end
      schedule_refresh(bufnr)
    end,
    on_detach = function()
      local cur = state.peek(bufnr)
      if cur then
        cur.attached = false
      end
    end,
  })
end

function M.detach(bufnr)
  local s = state.peek(bufnr)
  if not s then
    return
  end
  s.attached = false
  if s.debounce_timer then
    pcall(function()
      s.debounce_timer:stop()
    end)
    pcall(function()
      s.debounce_timer:close()
    end)
    s.debounce_timer = nil
  end
end

return M
