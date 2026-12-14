-- Local Luau simulation of Roblox services and scheduler; no network calls.
local SOURCE = [====[
-- Luau | MutanoX-A.lua | Roblox client / Arceus X Android | Steal an Anime Pack
-- v0.2.0: original UI and controller; runtime compatibility requires an in-game check.
local VERSION, UNIVERSE = "0.2.0", 10701622575
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Http = game:GetService("HttpService")
local World = game:GetService("Workspace")
local Player = Players.LocalPlayer
assert(Player, "MutanoX-A precisa do cliente Roblox.")
local env = type(getgenv) == "function" and getgenv() or _G
if type(env.MutanoX_A) == "table" and type(env.MutanoX_A.Shutdown) == "function" then
    pcall(env.MutanoX_A.Shutdown)
end
local S = {alive = true, jobs = {}, connections = {}, logs = {}, calls = 0, epoch = 0}
local C = {stage = 1, interval = 1.5, resume = false, compact = false, dockX = 1, dockY = 0.5, winX = 0.5, winY = 0.5}
local actions = {}
local refreshBadge = function() end
local sellArmed, sellText, sellIds = 0, nil, nil
local autoSellArmed, autoSellButton = 0, nil
local store = "MutanoX-A.config.json"
if type(isfile) == "function" and type(readfile) == "function" then
    pcall(function()
        if not isfile(store) then return end
        local raw = readfile(store)
        if #raw > 16000 then return end
        local data = Http:JSONDecode(raw)
        if type(data) ~= "table" then return end
        for _, k in ipairs({"dockX", "dockY", "winX", "winY"}) do
            if type(data[k]) == "number" and data[k] == data[k] then C[k] = math.clamp(data[k], 0, 1) end
        end
        if type(data.resume) == "boolean" then C.resume = data.resume end
        if type(data.compact) == "boolean" then C.compact = data.compact end
        if type(data.stage) == "number" and data.stage == data.stage then C.stage = math.clamp(math.floor(data.stage), 1, 10) end
        if type(data.interval) == "number" and data.interval == data.interval then C.interval = math.clamp(data.interval, 0.8, 5) end
    end)
end
local function save()
    if type(writefile) == "function" then pcall(writefile, store, Http:JSONEncode(C)) end
end
local function connect(signal, callback)
    local c = signal:Connect(callback)
    table.insert(S.connections, c)
    return c
end
local logView, statusView, counterView
local function log(message)
    local line = os.date("%H:%M:%S") .. "  " .. tostring(message):sub(1, 500)
    table.insert(S.logs, line)
    if #S.logs > 60 then table.remove(S.logs, 1) end
    if logView then logView.Text = table.concat(S.logs, "\n") end
    if statusView then statusView.Text = tostring(message):sub(1, 110) end
end
local function called()
    S.calls += 1
    if counterView then counterView.Text = tostring(S.calls) .. " chamadas enviadas" end
end
local function path(root, ...)
    for _, name in ipairs({...}) do
        root = root and root:FindFirstChild(name)
        if not root then return nil end
    end
    return root
end
local function target()
    if game.GameId ~= UNIVERSE then error("Abra Steal an Anime Pack (Anime Tuff Games).", 0) end
end
local function rootPart()
    local char = Player.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end
local function valid(job)
    return S.alive and S.jobs[job.name] == job
end
local function delay(job, seconds)
    local untilTime = os.clock() + seconds
    repeat
        if not valid(job) then return false end
        task.wait(math.min(0.1, math.max(0, untilTime - os.clock())))
    until os.clock() >= untilTime
    return valid(job)
end
local controls = {}
local function paint(name, on, text)
    if name == "VendaAuto" and autoSellButton then autoSellButton.Text = on and "VENDA AUTOMÁTICA: LIGADA" or "VENDA AUTOMÁTICA: DESLIGADA" end
    local control = controls[name]
    if control then
        control.button.Text = on and "LIGADO" or "LIGAR"
        control.button.BackgroundColor3 = on and Color3.fromRGB(113, 80, 236) or Color3.fromRGB(39, 42, 58)
        control.detail.Text = text or (on and "Ativo" or control.description)
    end
end
local function stop(name, reason)
    local job = S.jobs[name]
    S.jobs[name] = nil
    if job then
        if job.release then pcall(job.release) end
        if job.connection then pcall(function() job.connection:Disconnect() end) end
        if job.idleRelease then pcall(task.cancel, job.idleRelease) end
        if job.rpc then pcall(task.cancel, job.rpc) end
        if job.thread then pcall(task.cancel, job.thread) end
        if job.restore and job.character == Player.Character then
            local root = rootPart()
            if root then pcall(function() root.CFrame = job.restore end) end
        end
    end
    paint(name, false, reason)
    refreshBadge()
end
local function stopAll()
    S.epoch += 1
    if S.resumeThread then pcall(task.cancel, S.resumeThread); S.resumeThread = nil end
    sellArmed, sellIds, autoSellArmed = 0, nil, 0
    if autoSellButton then autoSellButton.Text = "VENDA AUTOMÁTICA: DESLIGADA" end
    if sellText then sellText.Text = "VENDER ITENS COM PACKID" end
    local names = {}
    for name in pairs(S.jobs) do table.insert(names, name) end
    for _, name in ipairs(names) do stop(name) end
    log("Todas as rotinas paradas.")
end
local function rpc(job, callback)
    if not valid(job) then return end
    local done, ok, result = false, false, nil
    job.rpc = task.spawn(function()
        ok, result = pcall(callback)
        done = true
    end)
    local deadline = os.clock() + 8
    while not done and os.clock() < deadline and valid(job) do task.wait(0.05) end
    if not valid(job) then return end
    if not done then
        pcall(task.cancel, job.rpc)
        job.rpc = nil
        error("Resposta demorou mais de 8 s; rotina interrompida.", 0)
    end
    job.rpc = nil
    if not ok then error(tostring(result), 0) end
    if result == false and not job.reportedFalse then
        job.reportedFalse = true
        log(job.name .. ": retorno false; aguardando próximo ciclo.")
    elseif result ~= false then job.reportedFalse = false end
    called()
    return result
end
local function remoteModules()
    local module = path(RS, "Shared", "Modules", "Remotes")
    if not module or not module:IsA("ModuleScript") then error("Shared.Modules.Remotes não encontrado.", 0) end
    local remotes = require(module)
    if type(remotes) ~= "table" or type(remotes.Get) ~= "function" then error("API de remotes mudou.", 0) end
    return remotes
end
local function directRemote(namespace, name)
    local remote = path(RS, "Remotes", namespace, name)
    if not remote or not remote:IsA("RemoteFunction") then error(namespace .. "." .. name .. " indisponível.", 0) end
    return remote
end
local function launch(name, action)
    target()
    if not S.alive then return end
    if S.jobs[name] then stop(name); return end
    action = action or actions[name]
    assert(type(action) == "function", "Rotina não registrada: " .. name)
    local conflict = {}
    if name == "Farm" then conflict = {"Steal", "Place", "Open", "Equip", "VendaAuto"}
    elseif name == "Steal" then conflict = {"Farm", "Place"}
    elseif name == "Place" then conflict = {"Farm", "Steal", "VendaAuto"}
    elseif name == "Open" or name == "Equip" then conflict = {"Farm", "VendaAuto"}
    elseif name == "VendaAuto" then conflict = {"Farm", "Place", "Open", "Equip"}
    elseif name == "Upgrades" then conflict = {"Sorte"}
    elseif name == "Sorte" then conflict = {"Upgrades"} end
    for _, other in ipairs(conflict) do if S.jobs[other] then stop(other, "Substituído por " .. name) end end
    local job = {name = name}
    S.jobs[name] = job
    refreshBadge()
    paint(name, true)
    log(name .. " iniciado.")
    job.thread = task.defer(function()
        local ok, reason = pcall(function() action(job) end)
        if S.jobs[name] ~= job then return end
        job.thread = nil
        stop(name, ok and "Finalizado" or "Interrompido; consulte Registro")
        if not ok and S.alive then log(name .. ": " .. tostring(reason)) end
    end)
end
local function periodic(job, action)
    while valid(job) do
        action()
        if not delay(job, C.interval) then return end
    end
end
local function rebirth(job)
    local remotes = remoteModules()
    local module = path(RS, "Shared", "Configs", "RebirthConfig")
    if not module then error("RebirthConfig indisponível.", 0) end
    local config = require(module)
    if type(config) ~= "table" or type(config.Remote) ~= "table" then error("RebirthConfig mudou.", 0) end
    local namespace, request = config.Remote.Namespace, config.Remote.Request
    if type(namespace) ~= "string" or type(request) ~= "string" then error("Configuração de rebirth inválida.", 0) end
    local remote = remotes.Get(namespace, request)
    if not remote or type(remote.Invoke) ~= "function" then error("Rebirth.Invoke indisponível.", 0) end
    periodic(job, function() rpc(job, function() return remote:Invoke() end) end)
end
local function luck(job)
    local remote = directRemote("LuckMachine", "Upgrade")
    periodic(job, function() rpc(job, function() return remote:InvokeServer("One") end) end)
end
local function train(job)
    local remotes = remoteModules()
    local remote = remotes.Get("Treadmill", "Boost")
    if not remote or type(remote.Connect) ~= "function" or type(remote.Fire) ~= "function" then
        error("Treadmill.Boost mudou.", 0)
    end
    local last = -math.huge
    job.connection = remote:Connect(function(value)
        if not valid(job) or os.clock() - last < 0.8 then return end
        last = os.clock()
        -- The source echoes one server Boost payload; a true 2x effect is unverified.
        local ok, reason = pcall(function() remote:Fire(value) end)
        if ok then called() else
            log("Treino: " .. tostring(reason))
            stop("Treino")
        end
    end)
    if not job.connection then error("Boost não retornou uma conexão.", 0) end
    log("Treino escutando Boost. Entre na esteira; efeito 2x não verificado.")
    while delay(job, 1) do end
end
local function gatherPackIds()
    local seen, ids = {}, {}
    for _, name in ipairs({"Character", "Backpack", "Inventory", "Units", "Characters", "Storage"}) do
        local folder = name == "Character" and Player.Character or Player:FindFirstChild(name)
        if folder then
            for _, item in ipairs(folder:GetChildren()) do
                local id = item:GetAttribute("PackId")
                if id == nil then
                    local value = item:FindFirstChild("PackId")
                    if value and value:IsA("ValueBase") then id = value.Value end
                end
                if type(id) == "string" or type(id) == "number" then
                    id = tostring(id)
                    if #id > 0 and not seen[id] then seen[id] = true; table.insert(ids, id) end
                end
            end
        end
    end
    return ids
end
local function sell(job, ids)
    local remote = directRemote("Economy", "SellItems")
    ids = ids or gatherPackIds()
    if #ids == 0 then log("Nenhum item com PackId encontrado."); return end
    rpc(job, function() return remote:InvokeServer(ids) end)
    log("Venda enviada para " .. #ids .. " PackIds. Confira o inventário.")
end
local function packsForStage()
    local folder = path(World, "Game", "Packs", "Stage" .. C.stage, "SpawnedPacks")
    local models = {}
    if folder then
        for _, child in ipairs(folder:GetChildren()) do
            if child:IsA("Model") and child:FindFirstChildWhichIsA("BasePart", true) then table.insert(models, child) end
        end
    end
    return models
end
local function packId(item)
    local id = item:GetAttribute("PackId")
    if id == nil then
        local v = item:FindFirstChild("PackId")
        if v and v:IsA("ValueBase") then id = v.Value end
    end
    if type(id) == "string" and #id > 0 or type(id) == "number" then return id end
    return nil
end
local function ownedPlot()
    local plots = World:FindFirstChild("Plots")
    if not plots then return nil end
    local function mine(object)
        local owner = object:GetAttribute("PlotOwnerUserId")
        return object.Name == "PlotModel" and owner ~= nil and tostring(owner) == tostring(Player.UserId)
    end
    if S.plot and S.plot.Parent and mine(S.plot) then return S.plot end
    for _, object in ipairs(plots:GetDescendants()) do
        if mine(object) then S.plot = object; return object end
    end
    return nil
end
local function packTools()
    local result = {}
    local function scan(folder)
        if not folder then return end
        for _, tool in ipairs(folder:GetChildren()) do
            if tool:IsA("Tool") and tool:GetAttribute("CardIsPack") == true and packId(tool) ~= nil then table.insert(result, tool) end
        end
    end
    scan(Player.Character)
    scan(Player:FindFirstChild("Backpack"))
    return result
end
local function ownedGround()
    local plot = ownedPlot()
    local ground = plot and plot:FindFirstChild("Ground1")
    if ground and ground:IsA("BasePart") then return plot, ground end
    return plot, nil
end
local function plotReturn()
    local _, ground = ownedGround()
    if ground then return CFrame.new(ground.CFrame:PointToWorldSpace(Vector3.new(0, ground.Size.Y/2 + 3, 0))) end
    return nil
end
local function bindMovement(job)
    local root = rootPart()
    if not root then error("Aguarde seu personagem aparecer.", 0) end
    job.character = Player.Character
    job.restore = S.manualReturn or plotReturn() or root.CFrame
    job.cooldown = {}
end
local function movementRoot(job)
    if Player.Character ~= job.character then error("Personagem mudou; aguarde a retomada ou ligue novamente.", 0) end
    local root = rootPart()
    if not root then error("Personagem indisponível.", 0) end
    return root
end
local function returnHome(job)
    if valid(job) and job.character == Player.Character then
        local root = rootPart()
        if root and job.restore then root.CFrame = job.restore end
    end
end
local function awaitState(job, predicate, seconds)
    local deadline = os.clock() + seconds
    repeat
        if not valid(job) then return false end
        if predicate() then return true end
        if not delay(job, 0.1) then return false end
    until os.clock() >= deadline
    return valid(job) and predicate()
end
local function phase(job, content)
    if valid(job) then paint(job.name, true, content) end
end
local function stealStep(job)
    if type(fireproximityprompt) ~= "function" then error("Este executor não expõe fireproximityprompt.", 0) end
    local root, choices = movementRoot(job), packsForStage()
    if #choices == 0 then phase(job, "Aguardando packs do Stage " .. C.stage); return false end
    table.sort(choices, function(a, b)
        return (a:GetPivot().Position - root.Position).Magnitude < (b:GetPivot().Position - root.Position).Magnitude
    end)
    local pack
    for _, choice in ipairs(choices) do
        if not job.cooldown[choice] or job.cooldown[choice] <= os.clock() then pack = choice; break end
    end
    if not pack then return false end
    job.cooldown[pack] = os.clock() + 5
    phase(job, "Coletando no Stage " .. C.stage)
    root.CFrame = pack:GetPivot() + Vector3.new(0, 3, 0)
    if not delay(job, 0.6) then return false end
    local prompt = pack:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not prompt or not prompt.Enabled then
        returnHome(job)
        error("Pack sem ProximityPrompt ativo; exporte o mapa do jogo.", 0)
    end
    local before, duration = #packTools(), math.clamp(prompt.HoldDuration, 0, 8)
    rpc(job, function() fireproximityprompt(prompt, duration) end)
    if not delay(job, duration + 0.4) then return false end
    returnHome(job)
    return awaitState(job, function() return #packTools() > before end, 2)
end
local function placeStep(job)
    local tools = packTools()
    if #tools == 0 then phase(job, "Aguardando pack na mochila"); return false end
    local plot, ground = ownedGround()
    if not ground then phase(job, "Aguardando sua base e Ground1"); return false end
    local tool, root = tools[1], movementRoot(job)
    local id = packId(tool)
    local key = "place:" .. tostring(id)
    if job.cooldown[key] and job.cooldown[key] > os.clock() then return false end
    job.cooldown[key] = os.clock() + 5
    local remote = directRemote("Packs", "PlaceOwned")
    local cells = math.max(1, math.floor(math.max(ground.Size.X, 1)/5))
    local cursor = job.placeCursor or 0
    job.placeCursor = cursor + 1
    local col, row = cursor % cells, math.floor(cursor/cells) % cells
    local x = cells == 1 and 0 or ((col + 0.5)/cells - 0.5)*ground.Size.X*0.8
    local z = cells == 1 and 0 or ((row + 0.5)/cells - 0.5)*ground.Size.Z*0.8
    local position = ground.CFrame:PointToWorldSpace(Vector3.new(x, ground.Size.Y/2, z))
    local humanoid = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
    if tool.Parent ~= Player.Character and humanoid then humanoid:EquipTool(tool) end
    phase(job, "Colocando pack na sua base")
    root.CFrame = CFrame.new(position + Vector3.new(0, 3, 0))
    if not delay(job, 0.4) then return false end
    local result = rpc(job, function() return remote:InvokeServer({PackId = id, Position = position}) end)
    returnHome(job)
    if not valid(job) or result == false then return false end
    return awaitState(job, function()
        if tool.Parent ~= Player.Character and tool.Parent ~= Player:FindFirstChild("Backpack") then return true end
        local placed = plot:FindFirstChild("PlacedPacks")
        if placed then
            for _, item in ipairs(placed:GetChildren()) do if packId(item) == id then return true end end
        end
        return false
    end, 3)
end
local function openStep(job)
    local plot = ownedPlot()
    local folder = plot and plot:FindFirstChild("PlacedPacks")
    if not folder then phase(job, "Aguardando packs na sua base"); return false end
    job.cooldown = job.cooldown or {}
    for _, item in ipairs(folder:GetChildren()) do
        local id = packId(item)
        if id ~= nil and item:GetAttribute("IsHatchery") == true then
            local key = "open:" .. tostring(id)
            if not job.cooldown[key] or job.cooldown[key] <= os.clock() then
                job.cooldown[key] = os.clock() + 5
                phase(job, "Solicitando abertura de pack")
                local remote = directRemote("Packs", "OpenOwned")
                local result = rpc(job, function() return remote:InvokeServer(id) end)
                if result == false or not valid(job) then return false end
                return awaitState(job, function() return item.Parent ~= folder or item:GetAttribute("IsHatchery") ~= true end, 2)
            end
        end
    end
    return false
end
local function equipStep(job)
    phase(job, "Solicitando Equip Best")
    local remote = directRemote("Packs", "EquipBest")
    return rpc(job, function() return remote:InvokeServer({}) end)
end
local function steal(job)
    bindMovement(job)
    periodic(job, function() stealStep(job) end)
end
local function place(job)
    bindMovement(job)
    periodic(job, function() placeStep(job) end)
end
local function open(job)
    job.cooldown = {}
    periodic(job, function() openStep(job) end)
end
local function equip(job)
    while valid(job) do
        equipStep(job)
        if not delay(job, math.max(8, C.interval)) then return end
    end
end
local function farm(job)
    bindMovement(job)
    local lastEquip = -math.huge
    while valid(job) do
        if not ownedPlot() then
            phase(job, "Aguardando sua base aparecer")
        else
            openStep(job)
            if not valid(job) then return end
            if #packTools() > 0 then placeStep(job) else stealStep(job) end
            if not valid(job) then return end
            if os.clock() - lastEquip >= 15 then equipStep(job); lastEquip = os.clock() end
        end
        if not delay(job, math.max(1, C.interval)) then return end
    end
end
local function upgrades(job)
    local function invokeIfPresent(namespace, name, argument)
        local remote = path(RS, "Remotes", namespace, name)
        if remote and remote:IsA("RemoteFunction") then
            rpc(job, function() return remote:InvokeServer(argument) end)
            return true
        end
        return false
    end
    periodic(job, function()
        local count = 0
        if invokeIfPresent("Treadmill", "Upgrade", {}) then count += 1 end
        if not valid(job) then return end
        if invokeIfPresent("BaseUpgrade", "Purchase", {}) then count += 1 end
        if not valid(job) then return end
        if invokeIfPresent("LuckMachine", "Upgrade", "One") then count += 1 end
        if count == 0 then error("Nenhum remote de upgrade confirmado está disponível.", 0) end
    end)
end
local function autoSell(job)
    while valid(job) do
        local ids = gatherPackIds()
        if #ids > 0 then sell(job, ids) end
        if not delay(job, math.max(5, C.interval)) then return end
    end
end
local function antiIdle(job)
    local virtualUser = game:GetService("VirtualUser")
    local pressed = false
    local function release()
        if pressed then
            pressed = false
            virtualUser:Button2Up(Vector2.new(0, 0), World.CurrentCamera and World.CurrentCamera.CFrame or CFrame.new())
        end
    end
    job.release = release
    job.connection = Player.Idled:Connect(function()
        if not valid(job) or pressed then return end
        local ok, reason = pcall(function()
            virtualUser:CaptureController()
            pressed = true
            virtualUser:Button2Down(Vector2.new(0, 0), World.CurrentCamera and World.CurrentCamera.CFrame or CFrame.new())
            if job.idleRelease then pcall(task.cancel, job.idleRelease) end
            job.idleRelease = task.delay(0.5, function()
                if valid(job) then
                    local released, err = pcall(release)
                    if not released then log("Anti-AFK: " .. tostring(err)); stop("AFK") end
                end
            end)
        end)
        if not ok then log("Anti-AFK: " .. tostring(reason)); stop("AFK") end
    end)
    phase(job, "Escutando inatividade do cliente")
    while delay(job, 1) do end
end
local function gameMap()
    local lines = {"MutanoX-A " .. VERSION .. " · mapa local", "UniverseId=" .. tostring(game.GameId), "PlaceId=" .. tostring(game.PlaceId)}
    local function listing(label, folder, maxDepth, limit)
        table.insert(lines, "\n" .. label)
        if not folder then table.insert(lines, "ausente"); return end
        local rows = {}
        local function walk(node, prefix, depth)
            if depth > maxDepth or #rows >= limit then return end
            local children = node:GetChildren()
            table.sort(children, function(a, b) return a.Name < b.Name end)
            for _, item in ipairs(children) do
                if #rows >= limit then break end
                if item.Name ~= "MutanoX_A" then
                    local location = prefix .. item.Name
                    table.insert(rows, location .. " [" .. item.ClassName .. "]")
                    walk(item, location .. ".", depth + 1)
                end
            end
        end
        walk(folder, "", 1)
        for _, row in ipairs(rows) do table.insert(lines, row) end
        if #rows >= limit then table.insert(lines, "... limite de " .. limit .. " entradas") end
    end
    listing("ReplicatedStorage.Remotes", RS:FindFirstChild("Remotes"), 4, 220)
    listing("Shared.Configs", path(RS, "Shared", "Configs"), 2, 100)
    listing("Shared.Utilities", path(RS, "Shared", "Utilities"), 2, 100)
    listing("Sua base", ownedPlot(), 3, 100)
    listing("Workspace.Game", World:FindFirstChild("Game"), 2, 100)
    return table.concat(lines, "\n")
end
local function diagnostic()
    local rows = {"MutanoX-A " .. VERSION, "UniverseId: " .. tostring(game.GameId), "PlaceId: " .. tostring(game.PlaceId),
        "Jogo esperado: " .. tostring(game.GameId == UNIVERSE), "Sua base: " .. tostring(ownedPlot() ~= nil),
        "Packs na mochila/personagem: " .. #packTools(), "Stage: " .. C.stage .. "; packs visíveis: " .. #packsForStage(),
        "fireproximityprompt: " .. type(fireproximityprompt), "Arquivos: " .. tostring(type(writefile) == "function")}
    for _, spec in ipairs({{"Packs", "PlaceOwned"}, {"Packs", "OpenOwned"}, {"Packs", "EquipBest"}, {"LuckMachine", "Upgrade"}, {"Economy", "SellItems"}}) do
        table.insert(rows, table.concat(spec, ".") .. ": " .. tostring(path(RS, "Remotes", table.unpack(spec)) ~= nil))
    end
    table.insert(rows, "\nREGISTRO\n" .. table.concat(S.logs, "\n"))
    return table.concat(rows, "\n")
end

-- Native mobile UI: all controls remain at least 44 px high.
local palette = {bg = Color3.fromRGB(12, 14, 22), card = Color3.fromRGB(23, 26, 39),
    border = Color3.fromRGB(49, 51, 72), text = Color3.fromRGB(238, 238, 250),
    muted = Color3.fromRGB(159, 163, 185), accent = Color3.fromRGB(167, 137, 255)}
local function make(class, props, parent)
    local object = Instance.new(class)
    for key, value in pairs(props or {}) do object[key] = value end
    object.Parent = parent
    return object
end
local function round(object, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 12)}, object)
end
local function text(parent, content, size, color)
    return make("TextLabel", {Text = content, TextSize = size or 14, TextColor3 = color or palette.text,
        Font = Enum.Font.GothamMedium, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true, Size = UDim2.new(1, 0, 0, 24)}, parent)
end
local function button(parent, content, callback)
    local b = make("TextButton", {Text = content, TextSize = 13, Font = Enum.Font.GothamBold,
        TextColor3 = palette.text, BackgroundColor3 = Color3.fromRGB(39, 42, 58),
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 46), AutoButtonColor = true}, parent)
    round(b, 10)
    connect(b.Activated, function()
        if not S.alive then return end
        local ok, reason = pcall(callback)
        if not ok then log(reason) end
    end)
    return b
end
local gui = make("ScreenGui", {Name = "MutanoX_A", ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 80, IgnoreGuiInset = false}, Player:WaitForChild("PlayerGui", 10))
assert(gui.Parent, "PlayerGui não ficou disponível em 10 segundos.")
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets end)
local safeArea = make("Frame", {Name = "SafeArea", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, gui)
local window = make("Frame", {Name = "Window", BackgroundColor3 = palette.bg, BorderSizePixel = 0,
    Size = UDim2.fromOffset(400, 580), Position = UDim2.fromOffset(10, 10), Active = true, ClipsDescendants = true}, safeArea)
round(window, 18)
make("UIStroke", {Color = palette.border, Thickness = 1}, window)
make("Frame", {Size = UDim2.new(1, 0, 0, 3), BorderSizePixel = 0, BackgroundColor3 = palette.accent}, window)
local header = make("Frame", {Name = "DragHeader", Size = UDim2.new(1, -112, 0, 72), BackgroundTransparency = 1, Active = true}, window)
local title = text(header, "MUTANOX-A", 22)
title.Position, title.Size, title.Font = UDim2.fromOffset(16, 12), UDim2.new(1, -18, 0, 28), Enum.Font.GothamBold
local subtitle = text(header, "ANIME PACK  /  v" .. VERSION, 10, palette.accent)
subtitle.Position, subtitle.Size = UDim2.fromOffset(17, 42), UDim2.new(1, -18, 0, 18)
local dock = make("Frame", {Name = "Dock", BackgroundColor3 = palette.card, BorderSizePixel = 0,
    Size = UDim2.fromOffset(116, 56), Position = UDim2.fromOffset(10, 10), Active = true, ZIndex = 10}, safeArea)
round(dock, 16)
make("UIStroke", {Color = palette.border, Thickness = 1}, dock)
local quickMenu = make("ScrollingFrame", {Name = "QuickMenu", Visible = false, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollingDirection = Enum.ScrollingDirection.Y, BackgroundColor3 = palette.card,
    BorderSizePixel = 0, Size = UDim2.fromOffset(236, 260), Position = UDim2.fromOffset(10, 10), ZIndex = 20}, safeArea)
round(quickMenu, 16)
make("UIStroke", {Color = palette.accent, Thickness = 1}, quickMenu)
make("UIPadding", {PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, quickMenu)
make("UIListLayout", {Padding = UDim.new(0, 6)}, quickMenu)
local function viewport()
    local size = safeArea.AbsoluteSize
    if size.X > 0 and size.Y > 0 then return size end
    return World.CurrentCamera and World.CurrentCamera.ViewportSize or Vector2.new(400, 600)
end
local function clampFrame(frame)
    local size, pos = viewport(), frame.Position
    frame.Position = UDim2.fromOffset(math.clamp(pos.X.Offset, 0, math.max(0, size.X - frame.Size.X.Offset)),
        math.clamp(pos.Y.Offset, 0, math.max(0, size.Y - frame.Size.Y.Offset)))
end
local function locateMenu()
    local v = viewport()
    local dx, dy = dock.Position.X.Offset, dock.Position.Y.Offset
    local x = dx + dock.Size.X.Offset/2 - quickMenu.Size.X.Offset/2
    local y = dy + dock.Size.Y.Offset + 8
    if y + quickMenu.Size.Y.Offset > v.Y then y = dy - quickMenu.Size.Y.Offset - 8 end
    quickMenu.Position = UDim2.fromOffset(x, y)
    clampFrame(quickMenu)
end
local function showWindow(value)
    window.Visible = value
    quickMenu.Visible = false
end
local function showMenu()
    locateMenu()
    quickMenu.Visible = not quickMenu.Visible
end
local menuButton = button(window, "⋮", showMenu)
menuButton.Size, menuButton.Position = UDim2.fromOffset(44, 44), UDim2.new(1, -102, 0, 15)
local hideButton = button(window, "×", function() showWindow(false) end)
hideButton.Size, hideButton.Position = UDim2.fromOffset(44, 44), UDim2.new(1, -52, 0, 15)
local suppressDockTapUntil, dockDragging = 0, false
local bubble = button(dock, "MX", function()
    if os.clock() < suppressDockTapUntil or dockDragging then return end
    showWindow(not window.Visible)
end)
bubble.Name, bubble.Size, bubble.Position, bubble.ZIndex = "Reopen", UDim2.fromOffset(50, 48), UDim2.fromOffset(4, 4), 11
bubble.BackgroundColor3 = Color3.fromRGB(98, 66, 192)
local dockStop = button(dock, "STOP", function() stopAll(); quickMenu.Visible = false end)
dockStop.Size, dockStop.Position, dockStop.ZIndex = UDim2.fromOffset(52, 48), UDim2.fromOffset(60, 4), 11
dockStop.TextSize, dockStop.BackgroundColor3 = 11, Color3.fromRGB(108, 42, 65)
local badge = text(bubble, "0", 10, palette.accent)
badge.Name, badge.Size, badge.Position, badge.ZIndex = "ActiveCount", UDim2.fromOffset(14, 14), UDim2.new(1, -14, 0, 0), 12
refreshBadge = function()
    local count = 0
    for _ in pairs(S.jobs) do count += 1 end
    badge.Text = tostring(count)
end
local shutdown
button(quickMenu, "ABRIR / RECOLHER", function() showWindow(not window.Visible) end)
button(quickMenu, "PARAR TUDO", function() stopAll(); quickMenu.Visible = false end)
button(quickMenu, "VOLTAR AO PONTO DE RETORNO", function()
    target()
    local destination = S.manualReturn or plotReturn()
    if not destination then error("Marque um retorno em Ajustes ou aguarde sua base.", 0) end
    stop("Steal"); stop("Place"); stop("Farm")
    local root = rootPart()
    if root then root.CFrame = destination; log("Retorno solicitado.") end
    quickMenu.Visible = false
end)
button(quickMenu, "ENCERRAR SCRIPT", function() if shutdown then shutdown() end end)
button(quickMenu, "FECHAR ATALHOS", function() quickMenu.Visible = false end)
for _, child in ipairs(quickMenu:GetChildren()) do if child:IsA("GuiObject") then child.ZIndex = 21 end end
local tabs = make("ScrollingFrame", {Name = "Tabs", Position = UDim2.fromOffset(12, 77), Size = UDim2.new(1, -24, 0, 48),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X}, window)
make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, tabs)
local body = make("Frame", {Position = UDim2.fromOffset(12, 137), Size = UDim2.new(1, -24, 1, -217), BackgroundTransparency = 1}, window)
local footer = make("Frame", {Position = UDim2.new(0, 12, 1, -70), Size = UDim2.new(1, -24, 0, 58), BackgroundTransparency = 1}, window)
statusView = text(footer, "Pronto. Todas as rotinas começam desligadas.", 10, palette.muted)
statusView.Size = UDim2.new(1, -126, 0, 38)
counterView = text(footer, "0 chamadas enviadas", 10, palette.muted)
counterView.Position, counterView.Size = UDim2.fromOffset(0, 40), UDim2.new(1, -126, 0, 16)
local emergency = button(footer, "PARAR TUDO", stopAll)
emergency.Position, emergency.Size = UDim2.new(1, -118, 0, 4), UDim2.fromOffset(118, 46)
emergency.BackgroundColor3 = Color3.fromRGB(108, 42, 65)
local pages, tabButtons = {}, {}
local function newPage(id, label)
    local page = make("ScrollingFrame", {Name = id, Size = UDim2.fromScale(1, 1), Visible = false,
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = palette.accent,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y}, body)
    make("UIPadding", {PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8)}, page)
    make("UIListLayout", {Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder}, page)
    pages[id] = page
    local tab = button(tabs, label, function()
        for key, frame in pairs(pages) do
            frame.Visible = key == id
            tabButtons[key].BackgroundColor3 = key == id and Color3.fromRGB(75, 54, 130) or Color3.fromRGB(25, 28, 41)
        end
    end)
    tab.Name, tab.Size = "Tab" .. id, UDim2.fromOffset(94, 44)
    tabButtons[id] = tab
    return page
end
local farmPage = newPage("Farm", "FARM")
local packsPage = newPage("Packs", "PACKS")
local progressPage = newPage("Progress", "PROGRESSO")
local setupPage = newPage("Setup", "AJUSTES")
local registryPage = newPage("Registry", "REGISTRO")
local function note(parent, heading, content)
    local card = make("Frame", {BackgroundColor3 = palette.card, Size = UDim2.new(1, 0, 0, 104), BorderSizePixel = 0}, parent)
    round(card)
    local a = text(card, heading, 12, palette.accent)
    a.Position, a.Size = UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 24)
    local b = text(card, content, 11, palette.muted)
    b.Position, b.Size = UDim2.fromOffset(12, 34), UDim2.new(1, -24, 0, 62)
    return card
end
local function toggle(parent, id, label, description, action)
    actions[id] = action
    local card = make("Frame", {Name = "Control" .. id, BackgroundColor3 = palette.card, Size = UDim2.new(1, 0, 0, 102), BorderSizePixel = 0}, parent)
    round(card)
    local a = text(card, label, 14)
    a.Position, a.Size = UDim2.fromOffset(12, 9), UDim2.new(1, -112, 0, 28)
    local detail = text(card, description, 11, palette.muted)
    detail.Position, detail.Size = UDim2.fromOffset(12, 38), UDim2.new(1, -112, 0, 56)
    local b = button(card, "LIGAR", function() launch(id, action) end)
    b.Position, b.Size = UDim2.new(1, -94, 0.5, -23), UDim2.fromOffset(82, 46)
    controls[id] = {button = b, detail = detail, description = description}
end
note(farmPage, "STEAL AN ANIME PACK", "Stage selecionado • rotinas independentes\nMX abre/recolhe. Segure MX para atalhos; STOP para tudo.")
toggle(farmPage, "Farm", "Farm completo", "Coleta → coloca → abre → equipa. Base identificada pelo dono. Não vende nem renasce sozinho.", farm)
toggle(farmPage, "Steal", "Auto Steal", "Coleta no Stage escolhido. Retorna à sua base ou ao ponto marcado.", steal)
toggle(farmPage, "AFK", "Anti-AFK", "Responde à inatividade do cliente. Não reconecta uma sessão desconectada.", antiIdle)
note(packsPage, "CONTROLE DOS PACKS", "Farm completo coordena essas ações. Ativá-las separadamente encerra o ciclo completo para evitar chamadas duplicadas.")
toggle(packsPage, "Place", "Auto Place", "Coloca packs da mochila na sua própria base com PlaceOwned.", place)
toggle(packsPage, "Open", "Auto Open", "Solicita abertura dos packs da sua base identificados como IsHatchery.", open)
toggle(packsPage, "Equip", "Equip Best", "Solicita ao jogo equipar a melhor coleção. Intervalo mínimo de 8 segundos.", equip)
sellText = button(packsPage, "VENDER ITENS COM PACKID", function()
    target()
    if S.jobs.Venda then log("Venda já está em andamento."); return end
    if sellArmed == 0 or os.clock() > sellArmed then
        sellIds = gatherPackIds()
        if #sellIds == 0 then log("Nenhum PackId encontrado para vender."); return end
        sellArmed = os.clock() + 5
        sellText.Text = "CONFIRMAR VENDA · " .. #sellIds .. " ITENS"
        task.delay(5, function()
            if S.alive and os.clock() >= sellArmed then sellText.Text = "VENDER ITENS COM PACKID" end
        end)
        return
    end
    local confirmed = sellIds
    sellArmed, sellIds = 0, nil
    sellText.Text = "VENDER ITENS COM PACKID"
    launch("Venda", function(job) sell(job, confirmed) end)
end)
actions.VendaAuto = autoSell
autoSellButton = button(packsPage, "VENDA AUTOMÁTICA: DESLIGADA", function()
    target()
    if S.jobs.VendaAuto then stop("VendaAuto"); return end
    if autoSellArmed == 0 or os.clock() > autoSellArmed then
        autoSellArmed = os.clock() + 5
        autoSellButton.Text = "CONFIRMAR VENDA AUTOMÁTICA"
        task.delay(5, function()
            if S.alive and not S.jobs.VendaAuto and os.clock() >= autoSellArmed then autoSellButton.Text = "VENDA AUTOMÁTICA: DESLIGADA" end
        end)
        return
    end
    autoSellArmed = 0
    launch("VendaAuto", autoSell)
end)
note(packsPage, "VENDA AUTOMÁTICA", "Vende itens com PackId a cada 5 s. Pode incluir unidades da coleção. Confirme com dois toques; substitui o Farm completo.")
toggle(progressPage, "Rebirth", "Auto Rebirth", "Solicita renascimento. Os requisitos e os resets são definidos pelo servidor.", rebirth)
toggle(progressPage, "Sorte", "Upgrade de sorte", "Compra uma melhoria por ciclo usando a moeda do jogo.", luck)
toggle(progressPage, "Upgrades", "Upgrades da base", "Esteira + base + sorte. Compra melhorias disponíveis; não inclui auras.", upgrades)
toggle(progressPage, "Treino", "Treino · reforço de Boost", "Entre na esteira. Reenvio de Boost recuperado da fonte; multiplicador 2x não comprovado.", train)
note(progressPage, "FUNÇÕES AINDA NÃO RECUPERADAS", "Dungeon, Auto Index, início automático do treino, Luck Boost separado e modos Instant/Bypass dependem de dados adicionais. Exporte o mapa em Registro.")
local stageButton
stageButton = button(setupPage, "STAGE  " .. C.stage .. "  ›", function()
    stop("Steal", "Stage alterado; ligue novamente")
    stop("Farm", "Stage alterado; ligue novamente")
    C.stage = C.stage % 10 + 1
    stageButton.Text = "STAGE  " .. C.stage .. "  ›"
    save()
end)
local intervalButton
intervalButton = button(setupPage, string.format("INTERVALO  %.1f s  ›", C.interval), function()
    C.interval = C.interval >= 5 and 1 or math.min(5, C.interval + 0.5)
    intervalButton.Text = string.format("INTERVALO  %.1f s  ›", C.interval)
    save()
end)
local resumeButton
resumeButton = button(setupPage, "RETOMADA NO RESPAWN: " .. (C.resume and "LIGADA" or "DESLIGADA"), function()
    C.resume = not C.resume
    resumeButton.Text = "RETOMADA NO RESPAWN: " .. (C.resume and "LIGADA" or "DESLIGADA")
    save()
end)
button(farmPage, "INICIAR MODO AFK", function()
    target()
    C.resume = true
    resumeButton.Text = "RETOMADA NO RESPAWN: LIGADA"
    save()
    if not S.jobs.Farm then launch("Farm", farm) end
    if not S.jobs.AFK then launch("AFK", antiIdle) end
    log("Modo AFK iniciado: Farm + anti-inatividade + retomada no respawn.")
end)
note(farmPage, "MODO AFK", "Ativa o Farm completo, Anti-AFK e retomada no respawn. Não reconecta após queda do servidor e não ativa venda ou rebirth.")
note(setupPage, "RETOMADA OPCIONAL", "Quando ligada, retoma as rotinas ativas após o personagem reaparecer. Venda automática não é retomada. STOP cancela qualquer retomada pendente.")
button(setupPage, "MARCAR PONTO DE RETORNO", function()
    target()
    local root = rootPart()
    if not root then error("Personagem ainda não apareceu.", 0) end
    stop("Steal"); stop("Place"); stop("Farm")
    S.manualReturn = root.CFrame
    log("Ponto de retorno marcado para esta sessão.")
end)
button(setupPage, "USAR RETORNO AUTOMÁTICO DA BASE", function()
    stop("Steal"); stop("Place"); stop("Farm")
    S.manualReturn = nil
    log("Retorno automático da sua base selecionado.")
end)
local resize, compactButton
compactButton = button(setupPage, "JANELA: " .. (C.compact and "COMPACTA" or "CONFORTO"), function()
    C.compact = not C.compact
    compactButton.Text = "JANELA: " .. (C.compact and "COMPACTA" or "CONFORTO")
    if resize then resize() end
    save()
end)
button(setupPage, "CENTRALIZAR JANELA", function()
    C.winX, C.winY = 0.5, 0.5
    if resize then resize() end
    save()
end)
note(setupPage, "ATALHOS NO MOBILE", "Toque MX: abrir/recolher. Arraste MX: mover os atalhos. Segure MX ou toque ⋮: menu rápido. × recolhe; Encerrar script remove tudo.")
button(registryPage, "VERIFICAR COMPATIBILIDADE", function()
    log("Universe " .. tostring(game.GameId) .. " • " .. (game.GameId == UNIVERSE and "jogo identificado" or "jogo diferente"))
    log("Sua base: " .. (ownedPlot() and "identificada" or "não encontrada/fora do streaming"))
    for _, pair in ipairs({{"Packs", "PlaceOwned"}, {"Packs", "OpenOwned"}, {"Packs", "EquipBest"}, {"LuckMachine", "Upgrade"}, {"Economy", "SellItems"}}) do
        log(table.concat(pair, ".") .. ": " .. (path(RS, "Remotes", table.unpack(pair)) and "presente" or "ausente"))
    end
end)
button(registryPage, "COPIAR DIAGNÓSTICO", function()
    if type(setclipboard) ~= "function" then error("Clipboard indisponível neste executor.", 0) end
    setclipboard(diagnostic())
    log("Diagnóstico copiado.")
end)
button(registryPage, "EXPORTAR MAPA DO JOGO", function()
    local report, exported = gameMap(), false
    if type(setclipboard) == "function" then setclipboard(report); exported = true end
    if type(writefile) == "function" then
        local ok = pcall(writefile, "MutanoX-A.game-map.txt", report)
        if ok then exported = true end
    end
    if not exported then error("Executor sem clipboard/arquivos para exportar.", 0) end
    log("Mapa exportado localmente. Cole o texto na conversa para investigar Dungeon/Index.")
end)
note(registryPage, "MAPA LOCAL", "Lista nomes/classes de remotes, configs e objetos da base. Não executa esses remotes nem envia o relatório para terceiros.")
logView = make("TextLabel", {Name = "Log", Text = "", TextSize = 11, Font = Enum.Font.Code, TextColor3 = palette.muted,
    BackgroundColor3 = palette.card, BorderSizePixel = 0, TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y}, registryPage)
round(logView)
make("UIPadding", {PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, logView)
pages.Farm.Visible = true
tabButtons.Farm.BackgroundColor3 = Color3.fromRGB(75, 54, 130)
resize = function()
    local v = viewport()
    window.Size = UDim2.fromOffset(math.max(240, math.min(410, v.X - 20)), math.max(246, math.min(C.compact and 460 or 610, v.Y - 16)))
    window.Position = UDim2.fromOffset(math.max(0, v.X - window.Size.X.Offset)*C.winX, math.max(0, v.Y - window.Size.Y.Offset)*C.winY)
    dock.Position = UDim2.fromOffset(math.max(0, v.X - dock.Size.X.Offset)*C.dockX, math.max(0, v.Y - dock.Size.Y.Offset)*C.dockY)
    clampFrame(window); clampFrame(dock)
    quickMenu.Size = UDim2.fromOffset(math.min(236, math.max(180, v.X - 12)), math.min(288, math.max(162, v.Y - 16)))
    locateMenu()
end
local function remember(frame, prefix)
    local v = viewport()
    C[prefix .. "X"] = frame.Position.X.Offset/math.max(1, v.X - frame.Size.X.Offset)
    C[prefix .. "Y"] = frame.Position.Y.Offset/math.max(1, v.Y - frame.Size.Y.Offset)
    save()
end
local function draggable(handle, frame, prefix, floating)
    local pointer, origin, initial, moved, longPressed, serial
    serial = 0
    connect(handle.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        serial += 1
        pointer, origin, initial, moved, longPressed = input, input.Position, frame.Position, false, false
        if floating then
            dockDragging = false
            local current = serial
            task.delay(0.6, function()
                if S.alive and pointer and serial == current and not moved then
                    longPressed = true
                    suppressDockTapUntil = os.clock() + 0.4
                    showMenu()
                end
            end)
        end
    end)
    connect(UIS.InputChanged, function(input)
        if not pointer then return end
        if pointer.UserInputType == Enum.UserInputType.Touch then
            if input ~= pointer then return end
        elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        local d = input.Position - origin
        if not moved and math.abs(d.X) + math.abs(d.Y) < 8 then return end
        moved = true
        if floating then dockDragging = true; quickMenu.Visible = false end
        frame.Position = UDim2.fromOffset(initial.X.Offset + d.X, initial.Y.Offset + d.Y)
        clampFrame(frame)
    end)
    connect(UIS.InputEnded, function(input)
        if not pointer then return end
        if input ~= pointer and not (pointer.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1) then return end
        pointer, serial = nil, serial + 1
        if floating then
            if moved or longPressed then suppressDockTapUntil = os.clock() + 0.3 end
            dockDragging = false
        end
        if moved then remember(frame, prefix) end
    end)
end
draggable(header, window, "win", false)
draggable(bubble, dock, "dock", true)
local cameraConnection
local function watchCamera()
    if cameraConnection then cameraConnection:Disconnect() end
    if World.CurrentCamera then cameraConnection = connect(World.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), resize) end
    resize()
end
connect(World:GetPropertyChangedSignal("CurrentCamera"), watchCamera)
connect(safeArea:GetPropertyChangedSignal("AbsoluteSize"), resize)
watchCamera()
connect(Player.CharacterAdded, function()
    local resumeNames = {}
    if C.resume then
        for name in pairs(S.jobs) do
            if name ~= "Venda" and name ~= "VendaAuto" and actions[name] then table.insert(resumeNames, name) end
        end
    end
    stopAll()
    S.plot = nil
    local epoch = S.epoch
    if #resumeNames == 0 then log("Respawn detectado. Rotinas desligadas."); return end
    log("Respawn: aguardando personagem para retomar.")
    S.resumeThread = task.defer(function()
        local deadline = os.clock() + 15
        repeat
            if not S.alive or S.epoch ~= epoch or not C.resume then return end
            if rootPart() then break end
            task.wait(0.2)
        until os.clock() >= deadline
        if not S.alive or S.epoch ~= epoch or not C.resume or not rootPart() then return end
        S.resumeThread = nil
        for _, name in ipairs(resumeNames) do
            if S.epoch ~= epoch then return end
            launch(name, actions[name])
        end
        log("Rotinas retomadas após respawn.")
    end)
end)
shutdown = function()
    if not S.alive then return end
    stopAll()
    S.alive = false
    for _, connection in ipairs(S.connections) do pcall(function() connection:Disconnect() end) end
    gui:Destroy()
    if env.MutanoX_A and env.MutanoX_A.State == S then env.MutanoX_A = nil end
end
env.MutanoX_A = {Shutdown = shutdown, StopAll = function() stopAll() end, Diagnostic = diagnostic, GameMap = gameMap, State = S}
refreshBadge()
log(game.GameId == UNIVERSE and "Jogo identificado. Rotinas desligadas; use Registro para verificar." or "Abra Steal an Anime Pack para ativar as rotinas.")

]====]
local function signal()
    local callbacks = {}
    return {
        Connect = function(self, fn)
            local record = {fn = fn, on = true}
            table.insert(callbacks, record)
            return {Disconnect = function() record.on = false end}
        end,
        Emit = function(self, ...)
            for _, record in ipairs(table.clone(callbacks)) do if record.on then record.fn(...) end end
        end,
    }
end
local V = {}
local VM = {
    __add = function(a, b) return V.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end,
    __sub = function(a, b) return V.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end,
    __index = function(a, k) if k == "Magnitude" then return math.sqrt(a.X*a.X + a.Y*a.Y + a.Z*a.Z) end end,
}
function V.new(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},VM) end
local U2 = {}
function U2.new(xs,xo,ys,yo) return {X={Scale=xs or 0,Offset=xo or 0},Y={Scale=ys or 0,Offset=yo or 0}} end
function U2.fromOffset(x,y) return U2.new(0,x,0,y) end
function U2.fromScale(x,y) return U2.new(x,0,y,0) end
local function cframe(x,y,z)
    return setmetatable({Position=V.new(x,y,z)}, {__index={PointToWorldSpace=function(a,b)return a.Position+b end},__add=function(a,b) return cframe(a.Position.X+b.X,a.Position.Y+b.Y,a.Position.Z+b.Z) end})
end
local function fixture(width,height,universe,options)
    options = options or {}
    local now, queued, cancelled, calls = 0, {}, {}, {}
    local task = {}
    local function resume(co, ...)
        if cancelled[co] or coroutine.status(co)=="dead" then return end
        local ok, seconds = coroutine.resume(co,...)
        assert(ok, tostring(seconds))
        if coroutine.status(co)~="dead" then queued[co] = now + (seconds or 0.01) end
    end
    function task.spawn(fn,...) local co=coroutine.create(fn); resume(co,...); return co end
    function task.defer(fn) local co=coroutine.create(fn);queued[co]=now;return co end
    function task.delay(seconds,fn) local co=coroutine.create(fn);queued[co]=now+seconds;return co end
    function task.wait(seconds) return coroutine.yield(seconds or 0.01) end
    function task.cancel(co) cancelled[co]=true;queued[co]=nil end
    local function advance(seconds)
        local limit,steps=now+seconds,0
        while true do
            local co,t=nil,math.huge
            for k,v in pairs(queued) do if v<t then co,t=k,v end end
            if not co or t>limit then break end
            steps+=1;assert(steps<100000,"scheduler spin")
            now=t;queued[co]=nil;resume(co)
        end
        now=limit
    end
    local Methods, MT = {}, {}
    local all = {}
    local function object(class,name,parent)
        local obj=setmetatable({_p={ClassName=class,Name=name or class,Visible=true},_children={},_signals={},_attrs={}}, MT)
        table.insert(all,obj)
        obj.Parent=parent
        return obj
    end
    function MT.__index(self,key)
        if Methods[key] then return Methods[key] end
        if key=="AbsolutePosition" then
            local p=self._p.Position or U2.new()
            local parent=self.Parent
            local abs=parent and parent.AbsolutePosition or V.new()
            local size=parent and parent.AbsoluteSize or V.new(width,height)
            return V.new(abs.X+p.X.Offset+size.X*p.X.Scale,abs.Y+p.Y.Offset+size.Y*p.Y.Scale)
        elseif key=="AbsoluteSize" then
            local p=self._p.Size
            if not p then return V.new(width,height) end
            local size=self.Parent and self.Parent.AbsoluteSize or V.new(width,height)
            return V.new(p.X.Offset+size.X*p.X.Scale,p.Y.Offset+size.Y*p.Y.Scale)
        elseif key=="Position" and self.ClassName=="Part" then return self.CFrame.Position end
        if self._p[key]~=nil then return self._p[key] end
        if key=="Activated" or key=="InputBegan" or key=="InputChanged" or key=="InputEnded" or key=="CharacterAdded" or key=="Idled" then
            if not self._signals[key] then self._signals[key]=signal() end
            return self._signals[key]
        end
        return nil
    end
    function MT.__newindex(self,key,value)
        if self.ClassName == "Camera" and key == "ViewportSize" then width,height=value.X,value.Y end
        if key=="Parent" then
            local old=self._p.Parent
            if old then local i=table.find(old._children,self);if i then table.remove(old._children,i) end end
            if value then table.insert(value._children,self) end
        end
        self._p[key]=value
    end
    function Methods:FindFirstChild(name)
        for _,x in ipairs(self._children) do if x.Name==name then return x end end
    end
    function Methods:WaitForChild(name) return self:FindFirstChild(name) end
    function Methods:GetChildren() return table.clone(self._children) end
    function Methods:GetDescendants()
        local result={}
        for _,child in ipairs(self._children) do
            table.insert(result,child)
            for _,v in ipairs(child:GetDescendants())do table.insert(result,v)end
        end
        return result
    end
    function Methods:FindFirstChildOfClass(class) return self:FindFirstChildWhichIsA(class) end
    function Methods:IsA(class) return self.ClassName==class or class=="GuiObject" and table.find({"Frame","ScrollingFrame","TextLabel","TextButton"},self.ClassName)~=nil or class=="BasePart" and self.ClassName=="Part" or class=="ValueBase" and self.ClassName=="StringValue" end
    function Methods:FindFirstChildWhichIsA(class,recursive)
        for _,x in ipairs(self._children) do
            if x:IsA(class) then return x end
            if recursive then local r=x:FindFirstChildWhichIsA(class,true);if r then return r end end
        end
    end
    function Methods:GetAttribute(name) return self._attrs[name] end
    function Methods:Destroy()
        for _,child in ipairs(table.clone(self._children)) do child:Destroy() end
        self.Parent=nil;self._destroyed=true
    end
    function Methods:GetPropertyChangedSignal(name)
        if not self._signals[name] then self._signals[name]=signal() end
        return self._signals[name]
    end
    function Methods:GetPivot() return self.Pivot or cframe(20,5,20) end
    local players=object("Service","Players")
    local player=object("Player","LocalPlayer",players);players.LocalPlayer=player
    player.UserId=123
    local pg=object("PlayerGui","PlayerGui",player)
    local char=object("Model","Character")
    local humanoid=object("Humanoid","Humanoid",char)
    humanoid.EquipTool=function(self,tool)tool.Parent=player.Character end
    local root=object("Part","HumanoidRootPart",char);root.CFrame=cframe(5,5,5);player.Character=char
    local backpack=object("Folder","Backpack",player)
    local inv=object("Folder","Inventory",player)
    local a=object("Tool","A",backpack);a._attrs.PackId="p1";a._attrs.CardIsPack=options.startPack==true
    local b=object("Model","B",inv);b._attrs.PackId="p1"
    local c=object("Model","C",inv);local cv=object("StringValue","PackId",c);cv.Value="p2"
    local world=object("Service","Workspace")
    local camera=object("Camera","CurrentCamera");camera.ViewportSize=V.new(width,height);world.CurrentCamera=camera
    local packs=object("Folder","Packs",object("Folder","Game",world))
    local spawned=object("Folder","SpawnedPacks",object("Folder","Stage1",packs))
    local pack=object("Model","Pack",spawned);object("Part","Body",pack)
    local prompt=object("ProximityPrompt","Take",pack);prompt.Enabled=true;prompt.HoldDuration=0.3
    local plot,ground,placed
    if options.withPlot then
        plot=object("Model","PlotModel",object("Folder","Plots",world));plot._attrs.PlotOwnerUserId=options.otherOwner and 999 or 123
        ground=object("Part","Ground1",plot);ground.Size=V.new(20,2,20);ground.CFrame=cframe(50,1,50)
        placed=object("Folder","PlacedPacks",plot)
        if options.placedPack then local pp=object("Model","PlacedOne",placed);pp._attrs.PackId="ready1";pp._attrs.IsHatchery=true end
    end
    local rs=object("Service","ReplicatedStorage")
    local shared=object("Folder","Shared",rs)
    local mods=object("Folder","Modules",shared)
    local configs=object("Folder","Configs",shared)
    local rebirthModule=object("ModuleScript","RebirthConfig",configs)
    rebirthModule.Content={Remote={Namespace="Rebirth",Request="Request"}}
    local boostSignal=signal()
    local remotesModule=object("ModuleScript","Remotes",mods)
    local rebirthRemote={Invoke=function(self)
        if options.hang then task.wait(20) end
        table.insert(calls,{kind="rebirth"})
        return options.rebirthResult ~= false
    end}
    local boostRemote={
        Connect=function(self,fn) return boostSignal:Connect(fn) end,
        Fire=function(self,value) table.insert(calls,{kind="boost",value=value});boostSignal:Emit(value) end,
    }
    remotesModule.Content={Get=function(namespace,name)
        if namespace=="Rebirth" and name=="Request" then return rebirthRemote end
        if namespace=="Treadmill" and name=="Boost" then return boostRemote end
        error("unknown namespace")
    end}
    local remotes=object("Folder","Remotes",rs)
    local luck=object("RemoteFunction","Upgrade",object("Folder","LuckMachine",remotes))
    luck.InvokeServer=function(self,value) table.insert(calls,{kind="luck",value=value});return true end
    local sell=object("RemoteFunction","SellItems",object("Folder","Economy",remotes))
    sell.InvokeServer=function(self,ids) table.insert(calls,{kind="sell",ids=ids});return true end
    local packsRemotes=object("Folder","Packs",remotes)
    local placeRemote=object("RemoteFunction","PlaceOwned",packsRemotes)
    placeRemote.InvokeServer=function(self,payload)
        assert(type(payload)=="table" and payload.PackId~=nil and type(payload.Position)=="table")
        table.insert(calls,{kind="place",payload=payload})
        if options.refusePlace then return false end
        local function commit()
            assert(placed,"plot required")
            for _,folder in ipairs({char,backpack})do
                for _,t in ipairs(folder:GetChildren())do if t:GetAttribute("CardIsPack")==true and t:GetAttribute("PackId")==payload.PackId then t.Parent=nil end end
            end
            local pp=object("Model","Placed",placed);pp._attrs.PackId=payload.PackId;pp._attrs.IsHatchery=true
        end
        if options.placeDelay then task.delay(options.placeDelay,commit) else commit() end
        return true
    end
    local openRemote=object("RemoteFunction","OpenOwned",packsRemotes)
    openRemote.InvokeServer=function(self,id)
        assert(type(id)=="string" or type(id)=="number");table.insert(calls,{kind="open",id=id})
        if options.refuseOpen then return false end
        if placed then for _,pp in ipairs(placed:GetChildren())do if pp:GetAttribute("PackId")==id then pp.Parent=nil end end end
        return true
    end
    local equipRemote=object("RemoteFunction","EquipBest",packsRemotes)
    equipRemote.InvokeServer=function(self,payload)
        assert(type(payload)=="table" and next(payload)==nil);table.insert(calls,{kind="equip"});return true
    end
    local treadmillUpgrade=object("RemoteFunction","Upgrade",object("Folder","Treadmill",remotes))
    treadmillUpgrade.InvokeServer=function(self,payload)assert(type(payload)=="table");table.insert(calls,{kind="treadmillUpgrade"});return true end
    local baseUpgrade=object("RemoteFunction","Purchase",object("Folder","BaseUpgrade",remotes))
    baseUpgrade.InvokeServer=function(self,payload)assert(type(payload)=="table");table.insert(calls,{kind="baseUpgrade"});return true end
    local virtualUser={CaptureController=function()end,
        Button2Down=function()table.insert(calls,{kind="idleDown"})end,
        Button2Up=function()table.insert(calls,{kind="idleUp"})end}
    local uis=object("Service","UserInputService")
    local http={JSONDecode=function()return{}end,JSONEncode=function()return"{}"end}
    local services={Players=players,ReplicatedStorage=rs,UserInputService=uis,HttpService=http,Workspace=world,VirtualUser=virtualUser}
    local game={GameId=universe or 10701622575,PlaceId=133151378618377,GetService=function(self,name)return assert(services[name],name)end}
    local enums=setmetatable({}, {__index=function(t,k)
        local e=setmetatable({}, {__index=function(e,v)rawset(e,v,k.."."..v);return rawget(e,v)end});rawset(t,k,e);return e
    end})
    local sharedEnv={}
    local env={game=game,Enum=enums,task=task,os=setmetatable({clock=function()return now end},{__index=os}),
        UDim2=U2,UDim={new=function(s,o)return{Scale=s,Offset=o}end},Vector2=V,Vector3=V,
        CFrame={new=function(x,y,z)if type(x)=="table" then return cframe(x.X,x.Y,x.Z)end;return cframe(x or 0,y or 0,z or 0)end},
        Color3={fromRGB=function(r,g,b)return{r,g,b}end},Instance={new=function(class)return object(class)end},
        getgenv=function()return sharedEnv end,require=function(module)return module.Content end,
        fireproximityprompt=function(p,d)
            table.insert(calls,{kind="prompt",duration=d})
            if options.farm then local t=object("Tool","FarmPack",backpack);t._attrs.PackId="farm"..#calls;t._attrs.CardIsPack=true end
        end,
        setclipboard=function(s)sharedEnv.clipboard=s end,
    }
    setmetatable(env,{__index=getfenv()})
    local function boot()
        local fn=assert(loadstring(SOURCE));setfenv(fn,env);fn();return sharedEnv.MutanoX_A
    end
    local function findButton(value)
        for _,x in ipairs(all) do if x.ClassName=="TextButton" and not x._destroyed and x.Text==value then return x end end
        error("button missing: "..value)
    end
    local function toggle(value)
        for _,x in ipairs(all) do
            if x.ClassName=="TextLabel" and not x._destroyed and x.Text==value then
                for _,y in ipairs(x.Parent:GetChildren()) do if y.ClassName=="TextButton" then y.Activated:Emit();return end end
            end
        end
        error("toggle missing "..value)
    end
    local function click(value) findButton(value).Activated:Emit() end
    return {boot=boot,advance=advance,calls=calls,click=click,toggle=toggle,player=player,root=root,pg=pg,
        boost=boostSignal,world=world,objects=all,shared=sharedEnv,UIS=uis,Enum=enums,game=game,rs=rs,plot=plot,ground=ground,placed=placed,backpack=backpack,object=object,all=all,addPack=function(id) local x=object("Tool","New",backpack);x._attrs.PackId=id end}
end
local checks=0
local function check(name,callback) callback();checks+=1;print("PASS",name) end
check("initial state and portrait layout",function()
    local f=fixture(360,800);local a=f.boot();assert(next(a.State.jobs)==nil);assert(#f.calls==0)
    local w=f.pg:FindFirstChild("MutanoX_A"):FindFirstChild("SafeArea"):FindFirstChild("Window")
    assert(w.Size.X.Offset==340 and w.Size.Y.Offset==610)
    f.click("×");assert(not w.Visible);f.click("MX");assert(w.Visible)
end)
check("landscape and viewport changes",function()
    local f=fixture(800,360);f.boot()
    local w=f.pg:FindFirstChild("MutanoX_A"):FindFirstChild("SafeArea"):FindFirstChild("Window")
    assert(w.Size.Y.Offset==344)
    f.world.CurrentCamera.ViewportSize=V.new(320,568)
    f.world.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Emit()
    assert(w.Size.X.Offset==300 and w.Size.Y.Offset==552)
end)
check("wrong universe does not run calls",function()
    local f=fixture(360,800,1);local a=f.boot();f.toggle("Auto Rebirth");f.advance(2)
    assert(#f.calls==0 and next(a.State.jobs)==nil)
end)
check("rebirth uses declared namespace and stops",function()
    local f=fixture(360,800);local a=f.boot();f.toggle("Auto Rebirth");f.advance(0.1)
    assert(#f.calls==1 and f.calls[1].kind=="rebirth")
    f.toggle("Auto Rebirth");local n=#f.calls;f.advance(5);assert(#f.calls==n)
end)
check("luck sends One and emergency cancels jobs",function()
    local f=fixture(360,800);local a=f.boot();f.toggle("Upgrade de sorte");f.advance(0.1)
    assert(f.calls[1].kind=="luck" and f.calls[1].value=="One")
    f.click("PARAR TUDO");f.advance(5);assert(#f.calls==1 and next(a.State.jobs)==nil)
end)
check("sale requires second tap and deduplicates ids",function()
    local f=fixture(360,800);f.boot();f.click("VENDER ITENS COM PACKID");f.advance(0.1);assert(#f.calls==0)
    f.click("CONFIRMAR VENDA · 2 ITENS");f.advance(0.1)
    assert(#f.calls==1 and f.calls[1].kind=="sell" and #f.calls[1].ids==2)
end)
check("emergency disarms a pending sale",function()
    local f=fixture(360,800);f.boot();f.click("VENDER ITENS COM PACKID");f.click("PARAR TUDO")
    f.click("VENDER ITENS COM PACKID");f.advance(0.1);assert(#f.calls==0)
end)
check("training echoes once and resists callback recursion",function()
    local f=fixture(360,800);f.boot();f.toggle("Treino · reforço de Boost");f.advance(0.1)
    f.boost:Emit(100);assert(#f.calls==1 and f.calls[1].value==100)
    f.boost:Emit(100);assert(#f.calls==1)
    f.click("PARAR TUDO");f.advance(1);f.boost:Emit(100);assert(#f.calls==1)
end)
check("steal returns to captured base on interruption",function()
    local f=fixture(360,800);local a=f.boot();local base=f.root.CFrame
    f.toggle("Auto Steal");f.advance(0.7)
    assert(f.root.CFrame~=base and f.calls[1].kind=="prompt")
    f.click("PARAR TUDO");assert(f.root.CFrame==base)
    f.advance(5);assert(#f.calls==1)
end)
check("respawn interrupts active routines",function()
    local f=fixture(360,800);local a=f.boot();f.toggle("Auto Rebirth");f.advance(0.1)
    f.player.CharacterAdded:Emit();f.advance(4);assert(#f.calls==1 and next(a.State.jobs)==nil)
end)
check("RPC timeout stops the action and cancels its waiter",function()
    local f=fixture(360,800,nil,{hang=true});local a=f.boot();f.toggle("Auto Rebirth");f.advance(9)
    assert(next(a.State.jobs)==nil and #f.calls==0)
    f.advance(20);assert(#f.calls==0)
end)
check("reinjection destroys the old UI and jobs",function()
    local f=fixture(360,800);local first=f.boot();f.toggle("Auto Rebirth");f.advance(0.1)
    local second=f.boot();assert(not first.State.alive and second.State.alive)
    assert(#f.pg:GetChildren()==1);f.advance(5);assert(#f.calls==1)
    f.click("ENCERRAR SCRIPT");assert(not second.State.alive and #f.pg:GetChildren()==0)
end)
check("false result waits for resources without breaking auto",function()
    local f=fixture(360,800,nil,{rebirthResult=false});local a=f.boot();f.toggle("Auto Rebirth");f.advance(3.2)
    assert(#f.calls>=2 and a.State.jobs.Rebirth~=nil)
end)
check("sale preserves exactly the confirmed inventory snapshot",function()
    local f=fixture(360,800);f.boot();f.click("VENDER ITENS COM PACKID");f.addPack("p3")
    f.click("CONFIRMAR VENDA · 2 ITENS");f.advance(0.1);assert(#f.calls[1].ids==2)
end)
check("missing remote stops cleanly without a stuck toggle",function()
    local f=fixture(360,800);local a=f.boot();f.rs:FindFirstChild("Remotes"):Destroy()
    f.toggle("Upgrade de sorte");f.advance(0.1);assert(next(a.State.jobs)==nil and #f.calls==0)
end)

check("Auto Place uses own plot and exact payload then restores position",function()
    local f=fixture(360,800,nil,{withPlot=true,startPack=true});f.boot()
    f.toggle("Auto Place");f.advance(0.6)
    assert(f.calls[1].kind=="place" and f.calls[1].payload.PackId=="p1")
    assert(#f.placed:GetChildren()==1 and f.root.CFrame.Position.X==50)
end)
check("another owner's plot is never used",function()
    local f=fixture(360,800,nil,{withPlot=true,otherOwner=true,startPack=true});f.boot()
    f.toggle("Auto Place");f.advance(2);assert(#f.calls==0)
end)
check("Auto Open only opens hatcheries with a PackId",function()
    local f=fixture(360,800,nil,{withPlot=true,placedPack=true});f.boot()
    local wrong=f.object("Model","OrdinaryUnit",f.placed);wrong._attrs.PackId="unit1";wrong._attrs.IsHatchery=false
    f.toggle("Auto Open");f.advance(0.1)
    assert(#f.calls==1 and f.calls[1].kind=="open" and f.calls[1].id=="ready1")
    assert(#f.placed:GetChildren()==1)
end)
check("Equip Best uses empty-table contract and does not spam",function()
    local f=fixture(360,800);f.boot();f.toggle("Equip Best");f.advance(2)
    assert(#f.calls==1 and f.calls[1].kind=="equip")
end)
check("Farm observes collection placement and opening in order",function()
    local f=fixture(360,800,nil,{withPlot=true,farm=true});local a=f.boot()
    f.toggle("Farm completo");f.advance(9)
    local first={}
    for i,c in ipairs(f.calls)do if not first[c.kind]then first[c.kind]=i end end
    assert(first.prompt and first.place and first.open and first.equip)
    assert(first.prompt<first.place and first.place<first.open and a.State.jobs.Farm)
end)
check("movement routines replace each other instead of competing",function()
    local f=fixture(360,800,nil,{withPlot=true});local a=f.boot()
    f.toggle("Farm completo");f.advance(0.1);f.toggle("Auto Steal")
    assert(not a.State.jobs.Farm and a.State.jobs.Steal)
    f.toggle("Auto Place");assert(not a.State.jobs.Steal and a.State.jobs.Place)
end)
check("combined upgrades use all three recovered contracts",function()
    local f=fixture(360,800);f.boot();f.toggle("Upgrades da base");f.advance(0.1)
    assert(#f.calls==3 and f.calls[1].kind=="treadmillUpgrade" and f.calls[2].kind=="baseUpgrade" and f.calls[3].value=="One")
end)
check("combined upgrades and individual luck are mutually exclusive",function()
    local f=fixture(360,800);local a=f.boot();f.toggle("Upgrade de sorte");f.toggle("Upgrades da base")
    assert(not a.State.jobs.Sorte and a.State.jobs.Upgrades)
end)
check("Anti-AFK releases a pressed input on stop",function()
    local f=fixture(360,800);f.boot();f.toggle("Anti-AFK");f.advance(0.1)
    f.player.Idled:Emit();assert(f.calls[1].kind=="idleDown")
    f.click("STOP");assert(f.calls[2].kind=="idleUp")
    f.advance(2);assert(#f.calls==2)
end)
check("automatic sale requires confirmation and stops Farm",function()
    local f=fixture(360,800,nil,{withPlot=true});local a=f.boot()
    f.toggle("Farm completo");f.click("VENDA AUTOMÁTICA: DESLIGADA")
    assert(not a.State.jobs.VendaAuto)
    f.click("CONFIRMAR VENDA AUTOMÁTICA");f.advance(0.1)
    assert(a.State.jobs.VendaAuto and not a.State.jobs.Farm)
    f.click("STOP");local n=#f.calls;f.advance(8);assert(#f.calls==n)
end)
check("global stop disarms automatic-sale confirmation",function()
    local f=fixture(360,800);local a=f.boot()
    f.click("VENDA AUTOMÁTICA: DESLIGADA");f.click("PARAR TUDO");f.click("VENDA AUTOMÁTICA: DESLIGADA")
    assert(not a.State.jobs.VendaAuto)
end)
check("hiding the UI retains routines and leaves dock controls",function()
    local f=fixture(360,800);local a=f.boot();f.toggle("Auto Rebirth");f.advance(0.1)
    f.click("×");assert(a.State.jobs.Rebirth)
    local safe=f.pg:FindFirstChild("MutanoX_A"):FindFirstChild("SafeArea")
    assert(not safe:FindFirstChild("Window").Visible)
    f.click("MX");assert(safe:FindFirstChild("Window").Visible)
    f.click("STOP");assert(next(a.State.jobs)==nil)
end)
check("dragging MX clamps it and suppresses the generated tap",function()
    local f=fixture(360,800);f.boot()
    local safe=f.pg:FindFirstChild("MutanoX_A"):FindFirstChild("SafeArea")
    local dock=safe:FindFirstChild("Dock");local mx=dock:FindFirstChild("Reopen")
    local input={UserInputType=f.Enum.UserInputType.Touch,Position=V.new(300,400)}
    mx.InputBegan:Emit(input);input.Position=V.new(-500,2000);f.UIS.InputChanged:Emit(input)
    f.UIS.InputEnded:Emit(input);mx.Activated:Emit()
    assert(dock.Position.X.Offset==0 and dock.Position.Y.Offset==744)
    assert(safe:FindFirstChild("Window").Visible)
end)
check("holding MX opens shortcuts without toggling the window",function()
    local f=fixture(360,800);f.boot()
    local safe=f.pg:FindFirstChild("MutanoX_A"):FindFirstChild("SafeArea")
    local mx=safe:FindFirstChild("Dock"):FindFirstChild("Reopen")
    local input={UserInputType=f.Enum.UserInputType.Touch,Position=V.new(300,400)}
    mx.InputBegan:Emit(input);f.advance(0.7)
    assert(safe:FindFirstChild("QuickMenu").Visible)
    f.UIS.InputEnded:Emit(input);mx.Activated:Emit();assert(safe:FindFirstChild("Window").Visible)
end)
check("quick menu fits short landscape screens",function()
    local f=fixture(568,320);f.boot();f.click("⋮")
    local menu=f.pg:FindFirstChild("MutanoX_A"):FindFirstChild("SafeArea"):FindFirstChild("QuickMenu")
    assert(menu:IsA("ScrollingFrame") and menu.Position.Y.Offset>=0 and menu.Position.Y.Offset+menu.Size.Y.Offset<=320)
end)
check("map export reports recovered paths without invoking them",function()
    local f=fixture(360,800,nil,{withPlot=true});f.boot();f.click("EXPORTAR MAPA DO JOGO")
    assert(#f.calls==0 and f.shared.clipboard:find("Packs.PlaceOwned") and f.shared.clipboard:find("Packs.OpenOwned"))
end)
check("optional respawn resume restarts a routine once",function()
    local f=fixture(360,800);local a=f.boot();f.click("RETOMADA NO RESPAWN: DESLIGADA")
    f.toggle("Auto Rebirth");f.advance(0.1);f.player.CharacterAdded:Emit();f.advance(0.1)
    assert(#f.calls==2 and a.State.jobs.Rebirth)
end)
check("STOP cancels a pending respawn resume",function()
    local f=fixture(360,800);local a=f.boot();f.click("RETOMADA NO RESPAWN: DESLIGADA")
    f.toggle("Auto Rebirth");f.advance(0.1);local char=f.player.Character;f.player.Character=nil
    f.player.CharacterAdded:Emit();f.advance(1);f.click("STOP");f.player.Character=char;f.advance(3)
    assert(#f.calls==1 and next(a.State.jobs)==nil)
end)
check("compact mode keeps touch button dimensions",function()
    local f=fixture(360,800);f.boot();f.click("JANELA: CONFORTO")
    local safe=f.pg:FindFirstChild("MutanoX_A"):FindFirstChild("SafeArea")
    assert(safe:FindFirstChild("Window").Size.Y.Offset==460)
    for _,v in ipairs(f.all)do if v.ClassName=="TextButton" and not v._destroyed then assert(v.Size.Y.Offset>=44)end end
end)
check("AFK shortcut starts coordinated Farm and anti-idle",function()
    local f=fixture(360,800,nil,{withPlot=true,farm=true});local a=f.boot();f.click("INICIAR MODO AFK");f.advance(0.1)
    assert(a.State.jobs.Farm and a.State.jobs.AFK)
    f.click("STOP");assert(next(a.State.jobs)==nil)
end)
print("RESULT",checks,"checks passed in mocked Roblox; live Arceus X not tested")
