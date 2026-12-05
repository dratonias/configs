-- unity.lua
--
-- Unity integration, together with the nvim/unity/code shim:
--
-- * Unity only reimports changed files when its window gets focus. Its Visual
--   Studio package (com.unity.ide.visualstudio) also listens on UDP port
--   56000 + pid % 1000 + 2 for VS messages, so on save we send it a Refresh
--   message instead.
-- * Both that listener and the .sln/.csproj generation roslyn_ls needs only
--   run while Unity thinks VS Code is the editor, which is what the shim is
--   for: set Preferences > External Tools > External Script Editor to
--   nvim/unity/code, then click "Regenerate project files".

local M = {}

-- Messaging wire format: int32 message type + int32-length-prefixed string,
-- little endian. MessageType.Refresh = 8, empty value
local refresh_message = '\8\0\0\0\0\0\0\0'

---@param source integer|string buffer or path
---@return string? root of the Unity project containing `source`
function M.project_root(source)
  local root = vim.fs.root(source, 'ProjectSettings')
  if root and vim.uv.fs_stat(root .. '/ProjectSettings/ProjectVersion.txt') then return vim.fs.normalize(root) end
end

---@param project string
---@return integer[] pids of the Unity processes that have `project` open
local function unity_pids(project)
  local pids = {}
  for pid, kind in vim.fs.dir '/proc' do
    if kind == 'directory' and pid:match '^%d+$' then
      local file = io.open('/proc/' .. pid .. '/cmdline', 'rb')
      local cmdline = file and file:read '*a'
      if file then file:close() end
      -- The editor binary is not always called Unity (the Hub starts it as
      -- unityhub-unity-editor-<version>), so match on the -projectPath argument
      if cmdline and cmdline:lower():find('\0-projectpath\0', 1, true) then
        local args = vim.split(cmdline, '\0', { plain = true })
        for i, arg in ipairs(args) do
          if arg:lower() == '-projectpath' and args[i + 1] and vim.fs.normalize(args[i + 1]) == project then
            table.insert(pids, tonumber(pid))
          end
        end
      end
    end
  end
  return pids
end

---Make the Unity editor(s) that have `project` open reimport changed assets
---@param project string
function M.refresh(project)
  -- Asset import workers match too, nothing listens on their port
  for _, pid in ipairs(unity_pids(project)) do
    local udp = vim.uv.new_udp()
    udp:send(refresh_message, '127.0.0.1', 56000 + pid % 1000 + 2, function() udp:close() end)
  end
end

function M.setup()
  vim.api.nvim_create_autocmd('BufWritePost', {
    group = vim.api.nvim_create_augroup('unity-refresh', { clear = true }),
    desc = 'Make Unity reimport saved files without focusing it',
    callback = function(ev)
      local project = M.project_root(ev.buf)
      if project then M.refresh(project) end
    end,
  })
end

return M
