if not game:IsLoaded() then game.Loaded:Wait() end

local players = game:GetService("Players")
local rs = game:GetService("RunService")
local uis = game:GetService("UserInputService")

local genv = getgenv()
if genv.WimplyUnload then
    pcall(genv.WimplyUnload)
end

local plr = players.LocalPlayer
local cam = workspace.CurrentCamera
local touch = uis.TouchEnabled and not uis.KeyboardEnabled

local Library, Options, Toggles
local conns = {}
local original = {}
local locked, lockedChar
local circle, line

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function notify(text)
    if Library then
        Library:Notify({Title = "Wimply", Description = text, Time = 3})
    end
end

local function lockNotify(text)
    if Toggles and Toggles.LockNotify.Value then
        notify(text)
    end
end

local function getChar(p)
    local char = p.Character
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return nil end
    return char, hum, root
end

local function isTeammate(p)
    if p.Team == nil or plr.Team == nil then return false end
    if p.Neutral or plr.Neutral then return false end
    return p.Team == plr.Team
end

local function cursor()
    if touch then
        return cam.ViewportSize / 2
    end
    return uis:GetMouseLocation()
end

local function setNoclip(on)
    if conns.noclip then
        conns.noclip:Disconnect()
        conns.noclip = nil
    end
    if on then
        conns.noclip = rs.Stepped:Connect(function()
            local char = plr.Character
            if not char then return end
            for _, v in pairs(char:GetDescendants()) do
                if v:IsA("BasePart") then
                    if original[v] == nil then
                        original[v] = v.CanCollide
                    end
                    v.CanCollide = false
                end
            end
        end)
    else
        for part, was in pairs(original) do
            if part.Parent then
                part.CanCollide = was
            end
        end
        table.clear(original)
    end
end

local function doctorsAccess()
    local kick = workspace:FindFirstChild("Map")
    for _, name in pairs({"DoctorsRoom", "Important", "NonDoctorsKick"}) do
        kick = kick and kick:FindFirstChild(name)
    end
    if kick then
        kick:Destroy()
        notify("Doctors room access is free")
    else
        notify("NonDoctorsKick not found")
    end
end

local function noWantedZones()
    local map = workspace:FindFirstChild("Map")
    local zones = map and map:FindFirstChild("WantedZones")
    if not zones then
        for _, v in pairs(workspace:GetDescendants()) do
            if v.Name:lower() == "wantedzones" then
                zones = v
                break
            end
        end
    end
    if not zones then
        notify("WantedZones not found")
        return
    end
    local n = 0
    for _, v in pairs(zones:GetChildren()) do
        if v.Name ~= "EscapeArea" then
            v:Destroy()
            n += 1
        end
    end
    notify("Removed " .. n .. " wanted zones")
end

local function aimPart(char)
    return char:FindFirstChild(Options.AimPart.Value)
        or char:FindFirstChild("Head")
        or char:FindFirstChild("HumanoidRootPart")
end

local function canSee(part, char)
    rayParams.FilterDescendantsInstances = {plr.Character, char, cam}
    local origin = cam.CFrame.Position
    return workspace:Raycast(origin, part.Position - origin, rayParams) == nil
end

local function nearest()
    local mouse = cursor()
    local limit = Toggles.UseFOV.Value and Options.FOVRadius.Value or math.huge
    local best, bestDist = nil, limit
    for _, p in pairs(players:GetPlayers()) do
        if p ~= plr and not (Toggles.TeamCheck.Value and isTeammate(p)) then
            local char = getChar(p)
            local part = char and aimPart(char)
            if part and (not Toggles.WallCheck.Value or canSee(part, char)) then
                local pos, onScreen = cam:WorldToViewportPoint(part.Position)
                if onScreen then
                    local d = (Vector2.new(pos.X, pos.Y) - mouse).Magnitude
                    if d < bestDist then
                        best, bestDist = p, d
                    end
                end
            end
        end
    end
    return best
end

local function unlock(msg)
    if locked and msg then
        lockNotify(msg)
    end
    locked = nil
    lockedChar = nil
end

local function lockOn()
    if not Toggles.Aimbot.Value then return end
    if locked and Toggles.PressToUnlock.Value then
        unlock("Unlocked")
        return
    end
    local p = nearest()
    if p then
        locked = p
        lockedChar = p.Character
        lockNotify("Locked onto " .. p.DisplayName)
    end
end

local function keyMatches(input)
    local bind = Options.AimKey.Value
    if not bind or bind == "" or bind == "None" then return false end
    if bind == "MB1" then return input.UserInputType == Enum.UserInputType.MouseButton1 end
    if bind == "MB2" then return input.UserInputType == Enum.UserInputType.MouseButton2 end
    if bind == "MB3" then return input.UserInputType == Enum.UserInputType.MouseButton3 end
    return input.KeyCode.Name == bind
end

local function aimAt(part)
    local predicted = part.Position + part.AssemblyLinearVelocity * Options.Prediction.Value
    local pos, onScreen = cam:WorldToViewportPoint(predicted)
    local smooth = math.max(Options.Smoothness.Value, 1)
    if onScreen and mousemoverel and not touch then
        local mouse = uis:GetMouseLocation()
        mousemoverel((pos.X - mouse.X) / smooth, (pos.Y - mouse.Y) / smooth)
    else
        cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, predicted), 1 / smooth)
    end
    return pos, onScreen
end

local function draw(class, props)
    local d = Drawing and Drawing.new(class) or {Remove = function() end}
    for k, v in pairs(props) do
        d[k] = v
    end
    return d
end

local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()
Options = Library.Options
Toggles = Library.Toggles

pcall(function()
    Library.Scheme.BackgroundColor = Color3.fromRGB(13, 13, 18)
    Library.Scheme.MainColor = Color3.fromRGB(20, 20, 28)
    Library.Scheme.AccentColor = Color3.fromRGB(140, 90, 255)
    Library.Scheme.OutlineColor = Color3.fromRGB(38, 36, 52)
    Library.Scheme.FontColor = Color3.fromRGB(235, 232, 245)
    Library:UpdateColorsUsingRegistry()
end)

local Window = Library:CreateWindow({
    Title = "Wimply",
    Footer = "wimply",
    Icon = "shield",
    NotifySide = "Right",
    ShowCustomCursor = false,
    Center = true,
    AutoShow = true,
    Resizable = true,
    CornerRadius = 6,
    MobileButtonsSide = "Left",
    Size = touch and UDim2.fromOffset(520, 300) or UDim2.fromOffset(600, 420),
})

local main = Window:AddTab("Main", "globe")
local aim = Window:AddTab("Aimbot", "crosshair")
local settings = Window:AddTab("Settings", "settings")

local misc = main:AddLeftGroupbox("Misc")
local lockBox = aim:AddLeftGroupbox("Aimlock")
local tuneBox = aim:AddRightGroupbox("Tuning")
local menu = settings:AddLeftGroupbox("Menu", "menu")

misc:AddToggle("Noclip", {
    Text = "Noclip",
    Default = false,
    Callback = setNoclip,
}):AddKeyPicker("NoclipKey", {
    Default = "N",
    Mode = "Toggle",
    Text = "Noclip",
    SyncToggleState = true,
})
misc:AddButton({Text = "No Wanted Zones", Func = noWantedZones})
misc:AddButton({Text = "Doctors Room Access Free", Func = doctorsAccess})

lockBox:AddToggle("Aimbot", {Text = "Enable Aimlock", Default = false})
lockBox:AddLabel("Lock Key"):AddKeyPicker("AimKey", {
    Default = "LeftControl",
    Mode = "Toggle",
    Text = "Lock Key",
    NoUI = true,
    SyncToggleState = false,
})
lockBox:AddButton({
    Text = "Lock / Unlock",
    Func = function()
        if locked then
            unlock("Unlocked")
        else
            lockOn()
        end
    end,
})
lockBox:AddToggle("PressToUnlock", {Text = "Press Again To Unlock", Default = false})
lockBox:AddToggle("LockNotify", {Text = "Lock Notifications", Default = true})
lockBox:AddDivider()
lockBox:AddToggle("TeamCheck", {Text = "Team Check", Default = true})
lockBox:AddToggle("WallCheck", {Text = "Wall Check (on lock)", Default = false})
lockBox:AddToggle("UseFOV", {Text = "Limit Lock To FOV", Default = true})

tuneBox:AddDropdown("AimPart", {
    Values = {"Head", "UpperTorso", "HumanoidRootPart", "LowerTorso"},
    Default = 1,
    Text = "Aim Part",
})
tuneBox:AddSlider("Smoothness", {Text = "Smoothness", Default = 3, Min = 1, Max = 20, Rounding = 1})
tuneBox:AddSlider("Prediction", {Text = "Prediction", Default = 0.103, Min = 0, Max = 0.3, Rounding = 3})
tuneBox:AddDivider()
tuneBox:AddToggle("ShowFOV", {Text = "Show FOV Circle", Default = true})
    :AddColorPicker("FOVColor", {Default = Color3.fromRGB(140, 90, 255)})
tuneBox:AddSlider("FOVRadius", {Text = "FOV Radius", Default = 250, Min = 20, Max = 800, Rounding = 0})
tuneBox:AddToggle("Snapline", {Text = "Snapline To Target", Default = true})

menu:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", {Default = "End", NoUI = true, Text = "Menu keybind"})
Library.ToggleKeybind = Options.MenuKeybind
menu:AddButton({
    Text = "Unload",
    Func = function()
        genv.WimplyUnload()
    end,
})

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({"MenuKeybind"})
ThemeManager:SetFolder("Wimply")
SaveManager:SetFolder("Wimply/Config")
SaveManager:BuildConfigSection(settings)
ThemeManager:ApplyToTab(settings)

circle = draw("Circle", {Thickness = 1.5, NumSides = 64, Filled = false, Transparency = 0.8, Visible = false})
line = draw("Line", {Thickness = 1.5, Transparency = 0.9, Visible = false})

conns.render = rs.RenderStepped:Connect(function()
    local mouse = cursor()

    circle.Visible = Toggles.Aimbot.Value and Toggles.ShowFOV.Value and Toggles.UseFOV.Value
    circle.Position = mouse
    circle.Radius = Options.FOVRadius.Value
    circle.Color = Options.FOVColor.Value
    line.Visible = false

    if not Toggles.Aimbot.Value and locked then
        unlock()
    end
    if not locked then return end

    local char = getChar(locked)
    if not char or locked.Character ~= lockedChar then
        unlock(locked.DisplayName .. " eliminated")
        return
    end

    local part = aimPart(char)
    if not part then return end

    local pos, onScreen = aimAt(part)
    if Toggles.Snapline.Value and onScreen then
        line.From = mouse
        line.To = Vector2.new(pos.X, pos.Y)
        line.Color = Options.FOVColor.Value
        line.Visible = true
    end
end)

conns.input = uis.InputBegan:Connect(function(input, gp)
    if gp then return end
    if keyMatches(input) then
        lockOn()
    end
end)

conns.leave = players.PlayerRemoving:Connect(function(p)
    if p == locked then
        unlock(p.DisplayName .. " left")
    end
end)

conns.camera = workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    cam = workspace.CurrentCamera
end)

genv.WimplyUnload = function()
    setNoclip(false)
    for _, c in pairs(conns) do
        c:Disconnect()
    end
    table.clear(conns)
    pcall(function() circle:Remove() end)
    pcall(function() line:Remove() end)
    locked = nil
    lockedChar = nil
    Library:Unload()
    genv.WimplyUnload = nil
end

notify(touch and "Loaded. Use the Lock / Unlock button." or "Loaded. Press Left Ctrl to lock.")
