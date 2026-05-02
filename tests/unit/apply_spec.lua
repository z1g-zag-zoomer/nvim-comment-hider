local helpers = require('tests.helpers')

describe('apply', function()
  local apply, state, NS

  before_each(function()
    package.loaded['nvim-comment-hider.apply'] = nil
    package.loaded['nvim-comment-hider.state'] = nil
    apply = require('nvim-comment-hider.apply')
    state = require('nvim-comment-hider.state')
    state._reset_for_test()
    NS = vim.api.nvim_create_namespace('nvim-comment-hider')
  end)

  describe('fold mode', function()
    it('creates folds without modifying buffer text', function()
      local bufnr = helpers.load_fixture('sample.lua')
      local before = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), '\n')

      local detect = require('nvim-comment-hider.detect')
      local ranges = assert(detect.collect(bufnr))
      apply.apply_fold(bufnr, ranges)

      local after = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), '\n')
      assert.are.equal(before, after)

      -- At least one fold must be closed at the top-of-file comment line
      vim.api.nvim_buf_call(bufnr, function()
        assert.are.equal(0, vim.fn.foldclosed(1) - 1)
      end)
      vim.api.nvim_buf_delete(bufnr, { force = true })
    end)

    it('leaves pre-existing non-comment folds open when foldlevel is high', function()
      local bufnr = helpers.load_fixture('sample.lua')
      vim.api.nvim_set_current_buf(bufnr)

      -- Simulate a treesitter-style setup: expr foldmethod with high foldlevel
      -- (function folds exist but display open). Switching to manual on apply
      -- preserves them; the plugin must not force them closed.
      vim.wo.foldmethod = 'expr'
      vim.wo.foldexpr = 'v:lua.vim.treesitter.foldexpr()'
      vim.wo.foldlevel = 99
      vim.cmd('normal! zX')

      local detect = require('nvim-comment-hider.detect')
      local ranges = assert(detect.collect(bufnr))
      apply.apply_fold(bufnr, ranges)

      vim.api.nvim_buf_call(bufnr, function()
        -- Function folds in sample.lua: `add` at line 5, `sub` at line 14.
        assert.are.equal(-1, vim.fn.foldclosed(5), 'function fold at line 5 must remain open')
        assert.are.equal(-1, vim.fn.foldclosed(14), 'function fold at line 14 must remain open')
        -- Comment folds must still be closed.
        assert.is_true(vim.fn.foldclosed(1) > 0, 'top-of-file comment must be folded closed')
        assert.is_true(vim.fn.foldclosed(10) > 0, 'block comment must be folded closed')
      end)
      vim.api.nvim_buf_delete(bufnr, { force = true })
    end)
  end)

  describe('hide mode', function()
    it('places extmarks under the plugin namespace without modifying buffer text', function()
      local bufnr = helpers.load_fixture('sample.lua')
      local before = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), '\n')

      local detect = require('nvim-comment-hider.detect')
      local ranges = assert(detect.collect(bufnr))
      apply.apply_hide(bufnr, ranges)

      local after = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), '\n')
      assert.are.equal(before, after)

      local marks = vim.api.nvim_buf_get_extmarks(bufnr, NS, 0, -1, {})
      assert.is_true(#marks > 0, 'expected at least one plugin extmark')
      vim.api.nvim_buf_delete(bufnr, { force = true })
    end)
  end)

  describe('clear', function()
    it('removes all plugin extmarks (hide mode)', function()
      local bufnr = helpers.load_fixture('sample.lua')
      local detect = require('nvim-comment-hider.detect')
      local ranges = assert(detect.collect(bufnr))
      apply.apply_hide(bufnr, ranges)
      apply.clear(bufnr)
      local marks = vim.api.nvim_buf_get_extmarks(bufnr, NS, 0, -1, {})
      assert.are.equal(0, #marks)
      vim.api.nvim_buf_delete(bufnr, { force = true })
    end)

    it('removes plugin folds (fold mode) without nuking unrelated user folds', function()
      local bufnr = helpers.load_fixture('sample.lua')
      local detect = require('nvim-comment-hider.detect')
      local ranges = assert(detect.collect(bufnr))
      apply.apply_fold(bufnr, ranges)
      apply.clear(bufnr)
      vim.api.nvim_buf_call(bufnr, function()
        -- After clear, the top-of-file line should not be in a closed fold owned by the plugin
        assert.are.equal(-1, vim.fn.foldclosed(1))
      end)
      vim.api.nvim_buf_delete(bufnr, { force = true })
    end)
  end)
end)
