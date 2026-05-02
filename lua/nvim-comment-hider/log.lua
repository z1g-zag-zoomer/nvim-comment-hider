local M = {}

local PREFIX = '[nvim-comment-hider] '

function M.notify(level, msg)
  vim.notify(PREFIX .. msg, level)
end

function M.warn(msg)
  M.notify(vim.log.levels.WARN, msg)
end

function M.info(msg)
  M.notify(vim.log.levels.INFO, msg)
end

function M.error(msg)
  M.notify(vim.log.levels.ERROR, msg)
end

return M
