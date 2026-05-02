local M = {}

M.by_buf = {}

local function default_state(bufnr)
  return {
    bufnr = bufnr,
    status = 'visible',
    mode = nil,
    applied_ranges = {},
    extmark_ids = {},
    attached = false,
    debounce_timer = nil,
    saved_window_fold = nil,
    saved_window_conceal = nil,
  }
end

local function resolve(bufnr)
  if bufnr == nil or bufnr == 0 then
    return vim.api.nvim_get_current_buf()
  end
  return bufnr
end

function M.get(bufnr)
  bufnr = resolve(bufnr)
  if not M.by_buf[bufnr] then
    M.by_buf[bufnr] = default_state(bufnr)
  end
  return M.by_buf[bufnr]
end

function M.peek(bufnr)
  return M.by_buf[resolve(bufnr)]
end

function M.clear(bufnr)
  bufnr = resolve(bufnr)
  local s = M.by_buf[bufnr]
  if not s then
    return
  end
  if s.debounce_timer then
    pcall(function()
      s.debounce_timer:stop()
    end)
    pcall(function()
      s.debounce_timer:close()
    end)
    s.debounce_timer = nil
  end
  M.by_buf[bufnr] = nil
end

function M.reset_all()
  for bufnr in pairs(vim.deepcopy(M.by_buf)) do
    M.clear(bufnr)
  end
end

local autocmd_registered = false
function M.register_autocmds(group)
  if autocmd_registered then
    return
  end
  autocmd_registered = true
  vim.api.nvim_create_autocmd({ 'BufWipeout', 'BufDelete' }, {
    group = group,
    callback = function(args)
      M.clear(args.buf)
    end,
  })
end

function M._reset_for_test()
  M.reset_all()
  autocmd_registered = false
end

return M
