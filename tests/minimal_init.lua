local repo_root = vim.fn.getcwd()

local function prepend_rtp(path)
  vim.opt.runtimepath:prepend(path)
end

prepend_rtp(repo_root)

local plenary_paths = {
  vim.fn.stdpath('data') .. '/lazy/plenary.nvim',
  vim.fn.stdpath('data') .. '/site/pack/vendor/start/plenary.nvim',
  vim.fn.expand('~/.local/share/nvim/site/pack/vendor/start/plenary.nvim'),
  os.getenv('PLENARY_PATH') or '',
}
local plenary_loaded = false
for _, p in ipairs(plenary_paths) do
  if p ~= '' and vim.fn.isdirectory(p) == 1 then
    prepend_rtp(p)
    plenary_loaded = true
    break
  end
end
if not plenary_loaded then
  io.stderr:write('plenary.nvim not found on any expected path; set PLENARY_PATH env var\n')
  os.exit(1)
end

vim.cmd('runtime plugin/plenary.vim')

local required_parsers = { 'lua', 'python', 'rust', 'javascript', 'html' }
for _, lang in ipairs(required_parsers) do
  local ok = pcall(vim.treesitter.language.add, lang)
  if not ok then
    io.stderr:write(("missing Treesitter parser for '%s'; run :TSInstall %s in your editor first\n"):format(lang, lang))
    os.exit(1)
  end
end

vim.opt.swapfile = false
vim.opt.more = false
