local M = {}

local function start(name)
  if vim.health and vim.health.start then
    vim.health.start(name)
  elseif vim.health and vim.health.report_start then
    vim.health.report_start(name)
  end
end

local function ok(msg)
  if vim.health and vim.health.ok then
    vim.health.ok(msg)
  elseif vim.health and vim.health.report_ok then
    vim.health.report_ok(msg)
  end
end

local function warn(msg, advice)
  if vim.health and vim.health.warn then
    vim.health.warn(msg, advice)
  elseif vim.health and vim.health.report_warn then
    vim.health.report_warn(msg, advice)
  end
end

local function err(msg, advice)
  if vim.health and vim.health.error then
    vim.health.error(msg, advice)
  elseif vim.health and vim.health.report_error then
    vim.health.report_error(msg, advice)
  end
end

function M.check()
  start('nvim-comment-hider')

  if vim.fn.has('nvim-0.11') == 1 then
    ok('Neovim 0.11+ detected')
  else
    err('Neovim < 0.11', 'Upgrade to Neovim 0.11 or newer')
    return
  end

  local cf_ok, cf = pcall(require, 'nvim-comment-hider')
  if not cf_ok then
    err('nvim-comment-hider module failed to load', tostring(cf))
    return
  end

  if cf.ns then
    ok(('namespace allocated (id=%d)'):format(cf.ns))
  else
    warn('namespace not yet allocated', "Run require('nvim-comment-hider').setup() once")
  end

  start('nvim-comment-hider: open buffers')
  local detect_ok, detect = pcall(require, 'nvim-comment-hider.detect')
  if not detect_ok then
    err('detect module failed to load', tostring(detect))
    return
  end

  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(bufnr) then
      local ft = vim.bo[bufnr].filetype
      local parser_ok, parser = pcall(vim.treesitter.get_parser, bufnr)
      if parser_ok and parser then
        if detect.has_comment_capture(parser:lang()) then
          ok(('buf %d (%s): parser %s with @comment captures'):format(bufnr, ft, parser:lang()))
        else
          warn(('buf %d (%s): parser %s but no @comment captures'):format(bufnr, ft, parser:lang()))
        end
      else
        warn(('buf %d (%s): no Treesitter parser'):format(bufnr, ft))
      end
    end
  end
end

return M
