--[[

 ____             _    __        __             
|  _ \  __ _ _ __(_) __\ \      / /_ _ _ __ ___ 
| | | |/ _` | '__| |/ _ \ \ /\ / / _` | '__/ _ \
| |_| | (_| | |  | | (_) \ V  V / (_| | | |  __/
|____/ \__,_|_|  |_|\___/ \_/\_/ \__,_|_|  \___|

— Good for stealing
— INSTANT GRAB WORKING 25/03/2026

--]]


-- SERVICES
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

-- SETTINGS
local CROSSHAIR_SIZE = 25      -- Total width/height
local LINE_THICKNESS = 2       -- How thick the crosshair bars are
local RAINBOW_SPEED = 0.9      -- Speed of color cycle (lower is slower)
local TOP_PRIORITY = 999999    -- Keeps it above other GUIs

-- UI SETUP
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ScreenGui Container
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "StaticRainbowCrosshair"
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = TOP_PRIORITY
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- The Static Base (No rotation logic here)
local crosshairBase = Instance.new("Frame")
crosshairBase.Size = UDim2.new(0, CROSSHAIR_SIZE, 0, CROSSHAIR_SIZE)
crosshairBase.BackgroundTransparency = 1
crosshairBase.AnchorPoint = Vector2.new(0.5, 0.5)
crosshairBase.Parent = screenGui

local function createLine(size, position)
	local line = Instance.new("Frame")
	line.Size = size
	line.Position = position
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.BorderSizePixel = 0
	line.Parent = crosshairBase
	return line
end

-- Create the cross shape
local vLine = createLine(UDim2.new(0, LINE_THICKNESS, 1, 0), UDim2.new(0.5, 0, 0.5, 0))
local hLine = createLine(UDim2.new(1, 0, 0, LINE_THICKNESS), UDim2.new(0.5, 0, 0.5, 0))

-- Hide the default mouse
UserInputService.MouseIconEnabled = false

-- UPDATER
RunService.RenderStepped:Connect(function()
	-- 1. Position Update
	local mouseLocation = UserInputService:GetMouseLocation()
	crosshairBase.Position = UDim2.new(0, mouseLocation.X, 0, mouseLocation.Y)
	
	-- 2. Rainbow Color Logic
	local hue = (tick() * RAINBOW_SPEED) % 1
	local color = Color3.fromHSV(hue, 0.8, 1)
	
	vLine.BackgroundColor3 = color
	hLine.BackgroundColor3 = color
end)

-- Cleanup on script removal
script.Destroying:Connect(function()
	UserInputService.MouseIconEnabled = true
end)

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local root = character:WaitForChild("HumanoidRootPart")

local States = { Freeze = false, PerfMode = true, AutoSteal = false }

-- ===== PERFORMANCE MODE =====
local originalTextureQuality = nil
local animAddedConn = nil

local function killAnimator(animator)
    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
        track:Stop(0)
    end
    animator.AnimationPlayed:Connect(function(track)
        if States.PerfMode then
            track:Stop(0)
        end
    end)
end

local function stopAllAnimations()
    for _, player in ipairs(Players:GetPlayers()) do
        local char = player.Character
        if not char then continue end
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if not humanoid then continue end
        local animator = humanoid:FindFirstChildOfClass("Animator")
        if animator then killAnimator(animator) end
    end
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Animator") then
            killAnimator(obj)
        end
    end
end

local function startAnimSuppressor()
    if animAddedConn then return end
    animAddedConn = Workspace.DescendantAdded:Connect(function(obj)
        if States.PerfMode and obj:IsA("Animator") then
            task.defer(function()
                if obj and obj.Parent then
                    killAnimator(obj)
                end
            end)
        end
    end)
    Players.PlayerAdded:Connect(function(player)
        player.CharacterAdded:Connect(function(char)
            if not States.PerfMode then return end
            local humanoid = char:WaitForChild("Humanoid", 5)
            if not humanoid then return end
            local animator = humanoid:FindFirstChildOfClass("Animator")
                or humanoid:WaitForChild("Animator", 3)
            if animator then killAnimator(animator) end
        end)
    end)
end

local function stopAnimSuppressor()
    if animAddedConn then
        animAddedConn:Disconnect()
        animAddedConn = nil
    end
end

local function setTextureQuality(low)
    if low then
        originalTextureQuality = settings().Rendering.QualityLevel
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    else
        if originalTextureQuality then
            settings().Rendering.QualityLevel = originalTextureQuality
        end
    end
end

local forceIdle

local function applyPerfMode(on)
    if on then
        stopAllAnimations()
        startAnimSuppressor()
        setTextureQuality(true)
    else
        stopAnimSuppressor()
        setTextureQuality(false)
        task.wait(0.1)
        forceIdle(character)
    end
end

-- ===== CHARACTER TRACKING =====
LocalPlayer.CharacterAdded:Connect(function(char)
    character = char
    root = char:WaitForChild("HumanoidRootPart")
    activePrompts = {}
    task.wait(0.5)
    if States.Freeze then
        for _, part in pairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.Anchored = true end
        end
    end
end)

-- ===== IDLE ANIM LOCK =====
local IDLE_ANIM_ID = "rbxassetid://507766388"

local function getAnimator(char)
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid then return nil end
    return humanoid:FindFirstChildOfClass("Animator")
end

forceIdle = function(char)
    if States.PerfMode then return end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    local animator = getAnimator(char)
    if not humanoid or not animator then return end
    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do track:Stop(0) end
    local idleAnim = Instance.new("Animation")
    idleAnim.AnimationId = IDLE_ANIM_ID
    local track = animator:LoadAnimation(idleAnim)
    track.Priority = Enum.AnimationPriority.Action4
    track.Looped = true
    track:Play(0)
end

task.spawn(function() task.wait(0.5) forceIdle(character) end)

task.spawn(function()
    while task.wait(0.5) do
        if States.PerfMode then continue end
        if character and character.Parent then
            local animator = getAnimator(character)
            if animator then
                local hasIdle = false
                for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                    if track.Animation.AnimationId == IDLE_ANIM_ID then hasIdle = true break end
                end
                if not hasIdle then forceIdle(character) end
            end
        end
    end
end)

-- ===== PROMPT SYSTEM =====
local trackedPrompts = {}
local activePrompts = {}
local AUTO_STEAL_DISTANCE = 5   -- studs to trigger auto steal
local MAX_DISTANCE = 15         -- studs for normal grab loop

local function isStealPrompt(prompt)
    local action = string.lower(prompt.ActionText)
    local obj = string.lower(prompt.ObjectText)
    return string.find(action, "steal") or string.find(obj, "steal")
end

local function getPromptDistance(prompt)
    local parent = prompt.Parent
    if not parent then return math.huge end
    local part = parent:IsA("BasePart") and parent or parent:FindFirstChildWhichIsA("BasePart")
    if not part then return math.huge end
    if not root or not root.Parent then return math.huge end
    return (part.Position - root.Position).Magnitude
end

local function isClose(prompt)
    return getPromptDistance(prompt) <= MAX_DISTANCE
end

local function apply(prompt)
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 20
    prompt.RequiresLineOfSight = false
    prompt.Enabled = true
end

local function hookPrompt(prompt)
    if not prompt:IsA("ProximityPrompt") then return end
    prompt:GetPropertyChangedSignal("Enabled"):Connect(function()
        if isStealPrompt(prompt) and not prompt.Enabled then
            task.wait(0.05)
            if prompt and prompt.Parent then
                apply(prompt)
                activePrompts[prompt] = nil
            end
        end
    end)
    trackedPrompts[prompt] = true
end

for _, obj in ipairs(Workspace:GetDescendants()) do hookPrompt(obj) end
Workspace.DescendantAdded:Connect(hookPrompt)

-- ===== MAIN PROMPT LOOP =====
task.spawn(function()
    while task.wait(0.01) do
        -- Build list of nearby steal prompts for auto steal
        local nearestPrompt = nil
        local nearestDist = math.huge

        for prompt in pairs(trackedPrompts) do
            if prompt and prompt.Parent then
                if isStealPrompt(prompt) then
                    apply(prompt)

                    local dist = getPromptDistance(prompt)

                    -- Auto Steal: find the single nearest prompt within 5 studs
                    if States.AutoSteal and dist <= AUTO_STEAL_DISTANCE then
                        if dist < nearestDist then
                            nearestDist = dist
                            nearestPrompt = prompt
                        end
                    end

                    -- Normal grab loop (only when AutoSteal is OFF or prompt is not the nearest)
                    if not States.AutoSteal then
                        if dist <= MAX_DISTANCE then
                            if not activePrompts[prompt] then
                                activePrompts[prompt] = true
                                prompt:InputHoldBegin()
                                task.delay(0.05, function()
                                    if prompt and prompt.Parent then
                                        prompt:InputHoldEnd()
                                        activePrompts[prompt] = nil
                                    end
                                end)
                            end
                        else
                            activePrompts[prompt] = nil
                        end
                    end
                end
            else
                trackedPrompts[prompt] = nil
                activePrompts[prompt] = nil
            end
        end

        -- Fire only the nearest steal prompt when Auto Steal is on
        if States.AutoSteal and nearestPrompt then
            -- Clear any prompts that are no longer the nearest
            for prompt in pairs(activePrompts) do
                if prompt ~= nearestPrompt then
                    activePrompts[prompt] = nil
                end
            end
            if not activePrompts[nearestPrompt] then
                activePrompts[nearestPrompt] = true
                nearestPrompt:InputHoldBegin()
                task.delay(0.05, function()
                    if nearestPrompt and nearestPrompt.Parent then
                        nearestPrompt:InputHoldEnd()
                        activePrompts[nearestPrompt] = nil
                    end
                end)
            end
        elseif States.AutoSteal then
            -- Nothing in range, clear all
            for prompt in pairs(activePrompts) do
                activePrompts[prompt] = nil
            end
        end
    end
end)

-- ===== FREEZE LOGIC =====
local function applyFreeze(state)
    if not LocalPlayer.Character then return end
    for _, part in pairs(LocalPlayer.Character:GetDescendants()) do
        if part:IsA("BasePart") then part.Anchored = state end
    end
end

-- ===== UI =====
local AccentColor  = Color3.fromRGB(99, 102, 241)
local AccentGreen  = Color3.fromRGB(52, 211, 153)
local AccentOrange = Color3.fromRGB(251, 146, 60)
local BgDeep    = Color3.fromRGB(8, 8, 12)
local BgCard    = Color3.fromRGB(14, 14, 20)
local BgSurface = Color3.fromRGB(20, 20, 30)
local TextPri   = Color3.fromRGB(240, 240, 255)
local TextSec   = Color3.fromRGB(110, 110, 140)
local BorderCol = Color3.fromRGB(35, 35, 50)

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "InstantPickupGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = PlayerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 260, 0, 0)
frame.Position = UDim2.new(0.5, -130, 0.5, -80)
frame.BackgroundColor3 = BgDeep
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.ClipsDescendants = true
frame.Parent = screenGui

Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 14)

local frameStroke = Instance.new("UIStroke", frame)
frameStroke.Color = BorderCol
frameStroke.Thickness = 1

local accentBar = Instance.new("Frame", frame)
accentBar.Size = UDim2.new(1, 0, 0, 2)
accentBar.BackgroundColor3 = AccentColor
accentBar.BorderSizePixel = 0
accentBar.ZIndex = 5

local header = Instance.new("Frame", frame)
header.Size = UDim2.new(1, 0, 0, 52)
header.Position = UDim2.new(0, 0, 0, 2)
header.BackgroundTransparency = 1

local dot = Instance.new("Frame", header)
dot.Size = UDim2.new(0, 8, 0, 8)
dot.Position = UDim2.new(0, 16, 0.5, -4)
dot.BackgroundColor3 = AccentColor
dot.BorderSizePixel = 0
Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

local titleLabel = Instance.new("TextLabel", header)
titleLabel.Size = UDim2.new(1, -80, 1, 0)
titleLabel.Position = UDim2.new(0, 32, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Text = "@yeaimdario TIKTOK!!"
titleLabel.TextSize = 13
titleLabel.TextColor3 = TextPri
titleLabel.TextXAlignment = Enum.TextXAlignment.Left

local versionLabel = Instance.new("TextLabel", header)
versionLabel.Size = UDim2.new(0, 40, 0, 20)
versionLabel.Position = UDim2.new(1, -56, 0.5, -10)
versionLabel.BackgroundTransparency = 1
versionLabel.Font = Enum.Font.Gotham
versionLabel.Text = "v64.1"
versionLabel.TextSize = 10
versionLabel.TextColor3 = TextSec
versionLabel.TextXAlignment = Enum.TextXAlignment.Right

local divider = Instance.new("Frame", frame)
divider.Size = UDim2.new(1, -32, 0, 1)
divider.Position = UDim2.new(0, 16, 0, 54)
divider.BackgroundColor3 = BorderCol
divider.BorderSizePixel = 0

local content = Instance.new("Frame", frame)
content.Size = UDim2.new(1, 0, 0, 0)
content.Position = UDim2.new(0, 0, 0, 63)
content.BackgroundTransparency = 1
content.AutomaticSize = Enum.AutomaticSize.Y

local contentLayout = Instance.new("UIListLayout", content)
contentLayout.Padding = UDim.new(0, 6)
contentLayout.SortOrder = Enum.SortOrder.LayoutOrder

local contentPad = Instance.new("UIPadding", content)
contentPad.PaddingLeft = UDim.new(0, 14)
contentPad.PaddingRight = UDim.new(0, 14)
contentPad.PaddingBottom = UDim.new(0, 14)

-- ===== TOGGLE FACTORY =====
local toggleRefs = {}

local function makeToggle(labelText, descText, stateKey, keyHint, layoutOrder, accentOverride, onToggle)
    local usedAccent = accentOverride or AccentColor

    local card = Instance.new("Frame", content)
    card.Size = UDim2.new(1, 0, 0, 58)
    card.BackgroundColor3 = BgCard
    card.BorderSizePixel = 0
    card.LayoutOrder = layoutOrder
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

    local cardStroke = Instance.new("UIStroke", card)
    cardStroke.Color = BorderCol
    cardStroke.Thickness = 1

    local leftAccent = Instance.new("Frame", card)
    leftAccent.Size = UDim2.new(0, 2, 0.6, 0)
    leftAccent.Position = UDim2.new(0, 0, 0.2, 0)
    leftAccent.BackgroundColor3 = usedAccent
    leftAccent.BorderSizePixel = 0
    leftAccent.BackgroundTransparency = 1
    Instance.new("UICorner", leftAccent).CornerRadius = UDim.new(0, 2)

    local nameLabel = Instance.new("TextLabel", card)
    nameLabel.Size = UDim2.new(1, -72, 0, 20)
    nameLabel.Position = UDim2.new(0, 14, 0, 10)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.Text = labelText
    nameLabel.TextSize = 12
    nameLabel.TextColor3 = TextPri
    nameLabel.TextXAlignment = Enum.TextXAlignment.Left

    local descLabel = Instance.new("TextLabel", card)
    descLabel.Size = UDim2.new(1, -72, 0, 16)
    descLabel.Position = UDim2.new(0, 14, 0, 32)
    descLabel.BackgroundTransparency = 1
    descLabel.Font = Enum.Font.Gotham
    descLabel.Text = descText .. " · " .. keyHint
    descLabel.TextSize = 10
    descLabel.TextColor3 = TextSec
    descLabel.TextXAlignment = Enum.TextXAlignment.Left

    local pill = Instance.new("Frame", card)
    pill.Size = UDim2.new(0, 40, 0, 22)
    pill.Position = UDim2.new(1, -54, 0.5, -11)
    pill.BackgroundColor3 = BgSurface
    pill.BorderSizePixel = 0
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
    local pillStroke = Instance.new("UIStroke", pill)
    pillStroke.Color = BorderCol
    pillStroke.Thickness = 1

    local knob = Instance.new("Frame", pill)
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new(0, 3, 0.5, -8)
    knob.BackgroundColor3 = TextSec
    knob.BorderSizePixel = 0
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local btn = Instance.new("TextButton", card)
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.ZIndex = 10

    local function setVisual(active)
        TweenService:Create(pill, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
            BackgroundColor3 = active and usedAccent or BgSurface
        }):Play()
        TweenService:Create(pillStroke, TweenInfo.new(0.25), {
            Color = active and usedAccent or BorderCol
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = active and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8),
            BackgroundColor3 = active and Color3.fromRGB(255,255,255) or TextSec
        }):Play()
        TweenService:Create(cardStroke, TweenInfo.new(0.25), {
            Color = active and usedAccent or BorderCol,
            Transparency = active and 0.5 or 0
        }):Play()
        TweenService:Create(leftAccent, TweenInfo.new(0.25), {
            BackgroundTransparency = active and 0 or 1
        }):Play()
        TweenService:Create(card, TweenInfo.new(0.25), {
            BackgroundColor3 = active and Color3.fromRGB(18,18,28) or BgCard
        }):Play()
    end

    local function doToggle()
        States[stateKey] = not States[stateKey]
        setVisual(States[stateKey])
        if onToggle then onToggle(States[stateKey]) end
    end

    btn.MouseButton1Click:Connect(doToggle)
    toggleRefs[stateKey] = { setVisual = setVisual, doToggle = doToggle }
    return card, function() setVisual(States[stateKey]) end
end

-- ===== CREATE TOGGLES =====
local _, initFreeze = makeToggle("Freeze Character", "Freeze your char in place", "Freeze", "F", 1, AccentColor, function(on)
    applyFreeze(on)
end)

local _, initPerf = makeToggle("Performance Mode", "Kill anims + low textures", "PerfMode", "P", 2, AccentColor, function(on)
    applyPerfMode(on)
end)

local _, initAutoSteal = makeToggle("doesnt work", "fixing soon", "AutoSteal", "Insert", 3, AccentColor, function(on)
end)

-- ===== KEYBINDS =====
UIS.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Enum.KeyCode.F then
        if toggleRefs["Freeze"] then toggleRefs["Freeze"].doToggle() end
    elseif input.KeyCode == Enum.KeyCode.P then
        if toggleRefs["PerfMode"] then toggleRefs["PerfMode"].doToggle() end
    elseif input.KeyCode == Enum.KeyCode.G then
        if toggleRefs["AutoSteal"] then toggleRefs["AutoSteal"].doToggle() end
    end
end)

-- ===== OPEN ANIMATION + APPLY DEFAULTS =====
task.spawn(function()
    task.wait(0.1)
    initFreeze()
    initPerf()
    initAutoSteal()
    local targetH = 63 + content.AbsoluteSize.Y + 14
    if targetH < 140 then targetH = 220 end
    TweenService:Create(frame, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 260, 0, targetH)
    }):Play()
    applyPerfMode(true)
end)
