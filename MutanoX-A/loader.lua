-- Luau | loader.lua | Arceus X Android / Roblox client | MutanoX-A
local url = "https://raw.githubusercontent.com/MutanoXX/MutanoX-HUB/main/MutanoX-A/MutanoX-A.lua"
local ok, source = pcall(function() return game:HttpGet(url) end)
if not ok then error("MutanoX-A: falha ao baixar o script: " .. tostring(source), 0) end
if type(source) ~= "string" or #source < 200 or source:match("^%s*<") then
    error("MutanoX-A: o GitHub não retornou código Lua válido.", 0)
end
local run, reason = loadstring(source)
if type(run) ~= "function" then error("MutanoX-A: erro de compilação: " .. tostring(reason), 0) end
return run()
