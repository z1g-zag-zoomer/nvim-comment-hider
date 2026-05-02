local M = {}

local function is_comment_capture(name)
  return name == 'comment' or name:sub(1, 8) == 'comment.'
end

function M.has_comment_capture(lang)
  local ok, query = pcall(vim.treesitter.query.get, lang, 'highlights')
  if not ok or not query then
    return false
  end
  for _, name in ipairs(query.captures) do
    if is_comment_capture(name) then
      return true
    end
  end
  return false
end

function M.collect(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return nil, 'invalid_buffer'
  end

  local ok, parser = pcall(vim.treesitter.get_parser, bufnr)
  if not ok or not parser then
    return nil, 'no_parser'
  end

  pcall(function()
    parser:parse()
  end)

  local any_comment_query = false
  local ranges = {}

  parser:for_each_tree(function(tree, ltree)
    local lang = ltree:lang()
    if M.has_comment_capture(lang) then
      any_comment_query = true
    end
    local query_ok, query = pcall(vim.treesitter.query.get, lang, 'highlights')
    if not query_ok or not query then
      return
    end
    for id, node, _ in query:iter_captures(tree:root(), bufnr) do
      local name = query.captures[id]
      if is_comment_capture(name) then
        local sr, sc, er, ec = node:range()
        if er > sr or (er == sr and ec > sc) then
          ranges[#ranges + 1] = {
            start_row = sr,
            start_col = sc,
            end_row = er,
            end_col = ec,
            capture = name,
          }
        end
      end
    end
  end)

  if not any_comment_query then
    return nil, 'no_capture'
  end

  table.sort(ranges, function(a, b)
    if a.start_row ~= b.start_row then
      return a.start_row < b.start_row
    end
    return a.start_col < b.start_col
  end)

  return ranges, nil
end

return M
