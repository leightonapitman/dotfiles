-- Minimal, dependency-free JSON encoder for LuaJIT.

local M = {}

local escape_map = {
  ['"'] = '\\"',
  ["\\"] = "\\\\",
  ["\b"] = "\\b",
  ["\f"] = "\\f",
  ["\n"] = "\\n",
  ["\r"] = "\\r",
  ["\t"] = "\\t",
}

local function escape_str(s)
  return '"' .. s:gsub('[%z\1-\31\\"]', function(c)
    return escape_map[c] or string.format("\\u%04x", c:byte())
  end) .. '"'
end

local function is_array(t)
  local count = 0
  for k, _ in pairs(t) do
    if type(k) ~= "number" or k <= 0 or math.floor(k) ~= k then
      return false
    end
    count = count + 1
  end
  for i = 1, count do
    if t[i] == nil then
      return false
    end
  end
  return count > 0
end

local function encode_val(v, pretty, indent)
  local tv = type(v)
  if v == nil then
    return "null"
  elseif tv == "boolean" then
    return v and "true" or "false"
  elseif tv == "number" then
    if v ~= v or v == math.huge or v == -math.huge then
      return "null"
    end
    return tostring(v)
  elseif tv == "string" then
    return escape_str(v)
  elseif tv == "table" then
    if next(v) == nil then
      -- Empty table defaults to [] if tagged with _is_array, else {}.
      return "{}"
    end
    local pad = pretty and string.rep("  ", indent) or ""
    local next_pad = pretty and string.rep("  ", indent + 1) or ""
    local nl = pretty and "\n" or ""
    local sep = pretty and ",\n" or ","

    if is_array(v) then
      local items = {}
      for i = 1, #v do
        items[i] = next_pad .. encode_val(v[i], pretty, indent + 1)
      end
      return "[" .. nl .. table.concat(items, sep) .. nl .. pad .. "]"
    else
      local keys = {}
      for k in pairs(v) do
        table.insert(keys, k)
      end
      table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
      end)
      local items = {}
      for _, k in ipairs(keys) do
        local colon = pretty and ": " or ":"
        table.insert(items, next_pad .. escape_str(tostring(k)) .. colon .. encode_val(v[k], pretty, indent + 1))
      end
      return "{" .. nl .. table.concat(items, sep) .. nl .. pad .. "}"
    end
  end
  return escape_str(tostring(v))
end

function M.encode(val, pretty)
  return encode_val(val, pretty == true, 0)
end

return M
