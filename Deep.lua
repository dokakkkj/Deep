-- Sistema de Lock-On (Travar Mira) para Roblox - Mobile/PC
-- LocalScript - Coloque em StarterPlayer > StarterPlayerScripts
-- VERSÃO CORRIGIDA - Fix para câmera automática no mobile

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Configurações
local CONFIG = {
    MaxDistance = 200,
    LockKey = Enum.KeyCode.Q,
    IndicatorColor = Color3.fromRGB(255, 0, 0),
    FOV = 100,
}

-- Variáveis
local lockedTarget = nil
local connection = nil
local guiEnabled = false
local isDragging = false
local dragStart = nil
local startPos = nil

-- Variáveis para controle de câmera
local originalCameraType = nil
local cameraControlConnection = nil

-- Função para controlar o tipo de câmera
local function setCameraLockMode(locked)
    if locked then
        -- Salva o tipo original da câmera
        originalCameraType = camera.CameraType
        -- Define como Scriptable para ter controle total
        camera.CameraType = Enum.CameraType.Scriptable
    else
        -- Restaura o tipo original da câmera
        if originalCameraType then
            camera.CameraType = originalCameraType
            originalCameraType = nil
        end
    end
end

-- Criar GUI Principal
local function createGUI()
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "LockOnSystem"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.Parent = player:WaitForChild("PlayerGui")
    
    -- Menu Principal (Configurações)
    local mainMenu = Instance.new("Frame")
    mainMenu.Name = "MainMenu"
    mainMenu.Size = UDim2.new(0, 300, 0, 350)
    mainMenu.Position = UDim2.new(0.5, -150, 0.5, -175)
    mainMenu.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
    mainMenu.BorderSizePixel = 0
    mainMenu.Visible = false
    mainMenu.Active = true
    mainMenu.Draggable = true
    mainMenu.Parent = screenGui
    
    local menuCorner = Instance.new("UICorner")
    menuCorner.CornerRadius = UDim.new(0, 12)
    menuCorner.Parent = mainMenu
    
    -- Título do Menu
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -20, 0, 40)
    title.Position = UDim2.new(0, 10, 0, 10)
    title.BackgroundTransparency = 1
    title.Text = "⚙️ Lock-On Settings"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextSize = 20
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = mainMenu
    
    -- Linha divisória
    local divider = Instance.new("Frame")
    divider.Size = UDim2.new(1, -20, 0, 2)
    divider.Position = UDim2.new(0, 10, 0, 55)
    divider.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
    divider.BorderSizePixel = 0
    divider.Parent = mainMenu
    
    -- Status do Sistema
    local statusLabel = Instance.new("TextLabel")
    statusLabel.Name = "StatusLabel"
    statusLabel.Size = UDim2.new(1, -40, 0, 30)
    statusLabel.Position = UDim2.new(0, 20, 0, 70)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Text = "🔴 Sistema Desativado"
    statusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
    statusLabel.TextSize = 16
    statusLabel.Font = Enum.Font.GothamBold
    statusLabel.TextXAlignment = Enum.TextXAlignment.Left
    statusLabel.Parent = mainMenu
    
    -- Configuração de Tecla (PC)
    local keyLabel = Instance.new("TextLabel")
    keyLabel.Size = UDim2.new(1, -40, 0, 30)
    keyLabel.Position = UDim2.new(0, 20, 0, 120)
    keyLabel.BackgroundTransparency = 1
    keyLabel.Text = "Tecla para Travar (PC):"
    keyLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    keyLabel.TextSize = 14
    keyLabel.Font = Enum.Font.Gotham
    keyLabel.TextXAlignment = Enum.TextXAlignment.Left
    keyLabel.Parent = mainMenu
    
    local keyButton = Instance.new("TextButton")
    keyButton.Name = "KeyButton"
    keyButton.Size = UDim2.new(0, 100, 0, 35)
    keyButton.Position = UDim2.new(0, 20, 0, 155)
    keyButton.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
    keyButton.Text = CONFIG.LockKey.Name
    keyButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    keyButton.TextSize = 14
    keyButton.Font = Enum.Font.GothamBold
    keyButton.Parent = mainMenu
    
    local keyCorner = Instance.new("UICorner")
    keyCorner.CornerRadius = UDim.new(0, 8)
    keyCorner.Parent = keyButton
    
    -- Distância Máxima
    local distanceLabel = Instance.new("TextLabel")
    distanceLabel.Size = UDim2.new(1, -40, 0, 30)
    distanceLabel.Position = UDim2.new(0, 20, 0, 210)
    distanceLabel.BackgroundTransparency = 1
    distanceLabel.Text = "Distância Máxima: " .. CONFIG.MaxDistance
    distanceLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    distanceLabel.TextSize = 14
    distanceLabel.Font = Enum.Font.Gotham
    distanceLabel.TextXAlignment = Enum.TextXAlignment.Left
    distanceLabel.Parent = mainMenu
    
    -- Slider de Distância
    local sliderBg = Instance.new("Frame")
    sliderBg.Size = UDim2.new(1, -40, 0, 8)
    sliderBg.Position = UDim2.new(0, 20, 0, 245)
    sliderBg.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    sliderBg.BorderSizePixel = 0
    sliderBg.Parent = mainMenu
    
    local sliderCorner = Instance.new("UICorner")
    sliderCorner.CornerRadius = UDim.new(0, 4)
    sliderCorner.Parent = sliderBg
    
    local sliderFill = Instance.new("Frame")
    sliderFill.Name = "SliderFill"
    sliderFill.Size = UDim2.new(CONFIG.MaxDistance / 500, 0, 1, 0)
    sliderFill.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
    sliderFill.BorderSizePixel = 0
    sliderFill.Parent = sliderBg
    
    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(0, 4)
    fillCorner.Parent = sliderFill
    
    local sliderButton = Instance.new("TextButton")
    sliderButton.Name = "SliderButton"
    sliderButton.Size = UDim2.new(0, 20, 0, 20)
    sliderButton.Position = UDim2.new(CONFIG.MaxDistance / 500, -10, 0.5, -10)
    sliderButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    sliderButton.Text = ""
    sliderButton.Parent = sliderBg
    
    local buttonCorner = Instance.new("UICorner")
    buttonCorner.CornerRadius = UDim.new(1, 0)
    buttonCorner.Parent = sliderButton
    
    -- Botão Fechar
    local closeButton = Instance.new("TextButton")
    closeButton.Name = "CloseButton"
    closeButton.Size = UDim2.new(1, -40, 0, 40)
    closeButton.Position = UDim2.new(0, 20, 1, -55)
    closeButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    closeButton.Text = "Fechar"
    closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeButton.TextSize = 16
    closeButton.Font = Enum.Font.GothamBold
    closeButton.Parent = mainMenu
    
    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 8)
    closeCorner.Parent = closeButton
    
    -- Botão Menu (Botão Principal)
    local menuButton = Instance.new("TextButton")
    menuButton.Name = "MenuButton"
    menuButton.Size = UDim2.new(0, 60, 0, 60)
    menuButton.Position = UDim2.new(0, 20, 0.5, -30)
    menuButton.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
    menuButton.Text = "⚙️"
    menuButton.TextSize = 30
    menuButton.Font = Enum.Font.GothamBold
    menuButton.Parent = screenGui
    
    local menuCorner2 = Instance.new("UICorner")
    menuCorner2.CornerRadius = UDim.new(0, 12)
    menuCorner2.Parent = menuButton
    
    -- Botão de Lock (Botão Externo Móvel)
    local lockButton = Instance.new("TextButton")
    lockButton.Name = "LockButton"
    lockButton.Size = UDim2.new(0, 70, 0, 70)
    lockButton.Position = UDim2.new(1, -90, 0.5, -35)
    lockButton.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
    lockButton.Text = "🎯"
    lockButton.TextSize = 35
    lockButton.Font = Enum.Font.GothamBold
    lockButton.Visible = false
    lockButton.Parent = screenGui
    
    local lockCorner = Instance.new("UICorner")
    lockCorner.CornerRadius = UDim.new(0, 15)
    lockCorner.Parent = lockButton
    
    -- Borda do botão de lock
    local lockStroke = Instance.new("UIStroke")
    lockStroke.Color = Color3.fromRGB(255, 255, 255)
    lockStroke.Thickness = 3
    lockStroke.Parent = lockButton
    
    -- Indicador de alvo travado
    local indicator = Instance.new("Frame")
    indicator.Name = "TargetIndicator"
    indicator.Size = UDim2.new(0, 60, 0, 60)
    indicator.AnchorPoint = Vector2.new(0.5, 0.5)
    indicator.BackgroundTransparency = 1
    indicator.Parent = screenGui
    indicator.Visible = false
    indicator.ZIndex = 10
    
    -- Bordas do indicador
    local function createBorder(name, pos, size)
        local border = Instance.new("Frame")
        border.Name = name
        border.Position = pos
        border.Size = size
        border.BackgroundColor3 = CONFIG.IndicatorColor
        border.BorderSizePixel = 0
        border.ZIndex = 10
        border.Parent = indicator
        return border
    end
    
    createBorder("Top", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 3))
    createBorder("Bottom", UDim2.new(0, 0, 1, -3), UDim2.new(1, 0, 0, 3))
    createBorder("Left", UDim2.new(0, 0, 0, 0), UDim2.new(0, 3, 1, 0))
    createBorder("Right", UDim2.new(1, -3, 0, 0), UDim2.new(0, 3, 1, 0))
    
    -- Nome do alvo
    local targetName = Instance.new("TextLabel")
    targetName.Name = "TargetName"
    targetName.Size = UDim2.new(0, 200, 0, 25)
    targetName.Position = UDim2.new(0.5, -100, 1, 5)
    targetName.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    targetName.BackgroundTransparency = 0.5
    targetName.TextColor3 = Color3.fromRGB(255, 255, 255)
    targetName.TextSize = 14
    targetName.Font = Enum.Font.GothamBold
    targetName.Text = ""
    targetName.ZIndex = 10
    targetName.Parent = indicator
    
    local nameCorner = Instance.new("UICorner")
    nameCorner.CornerRadius = UDim.new(0, 6)
    nameCorner.Parent = targetName
    
    return screenGui
end

-- Funções de validação e busca de alvos
local function isValidTarget(target)
    if not target or target == player then return false end
    local character = target.Character
    if not character then return false end
    local humanoid = character:FindFirstChild("Humanoid")
    local rootPart = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not rootPart then return false end
    if humanoid.Health <= 0 then return false end
    local playerChar = player.Character
    if not playerChar then return false end
    local playerRoot = playerChar:FindFirstChild("HumanoidRootPart")
    if not playerRoot then return false end
    local distance = (rootPart.Position - playerRoot.Position).Magnitude
    if distance > CONFIG.MaxDistance then return false end
    return true
end

local function findClosestTarget()
    local closestTarget = nil
    local shortestDistance = CONFIG.MaxDistance
    local playerChar = player.Character
    if not playerChar then return nil end
    local playerRoot = playerChar:FindFirstChild("HumanoidRootPart")
    if not playerRoot then return nil end
    
    for _, otherPlayer in pairs(Players:GetPlayers()) do
        if isValidTarget(otherPlayer) then
            local character = otherPlayer.Character
            local rootPart = character:FindFirstChild("HumanoidRootPart")
            if rootPart then
                local distance = (rootPart.Position - playerRoot.Position).Magnitude
                local screenPos, onScreen = camera:WorldToViewportPoint(rootPart.Position)
                if onScreen and distance < shortestDistance then
                    closestTarget = otherPlayer
                    shortestDistance = distance
                end
            end
        end
    end
    return closestTarget
end

local function updateIndicator(gui)
    local indicator = gui:FindFirstChild("TargetIndicator")
    local targetName = indicator:FindFirstChild("TargetName")
    
    if lockedTarget and isValidTarget(lockedTarget) then
        local character = lockedTarget.Character
        local head = character:FindFirstChild("Head")
        if head then
            local screenPos, onScreen = camera:WorldToViewportPoint(head.Position)
            if onScreen then
                indicator.Position = UDim2.new(0, screenPos.X, 0, screenPos.Y)
                indicator.Visible = true
                targetName.Text = lockedTarget.Name
                return
            end
        end
    end
    indicator.Visible = false
end

-- Sistema de controle de câmera melhorado
local lastCameraUpdate = 0
local cameraSmoothness = 0.2
local cameraOffset = Vector3.new(0, 2, 6) -- Offset da câmera em relação ao jogador

local function lockCamera()
    if not lockedTarget or not isValidTarget(lockedTarget) then
        lockedTarget = nil
        if connection then
            connection:Disconnect()
            connection = nil
        end
        setCameraLockMode(false)
        return
    end
    
    local character = lockedTarget.Character
    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
    local playerChar = player.Character
    
    if humanoidRootPart and playerChar then
        local playerRoot = playerChar:FindFirstChild("HumanoidRootPart")
        local playerHumanoid = playerChar:FindFirstChild("Humanoid")
        
        if playerRoot and playerHumanoid then
            -- Posição do alvo (um pouco acima para melhor mira)
            local targetPos = humanoidRootPart.Position + Vector3.new(0, 1.5, 0)
            
            -- Calcula a direção do jogador para o alvo
            local direction = (targetPos - playerRoot.Position).Unit
            
            -- Posição da câmera atrás do jogador
            local cameraDistance = 6
            local cameraHeight = 2
            local cameraPos = playerRoot.Position - (direction * cameraDistance) + Vector3.new(0, cameraHeight, 0)
            
            -- Cria o CFrame da câmera olhando para o alvo
            local newCameraCFrame = CFrame.new(cameraPos, targetPos)
            
            -- Suaviza o movimento
            camera.CFrame = camera.CFrame:Lerp(newCameraCFrame, cameraSmoothness)
            
            -- Ajusta a orientação do personagem para olhar na direção do alvo (apenas no plano horizontal)
            local lookDirection = Vector3.new(direction.X, 0, direction.Z)
            if lookDirection.Magnitude > 0 then
                playerRoot.CFrame = CFrame.new(playerRoot.Position, playerRoot.Position + lookDirection)
            end
        end
    end
end

local function toggleLock()
    if lockedTarget then
        -- Desbloquear
        lockedTarget = nil
        if connection then
            connection:Disconnect()
            connection = nil
        end
        setCameraLockMode(false)
    else
        -- Bloquear
        lockedTarget = findClosestTarget()
        if lockedTarget then
            setCameraLockMode(true)
            connection = RunService.RenderStepped:Connect(lockCamera)
        end
    end
end

-- Inicializar GUI
local gui = createGUI()
local mainMenu = gui:FindFirstChild("MainMenu")
local menuButton = gui:FindFirstChild("MenuButton")
local lockButton = gui:FindFirstChild("LockButton")
local statusLabel = mainMenu:FindFirstChild("StatusLabel")
local keyButton = mainMenu:FindFirstChild("KeyButton")
local closeButton = mainMenu:FindFirstChild("CloseButton")
local sliderButton = mainMenu:FindFirstChild("SliderButton")

-- Botão Menu (Toggle)
menuButton.MouseButton1Click:Connect(function()
    mainMenu.Visible = not mainMenu.Visible
end)

-- Botão Fechar
closeButton.MouseButton1Click:Connect(function()
    mainMenu.Visible = false
end)

-- Sistema de ativação
local activateButton = Instance.new("TextButton")
activateButton.Size = UDim2.new(1, -40, 0, 50)
activateButton.Position = UDim2.new(0, 20, 0, 275)
activateButton.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
activateButton.Text = "✅ Ativar Sistema"
activateButton.TextColor3 = Color3.fromRGB(255, 255, 255)
activateButton.TextSize = 16
activateButton.Font = Enum.Font.GothamBold
activateButton.Parent = mainMenu

local activateCorner = Instance.new("UICorner")
activateCorner.CornerRadius = UDim.new(0, 8)
activateCorner.Parent = activateButton

activateButton.MouseButton1Click:Connect(function()
    guiEnabled = not guiEnabled
    lockButton.Visible = guiEnabled
    if guiEnabled then
        activateButton.Text = "❌ Desativar Sistema"
        activateButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
        statusLabel.Text = "🟢 Sistema Ativado"
        statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
    else
        activateButton.Text = "✅ Ativar Sistema"
        activateButton.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
        statusLabel.Text = "🔴 Sistema Desativado"
        statusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
        if lockedTarget then 
            toggleLock() 
        end
    end
end)

-- Botão de Lock
lockButton.MouseButton1Click:Connect(function()
    if guiEnabled then toggleLock() end
end)

-- Tecla PC
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or not guiEnabled then return end
    if input.KeyCode == CONFIG.LockKey then
        toggleLock()
    end
end)

-- Configurar tecla
local waitingForKey = false
keyButton.MouseButton1Click:Connect(function()
    if waitingForKey then return end
    waitingForKey = true
    keyButton.Text = "Pressione..."
    keyButton.BackgroundColor3 = Color3.fromRGB(100, 100, 150)
    
    local keyConnection
    keyConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if input.UserInputType == Enum.UserInputType.Keyboard then
            CONFIG.LockKey = input.KeyCode
            keyButton.Text = input.KeyCode.Name
            keyButton.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
            waitingForKey = false
            keyConnection:Disconnect()
        end
    end)
end)

-- Sistema de arrastar botão de lock
local lockDragInput = nil
lockButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isDragging = true
        lockDragInput = input
        dragStart = input.Position
        startPos = lockButton.Position
    end
end)

lockButton.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        if lockDragInput == input then
            isDragging = false
            lockDragInput = nil
        end
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if isDragging and lockDragInput and input == lockDragInput then
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStart
            lockButton.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end
end)

-- Arrastar botão de menu
local menuDragging = false
local menuDragStart = nil
local menuStartPos = nil
local menuDragInput = nil

menuButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        menuDragging = true
        menuDragInput = input
        menuDragStart = input.Position
        menuStartPos = menuButton.Position
    end
end)

menuButton.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        if menuDragInput == input then
            menuDragging = false
            menuDragInput = nil
        end
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if menuDragging and menuDragInput and input == menuDragInput then
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - menuDragStart
            menuButton.Position = UDim2.new(
                menuStartPos.X.Scale, menuStartPos.X.Offset + delta.X,
                menuStartPos.Y.Scale, menuStartPos.Y.Offset + delta.Y
            )
        end
    end
end)

-- Slider de distância
local sliderDragging = false
sliderButton.MouseButton1Down:Connect(function()
    sliderDragging = true
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        sliderDragging = false
    end
end)

RunService.RenderStepped:Connect(function()
    if sliderDragging then
        local mouse = UserInputService:GetMouseLocation()
        local sliderBg = sliderButton.Parent
        local relativePos = mouse.X - sliderBg.AbsolutePosition.X
        local percentage = math.clamp(relativePos / sliderBg.AbsoluteSize.X, 0, 1)
        CONFIG.MaxDistance = math.floor(50 + (percentage * 450))
        sliderButton.Position = UDim2.new(percentage, -10, 0.5, -10)
        sliderBg.SliderFill.Size = UDim2.new(percentage, 0, 1, 0)
        mainMenu:FindFirstChild("TextLabel").Text = "Distância Máxima: " .. CONFIG.MaxDistance
    end
    updateIndicator(gui)
end)

-- Limpeza quando o jogador morre ou reseta
player.CharacterAdded:Connect(function()
    if lockedTarget then
        toggleLock()
    end
    -- Aguarda a câmera estar pronta
    task.wait(0.1)
    camera = workspace.CurrentCamera
end)
