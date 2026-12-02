-- local function dump(o)
--   if type(o) == 'table' then
--     local s = '{ '
--     for k,v in pairs(o) do
--       if type(k) ~= 'number' then k = '"'..k..'"' end
--       s = s .. '['..k..'] = ' .. dump(v) .. ','
--     end
--     return s .. '} '
--   else
--     return tostring(o)
--   end
-- end

local function table_length(t)
  local count = 0
  for _ in pairs(t) do
    count = count + 1
  end
  return count
end

local function table_find_index(t, fn)
  for i, item in ipairs(t) do
    if fn(item, i) then
      return i
    end
  end
  return nil
end

local function table_filter(t, filterIter)
  local out = {}
  for k, v in pairs(t) do
    if filterIter(v, k, t) then
      out[k] = v
    end
  end
  return out
end

-- A bit of a cumbersome method that receives a list-like table with
-- application names/ids and will open the first installed one.
-- If the currently focused window for this app is the frontmost one, the
-- app instance is returned so that we can attempt to focus other open windows
-- of this app, in case there is any.
-- When nil is returned it means that nothign else should be attempted.
local attempt_to_open_first_valid_app = function(app_ids)
  for _, app_id in ipairs(app_ids) do
    if type(app_id) ~= 'string' then
      hs.logger.new('hyper'):e('Invalid application id ', app_id)
      return
    end
    local app = hs.application.get(app_id)
    -- If the app is running and isFrontMost, we want to cycle through any other
    -- open window of this same app, so we return the app.
    if app ~= nil and app:isFrontmost() then
      return app
    end
    if app == nil or not app:isFrontmost() then
      -- Attempt to open the app. `launchOrFocus` returns true if the app exists
      -- (and was launched/focused) and false if it couldn't be found.
      -- Unlike `hs.application.open(id, 0)`, it doesn't return nil just because
      -- the app hasn't finished launching, which made us open the next app too.
      -- If it's not installed we want to try the next app_id.
      if hs.application.launchOrFocus(app_id) then
        return
      end
    end
  end
end

local open_application = function(...)
  local app_ids = { ... }

  local app = attempt_to_open_first_valid_app(app_ids)
  if app == nil then
    return
  end

  local all_windows = table_filter(app:allWindows(), function(window)
    return not window:isMinimized()
  end)
  table.sort(all_windows, function(a, b)
    return a:id() < b:id()
  end)

  local windows_length = table_length(all_windows)

  -- If there are more than 1 windows for this application we try to focus
  -- the window on the next index.
  if windows_length > 1 then
    local focused_window = app:focusedWindow()
    local focused_index = table_find_index(all_windows, function(window)
      return window == focused_window
    end) or 0
    local next_index = (focused_index % windows_length) + 1
    all_windows[next_index]:focus()
  end
end

return {
  open_application = open_application,
}
