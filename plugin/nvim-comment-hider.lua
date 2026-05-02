if vim.g.loaded_nvim_comment_hider then
  return
end
vim.g.loaded_nvim_comment_hider = true

require('nvim-comment-hider').setup()
