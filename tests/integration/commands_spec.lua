local helpers = require('tests.helpers')

describe('user commands & keymaps (integration)', function()
  local cf

  before_each(function()
    -- Force a clean module load each test so setup state doesn't leak
    for k in pairs(package.loaded) do
      if k:match('^comment%-folder') then
        package.loaded[k] = nil
      end
    end
    cf = require('nvim-comment-hider')
    cf.setup({ debounce_ms = 20 })
  end)

  it('`:CommentFolderHide` then `:CommentFolderShow` round-trip leaves text byte-identical', function()
    local bufnr = helpers.load_fixture('sample.lua')
    vim.api.nvim_set_current_buf(bufnr)
    local before = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), '\n')

    vim.cmd('CommentFolderHide')
    vim.cmd('CommentFolderShow')

    local after = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), '\n')
    assert.are.equal(before, after)
    assert.are.equal('visible', cf.status(bufnr))
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it('hides comments in the current buffer', function()
    local bufnr = helpers.load_fixture('sample.lua')
    vim.api.nvim_set_current_buf(bufnr)
    vim.cmd('CommentFolderHide')
    assert.are.equal('hidden', cf.status(bufnr))
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it('hide on a buffer with zero comments is a clean no-op', function()
    local bufnr = helpers.make_buf({ 'local x = 1', 'return x' }, 'lua')
    vim.api.nvim_set_current_buf(bufnr)
    local ok, reason = cf.hide(bufnr)
    assert.is_true(ok)
    assert.is_nil(reason)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it("hide on an unsupported buffer returns (false, 'no_parser') with notify, no error", function()
    local bufnr = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { 'plain text' })
    -- no filetype → no parser
    local notified = 0
    local original = vim.notify
    vim.notify = function()
      notified = notified + 1
    end

    local ok, reason = cf.hide(bufnr)

    vim.notify = original
    assert.is_false(ok)
    assert.are.equal('no_parser', reason)
    assert.is_true(notified <= 1, 'expected at most one notify, got ' .. tostring(notified))
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it('default keymaps fire after setup() in supported buffers', function()
    local bufnr = helpers.load_fixture('sample.lua')
    vim.api.nvim_set_current_buf(bufnr)
    -- Defaults attach on FileType; the load_fixture helper sets ft synchronously.
    -- Force a re-trigger to be safe in headless mode.
    vim.cmd('doautocmd FileType')
    local maps = vim.api.nvim_buf_get_keymap(bufnr, 'n')
    local lhs = vim.tbl_map(function(m)
      return m.lhs
    end, maps)
    local function has(s)
      for _, v in ipairs(lhs) do
        if v:gsub('\\<', '<') == s or v == s then
          return true
        end
      end
      return false
    end
    -- We assert the <Plug> RHS exists rather than the leader prefix expansion
    -- (which depends on mapleader at test time)
    local found_hide, found_show, found_toggle = false, false, false
    for _, m in ipairs(maps) do
      local rhs = m.rhs or ''
      if rhs:find('CommentFolderHide', 1, true) then
        found_hide = true
      end
      if rhs:find('CommentFolderShow', 1, true) then
        found_show = true
      end
      if rhs:find('CommentFolderToggle', 1, true) then
        found_toggle = true
      end
    end
    assert.is_true(found_hide, 'default hide keymap missing')
    assert.is_true(found_show, 'default show keymap missing')
    assert.is_true(found_toggle, 'default toggle keymap missing')
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)
end)

describe('toggle (US2)', function()
  local cf
  before_each(function()
    for k in pairs(package.loaded) do
      if k:match('^comment%-folder') then
        package.loaded[k] = nil
      end
    end
    cf = require('nvim-comment-hider')
    cf.setup({ debounce_ms = 20 })
  end)

  it('alternates state across 3 cycles', function()
    local bufnr = helpers.load_fixture('sample.lua')
    vim.api.nvim_set_current_buf(bufnr)
    assert.are.equal('visible', cf.status(bufnr))
    vim.cmd('CommentFolderToggle')
    assert.are.equal('hidden', cf.status(bufnr))
    vim.cmd('CommentFolderToggle')
    assert.are.equal('visible', cf.status(bufnr))
    vim.cmd('CommentFolderToggle')
    assert.are.equal('hidden', cf.status(bufnr))
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)
end)
