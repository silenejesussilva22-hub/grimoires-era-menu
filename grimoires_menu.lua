-- Grimoires Era: menu experimental com deslocamento a pé.
-- Nenhuma função garante evitar detecção ou punição.
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local farm, collect, running = false, false, true
local saved, walking = nil, false

local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("PedroGrimoiresMenu")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "PedroGrimoiresMenu"
gui.ResetOnSpawn = false
gui.Parent = playerGui
local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 260, 0, 320)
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
local function characterParts()
    local character = player.Character
    if not character then return nil, nil end
    return character:FindFirstChild("HumanoidRootPart"), character:FindFirstChildOfClass("Humanoid")
end
local status = Instance.new("TextLabel")
status.Size = UDim2.new(0.94, 0, 0, 45)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.fromRGB(220, 220, 220)
status.TextWrapped = true
status.TextSize = 12
status.Text = "Aproxime-se dos bandits e equipe uma arma."
local function say(text)
    if gui.Parent then status.Text = text end
end

-- MoveTo percorre os pontos do caminho; não teleporta o personagem.
local function walkTo(destination, keepGoing)
    if walking then return false end
    local root, hum = characterParts()
    if not root or not hum or hum.Health <= 0 then return false end
    walking = true
    local success, result = pcall(function()
        local path = PathfindingService:CreatePath()
        path:ComputeAsync(root.Position, destination)
        if path.Status ~= Enum.PathStatus.Success then return false end
        for _, waypoint in ipairs(path:GetWaypoints()) do
            if not running or not gui.Parent or not keepGoing() or hum.Health <= 0 or not root.Parent then return false end
            if waypoint.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
            hum:MoveTo(waypoint.Position)
            local untilTime = os.clock() + 3
            while running and gui.Parent and keepGoing() and os.clock() < untilTime and root.Parent and (root.Position - waypoint.Position).Magnitude > 4 do
                task.wait(0.2)
            end
            if not root.Parent or (root.Position - waypoint.Position).Magnitude > 6 then return false end
        end
        return true
    end)
    walking = false
    if success then return result end
    return false
end
local farmButton = button("Farm bandit: DESLIGADO", function(b)
    farm = not farm
    b.Text = "Farm bandit: " .. (farm and "LIGADO" or "DESLIGADO")
end)
button("Coletar itens: DESLIGADO", function(b)
    collect = not collect
    b.Text = "Coletar itens: " .. (collect and "LIGADO" or "DESLIGADO")
end)
button("Marcar local atual", function(b)
    local root = characterParts()
    if root then saved = root.Position; b.Text = "Local marcado!" end
end)
button("Caminhar ao local marcado", function()
    if not saved then say("Marque um local primeiro."); return end
    if walking then say("Já estou caminhando."); return end
    farm = false
    farmButton.Text = "Farm bandit: DESLIGADO"
    say("Caminhando até o local marcado...")
    task.spawn(function()
        local ok = walkTo(saved, function() return true end)
        say(ok and "Chegou ao local marcado." or "Não foi possível chegar ao local.")
    end)
end)
button("Fechar menu", function()
    farm, collect, running = false, false, false
    gui:Destroy()
end)
status.Parent = frame

task.spawn(function()
    while running and gui.Parent do
        if farm and not walking then
            pcall(function()
                local root, hum = characterParts()
                if not root or not hum then return end
                local nearest, distance = nil, 100
                for _, obj in ipairs(Workspace:GetDescendants()) do
                    if obj:IsA("Model") and string.find(string.lower(obj.Name), "bandit", 1, true) then
                        local targetHum = obj:FindFirstChildOfClass("Humanoid")
                        local targetRoot = obj:FindFirstChild("HumanoidRootPart")
                        if targetHum and targetRoot and targetHum.Health > 0 and not Players:GetPlayerFromCharacter(obj) then
                            local d = (targetRoot.Position - root.Position).Magnitude
                            if d < distance then nearest, distance = targetRoot, d end
                        end
                    end
                end
                if not nearest then say("Nenhum bandit encontrado por perto."); return end
                if distance > 7 then
                    say("Caminhando até um bandit...")
                    walkTo(nearest.Position, function() return farm and nearest.Parent ~= nil end)
                end
                root = characterParts()
                if not farm or not root or not nearest.Parent or (nearest.Position - root.Position).Magnitude > 9 then return end
                local character = player.Character
                local tool = character and character:FindFirstChildOfClass("Tool")
                if not tool then
                    local backpack = player:FindFirstChildOfClass("Backpack")
                    tool = backpack and backpack:FindFirstChildOfClass("Tool")
                    if tool then hum:EquipTool(tool) end
                end
                if tool then tool:Activate(); say("Tentando atacar com " .. tool.Name)
                else say("Equipe uma arma para atacar.") end
            end)
        end
        task.wait(1.5)
    end
end)

task.spawn(function()
    while running and gui.Parent do
        if collect then
            pcall(function()
                local root = characterParts()
                if not root then return end
                for _, obj in ipairs(Workspace:GetDescendants()) do
                    if not running or not collect then break end
                    if obj:IsA("ProximityPrompt") and obj.Enabled then
                        local label = string.lower(obj.Name .. " " .. obj.ActionText .. " " .. obj.ObjectText)
                        local isItem = string.find(label, "collect", 1, true) or string.find(label, "pickup", 1, true) or string.find(label, "pick up", 1, true) or string.find(label, "item", 1, true) or string.find(label, "drop", 1, true)
                        local part = obj.Parent
                        if part and part:IsA("Attachment") then part = part.Parent end
                        if isItem and part and part:IsA("BasePart") and (part.Position - root.Position).Magnitude <= math.min(obj.MaxActivationDistance, 8) then
                            if type(fireproximityprompt) == "function" then fireproximityprompt(obj) end
                            task.wait(1)
                        end
                    end
                end
            end)
        end
        task.wait(3)
    end
end)
