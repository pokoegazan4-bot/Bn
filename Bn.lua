-- КОНФИГУРАЦИЯ
local Config = {
    DebugMode = true,
    StealthMode = false,
    FlySpeed = 40,
    ESPColor = Color3.fromRGB(0, 255, 0),
    AutoCollectCoins = true,
    KillAura = false,
    AimbotEnabled = false
}

-- СИСТЕМА ЛОГОВ
local function log(msg, lvl)
    local prefix = lvl == "WARN" and "[!] " or (lvl == "ERROR" and "[X] " or "[+] ")
    local message = prefix .. msg
    print(message)
    if Config.DebugMode then
        warn(message)
    end
end

-- СЕРВИСЫ
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local VirtualInputManager = game:GetService("VirtualInputManager")

-- ПЕРЕМЕННЫЕ
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local HRP = Character:WaitForChild("HumanoidRootPart")
local Camera = Workspace.CurrentCamera
local FlyEnabled = false
local ESPEnabled = false
local ESPConnections = {}
local FlyConnection = nil

log("Скрипт загружен. Персонаж найден.", "INFO")

-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
local function getRole()
    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    if playerGui then
        local roleUI = playerGui:FindFirstChild("Role") or playerGui:FindFirstChild("MainGui")
        if roleUI then
            local roleText = roleUI:FindFirstChildWhichIsA("TextLabel") or roleUI:FindFirstChild("RoleText")
            if roleText then
                return roleText.Text
            end
        end
    end
    return "Неизвестно"
end

local function isMurderer()
    return getRole():lower():find("murder") ~= nil
end

-- ФУНКЦИЯ ПОЛЁТА
local function toggleFly()
    FlyEnabled = not FlyEnabled
    
    if FlyEnabled then
        log("Полёт активирован", "INFO")
        
        local bodyGyro = Instance.new("BodyGyro")
        bodyGyro.P = 9e4
        bodyGyro.maxTorque = Vector3.new(9e9, 9e9, 9e9)
        bodyGyro.cframe = HRP.CFrame
        bodyGyro.Parent = HRP
        
        local bodyVelocity = Instance.new("BodyVelocity")
        bodyVelocity.velocity = Vector3.new(0, 0, 0)
        bodyVelocity.maxForce = Vector3.new(9e9, 9e9, 9e9)
        bodyVelocity.Parent = HRP
        
        FlyConnection = RunService.RenderStepped:Connect(function()
            if not FlyEnabled or not Character or not HRP then
                if bodyGyro then bodyGyro:Destroy() end
                if bodyVelocity then bodyVelocity:Destroy() end
                return
            end
            
            bodyGyro.cframe = Camera.CFrame
            local direction = Vector3.new()
            
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then
                direction = direction + Camera.CFrame.LookVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then
                direction = direction - Camera.CFrame.LookVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then
                direction = direction - Camera.CFrame.RightVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then
                direction = direction + Camera.CFrame.RightVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
                direction = direction + Vector3.new(0, 1, 0)
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
                direction = direction - Vector3.new(0, 1, 0)
            end
            
            if direction.magnitude > 0 then
                bodyVelocity.velocity = direction.unit * Config.FlySpeed
            else
                bodyVelocity.velocity = Vector3.new(0, 0, 0)
            end
        end)
    else
        log("Полёт отключен", "INFO")
        if FlyConnection then
            FlyConnection:Disconnect()
            FlyConnection = nil
        end
        if HRP then
            local bodyGyro = HRP:FindFirstChildOfClass("BodyGyro")
            local bodyVelocity = HRP:FindFirstChildOfClass("BodyVelocity")
            if bodyGyro then bodyGyro:Destroy() end
            if bodyVelocity then bodyVelocity:Destroy() end
        end
    end
end

-- ESP СИСТЕМА
local function createESP(player)
    if player == LocalPlayer then return end
    
    local function setupESP(character)
        if not character or not ESPEnabled then return end
        
        local head = character:FindFirstChild("Head")
        if not head then return end
        
        local highlight = Instance.new("Highlight")
        highlight.Name = "ESP_Highlight"
        highlight.FillColor = Config.ESPColor
        highlight.FillTransparency = 0.5
        highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlight.OutlineTransparency = 0
        highlight.Parent = character
        
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "ESP_Label"
        billboard.Size = UDim2.new(0, 100, 0, 50)
        billboard.StudsOffset = Vector3.new(0, 3, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = head
        
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.TextColor3 = Config.ESPColor
        label.TextStrokeTransparency = 0
        label.Text = player.Name
        label.Font = Enum.Font.SourceSansBold
        label.TextSize = 14
        label.Parent = billboard
        
        local role = "Неизвестно"
        local playerGui = player:FindFirstChild("PlayerGui")
        if playerGui then
            local roleUI = playerGui:FindFirstChild("Role")
            if roleUI then
                local roleText = roleUI:FindFirstChildWhichIsA("TextLabel")
                if roleText then
                    role = roleText.Text
                end
            end
        end
        
        if role:lower():find("murder") then
            highlight.FillColor = Color3.fromRGB(255, 0, 0)
            label.TextColor3 = Color3.fromRGB(255, 0, 0)
        elseif role:lower():find("sheriff") then
            highlight.FillColor = Color3.fromRGB(0, 0, 255)
            label.TextColor3 = Color3.fromRGB(0, 0, 255)
        end
        
        table.insert(ESPConnections, character.DescendantRemoving:Connect(function(descendant)
            if descendant == highlight or descendant == billboard then
                if highlight then highlight:Destroy() end
                if billboard then billboard:Destroy() end
            end
        end))
    end
    
    if player.Character then
        setupESP(player.Character)
    end
    
    player.CharacterAdded:Connect(function(character)
        task.wait(0.5)
        setupESP(character)
    end)
end

local function enableESP()
    ESPEnabled = not ESPEnabled
    
    if ESPEnabled then
        log("ESP активирован", "INFO")
        for _, player in pairs(Players:GetPlayers()) do
            createESP(player)
        end
        Players.PlayerAdded:Connect(function(player)
            createESP(player)
        end)
    else
        log("ESP отключен", "INFO")
        for _, player in pairs(Players:GetPlayers()) do
            if player.Character then
                local highlight = player.Character:FindFirstChild("ESP_Highlight", true)
                local billboard = player.Character:FindFirstChild("ESP_Label", true)
                if highlight then highlight:Destroy() end
                if billboard then billboard:Destroy() end
            end
        end
        for _, conn in pairs(ESPConnections) do
            conn:Disconnect()
        end
        ESPConnections = {}
    end
end

-- АВТОСБОР МОНЕТ
local function autoCollectCoins()
    if not Config.AutoCollectCoins then return end
    
    for _, object in pairs(Workspace:GetDescendants()) do
        if object:IsA("BasePart") and object.Name:lower():find("coin") then
            local distance = (HRP.Position - object.Position).Magnitude
            if distance < 10 then
                HRP.CFrame = object.CFrame
                task.wait(0.1)
            end
        end
    end
end

-- KILL AURA ДЛЯ МАНЬЯКА
local function killAura()
    if not Config.KillAura or not isMurderer() then return end
    
    local knife = Character:FindFirstChildOfClass("Tool")
    if not knife then
        for _, tool in pairs(LocalPlayer.Backpack:GetChildren()) do
            if tool:IsA("Tool") and tool.Name:lower():find("knife") then
                Humanoid:EquipTool(tool)
                knife = tool
                break
            end
        end
    end
    
    if not knife then return end
    
    local nearestPlayer = nil
    local shortestDistance = 15
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local playerHRP = player.Character:FindFirstChild("HumanoidRootPart")
            if playerHRP then
                local distance = (HRP.Position - playerHRP.Position).Magnitude
                if distance < shortestDistance then
                    shortestDistance = distance
                    nearestPlayer = player
                end
            end
        end
    end
    
    if nearestPlayer and nearestPlayer.Character then
        HRP.CFrame = nearestPlayer.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 2)
        task.wait(0.1)
        knife:Activate()
        task.wait(0.1)
        knife:Deactivate()
    end
end

-- GUI СОЗДАНИЕ
local function createGUI()
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "MM2_Hack_GUI"
    screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    
    local mainFrame = Instance.new("Frame")
    mainFrame.Size = UDim2.new(0, 250, 0, 300)
    mainFrame.Position = UDim2.new(0.5, -125, 0.5, -150)
    mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    mainFrame.BorderSizePixel = 0
    mainFrame.Active = true
    mainFrame.Draggable = true
    mainFrame.Parent = screenGui
    
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 30)
    title.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Text = "MM2 Hack Menu"
    title.Font = Enum.Font.SourceSansBold
    title.TextSize = 16
    title.Parent = mainFrame
    
    local flyButton = Instance.new("TextButton")
    flyButton.Size = UDim2.new(0.9, 0, 0, 40)
    flyButton.Position = UDim2.new(0.05, 0, 0.15, 0)
    flyButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
    flyButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    flyButton.Text = "Полёт (F)"
    flyButton.Font = Enum.Font.SourceSansBold
    flyButton.TextSize = 14
    flyButton.Parent = mainFrame
    
    local espButton = Instance.new("TextButton")
    espButton.Size = UDim2.new(0.9, 0, 0, 40)
    espButton.Position = UDim2.new(0.05, 0, 0.3, 0)
    espButton.BackgroundColor3 = Color3.fromRGB(0, 100, 200)
    espButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    espButton.Text = "ESP (V)"
    espButton.Font = Enum.Font.SourceSansBold
    espButton.TextSize = 14
    espButton.Parent = mainFrame
    
    local coinButton = Instance.new("TextButton")
    coinButton.Size = UDim2.new(0.9, 0, 0, 40)
    coinButton.Position = UDim2.new(0.05, 0, 0.45, 0)
    coinButton.BackgroundColor3 = Color3.fromRGB(200, 150, 0)
    coinButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    coinButton.Text = "Автосбор монет"
    coinButton.Font = Enum.Font.SourceSansBold
    coinButton.TextSize = 14
    coinButton.Parent = mainFrame
    
    local killAuraButton = Instance.new("TextButton")
    killAuraButton.Size = UDim2.new(0.9, 0, 0, 40)
    killAuraButton.Position = UDim2.new(0.05, 0, 0.6, 0)
    killAuraButton.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
    killAuraButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    killAuraButton.Text = "Kill Aura"
    killAuraButton.Font = Enum.Font.SourceSansBold
    killAuraButton.TextSize = 14
    killAuraButton.Parent = mainFrame
    
    local closeButton = Instance.new("TextButton")
    closeButton.Size = UDim2.new(0.3, 0, 0, 30)
    closeButton.Position = UDim2.new(0.7, 0, 0, 0)
    closeButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeButton.Text = "X"
    closeButton.Font = Enum.Font.SourceSansBold
    closeButton.TextSize = 14
    closeButton.Parent = mainFrame
    
    -- Кнопки управления
    flyButton.MouseButton1Click:Connect(toggleFly)
    espButton.MouseButton1Click:Connect(enableESP)
    
    coinButton.MouseButton1Click:Connect(function()
        Config.AutoCollectCoins = not Config.AutoCollectCoins
        coinButton.Text = Config.AutoCollectCoins and "Автосбор монет (Вкл)" or "Автосбор монет"
    end)
    
    killAuraButton.MouseButton1Click:Connect(function()
        Config.KillAura = not Config.KillAura
        killAuraButton.Text = Config.KillAura and "Kill Aura (Вкл)" or "Kill Aura"
    end)
    
    closeButton.MouseButton1Click:Connect(function()
        screenGui:Destroy()
    end)
    
    log("GUI создан", "INFO")
end

-- ГОРЯЧИЕ КЛАВИШИ
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.F then toggleFly() end
    if input.KeyCode == Enum.KeyCode.V then enableESP() end
    if input.KeyCode == Enum.KeyCode.Insert then createGUI() end
end)

-- ЦИКЛ ОБНОВЛЕНИЯ
RunService.RenderStepped:Connect(function()
    if Config.AutoCollectCoins then
        autoCollectCoins()
    end
    if Config.KillAura then
        killAura()
    end
end)

-- ОБРАБОТЧИК СМЕРТИ/РЕСПАВНА
LocalPlayer.CharacterAdded:Connect(function(newCharacter)
    Character = newCharacter
    Humanoid = Character:WaitForChild("Humanoid")
    HRP = Character:WaitForChild("HumanoidRootPart")
    
    if FlyEnabled then
        toggleFly()
        task.wait(0.1)
        toggleFly()
    end
end)

log("Универсальный шаблон готов к расширению", "INFO")
createGUI()
