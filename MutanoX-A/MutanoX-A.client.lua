-- Roblox Studio | LocalScript em StarterPlayerScripts
-- Simulação local. Os pontos duram apenas nesta sessão.
local player = game:GetService("Players").LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "MutanoX-A"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local rgb = Color3.fromRGB
local mint, purple = rgb(86,247,207), rgb(170,136,255)
local ink, card, white = rgb(13,15,27), rgb(32,35,55), rgb(245,246,255)
local function box(kind,parent,x,y,w,h,color)
    local o = Instance.new(kind)
    o.Position = UDim2.fromOffset(x,y)
    o.Size = UDim2.fromOffset(w,h)
    o.BorderSizePixel = 0
    o.BackgroundColor3 = color or ink
    if color then
        Instance.new("UICorner",o).CornerRadius = UDim.new(0,math.min(14,h/2))
    else
        o.BackgroundTransparency = 1
    end
    o.Parent = parent
    return o
end
local function label(parent,x,y,w,h,value,size,color)
    local o = box("TextLabel",parent,x,y,w,h)
    o.Font = Enum.Font.GothamBold
    o.TextXAlignment = Enum.TextXAlignment.Left
    o.TextColor3 = color or white
    o.TextSize = size
    o.Text = value
    return o
end
local function button(parent,x,y,w,h,value,bg,fg)
    local o = box("TextButton",parent,x,y,w,h,bg)
    o.Text = value
    o.Font = Enum.Font.GothamBold
    o.TextSize = 16
    o.TextColor3 = fg
    return o
end
local panel = box("Frame",gui,0,0,440,400,ink)
panel.AnchorPoint = Vector2.new(.5,.5)
panel.Position = UDim2.fromScale(.5,.5)
local scale = Instance.new("UIScale",panel)
local function resize()
    local s = gui.AbsoluteSize
    scale.Scale = math.min(1,(s.X-20)/440,(s.Y-20)/400)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local outline = Instance.new("UIStroke",panel)
outline.Color = white
Instance.new("UIGradient",outline).Color = ColorSequence.new(mint,purple)
label(panel,24,16,300,34,"MutanoX-A",26)
label(panel,25,50,310,16,"01   /   TREINO LOCAL",12,mint)
local hide = button(panel,372,18,44,44,"−",card,white)
local show = button(gui,12,12,60,46,"MX",mint,ink)
show.Visible = false
hide.Activated:Connect(function() panel.Visible=false show.Visible=true end)
show.Activated:Connect(function() show.Visible=false panel.Visible=true end)
local stats = box("Frame",panel,24,84,392,116,card)
local score = label(stats,18,12,224,40,"",28)
local rank = label(stats,242,16,148,32,"",15,purple)
local hint = label(stats,18,56,360,24,"",14,white)
local track = box("Frame",stats,18,90,356,8,ink)
local fill = box("Frame",track,0,0,356,8,white)
Instance.new("UIGradient",fill).Color = ColorSequence.new(mint,purple)
local train = button(panel,24,216,190,52,"",mint,ink)
local ascend = button(panel,226,216,190,52,"Renascer",purple,ink)
local auto = button(panel,24,282,392,48,"",card,white)
local note = label(panel,24,344,400,36,"",14,purple)
local points,level,running = 0,0,false
local function goal() return 100*(level+1) end
local function draw()
    score.Text = points.." / "..goal()
    rank.Text = "NÍVEL   "..(level+1)
    hint.Text = points == goal() and "Meta atingida! Toque em Renascer." or "Pontos de treino"
    fill.Size = UDim2.fromScale(points/goal(),1)
    train.Text = "Treinar   +"..(5*(level+1))
    auto.Text = running and "Treino automático    •    LIGADO" or "Treino automático    •    DESLIGADO"
    auto.TextColor3 = running and mint or white
    note.Text = "Renascer zera os pontos e aumenta o ganho em 5."
end
local function step()
    points = math.min(goal(),points+5*(level+1))
    draw()
end
train.Activated:Connect(step)
auto.Activated:Connect(function() running = not running draw() end)
ascend.Activated:Connect(function()
    if points < goal() then
        note.Text = "Faltam "..(goal()-points).." pontos para renascer."
        return
    end
    points,level = 0,level+1
    draw()
end)
draw()
while gui.Parent do
    task.wait(1)
    if running and points < goal() then step() end
end
