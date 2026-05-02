local helpers = require('tests.helpers')

describe('detect', function()
  local detect

  before_each(function()
    package.loaded['nvim-comment-hider.detect'] = nil
    detect = require('nvim-comment-hider.detect')
  end)

  it("returns nil + 'no_parser' for a buffer without a Treesitter parser", function()
    local bufnr = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { 'plain text', 'no parser here' })
    -- no filetype set → no parser
    local ranges, err = detect.collect(bufnr)
    assert.is_nil(ranges)
    assert.are.equal('no_parser', err)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it('returns an empty list for a parsed buffer with no comments', function()
    local bufnr = helpers.make_buf({ 'local x = 1', 'return x' }, 'lua')
    local ranges, err = detect.collect(bufnr)
    assert.is_nil(err)
    assert.are.same({}, ranges)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it('collects line, block, and trailing comments in a Lua fixture', function()
    local bufnr = helpers.load_fixture('sample.lua')
    local ranges, err = detect.collect(bufnr)
    assert.is_nil(err)
    assert.is_true(#ranges >= 5, ('expected at least 5 comment ranges, got %d'):format(#ranges))

    -- First range should be on line 0 (the top-of-file comment)
    assert.are.equal(0, ranges[1].start_row)

    -- A range capturing the block comment must span more than one row
    local saw_multiline = false
    for _, r in ipairs(ranges) do
      if r.end_row > r.start_row then
        saw_multiline = true
        break
      end
    end
    assert.is_true(saw_multiline, 'expected at least one multi-line range for the block comment')
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it('treats trailing comment with no following code cleanly', function()
    local bufnr = helpers.make_buf({
      'local x = 1',
      '-- trailing only',
    }, 'lua')
    local ranges, err = detect.collect(bufnr)
    assert.is_nil(err)
    assert.is_true(#ranges >= 1)
    assert.are.equal(1, ranges[#ranges].start_row)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it('includes @comment.documentation captures when the grammar exposes them', function()
    -- Rust /// is the canonical doc-comment example
    local bufnr = helpers.make_buf({
      '/// doc line 1',
      '/// doc line 2',
      'fn answer() -> i32 { 42 }',
    }, 'rust')
    local ranges, err = detect.collect(bufnr)
    assert.is_nil(err)
    assert.is_true(#ranges >= 2, ('expected ≥2 ranges (two /// doc lines), got %d'):format(#ranges or 0))
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  describe('across languages (US3 / SC-004)', function()
    local cases = {
      { fixture = 'sample.lua', min_ranges = 5 },
      { fixture = 'sample.py', min_ranges = 4 },
      { fixture = 'sample.rs', min_ranges = 5 },
      { fixture = 'sample.js', min_ranges = 4 },
      { fixture = 'sample.html', min_ranges = 3 },
    }
    for _, case in ipairs(cases) do
      it(('detects ≥%d comment ranges in %s'):format(case.min_ranges, case.fixture), function()
        local bufnr = helpers.load_fixture(case.fixture)
        local ranges, err = detect.collect(bufnr)
        assert.is_nil(err)
        assert.is_true(
          #ranges >= case.min_ranges,
          ('%s: expected ≥%d, got %d'):format(case.fixture, case.min_ranges, #ranges)
        )
        vim.api.nvim_buf_delete(bufnr, { force = true })
      end)
    end
  end)
end)
