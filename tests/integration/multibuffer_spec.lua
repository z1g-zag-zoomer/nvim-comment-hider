local helpers = require('tests.helpers')

describe('multi-buffer & multi-window (US3)', function()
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

  it('hide on one buffer leaves other buffers untouched', function()
    local b1 = helpers.load_fixture('sample.lua')
    local b2 = helpers.load_fixture('sample.py')
    local b3 = helpers.load_fixture('sample.rs')

    cf.hide(b1)
    assert.are.equal('hidden', cf.status(b1))
    assert.are.equal('visible', cf.status(b2))
    assert.are.equal('visible', cf.status(b3))

    vim.api.nvim_buf_delete(b1, { force = true })
    vim.api.nvim_buf_delete(b2, { force = true })
    vim.api.nvim_buf_delete(b3, { force = true })
  end)

  it('hide visible to all windows showing the same buffer', function()
    local bufnr = helpers.load_fixture('sample.lua')
    vim.cmd('split')
    vim.api.nvim_set_current_buf(bufnr)
    vim.cmd('wincmd p')
    vim.api.nvim_set_current_buf(bufnr)

    local wins = vim.fn.win_findbuf(bufnr)
    assert.is_true(#wins >= 2, 'expected at least two windows on bufnr')

    cf.setup({ mode = 'hide', debounce_ms = 20 })
    cf.hide(bufnr)

    for _, win in ipairs(wins) do
      assert.are.equal(3, vim.wo[win].conceallevel)
    end

    vim.api.nvim_buf_delete(bufnr, { force = true })
    vim.cmd('only')
  end)
end)
