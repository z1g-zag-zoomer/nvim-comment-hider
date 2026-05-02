local helpers = require('tests.helpers')

describe('state', function()
  local state

  before_each(function()
    package.loaded['nvim-comment-hider.state'] = nil
    state = require('nvim-comment-hider.state')
    state._reset_for_test()
  end)

  it('creates a default BufferState on first get()', function()
    local bufnr = vim.api.nvim_create_buf(true, false)
    local s = state.get(bufnr)
    assert.are.equal('visible', s.status)
    assert.is_nil(s.mode)
    assert.are.same({}, s.applied_ranges)
    assert.are.same({}, s.extmark_ids)
    assert.is_false(s.attached)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it('returns the same state object on repeated get()', function()
    local bufnr = vim.api.nvim_create_buf(true, false)
    local a = state.get(bufnr)
    a.status = 'hidden'
    local b = state.get(bufnr)
    assert.are.equal('hidden', b.status)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it('clear() removes the state entry', function()
    local bufnr = vim.api.nvim_create_buf(true, false)
    state.get(bufnr)
    state.clear(bufnr)
    assert.is_nil(state.peek(bufnr))
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it('isolates state per buffer', function()
    local b1 = vim.api.nvim_create_buf(true, false)
    local b2 = vim.api.nvim_create_buf(true, false)
    local s1 = state.get(b1)
    s1.status = 'hidden'
    local s2 = state.get(b2)
    assert.are.equal('visible', s2.status)
    vim.api.nvim_buf_delete(b1, { force = true })
    vim.api.nvim_buf_delete(b2, { force = true })
  end)

  it('BufWipeout cleans up state', function()
    local bufnr = helpers.load_fixture('sample.lua')
    local group = vim.api.nvim_create_augroup('nvim-comment-hider-test', { clear = true })
    state.register_autocmds(group)
    state.get(bufnr).status = 'hidden'
    vim.api.nvim_buf_delete(bufnr, { force = true })
    -- autocmd should fire synchronously
    assert.is_nil(state.peek(bufnr))
  end)
end)
