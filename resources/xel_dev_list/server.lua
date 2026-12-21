-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
exports('list', function()
  local list = {}
  for i = 0, GetNumResources() - 1 do list[#list + 1] = GetResourceByFindIndex(i) end
  return list
end)
