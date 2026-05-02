local M = {}

local FIXTURES_DIR = vim.fn.fnamemodify(debug.getinfo(1).source:sub(2), ':h') .. '/fixtures'

function M.fixture_path(filename)
  return FIXTURES_DIR .. '/' .. filename
end

function M.load_fixture(filename)
  local path = M.fixture_path(filename)
  local lines = vim.fn.readfile(path)
  local bufnr = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
  local ext = filename:match('%.([^.]+)$')
  local ft_for_ext = {
    lua = 'lua',
    py = 'python',
    rs = 'rust',
    js = 'javascript',
    html = 'html',
  }
  local ft = ft_for_ext[ext]
  if ft then
    vim.api.nvim_buf_set_name(bufnr, path)
    vim.bo[bufnr].filetype = ft
  end
  return bufnr
end

function M.make_buf(lines, filetype)
  local bufnr = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
  if filetype then
    vim.bo[bufnr].filetype = filetype
  end
  return bufnr
end

function M.wait_for(predicate, timeout_ms)
  timeout_ms = timeout_ms or 200
  local deadline = vim.loop.now() + timeout_ms
  while vim.loop.now() < deadline do
    if predicate() then
      return true
    end
    vim.wait(5, function()
      return false
    end)
  end
  return predicate()
end

function M.reset_state()
  package.loaded['nvim-comment-hider.state'] = nil
  package.loaded['nvim-comment-hider.config'] = nil
  package.loaded['nvim-comment-hider.commands'] = nil
  package.loaded['nvim-comment-hider'] = nil
end

return M
