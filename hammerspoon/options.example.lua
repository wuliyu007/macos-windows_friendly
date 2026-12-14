-- Installed as options.lua on first setup. Edit that local copy only.
return {
  switcher = true,       -- false leaves both Tab shortcuts to macOS / other apps
  commandTab = true,     -- false keeps native Command+Tab and still uses Option+Tab
  extraExcludedIDs = {
    -- "com.microsoft.VSCode",  -- whole app, including the integrated terminal
  },
  extraExcludedNames = {
    -- "Example SSH",
  },
  displays = true,       -- inert until a local desk_profile.lua exists
}
