local source = [====[-- Luau | loader.lua | Arceus X Android / Roblox client | MutanoX-A
local url = "https://raw.githubusercontent.com/MutanoXX/MutanoX-HUB/main/MutanoX-A/MutanoX-A.lua"
local ok, source = pcall(function() return game:HttpGet(url) end)
if not ok then error("MutanoX-A: falha ao baixar o script: " .. tostring(source), 0) end
if type(source) ~= "string" or #source < 200 or source:match("^%s*<") then
    error("MutanoX-A: o GitHub não retornou código Lua válido.", 0)
end
local run, reason = loadstring(source)
if type(run) ~= "function" then error("MutanoX-A: erro de compilação: " .. tostring(reason), 0) end
return run()
]====]
local function check(name,body,shouldPass,shouldThrow)
    local f=assert(loadstring(source))
    local env=setmetatable({game={HttpGet=function(self,url)
        assert(url=="https://raw.githubusercontent.com/MutanoXX/MutanoX-HUB/main/MutanoX-A/MutanoX-A.lua")
        if shouldThrow then error("network unavailable")end
        return body
    end}},{__index=getfenv()})
    setfenv(f,env)
    local ok,result=pcall(f)
    assert(ok==shouldPass,name)
    if shouldPass then assert(result=="loader-ok")end
    print("PASS",name)
end
check("valid Lua response", "--"..string.rep("x",210).."\nreturn 'loader-ok'",true)
check("network failure",nil,false,true)
check("HTML response",string.rep(" ",4).."<html>"..string.rep("x",210),false)
check("short response","404: Not Found",false)
check("compile failure",string.rep("not lua ",50),false)
print("RESULT",5,"loader checks passed")
