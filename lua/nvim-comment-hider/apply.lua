local config = require('nvim-comment-hider.config')
local state = require('nvim-comment-hider.state')

local M = {}

local NS = vim.api.nvim_create_namespace('nvim-comment-hider')

-- Convert raw treesitter comment ranges into a list of full-line spans
-- {start_row, end_row} (0-indexed, inclusive) where the comment OWNS the
-- entire line. Trailing inline comments (`x = 1 -- foo`) are dropped, and
-- block comments that begin/end mid-line are trimmed to their full-line
-- portion. Without this, fold/hide collapses code that happens to sit on
-- the same line as a comment.
local function to_line_spans(bufnr, ranges)
  local out = {}
  for _, r in ipairs(ranges) do
    local sr, er = r.start_row, r.end_row
    -- end_col == 0 means the range ends at column 0 of er, so the
    -- last covered row is er-1.
    if r.end_col == 0 then
      er = er - 1
    end
    if er < sr then
      goto continue
    end

    local first = vim.api.nvim_buf_get_lines(bufnr, sr, sr + 1, false)[1] or ''
    if first:sub(1, r.start_col):find('%S') then
      -- Code precedes the comment on its first line; drop that line.
      sr = sr + 1
    end
    if sr > er then
      goto continue
    end

    if r.end_col ~= 0 then
      local last = vim.api.nvim_buf_get_lines(bufnr, r.end_row, r.end_row + 1, false)[1] or ''
      if last:sub(r.end_col + 1):find('%S') then
        -- Code follows the comment on its last line; drop that line.
        er = er - 1
      end
    end
    if sr > er then
      goto continue
    end

    out[#out + 1] = { start_row = sr, end_row = er }
    ::continue::
  end
  return out
end

local function merge_adjacent_spans(spans)
  if #spans == 0 then
    return {}
  end
  table.sort(spans, function(a, b)
    return a.start_row < b.start_row
  end)
  local merged = { { start_row = spans[1].start_row, end_row = spans[1].end_row } }
  for i = 2, #spans do
    local s = spans[i]
    local cur = merged[#merged]
    if s.start_row <= cur.end_row + 1 then
      if s.end_row > cur.end_row then
        cur.end_row = s.end_row
      end
    else
      merged[#merged + 1] = { start_row = s.start_row, end_row = s.end_row }
    end
  end
  return merged
end

local function span_line_count(s)
  return s.end_row - s.start_row + 1
end

local function buf_windows(bufnr)
  local wins = vim.fn.win_findbuf(bufnr)
  if #wins > 0 then
    return wins
  end
  -- Fallback so apply still works on a buffer with no window (rare —
  -- automated tests, scripts). nvim_buf_call opens an ephemeral window
  -- that *will* hold the manual folds for the buffer.
  return { 0 }
end

local function in_window(win, fn, bufnr)
  if win == 0 then
    -- No real window holds bufnr (script/test context). nvim_buf_call uses
    -- the autocmd window — reused across calls for the same buffer, so
    -- window-local manual folds defined here persist for the next call.
    vim.api.nvim_buf_call(bufnr, fn)
  else
    vim.api.nvim_win_call(win, fn)
  end
end

local function save_window_fold(bufnr, s)
  s.saved_window_fold = {}
  for _, win in ipairs(buf_windows(bufnr)) do
    s.saved_window_fold[win] = {
      foldmethod = vim.wo[win].foldmethod,
      foldtext = vim.wo[win].foldtext,
      foldenable = vim.wo[win].foldenable,
      foldlevel = vim.wo[win].foldlevel,
      foldminlines = vim.wo[win].foldminlines,
    }
  end
end

local function save_window_conceal(bufnr, s)
  s.saved_window_conceal = {}
  for _, win in ipairs(buf_windows(bufnr)) do
    s.saved_window_conceal[win] = {
      conceallevel = vim.wo[win].conceallevel,
      concealcursor = vim.wo[win].concealcursor,
    }
  end
end

function M.foldtext()
  local bufnr = vim.api.nvim_get_current_buf()
  local s = state.peek(bufnr)
  local fs = vim.v.foldstart
  local fe = vim.v.foldend

  if s and s.status == 'hidden' and s.mode == 'fold' then
    for _, span in ipairs(s.applied_spans or {}) do
      if span.start_row + 1 == fs then
        local lines = span_line_count(span)
        local pattern = config.current().fold_text or '+--  %d lines: comment '
        return pattern:format(lines)
      end
    end
  end

  -- Not ours: synthesize a reasonable default rather than recursing into foldtext()
  local dashes = vim.v.folddashes or '---'
  local first_line = vim.api.nvim_buf_get_lines(bufnr, fs - 1, fs, false)[1] or ''
  return ('%s %d lines: %s'):format(dashes, fe - fs + 1, first_line)
end

function M.apply_fold(bufnr, ranges)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  local s = state.get(bufnr)
  local spans = merge_adjacent_spans(to_line_spans(bufnr, ranges))
  s.applied_ranges = ranges
  s.applied_spans = spans
  s.mode = 'fold'

  if not s.saved_window_fold then
    save_window_fold(bufnr, s)
  end

  for _, win in ipairs(buf_windows(bufnr)) do
    in_window(win, function()
      vim.wo[0].foldmethod = 'manual'
      vim.wo[0].foldtext = "v:lua.require'nvim-comment-hider.apply'.foldtext()"
      vim.wo[0].foldenable = true
      -- foldminlines defaults to 1, which silently keeps any single-line
      -- comment fold visually open. Force 0 so a lone `-- comment` line
      -- folds the way the user expects.
      vim.wo[0].foldminlines = 0
      -- Don't touch 'foldlevel' — that closes every fold in the buffer,
      -- including the user's pre-existing function folds. `:fold` creates
      -- closed folds regardless of foldlevel, so our comment folds close
      -- on their own and surrounding folds keep their prior open state.
      for _, span in ipairs(spans) do
        local startline = span.start_row + 1
        local endline = span.end_row + 1
        pcall(vim.cmd, ('silent! %d,%dfold'):format(startline, endline))
      end
    end, bufnr)
  end
end

function M.apply_hide(bufnr, ranges)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  local s = state.get(bufnr)
  s.applied_ranges = ranges
  s.mode = 'hide'

  if not s.saved_window_conceal then
    save_window_conceal(bufnr, s)
  end

  -- Two cases per Treesitter comment range:
  --   * The comment OWNS its rows (only whitespace before/after on first/last
  --     row): use `conceal_lines = ""` per row so the line disappears
  --     entirely — no blank gap left behind, code stays compact.
  --   * The comment shares a row with code (trailing inline `x = 1 -- foo`,
  --     or a block comment that begins/ends mid-line): use byte-range
  --     `conceal = ""` so only the comment bytes hide, code stays visible.
  s.extmark_ids = {}
  for _, r in ipairs(ranges) do
    local last_full_row = r.end_col == 0 and (r.end_row - 1) or r.end_row
    if last_full_row < r.start_row then
      goto continue
    end

    local first_owned = true
    if r.start_col > 0 then
      local first = vim.api.nvim_buf_get_lines(bufnr, r.start_row, r.start_row + 1, false)[1] or ''
      if first:sub(1, r.start_col):find('%S') then
        first_owned = false
      end
    end

    local last_owned = true
    if r.end_col ~= 0 then
      local last = vim.api.nvim_buf_get_lines(bufnr, r.end_row, r.end_row + 1, false)[1] or ''
      if last:sub(r.end_col + 1):find('%S') then
        last_owned = false
      end
    end

    if first_owned and last_owned then
      for row = r.start_row, last_full_row do
        -- No end_row: conceal_lines treats end_row as ALSO hidden,
        -- so passing end_row = row+1 would silently swallow the
        -- following code line.
        local id = vim.api.nvim_buf_set_extmark(bufnr, NS, row, 0, {
          conceal_lines = '',
        })
        s.extmark_ids[#s.extmark_ids + 1] = id
      end
    else
      local id = vim.api.nvim_buf_set_extmark(bufnr, NS, r.start_row, r.start_col, {
        end_row = r.end_row,
        end_col = r.end_col,
        conceal = '',
      })
      s.extmark_ids[#s.extmark_ids + 1] = id
    end
    ::continue::
  end

  for _, win in ipairs(buf_windows(bufnr)) do
    if win ~= 0 then
      vim.wo[win].conceallevel = 3
      vim.wo[win].concealcursor = 'nvic'
    end
  end
end

function M.clear(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  local s = state.peek(bufnr)
  if not s then
    return
  end

  vim.api.nvim_buf_clear_namespace(bufnr, NS, 0, -1)

  if s.mode == 'fold' then
    for _, win in ipairs(buf_windows(bufnr)) do
      local saved = s.saved_window_fold and s.saved_window_fold[win]
      in_window(win, function()
        if saved and saved.foldmethod ~= 'manual' then
          -- Switching foldmethod will clear our manual folds; zE first
          -- to be safe, then restore.
          pcall(vim.cmd, 'silent! normal! zE')
        else
          -- User had manual folds — open ours one by one and accept the
          -- definitions linger; safer than nuking theirs.
          for _, span in ipairs(s.applied_spans or {}) do
            local startline = span.start_row + 1
            local endline = span.end_row + 1
            pcall(vim.cmd, ('silent! %d,%dfoldopen!'):format(startline, endline))
          end
        end
        if saved then
          vim.wo[0].foldmethod = saved.foldmethod
          vim.wo[0].foldtext = saved.foldtext
          vim.wo[0].foldenable = saved.foldenable
          vim.wo[0].foldlevel = saved.foldlevel
          if saved.foldminlines ~= nil then
            vim.wo[0].foldminlines = saved.foldminlines
          end
        end
      end, bufnr)
    end
  elseif s.mode == 'hide' then
    if s.saved_window_conceal then
      for win, saved in pairs(s.saved_window_conceal) do
        if win ~= 0 and vim.api.nvim_win_is_valid(win) then
          vim.wo[win].conceallevel = saved.conceallevel
          vim.wo[win].concealcursor = saved.concealcursor
        end
      end
    end
  end

  s.applied_ranges = {}
  s.applied_spans = nil
  s.extmark_ids = {}
  s.mode = nil
  s.saved_window_fold = nil
  s.saved_window_conceal = nil
end

function M.namespace()
  return NS
end

return M
