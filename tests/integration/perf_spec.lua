local helpers = require('tests.helpers')

describe('performance (SC-003)', function()
  local cf

  before_each(function()
    for k in pairs(package.loaded) do
      if k:match('^comment%-folder') then
        package.loaded[k] = nil
      end
    end
    cf = require('nvim-comment-hider')
    cf.setup({ debounce_ms = 30 })
  end)

  it('hides comments on a 10k-line / 1k-comment Lua buffer in under 200 ms', function()
    if os.getenv('CF_SKIP_PERF') == '1' then
      pending('skipped via CF_SKIP_PERF')
      return
    end

    local lines = {}
    for i = 1, 10000 do
      if i % 10 == 0 then
        lines[#lines + 1] = ('-- generated comment line %d'):format(i)
      else
        lines[#lines + 1] = ('local var_%d = %d'):format(i, i)
      end
    end
    local bufnr = helpers.make_buf(lines, 'lua')
    vim.api.nvim_set_current_buf(bufnr)

    -- Warm the parser so we measure the hide pipeline, not parser cold start
    vim.treesitter.get_parser(bufnr):parse()

    local t0 = vim.loop.hrtime()
    local ok = cf.hide(bufnr)
    local elapsed_ms = (vim.loop.hrtime() - t0) / 1e6

    assert.is_true(ok)
    assert.is_true(elapsed_ms < 200, ('hide took %.2f ms, exceeds 200 ms budget'):format(elapsed_ms))
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)
end)
