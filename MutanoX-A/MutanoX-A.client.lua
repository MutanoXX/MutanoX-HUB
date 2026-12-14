-- MutanoX-A Studio 1.2 | LocalScript -> StarterPlayerScripts
-- Jogo próprio / demonstração local. Nenhum executor, HTTP ou remote de terceiros.
-- Progresso simulado apenas nesta sessão; não altera inventário ou dados no servidor.
local Players = game:GetService("Players")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local previous = playerGui:FindFirstChild("MutanoX-A-Studio")
if previous then previous:Destroy() end

local C = {
    ink = Color3.fromRGB(13, 16, 27),
    panel = Color3.fromRGB(25, 30, 45),
    sub = Color3.fromRGB(36, 42, 60),
    border = Color3.fromRGB(53, 61, 83),
    mint = Color3.fromRGB(86, 247, 207),
    violet = Color3.fromRGB(170, 136, 255),
    white = Color3.fromRGB(244, 247, 253),
    muted = Color3.fromRGB(172, 183, 203),
}
local palettes = {
    {name="Menta", mint=C.mint, violet=C.violet, ink=C.ink, panel=C.panel, sub=C.sub, border=C.border},
    {name="Oceano", mint=Color3.fromRGB(103,220,255), violet=Color3.fromRGB(144,165,255),
        ink=Color3.fromRGB(11,22,34), panel=Color3.fromRGB(20,39,57), sub=Color3.fromRGB(31,52,74), border=Color3.fromRGB(57,81,105)},
    {name="Íris", mint=Color3.fromRGB(230,175,255), violet=Color3.fromRGB(174,165,255),
        ink=Color3.fromRGB(22,17,34), panel=Color3.fromRGB(37,31,53), sub=Color3.fromRGB(53,45,72), border=Color3.fromRGB(75,65,100)},
}
local colorRoles = {"ink","panel","sub","border","mint","violet","white","muted"}
local colorBindings, textDefaults = {}, {}
local function captureRole(item, property, value)
    for _, role in ipairs(colorRoles) do
        if value == C[role] then
            table.insert(colorBindings,{item=item, property=property, role=role})
            return
        end
    end
end
local function new(className, parent, properties)
    local item = Instance.new(className)
    for k, v in pairs(properties or {}) do
        item[k] = v
        if k == "BackgroundColor3" or k == "TextColor3" or k == "Color" or k == "ScrollBarImageColor3" then
            captureRole(item,k,v)
        elseif k == "TextSize" then
            textDefaults[item] = v
        end
    end
    item.Parent = parent
    return item
end
local function corner(parent, radius)
    new("UICorner", parent, {CornerRadius = UDim.new(0, radius or 12)})
end
local function stroke(parent, color)
    new("UIStroke", parent, {Color = color or C.border, Thickness = 1})
end
local function frame(parent, name, size, pos, color)
    return new("Frame", parent, {Name = name, Size = size, Position = pos or UDim2.fromOffset(0, 0),
        BackgroundColor3 = color or C.ink, BackgroundTransparency = color and 0 or 1, BorderSizePixel = 0})
end
local function text(parent, name, value, size, pos, fontSize, color, bold, wrap)
    return new("TextLabel", parent, {
        Name = name, Text = value, Size = size, Position = pos, BackgroundTransparency = 1,
        Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextSize = fontSize, TextColor3 = color or C.white, TextWrapped = wrap == true,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = wrap and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd,
    })
end
local function button(parent, name, value, size, pos, color, foreground)
    local b = new("TextButton", parent, {Name = name, Text = value, Size = size, Position = pos or UDim2.fromOffset(0,0),
        BackgroundColor3 = color or C.sub, TextColor3 = foreground or C.white, BorderSizePixel = 0,
        Font = Enum.Font.GothamBold, TextSize = 14, AutoButtonColor = true, TextTruncate = Enum.TextTruncate.AtEnd})
    corner(b, 11)
    return b
end

local gui = new("ScreenGui", playerGui, {
    Name = "MutanoX-A-Studio", ResetOnSpawn = false, IgnoreGuiInset = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local shell = frame(gui, "Dashboard", UDim2.new(1, -24, 1, -24), UDim2.fromScale(.5, .5), C.ink)
shell.AnchorPoint = Vector2.new(.5, .5)
shell.ClipsDescendants = true
corner(shell, 18)
stroke(shell)
local bounds = new("UISizeConstraint", shell, {MaxSize = Vector2.new(680, 530)})

local bar = frame(shell, "Accent", UDim2.new(1, 0, 0, 3), nil, C.mint)
local barGradient = new("UIGradient", bar, {Color = ColorSequence.new(C.mint, C.violet)})
local header = frame(shell, "Header", UDim2.new(1, -32, 0, 62), UDim2.fromOffset(16, 10))
local title = text(header, "Brand", "MutanoX-A", UDim2.new(1,-60,0,32), UDim2.fromOffset(0,0), 25, C.white, true)
text(header, "Subtitle", "STUDIO / TREINO LOCAL", UDim2.new(1,-60,0,20), UDim2.fromOffset(0,32), 11, C.mint, true)
local hide = button(header, "Minimize", "-", UDim2.fromOffset(48,48), UDim2.new(1,-48,0,2))
hide.TextSize = 24
textDefaults[hide] = nil
local tabs = frame(shell, "Navigation", UDim2.new(1,-32,0,44), UDim2.fromOffset(16,77))
local tabButtons = {}
local labels = {{"train","TREINO"},{"progress","PROGRESSO"},{"settings","AJUSTES"}}
for i, definition in ipairs(labels) do
    local tab = button(tabs, "Tab_"..definition[1], definition[2], UDim2.new(1/3,-4,1,0),
        UDim2.new((i-1)/3,2,0,0), C.panel)
    tab.TextSize = 12
    textDefaults[tab] = nil
    tabButtons[definition[1]] = tab
end
local body = frame(shell, "Body", UDim2.new(1,-32,1,-195), UDim2.fromOffset(16,130))
body.ClipsDescendants = true
local screens = {}
for _, definition in ipairs(labels) do
    local page = new("ScrollingFrame", body, {
        Name = "Page_"..definition[1], Size = UDim2.fromScale(1,1), CanvasSize = UDim2.fromOffset(0,0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 4, ScrollBarImageColor3 = C.violet, BackgroundTransparency = 1,
        BorderSizePixel = 0, Visible = false, ClipsDescendants = true,
    })
    new("UIPadding", page, {PaddingTop = UDim.new(0,2), PaddingBottom = UDim.new(0,10), PaddingRight = UDim.new(0,8)})
    new("UIListLayout", page, {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0,10)})
    screens[definition[1]] = page
end
local function section(page, name, order, height)
    local item = frame(page, name, UDim2.new(1,0,0,height), nil, C.panel)
    item.LayoutOrder = order
    corner(item, 13)
    stroke(item)
    return item
end
local function fullButton(page, name, value, order, color, foreground)
    local item = button(page, name, value, UDim2.new(1,0,0,48), nil, color, foreground)
    item.LayoutOrder = order
    return item
end
local footer = frame(shell, "Footer", UDim2.new(1,-32,0,54), UDim2.new(0,16,1,-60), C.ink)
local status = text(footer,"Status","Pronto",UDim2.new(1,-112,1,0),UDim2.fromOffset(2,0),12,C.muted,false,true)
local pause = button(footer,"Pause","PAUSAR",UDim2.fromOffset(102,44),UDim2.new(1,-102,0,5),C.sub,C.mint)

local dock = button(gui, "Open", "MX", UDim2.fromOffset(58,48), UDim2.new(1,-70,0,12), C.mint, C.ink)
dock.Visible = false

-- Aba treino: todos os controles ficam em área rolável, inclusive em paisagem.
local overview = section(screens.train,"Overview",1,128)
text(overview,"Caption","PONTOS DE TREINO",UDim2.new(1,-28,0,22),UDim2.fromOffset(14,10),11,C.muted,true)
local score = text(overview,"Score","0 / 100",UDim2.new(1,-28,0,35),UDim2.fromOffset(14,34),25,C.white,true)
local track = frame(overview,"Track",UDim2.new(1,-28,0,9),UDim2.fromOffset(14,79),C.ink)
corner(track,5)
track.ClipsDescendants = true
local fill = frame(track,"Fill",UDim2.fromScale(0,1),nil,C.mint)
corner(fill,5)
local fillGradient = new("UIGradient",fill,{Color=ColorSequence.new(C.mint,C.violet)})
local levelText = text(overview,"Level","Nível 1 · 0% concluído",UDim2.new(1,-28,0,24),UDim2.fromOffset(14,94),12,C.muted,false)
local train = fullButton(screens.train,"Train","Treinar +5",2,C.mint,C.ink)
local auto = fullButton(screens.train,"Auto","Treino automático: OFF",3,C.sub,C.white)
local rebirth = fullButton(screens.train,"Rebirth","Renascer",4,C.violet,C.ink)
local tip = section(screens.train,"Guide",5,82)
text(tip,"Description","Alcance a meta para renascer. O ganho por treino aumenta após cada renascimento.",
    UDim2.new(1,-28,1,-16),UDim2.fromOffset(14,8),13,C.muted,false,true)

local summary = section(screens.progress,"Stats",1,160)
text(summary,"Title","RESUMO DA SESSÃO",UDim2.new(1,-28,0,24),UDim2.fromOffset(14,10),12,C.mint,true)
local progressLevel = text(summary,"Rank","Nível: 1",UDim2.new(1,-28,0,24),UDim2.fromOffset(14,43),17,C.white,true)
local progressTotal = text(summary,"Total","Pontos acumulados: 0",UDim2.new(1,-28,0,26),UDim2.fromOffset(14,78),14,C.white,false)
local sessions = text(summary,"Rebirths","Renascimentos: 0",UDim2.new(1,-28,0,26),UDim2.fromOffset(14,113),14,C.muted,false)
local history = section(screens.progress,"SessionDetails",2,142)
text(history,"HistoryHeading","ATIVIDADE DA SESSÃO",UDim2.new(1,-28,0,22),UDim2.fromOffset(14,10),12,C.mint,true)
local manualStat = text(history,"ManualCount","Treinos manuais: 0",UDim2.new(1,-28,0,22),UDim2.fromOffset(14,39),14,C.white,false)
local automaticStat = text(history,"AutomaticCount","Treinos locais automáticos: 0",UDim2.new(1,-28,0,22),UDim2.fromOffset(14,68),14,C.white,false)
local achievement = text(history,"Milestone","Próxima meta: 100 pontos",UDim2.new(1,-28,0,26),UDim2.fromOffset(14,102),13,C.muted,true)
local activity = section(screens.progress,"SessionLog",3,158)
text(activity,"LogHeading","EVENTOS RECENTES",UDim2.new(1,-28,0,24),UDim2.fromOffset(14,10),12,C.mint,true)
local activityText = text(activity,"LogText","Sessão iniciada",UDim2.new(1,-28,1,-48),UDim2.fromOffset(14,36),13,C.muted,false,true)
activityText.TextYAlignment = Enum.TextYAlignment.Top

local options = section(screens.settings,"Appearance",1,132)
text(options,"Title","APARÊNCIA",UDim2.new(1,-28,0,24),UDim2.fromOffset(14,10),12,C.mint,true)
text(options,"Description","Ajuste a janela sem diminuir a área dos botões.",
    UDim2.new(1,-28,0,34),UDim2.fromOffset(14,35),12,C.muted,false,true)
local compactButton = button(options,"Compact","Janela compacta: OFF",UDim2.new(1,-28,0,44),UDim2.fromOffset(14,76),C.sub)
local custom = section(screens.settings,"Customization",2,218)
text(custom,"Title","PERSONALIZAÇÃO",UDim2.new(1,-28,0,24),UDim2.fromOffset(14,10),12,C.mint,true)
local themeButton = button(custom,"Theme","Tema: Menta",UDim2.new(1,-28,0,44),UDim2.fromOffset(14,45),C.sub)
local readabilityButton = button(custom,"Readability","Texto ampliado: OFF",UDim2.new(1,-28,0,44),UDim2.fromOffset(14,98),C.sub)
local dockButton = button(custom,"DockSide","Atalho MX: direita",UDim2.new(1,-28,0,44),UDim2.fromOffset(14,151),C.sub)
local resetVisual = fullButton(screens.settings,"ResetVisual","Restaurar visual padrão",3,C.sub,C.white)
local reset = fullButton(screens.settings,"Reset","Reiniciar sessão",4,C.sub,C.white)
local help = section(screens.settings,"About",5,110)
text(help,"Description","MutanoX-A Studio 1.2 · Interface própria para Roblox Studio. Use as abas e role para acessar todos os controles.",
    UDim2.new(1,-28,1,-16),UDim2.fromOffset(14,8),13,C.muted,false,true)

local state = {points=0,total=0,level=1,running=false,compact=false,resetArmed=false,page="train",
    theme=1,largeText=false,dockRight=true,manual=0,automatic=0,events={"Sessão iniciada"}}
local function record(message)
    table.insert(state.events,1,message)
    while #state.events > 4 do table.remove(state.events) end
end
local function renderTabs()
    for name, tab in pairs(tabButtons) do
        tab.BackgroundColor3 = name == state.page and C.violet or C.panel
        tab.TextColor3 = name == state.page and C.ink or C.muted
    end
end

local function goal() return 100 * state.level end
local function gain() return 5 * state.level end
local function draw(message)
    local percent = math.floor(100 * state.points / goal())
    score.Text = state.points.." / "..goal()
    levelText.Text = "Nível "..state.level.." · "..percent.."% concluído"
    fill.Size = UDim2.fromScale(state.points/goal(),1)
    train.Text = "Treinar +"..gain()
    train.BackgroundColor3 = state.points < goal() and C.mint or C.sub
    train.TextColor3 = state.points < goal() and C.ink or C.muted
    rebirth.BackgroundColor3 = state.points == goal() and C.violet or C.sub
    rebirth.TextColor3 = state.points == goal() and C.ink or C.white
    auto.Text = state.running and "Treino automático: ON" or "Treino automático: OFF"
    auto.TextColor3 = state.running and C.mint or C.white
    progressLevel.Text = "Nível: "..state.level
    progressTotal.Text = "Pontos acumulados: "..state.total
    sessions.Text = "Renascimentos: "..(state.level-1)
    manualStat.Text = "Treinos manuais: "..state.manual
    automaticStat.Text = "Treinos locais automáticos: "..state.automatic
    local milestone = 100 * (math.floor(state.total/100)+1)
    achievement.Text = "Próxima meta: "..milestone.." pontos"
    activityText.Text = table.concat(state.events,"\n")
    pause.Text = state.running and "PAUSAR" or "PAUSADO"
    reset.Text = state.resetArmed and "Confirmar reinício" or "Reiniciar sessão"
    if message then
        status.Text = message
    elseif state.points == goal() then
        status.Text = "Meta concluída. Renasça para avançar."
    elseif state.running then
        status.Text = "Treinando nesta sessão."
    else
        status.Text = "Pronto para treinar."
    end
end
local function switchPage(key)
    state.page = key
    state.resetArmed = false
    for name, screen in pairs(screens) do
        screen.Visible = name == key
        if name == key then screen.CanvasPosition = Vector2.new(0,0) end
    end
    renderTabs()
    draw()
end
for name, tab in pairs(tabButtons) do
    local key = name
    tab.Activated:Connect(function() switchPage(key) end)
end
local function step(automatic)
    if state.points >= goal() then draw("Meta atingida."); return end
    local delta = math.min(gain(), goal()-state.points)
    state.points = state.points + delta
    state.total = state.total + delta
    if automatic then state.automatic = state.automatic + 1 else state.manual = state.manual + 1 end
    if state.points >= goal() then
        state.running = false
        record("Meta do nível "..state.level.." concluída")
    end
    draw()
end
train.Activated:Connect(function() step(false) end)
auto.Activated:Connect(function()
    if state.points >= goal() then draw("Renasça antes de retomar."); return end
    state.running = not state.running
    draw()
end)
rebirth.Activated:Connect(function()
    if state.points < goal() then draw("Faltam "..(goal()-state.points).." pontos."); return end
    state.running = false
    state.points = 0
    state.level = state.level + 1
    record("Novo nível: "..state.level)
    draw("Renascimento concluído!")
end)
pause.Activated:Connect(function() state.running = false; draw("Treino pausado.") end)
hide.Activated:Connect(function()
    state.running = false
    state.resetArmed = false
    shell.Visible = false
    dock.Visible = true
    draw("Treino pausado ao recolher.")
end)
dock.Activated:Connect(function()
    dock.Visible = false
    shell.Visible = true
    draw()
end)
local function applyAppearance()
    local palette = palettes[state.theme]
    for _,role in ipairs(colorRoles) do if palette[role] then C[role] = palette[role] end end
    for _,binding in ipairs(colorBindings) do binding.item[binding.property] = C[binding.role] end
    local gradient = ColorSequence.new(C.mint,C.violet)
    barGradient.Color,fillGradient.Color = gradient,gradient
    -- Preserve small-screen navigation; only content text is enlarged.
    for item,base in pairs(textDefaults) do
        local inHeader = item.Parent == header or item.Parent == footer or item == dock
        item.TextSize = base + (state.largeText and not inHeader and 2 or 0)
    end
    bounds.MaxSize = state.compact and Vector2.new(470,410) or Vector2.new(680,530)
    dock.Position = state.dockRight and UDim2.new(1,-70,0,12) or UDim2.fromOffset(12,12)
    compactButton.Text = state.compact and "Janela compacta: ON" or "Janela compacta: OFF"
    themeButton.Text = "Tema: "..palette.name
    readabilityButton.Text = state.largeText and "Texto ampliado: ON" or "Texto ampliado: OFF"
    dockButton.Text = state.dockRight and "Atalho MX: direita" or "Atalho MX: esquerda"
    renderTabs()
    draw()
end
compactButton.Activated:Connect(function() state.compact = not state.compact; applyAppearance() end)
themeButton.Activated:Connect(function() state.theme = state.theme % #palettes + 1; applyAppearance() end)
readabilityButton.Activated:Connect(function() state.largeText = not state.largeText; applyAppearance() end)
dockButton.Activated:Connect(function() state.dockRight = not state.dockRight; applyAppearance() end)
resetVisual.Activated:Connect(function()
    state.theme,state.largeText,state.compact,state.dockRight = 1,false,false,true
    applyAppearance()
    draw("Visual padrão restaurado.")
end)
reset.Activated:Connect(function()
    if not state.resetArmed then
        state.resetArmed = true
        draw("Toque novamente para confirmar.")
        return
    end
    state.running = false
    state.points, state.total, state.level, state.resetArmed = 0,0,1,false
    state.manual,state.automatic,state.events = 0,0,{"Sessão reiniciada"}
    draw("Sessão reiniciada.")
end)
switchPage("train")
task.spawn(function()
    while gui.Parent do
        task.wait(1)
        if gui.Parent and state.running then step(true) end
    end
end)
