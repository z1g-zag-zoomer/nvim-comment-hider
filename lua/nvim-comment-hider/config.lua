local log = require('nvim-comment-hider.log')

local M = {}

M.defaults = {
  mode = 'hide',
  default_keymaps = true,
  keymaps = { hide = '<leader>ch', show = '<leader>cs', toggle = '<leader>ct' },
  fold_text = '+--  %d lines: comment ',
  debounce_ms = 30,
  notify_unsupported = true,
}

local current = vim.deepcopy(M.defaults)

local KNOWN = {
  mode = true,
  default_keymaps = true,
  keymaps = true,
  fold_text = true,
  debounce_ms = true,
  notify_unsupported = true,
}

local function validate_mode(v)
  if v == 'fold' or v == 'hide' then
    return v
  end
  log.warn(('invalid mode %q; falling back to %q'):format(tostring(v), M.defaults.mode))
  return M.defaults.mode
end

local function validate_debounce(v)
  if type(v) == 'number' and v >= 0 and v <= 1000 then
    return math.floor(v)
  end
  log.warn(('invalid debounce_ms %s; falling back to %d'):format(tostring(v), M.defaults.debounce_ms))
  return M.defaults.debounce_ms
end

local function validate_fold_text(v)
  if type(v) == 'string' and v:find('%%d') then
    return v
  end
  log.warn('invalid fold_text (must be a string containing %d); falling back to default')
  return M.defaults.fold_text
end

local function validate_bool(name, v, default)
  if type(v) == 'boolean' then
    return v
  end
  log.warn(('%s must be boolean; keeping default'):format(name))
  return default
end

local function validate_keymaps(v)
  if type(v) ~= 'table' then
    log.warn('keymaps must be a table; falling back to defaults')
    return vim.deepcopy(M.defaults.keymaps)
  end
  local out = vim.deepcopy(M.defaults.keymaps)
  for k, val in pairs(v) do
    if k == 'hide' or k == 'show' or k == 'toggle' then
      if type(val) == 'string' and #val > 0 then
        out[k] = val
      else
        log.warn(('invalid keymaps.%s; keeping default'):format(k))
      end
    else
      log.warn(('unknown keymaps key %q'):format(tostring(k)))
    end
  end
  return out
end

function M.merge(opts)
  opts = opts or {}
  local merged = vim.deepcopy(M.defaults)

  for k, _ in pairs(opts) do
    if not KNOWN[k] then
      log.warn(('unknown config field %q'):format(tostring(k)))
    end
  end

  if opts.mode ~= nil then
    merged.mode = validate_mode(opts.mode)
  end
  if opts.default_keymaps ~= nil then
    merged.default_keymaps = validate_bool('default_keymaps', opts.default_keymaps, M.defaults.default_keymaps)
  end
  if opts.keymaps ~= nil then
    merged.keymaps = validate_keymaps(opts.keymaps)
  end
  if opts.fold_text ~= nil then
    merged.fold_text = validate_fold_text(opts.fold_text)
  end
  if opts.debounce_ms ~= nil then
    merged.debounce_ms = validate_debounce(opts.debounce_ms)
  end
  if opts.notify_unsupported ~= nil then
    merged.notify_unsupported =
      validate_bool('notify_unsupported', opts.notify_unsupported, M.defaults.notify_unsupported)
  end

  current = merged
  return merged
end

function M.current()
  return current
end

function M._reset_for_test()
  current = vim.deepcopy(M.defaults)
end

return M
