-- Menu experimental para Grimoires Era (Delta / Roblox)
-- Farm: procura modelos cujo nome contenha "bandit", equipa a primeira Tool
-- e tenta ativá-la. Coleta: tenta prompts de itens/drops próximos.
-- O servidor pode bloquear ações; não há garantia de funcionamento.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local workspace = game:GetService("Workspace")
local farm, collect, saved = false, false, nil
local running = true
local old = player:WaitForChild("PlayerGui"):FindFirstChild("PedroGrimoiresMenu")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "PedroGrimoiresMenu"
gui.ResetOnSpawn = false
gui.Parent = player.PlayerGui
local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 250, 0, 310)
frame.Position = UDim2.new(0, 20, 0.25, 0)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
frame.Active = true
frame.Draggable = true
frame.Parent = gui
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Parent = frame
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 38)
title.BackgroundColor3 = Color3.fromRGB(64, 43, 100)
title.TextColor3 = Color3.new(1, 1, 1)
title.Text = "GRIMOIRES • MENU"
title.TextSize = 18
title.Parent = frame
local function button(text, callback)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0.94, 0, 0, 37)
    b.BackgroundColor3 = Color3.fromRGB(65, 65, 90)
    b.TextColor3 = Color3.new(1, 1, 1)
    b.TextSize = 15
    b.Text = text
    b.Parent = frame
    b.MouseButton1Click:Connect(function() callback(b) end)
    return b
end
local function root()
    local character = player.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end
button("Farm bandit: DESLIGADO", function(b)
    farm = not farm
    b.Text = "Farm bandit: " .. (farm and "LIGADO" or "DESLIGADO")
end)
button("Coletar itens: DESLIGADO", function(b)
    collect = not collect
    b.Text = "Coletar itens: " .. (collect and "LIGADO" or "DESLIGADO")
end)
button("Marcar local atual", function(b)
    local r = root()
    if r then saved = r.CFrame; b.Text = "Local marcado!" end
end)
button("Teleportar ao local marcado", function(b)
    local r = root()
    if r and saved then r.CFrame = saved else b.Text = "Marque um local primeiro" end
end)
button("Fechar menu", function()
    running = false
    gui:Destroy()
end)
local status = Instance.new("TextLabel")
status.Size = UDim2.new(0.94, 0, 0, 40)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.fromRGB(220, 220, 220)
status.TextWrapped = true
status.TextSize = 12
status.Text = "Farm: aproxime-se de bandits e equipe uma arma."
status.Parent = frame

task.spawn(function()
    while running and gui.Parent do
        if farm then
            pcall(function()
                local r = root()
                if not r then return end
                local nearest, dist = nil, 200
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("Model") and string.find(string.lower(obj.Name), "bandit", 1, true) then
                        local hum = obj:FindFirstChildOfClass("Humanoid")
                        local targetRoot = obj:FindFirstChild("HumanoidRootPart")
                        if hum and targetRoot and hum.Health > 0 and not Players:GetPlayerFromCharacter(obj) then
                            local d = (targetRoot.Position - r.Position).Magnitude
                            if d < dist then nearest, dist = targetRoot, d end
                        end
                    end
                end
                if not nearest then status.Text = "Nenhum bandit encontrado por perto."; return end
                r.CFrame = nearest.CFrame * CFrame.new(0, 0, 4)
                local character = player.Character
                local tool = character and character:FindFirstChildOfClass("Tool")
                if not tool then
                    local backpack = player:FindFirstChildOfClass("Backpack")
                    local hum = character and character:FindFirstChildOfClass("Humanoid")
                    tool = backpack and backpack:FindFirstChildOfClass("Tool")
                    if tool and hum then hum:EquipTool(tool) end
                end
                if tool then tool:Activate(); status.Text = "Tentando atacar bandit com " .. tool.Name
                else status.Text = "Nenhuma arma encontrada para atacar." end
            end)
        end
        task.wait(0.8)
    end
end)

task.spawn(function()
    while running and gui.Parent do
        if collect then
            pcall(function()
                local r = root()
                if not r then return end
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("ProximityPrompt") and obj.Enabled then
                        local label = string.lower(obj.Name .. " " .. obj.ActionText .. " " .. obj.ObjectText)
                        local isItem = string.find(label, "collect", 1, true) or string.find(label, "pickup", 1, true) or string.find(label, "pick up", 1, true) or string.find(label, "item", 1, true) or string.find(label, "drop", 1, true)
                        local part = obj.Parent
                        if part and part:IsA("Attachment") then part = part.Parent end
                        if isItem and part and part:IsA("BasePart") and (part.Position - r.Position).Magnitude <= math.min(obj.MaxActivationDistance, 15) then
                            if type(fireproximityprompt) == "function" then fireproximityprompt(obj) end
                        end
                    end
                end
            end)
        end
        task.wait(2)
    end
end)
