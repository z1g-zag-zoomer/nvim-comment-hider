-- Single line comment at top of file
local M = {}

-- Comment on its own
local function add(a, b)
  -- Inline-ish comment
  return a + b
end

--[[
  Block comment
  with multiple lines
]]
local function sub(a, b)
  return a - b
end

local CONST = 42 -- trailing comment

-- Final comment with nothing after it
return M
