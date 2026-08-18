-- San Diego Auto Farm - ИСПРАВЛЕННАЯ ВЕРСИЯ
-- Полностью переработанная логика с учётом всех требований
-- Для Delta Executor (Roblox)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local farming = false
local farmThread = nil

-- ===== НАСТРОЙКИ =====
local Settings = {
    FlySpeed = 100,
    HeightOffset = 5,
    BuyAmount = 5,
    CycleDelay = 0.5,
    BuyRemote = "BuyRing",
    SellRemote = "SellRing",
    LaunderRemote = "LaunderMoney",
    Positions = {
        Shop = Vector3.new(0, 0, 0),
        Buyer = Vector3.new(0, 0, 0),
        Laundry = Vector3.new(0, 0, 0)
    }
}
-- =====================

local function getCharacter()
    local char = LocalPlayer.Character
    if not char then return nil, nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    return char, hrp
end

local function getGroundY(x, z)
    local rayOrigin = Vector3.new(x, 500, z)
    local rayDirection = Vector3.new(0, -1000, 0)
    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
    raycastParams.FilterDescendantsInstances = {LocalPlayer.Character}
    local result = Workspace:Raycast(rayOrigin, rayDirection, raycastParams)
    if result then
        return result.Position.Y
    else
        return 100
    end
end

local function flyTo(targetPos)
    local _, hrp = getCharacter()
    if not hrp then return false end
    local targetY = getGroundY(targetPos.X, targetPos.Z) + Settings.HeightOffset
    local target = Vector3.new(targetPos.X, targetY, targetPos.Z)
    local startPos = hrp.Position
    local distance = (target - startPos).Magnitude
    if distance < 1 then
        hrp.CFrame = CFrame.new(target)
        return true
    end
    local totalTime = distance / Settings.FlySpeed
    local elapsed = 0
    local lastGroundCheck = 0
    while elapsed < totalTime and farming do
        local dt = RunService.Heartbeat:Wait()
        elapsed += dt
        local alpha = math.min(elapsed / totalTime, 1)
        local newPos = startPos:Lerp(target, alpha)
        lastGroundCheck += dt
        if lastGroundCheck >= 0.2 then
            local groundY = getGroundY(newPos.X, newPos.Z)
            newPos = Vector3.new(newPos.X, groundY + Settings.HeightOffset, newPos.Z)
            lastGroundCheck = 0
        end
        hrp.CFrame = CFrame.new(newPos)
    end
    return true
end

local function fireRemote(remoteName, args)
    local remote = nil
    local repStorage = game:GetService("ReplicatedStorage")
    remote = repStorage:FindFirstChild(remoteName)
    if not remote then
        remote = Workspace:FindFirstChild(remoteName)
    end
    if not remote then
        local repFirst = game:GetService("ReplicatedFirst")
        remote = repFirst:FindFirstChild(remoteName)
    end
    if remote then
        if args then
            remote:FireServer(args)
        else
            remote:FireServer()
        end
        return true
    end
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj.Name == remoteName and (obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction")) then
            if args then
                obj:FireServer(args)
            else
                obj:FireServer()
            end
            return true
        end
    end
    return false
end

local function waitForCharacter()
    while farming and not getCharacter() do
        task.wait(0.5)
    end
end

local function farmLoop()
    while farming do
        waitForCharacter()
        if not farming then break end
        local success, err = pcall(function()
            if Settings.Positions.Shop == Vector3.new(0,0,0) or Settings.Positions.Buyer == Vector3.new(0,0,0) then
                warn("[AutoFarm] Координаты не заданы! Используйте /setpos shop и /setpos buyer")
                task.wait(2)
                return
            end
            print("[AutoFarm] Летим на черный рынок...")
            flyTo(Settings.Positions.Shop)
            task.wait(0.3)
            print("[AutoFarm] Покупаем 5 колец...")
            fireRemote(Settings.BuyRemote, Settings.BuyAmount)
            task.wait(0.5)
            print("[AutoFarm] Летим к скупщику...")
            flyTo(Settings.Positions.Buyer)
            task.wait(0.3)
            print("[AutoFarm] Продаём кольца...")
            fireRemote(Settings.SellRemote, nil)
            task.wait(0.5)
            if Settings.Positions.Laundry ~= Vector3.new(0,0,0) then
                print("[AutoFarm] Летим на отмыв...")
                flyTo(Settings.Positions.Laundry)
                task.wait(0.3)
                print("[AutoFarm] Отмываем деньги...")
                fireRemote(Settings.LaunderRemote, nil)
                task.wait(0.5)
            end
        end)
        if not success then
            warn("[AutoFarm] Ошибка в цикле:", err)
            task.wait(2)
        end
        task.wait(Settings.CycleDelay)
    end
end

LocalPlayer.Chatted:Connect(function(msg)
    local lower = msg:lower()
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if lower == "/setpos shop" then
        Settings.Positions.Shop = hrp.Position
        print("[AutoFarm] Позиция магазина сохранена:", hrp.Position)
    elseif lower == "/setpos buyer" then
        Settings.Positions.Buyer = hrp.Position
        print("[AutoFarm] Позиция скупщика сохранена:", hrp.Position)
    elseif lower == "/setpos laundry" then
        Settings.Positions.Laundry = hrp.Position
        print("[AutoFarm] Позиция отмыва сохранена:", hrp.Position)
    end
end)

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SanDiegoFarmUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 180, 0, 80)
mainFrame.Position = UDim2.new(0, 20, 0, 20)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui

local titleBar = Instance.new("TextButton")
titleBar.Size = UDim2.new(1, 0, 0, 22)
titleBar.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
titleBar.BorderSizePixel = 0
titleBar.Text = "San Diego Farm"
titleBar.TextColor3 = Color3.fromRGB(255, 255, 255)
titleBar.Font = Enum.Font.GothamBold
titleBar.TextSize = 12
titleBar.Parent = mainFrame

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(1, -20, 0, 32)
toggleBtn.Position = UDim2.new(0, 10, 0, 32)
toggleBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
toggleBtn.BorderSizePixel = 0
toggleBtn.Text = "Авто-фарм: ВЫКЛ"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 12
toggleBtn.Parent = mainFrame

local collapsed = false
titleBar.Activated:Connect(function()
    collapsed = not collapsed
    mainFrame.Size = collapsed and UDim2.new(0, 180, 0, 22) or UDim2.new(0, 180, 0, 80)
    toggleBtn.Visible = not collapsed
end)

toggleBtn.Activated:Connect(function()
    farming = not farming
    if farming then
        toggleBtn.Text = "Авто-фарм: ВКЛ"
        toggleBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
        farmThread = task.spawn(farmLoop)
    else
        toggleBtn.Text = "Авто-фарм: ВЫКЛ"
        toggleBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
        if farmThread then
            task.cancel(farmThread)
            farmThread = nil
        end
    end
end)

print("[AutoFarm] Скрипт загружен успешно!")
print("[AutoFarm] Команды: /setpos shop, /setpos buyer, /setpos laundry")
print("[AutoFarm] Настройте координаты и включите тумблер!")
