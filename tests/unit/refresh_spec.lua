local helpers = require('tests.helpers')

describe('refresh', function()
  local refresh, state, apply, cf

  before_each(function()
    package.loaded['nvim-comment-hider.refresh'] = nil
    package.loaded['nvim-comment-hider.apply'] = nil
    package.loaded['nvim-comment-hider.state'] = nil
    package.loaded['nvim-comment-hider'] = nil
    cf = require('nvim-comment-hider')
    cf.setup({ debounce_ms = 20 })
    state = require('nvim-comment-hider.state')
    apply = require('nvim-comment-hider.apply')
    refresh = require('nvim-comment-hider.refresh')
    state._reset_for_test()
  end)

  it('re-applies after a buffer edit (auto-refresh debounced)', function()
    local bufnr = helpers.load_fixture('sample.lua')
    assert.is_true(select(1, cf.hide(bufnr)) == true)
    local before_marks = vim.api.nvim_buf_get_extmarks(bufnr, cf.ns, 0, -1, {})
    local before_count = #before_marks
    local before_ranges = #state.get(bufnr).applied_ranges

    -- Inject a new comment line near the top of the buffer
    vim.api.nvim_buf_set_lines(bufnr, 1, 1, false, { '-- newly added comment' })

    local ok = helpers.wait_for(function()
      local s = state.peek(bufnr)
      return s and #s.applied_ranges ~= before_ranges
    end, 250)
    assert.is_true(ok, 'applied_ranges did not refresh after buffer edit')
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it('coalesces a burst of edits into a single re-apply', function()
    local bufnr = helpers.load_fixture('sample.lua')
    cf.hide(bufnr)

    local apply_calls = 0
    local original = apply.apply_fold
    apply.apply_fold = function(...)
      apply_calls = apply_calls + 1
      return original(...)
    end

    for i = 1, 5 do
      vim.api.nvim_buf_set_lines(bufnr, 0, 0, false, { ('-- burst %d'):format(i) })
    end

    helpers.wait_for(function()
      return apply_calls > 0
    end, 200)
    vim.wait(80) -- give debounce a comfortable window to settle

    apply.apply_fold = original
    assert.is_true(apply_calls <= 2, ('expected debounce to coalesce; saw %d apply_fold calls'):format(apply_calls))
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)
end)
