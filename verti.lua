local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

if playerGui:FindFirstChild("WeristHubUI") then
	playerGui.WeristHubUI:Destroy()
end

local isDestroyed, isMinimized = false, false
local state = {FrontJump = false, Fly = false, Noclip = false, AutoFarm = false}
local cfg = {JumpSpeed = 55, FlySpeed = 60, FarmHeight = 50}
local binds = {
	FrontJump = Enum.KeyCode.H,
	Fly = Enum.KeyCode.F,
	Noclip = Enum.KeyCode.N,
	AutoFarm = Enum.KeyCode.G,
	Minimize = Enum.KeyCode.Quote
}
local listeningFor, lastJumpTime = nil, 0
local fjVel, flyVel, flyGyro, farmPart, currentEffect, currentAnimTrack

local C = {
	Bg = Color3.fromRGB(16, 16, 18),
	Side = Color3.fromRGB(13, 13, 15),
	Card = Color3.fromRGB(22, 22, 26),
	Border = Color3.fromRGB(60, 60, 68),
	Active = Color3.fromRGB(160, 160, 175),
	Text = Color3.fromRGB(238, 238, 242),
	Dim = Color3.fromRGB(145, 145, 155),
	Off = Color3.fromRGB(48, 48, 55),
	On = Color3.fromRGB(238, 238, 242)
}

local function tw(o, t, p, styleEnum)
	TweenService:Create(o, TweenInfo.new(t, styleEnum or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), p):Play()
end

local function style(inst, r, sc)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = inst
	if sc then
		local s = Instance.new("UIStroke")
		s.Thickness = 1
		s.Color = sc
		s.Parent = inst
		return s
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "WeristHubUI"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local modalBtn = Instance.new("TextButton")
modalBtn.Size = UDim2.new(0, 0, 0, 0)
modalBtn.BackgroundTransparency = 1
modalBtn.Text = ""
modalBtn.Modal = true
modalBtn.Visible = true
modalBtn.Parent = gui

local FULL_SIZE = UDim2.new(0, 480, 0, 315)
local MIN_SIZE = UDim2.new(0, 480, 0, 34)

-- Main Frame starts at 0 width in the center for the two-sided stretch animation
local main = Instance.new("Frame")
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.new(0.5, 0, 0.5, 0)
main.Size = UDim2.new(0, 0, 0, 4)
main.BackgroundColor3 = C.Bg
main.BackgroundTransparency = 0.12
main.ClipsDescendants = true
main.Active = true
main.Parent = gui
style(main, 12, C.Border)

-- Unlock cursor immediately on launch
UIS.MouseIconEnabled = true
UIS.MouseBehavior = Enum.MouseBehavior.Default

-- Two-sided horizontal stretch + vertical expand animation
task.spawn(function()
	tw(main, 0.35, {Size = UDim2.new(0, 480, 0, 4)}, Enum.EasingStyle.Quart)
	task.wait(0.32)
	if not isDestroyed then
		tw(main, 0.38, {Size = FULL_SIZE}, Enum.EasingStyle.Back)
	end
end)

-- Animated Plexus Background
local bgCanvas = Instance.new("Frame")
bgCanvas.Size = UDim2.new(1, 0, 1, 0)
bgCanvas.BackgroundTransparency = 1
bgCanvas.ZIndex = 1
bgCanvas.Parent = main

local nodes, lines = {}, {}
for i = 1, 14 do
	local d = Instance.new("Frame")
	d.Size = UDim2.new(0, 3, 0, 3)
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	d.BackgroundColor3 = C.Dim
	d.BackgroundTransparency = 0.5
	d.BorderSizePixel = 0
	d.ZIndex = 1
	d.Parent = bgCanvas
	style(d, 4)
	nodes[i] = {
		x = math.random(15, 465),
		y = math.random(15, 300),
		vx = (math.random() - 0.5) * 35,
		vy = (math.random() - 0.5) * 35,
		dot = d
	}
end

-- TopBar
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 34)
topBar.BackgroundColor3 = C.Side
topBar.BackgroundTransparency = 0.25
topBar.BorderSizePixel = 0
topBar.Active = true
topBar.ZIndex = 4
topBar.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 1, 0)
title.Position = UDim2.new(0, 14, 0, 0)
title.BackgroundTransparency = 1
title.Text = "WERIST HUB  •  @" .. player.Name
title.TextColor3 = C.Text
title.TextSize = 12
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 5
title.Parent = topBar

local function makeTopBtn(txt, xOff, col)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 22, 0, 22)
	b.Position = UDim2.new(1, xOff, 0.5, -11)
	b.BackgroundColor3 = C.Card
	b.Text = txt
	b.TextColor3 = C.Text
	b.TextSize = 12
	b.Font = Enum.Font.GothamBold
	b.AutoButtonColor = false
	b.ZIndex = 5
	b.Parent = topBar
	style(b, 11, C.Border)
	b.MouseEnter:Connect(function() tw(b, 0.15, {BackgroundColor3 = col}) end)
	b.MouseLeave:Connect(function() tw(b, 0.15, {BackgroundColor3 = C.Card}) end)
	return b
end

local minBtn = makeTopBtn("-", -52, Color3.fromRGB(60, 60, 70))
local closeBtn = makeTopBtn("X", -26, Color3.fromRGB(185, 45, 55))

-- Body & Sidebar
local body = Instance.new("Frame")
body.Size = UDim2.new(1, 0, 1, -34)
body.Position = UDim2.new(0, 0, 0, 34)
body.BackgroundTransparency = 1
body.ZIndex = 3
body.Parent = main

local side = Instance.new("Frame")
side.Size = UDim2.new(0, 130, 1, 0)
side.BackgroundColor3 = C.Side
side.BackgroundTransparency = 0.35
side.BorderSizePixel = 0
side.ZIndex = 3
side.Parent = body

local pages = Instance.new("Frame")
pages.Size = UDim2.new(1, -130, 1, 0)
pages.Position = UDim2.new(0, 130, 0, 0)
pages.BackgroundTransparency = 1
pages.ZIndex = 3
pages.Parent = body

local function makePage(vis)
	local p = Instance.new("ScrollingFrame")
	p.Size = UDim2.new(1, 0, 1, 0)
	p.BackgroundTransparency = 1
	p.BorderSizePixel = 0
	p.ScrollBarThickness = 2
	p.ScrollBarImageColor3 = C.Border
	p.CanvasSize = UDim2.new(0, 0, 0, 320)
	p.Visible = vis
	p.ZIndex = 3
	p.Parent = pages
	return p
end

local pageMain = makePage(true)
local pageChanger = makePage(false)
local pageFarm = makePage(false)
local pageSettings = makePage(false)

local tabs = {}
local function addTab(name, y, page)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -16, 0, 30)
	b.Position = UDim2.new(0, 8, 0, y)
	b.BackgroundColor3 = C.Card
	b.BackgroundTransparency = 0.55
	b.Text = name
	b.TextColor3 = C.Dim
	b.TextSize = 12
	b.Font = Enum.Font.GothamMedium
	b.AutoButtonColor = false
	b.ZIndex = 4
	b.Parent = side
	local st = style(b, 8, C.Border)
	tabs[b] = {page = page, stroke = st}
	b.MouseButton1Click:Connect(function()
		for btn, d in pairs(tabs) do
			d.page.Visible = false
			tw(btn, 0.15, {TextColor3 = C.Dim, BackgroundTransparency = 0.55})
			d.stroke.Color = C.Border
		end
		page.Visible = true
		tw(b, 0.15, {TextColor3 = C.Text, BackgroundTransparency = 0.15})
		st.Color = C.Active
	end)
	return b
end

local t1 = addTab("Main", 10, pageMain)
addTab("Changer", 46, pageChanger)
addTab("AutoFarm", 82, pageFarm)
addTab("Settings", 118, pageSettings)
t1.TextColor3 = C.Text
t1.BackgroundTransparency = 0.15
tabs[t1].stroke.Color = C.Active

-- Profile Card
local prof = Instance.new("Frame")
prof.Size = UDim2.new(1, -16, 0, 48)
prof.Position = UDim2.new(0, 8, 1, -56)
prof.BackgroundColor3 = C.Card
prof.BackgroundTransparency = 0.35
prof.ZIndex = 4
prof.Parent = side
style(prof, 8, C.Border)

local avatar = Instance.new("ImageLabel")
avatar.Size = UDim2.new(0, 32, 0, 32)
avatar.Position = UDim2.new(0, 8, 0.5, -16)
avatar.BackgroundColor3 = C.Side
avatar.ZIndex = 5
avatar.Parent = prof
style(avatar, 16, C.Active)

task.spawn(function()
	local ok, img = pcall(function()
		return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
	end)
	if ok and img then avatar.Image = img end
end)

local dName = Instance.new("TextLabel")
dName.Size = UDim2.new(1, -46, 0, 15)
dName.Position = UDim2.new(0, 44, 0, 9)
dName.BackgroundTransparency = 1
dName.Text = player.DisplayName
dName.TextColor3 = C.Text
dName.TextSize = 11
dName.Font = Enum.Font.GothamBold
dName.TextXAlignment = Enum.TextXAlignment.Left
dName.TextTruncate = Enum.TextTruncate.AtEnd
dName.ZIndex = 5
dName.Parent = prof

local uName = Instance.new("TextLabel")
uName.Size = UDim2.new(1, -46, 0, 14)
uName.Position = UDim2.new(0, 44, 0, 24)
uName.BackgroundTransparency = 1
uName.Text = "@" .. player.Name
uName.TextColor3 = C.Dim
uName.TextSize = 10
uName.Font = Enum.Font.Gotham
uName.TextXAlignment = Enum.TextXAlignment.Left
uName.TextTruncate = Enum.TextTruncate.AtEnd
uName.ZIndex = 5
uName.Parent = prof

-- Builders
local function makeCard(parent, y, h)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -20, 0, h)
	f.Position = UDim2.new(0, 10, 0, y)
	f.BackgroundColor3 = C.Card
	f.BackgroundTransparency = 0.45
	f.ZIndex = 4
	f.Parent = parent
	style(f, 8, C.Border)
	return f
end

local toggleCallbacks = {}
local function addToggle(parent, label, key, y, onToggle)
	local card = makeCard(parent, y, 38)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.65, 0, 1, 0)
	lbl.Position = UDim2.new(0, 12, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = label
	lbl.TextColor3 = C.Text
	lbl.TextSize = 12
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.ZIndex = 5
	lbl.Parent = card

	local sw = Instance.new("TextButton")
	sw.Size = UDim2.new(0, 40, 0, 20)
	sw.Position = UDim2.new(1, -52, 0.5, -10)
	sw.BackgroundColor3 = C.Off
	sw.Text = ""
	sw.AutoButtonColor = false
	sw.ZIndex = 5
	sw.Parent = card
	style(sw, 10)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 14, 0, 14)
	knob.Position = UDim2.new(0, 3, 0.5, -7)
	knob.BackgroundColor3 = Color3.fromRGB(190, 190, 200)
	knob.ZIndex = 6
	knob.Parent = sw
	style(knob, 7)

	local function flip()
		state[key] = not state[key]
		if state[key] then
			tw(sw, 0.15, {BackgroundColor3 = C.On})
			tw(knob, 0.15, {Position = UDim2.new(1, -17, 0.5, -7), BackgroundColor3 = C.Side})
		else
			tw(sw, 0.15, {BackgroundColor3 = C.Off})
			tw(knob, 0.15, {Position = UDim2.new(0, 3, 0.5, -7), BackgroundColor3 = Color3.fromRGB(190, 190, 200)})
		end
		if onToggle then onToggle(state[key]) end
	end

	toggleCallbacks[key] = flip
	sw.MouseButton1Click:Connect(flip)
end

local function addSlider(parent, label, cfgKey, minV, maxV, y, onChange)
	local card = makeCard(parent, y, 52)
local lbl = Instance.new("TextLabel")
lbl.Size = UDim2.new(0.65, 0, 0, 20)
lbl.Position = UDim2.new(0, 12, 0, 5)
lbl.BackgroundTransparency = 1
lbl.Text = label .. ": " .. cfg[cfgKey]
lbl.TextColor3 = C.Dim
lbl.TextSize = 11
lbl.Font = Enum.Font.GothamMedium
lbl.TextXAlignment = Enum.TextXAlignment.Left
lbl.ZIndex = 5
lbl.Parent = card
local box = Instance.new("TextBox")
box.Size = UDim2.new(0, 46, 0, 18)
box.Position = UDim2.new(1, -58, 0, 6)
box.BackgroundColor3 = C.Side
box.Text = tostring(cfg[cfgKey])
box.TextColor3 = C.Text
box.TextSize = 11
box.Font = Enum.Font.GothamBold
box.ClearTextOnFocus = false
box.ZIndex = 5
box.Parent = card
style(box, 5, C.Border)
local track = Instance.new("TextButton")
track.Size = UDim2.new(1, -24, 0, 5)
track.Position = UDim2.new(0, 12, 0, 34)
track.BackgroundColor3 = C.Off
track.Text = ""
track.AutoButtonColor = false
track.ZIndex = 5
track.Parent = card
style(track, 3)
local fill = Instance.new("Frame")
fill.Size = UDim2.new((cfg[cfgKey] - minV) / (maxV - minV), 0, 1, 0)
fill.BackgroundColor3 = C.On
fill.ZIndex = 6
fill.Parent = track
style(fill, 3)
local function applyVal(v)
local cl = math.clamp(math.floor(v + 0.5), minV, maxV)
cfg[cfgKey] = cl
fill.Size = UDim2.new((cl - minV) / (maxV - minV), 0, 1, 0)
lbl.Text = label .. ": " .. cl
box.Text = tostring(cl)
if onChange then onChange(cl) end
end
local drag = false
track.InputBegan:Connect(function(inp)
if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
drag = true
local pct = math.clamp((inp.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
applyVal(minV + pct * (maxV - minV))
end
end)
UIS.InputChanged:Connect(function(inp)
if drag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
local pct = math.clamp((inp.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
applyVal(minV + pct * (maxV - minV))
end
end)
UIS.InputEnded:Connect(function(inp)
if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
drag = false
end
end)
box.FocusLost:Connect(function()
local n = tonumber(box.Text)
if n then applyVal(n) else box.Text = tostring(cfg[cfgKey]) end
end)
end
-- Physics Helpers
local function stopFJ()
if fjVel then fjVel:Destroy() fjVel = nil end
local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
if hrp then hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0) end
end
local function stopFly()
if flyVel then flyVel:Destroy() flyVel = nil end
if flyGyro then flyGyro:Destroy() flyGyro = nil end
local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
if hum then hum.PlatformStand = false end
end
local function setNoclip(on)
local ch = player.Character
if not ch then return end
for _, p in ipairs(ch:GetDescendants()) do
if p:IsA("BasePart") then p.CanCollide = not on end
end
end
local function updateFarmPlatform(on)
if not on then
if farmPart then farmPart:Destroy() farmPart = nil end
return
end
local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
if not hrp then return end
if not farmPart then
farmPart = Instance.new("Part")
farmPart.Name = "AutoFarmPlatform"
farmPart.Size = Vector3.new(14, 1.5, 14)
farmPart.Anchored = true
farmPart.Material = Enum.Material.Neon
farmPart.Color = Color3.fromRGB(40, 40, 48)
farmPart.Transparency = 0.35
farmPart.Parent = workspace
end
local targetY = hrp.Position.Y + cfg.FarmHeight
farmPart.Position = Vector3.new(hrp.Position.X, targetY - 3.5, hrp.Position.Z)
hrp.CFrame = CFrame.new(hrp.Position.X, targetY, hrp.Position.Z)
hrp.AssemblyLinearVelocity = Vector3.zero
end
-- Tab 1: Main
addToggle(pageMain, "Auto Front Jump", "FrontJump", 10, function(v) if not v then stopFJ() end end)
addSlider(pageMain, "Front Jump Speed", "JumpSpeed", 10, 250, 54)
addToggle(pageMain, "Fly", "Fly", 112, function(v) if not v then stopFly() end end)
addSlider(pageMain, "Fly Speed", "FlySpeed", 15, 250, 156)
addToggle(pageMain, "Noclip", "Noclip", 214, function(v) if not v then setNoclip(false) end end)
-- Tab 2: Changer
local emoteCard = makeCard(pageChanger, 10, 84)
local emTitle = Instance.new("TextLabel")
emTitle.Size = UDim2.new(1, -20, 0, 20)
emTitle.Position = UDim2.new(0, 10, 0, 6)
emTitle.BackgroundTransparency = 1
emTitle.Text = "Emote Changer (Animation ID)"
emTitle.TextColor3 = C.Text
emTitle.TextSize = 12
emTitle.Font = Enum.Font.GothamBold
emTitle.TextXAlignment = Enum.TextXAlignment.Left
emTitle.ZIndex = 5
emTitle.Parent = emoteCard
local emBox = Instance.new("TextBox")
emBox.Size = UDim2.new(0.66, -12, 0, 26)
emBox.Position = UDim2.new(0, 10, 0, 30)
emBox.BackgroundColor3 = C.Side
emBox.Text = ""
emBox.PlaceholderText = "Enter Animation ID..."
emBox.TextColor3 = C.Text
emBox.TextSize = 11
emBox.Font = Enum.Font.Gotham
emBox.ZIndex = 5
emBox.Parent = emoteCard
style(emBox, 6, C.Border)
local emPlayBtn = Instance.new("TextButton")
emPlayBtn.Size = UDim2.new(0.34, -10, 0, 26)
emPlayBtn.Position = UDim2.new(0.66, 0, 0, 30)
emPlayBtn.BackgroundColor3 = C.On
emPlayBtn.Text = "PLAY"
emPlayBtn.TextColor3 = C.Side
emPlayBtn.TextSize = 11
emPlayBtn.Font = Enum.Font.GothamBold
emPlayBtn.ZIndex = 5
emPlayBtn.Parent = emoteCard
style(emPlayBtn, 6)
local emStopBtn = Instance.new("TextButton")
emStopBtn.Size = UDim2.new(1, -20, 0, 18)
emStopBtn.Position = UDim2.new(0, 10, 0, 60)
emStopBtn.BackgroundColor3 = C.Off
emStopBtn.Text = "STOP EMOTE"
emStopBtn.TextColor3 = C.Text
emStopBtn.TextSize = 10
emStopBtn.Font = Enum.Font.GothamBold
emStopBtn.ZIndex = 5
emStopBtn.Parent = emoteCard
style(emStopBtn, 5)
emPlayBtn.MouseButton1Click:Connect(function()
local id = emBox.Text:match("%d+")
local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
if id and hum then
if currentAnimTrack then currentAnimTrack:Stop() end
local anim = Instance.new("Animation")
anim.AnimationId = "rbxassetid://" .. id
local ok, track = pcall(function() return hum:LoadAnimation(anim) end)
if ok and track then
track.Looped = true
track:Play()
currentAnimTrack = track
end
end
end)
emStopBtn.MouseButton1Click:Connect(function()
if currentAnimTrack then
currentAnimTrack:Stop()
currentAnimTrack = nil
end
end)
local effCard = makeCard(pageChanger, 102, 118)
local effTitle = Instance.new("TextLabel")
effTitle.Size = UDim2.new(1, -20, 0, 20)
effTitle.Position = UDim2.new(0, 10, 0, 6)
effTitle.BackgroundTransparency = 1
effTitle.Text = "Effect Changer (Character Aura)"
effTitle.TextColor3 = C.Text
effTitle.TextSize = 12
effTitle.Font = Enum.Font.GothamBold
effTitle.TextXAlignment = Enum.TextXAlignment.Left
effTitle.ZIndex = 5
effTitle.Parent = effCard
local function applyEffect(mode)
if currentEffect then currentEffect:Destroy() currentEffect = nil end
local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
if not hrp or mode == "None" then return end
if mode == "Cyber Sparks" then
local pe = Instance.new("ParticleEmitter")
pe.Rate = 35
pe.Speed = NumberRange.new(3, 7)
pe.Lifetime = NumberRange.new(0.5, 1)
pe.Size = NumberSequence.new(0.25, 0)
pe.Color = ColorSequence.new(Color3.fromRGB(0, 220, 255), Color3.fromRGB(160, 80, 255))
pe.Parent = hrp
currentEffect = pe
elseif mode == "Shadow Flame" then
local fire = Instance.new("Fire")
fire.Size = 6
fire.Heat = 8
fire.Color = Color3.fromRGB(30, 30, 40)
fire.SecondaryColor = Color3.fromRGB(140, 0, 255)
fire.Parent = hrp
currentEffect = fire
elseif mode == "Neon Trail" then
local a0 = Instance.new("Attachment", hrp)
a0.Position = Vector3.new(0, 2, 0)
local a1 = Instance.new("Attachment", hrp)
a1.Position = Vector3.new(0, -2, 0)
local tr = Instance.new("Trail")
tr.Attachment0 = a0
tr.Attachment1 = a1
tr.Lifetime = 0.5
tr.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(0, 200, 255))
tr.Parent = hrp
currentEffect = tr
end
end
local effects = {"Cyber Sparks", "Shadow Flame", "Neon Trail", "None"}
for idx, effName in ipairs(effects) do
local col, row = (idx - 1) % 2, math.floor((idx - 1) / 2)
local b = Instance.new("TextButton")
b.Size = UDim2.new(0.5, -14, 0, 32)
b.Position = UDim2.new(col * 0.5, 10 + col * 4, 0, 32 + row * 38)
b.BackgroundColor3 = C.Side
b.Text = effName
b.TextColor3 = C.Text
b.TextSize = 11
b.Font = Enum.Font.GothamMedium
b.ZIndex = 5
b.Parent = effCard
style(b, 6, C.Border)
b.MouseButton1Click:Connect(function() applyEffect(effName) end)
end
-- Tab 3: AutoFarm
addToggle(pageFarm, "Enable Sky AutoFarm", "AutoFarm", 10, function(v) updateFarmPlatform(v) end)
addSlider(pageFarm, "Height Above Ground (Studs)", "FarmHeight", 10, 300, 56, function()
if state.AutoFarm then updateFarmPlatform(true) end
end)
-- Tab 4: Settings
local bindBtns = {}
local function addBindRow(label, keyName, y)
local row = makeCard(pageSettings, y, 36)
local l = Instance.new("TextLabel")
l.Size = UDim2.new(0.6, 0, 1, 0)
l.Position = UDim2.new(0, 12, 0, 0)
l.BackgroundTransparency = 1
l.Text = label
l.TextColor3 = C.Text
l.TextSize = 12
l.Font = Enum.Font.GothamMedium
l.TextXAlignment = Enum.TextXAlignment.Left
l.ZIndex = 5
l.Parent = row
local b = Instance.new("TextButton")
b.Size = UDim2.new(0, 80, 0, 22)
b.Position = UDim2.new(1, -90, 0.5, -11)
b.BackgroundColor3 = C.Side
b.Text = binds[keyName].Name
b.TextColor3 = C.Text
b.TextSize = 11
b.Font = Enum.Font.GothamBold
b.AutoButtonColor = false
b.ZIndex = 5
b.Parent = row
local st = style(b, 5, C.Border)
bindBtns[keyName] = {btn = b, stroke = st}
b.MouseButton1Click:Connect(function()
if listeningFor then
bindBtns[listeningFor].btn.Text = binds[listeningFor].Name
bindBtns[listeningFor].stroke.Color = C.Border
end
listeningFor = keyName
b.Text = "..."
st.Color = C.Active
end)
end
addBindRow("Toggle Front Jump", "FrontJump", 10)
addBindRow("Toggle Fly", "Fly", 52)
addBindRow("Toggle Noclip", "Noclip", 94)
addBindRow("Toggle AutoFarm", "AutoFarm", 136)
addBindRow("Hide / Show UI", "Minimize", 178)
-- Drag & Minimize
local dragging, dragStart, startPos = false, nil, nil
topBar.InputBegan:Connect(function(inp)
if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
dragging = true
dragStart = inp.Position
startPos = main.Position
end
end)
UIS.InputChanged:Connect(function(inp)
if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
local d = inp.Position - dragStart
main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
end
end)
UIS.InputEnded:Connect(function(inp)
if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
dragging = false
end
end)
local function toggleUI()
if isDestroyed then return end
isMinimized = not isMinimized
modalBtn.Visible = not isMinimized
if isMinimized then
minBtn.Text = "+"
UIS.MouseIconEnabled = false
tw(main, 0.2, {Size = MIN_SIZE})
task.delay(0.18, function() if isMinimized then body.Visible = false end end)
else
body.Visible = true
minBtn.Text = "-"
UIS.MouseIconEnabled = true
UIS.MouseBehavior = Enum.MouseBehavior.Default
tw(main, 0.2, {Size = FULL_SIZE})
end
end
minBtn.MouseButton1Click:Connect(toggleUI)
local inpConn = UIS.InputBegan:Connect(function(inp)
if isDestroyed then return end
if listeningFor then
if inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode ~= Enum.KeyCode.Unknown then
binds[listeningFor] = inp.KeyCode
bindBtns[listeningFor].btn.Text = inp.KeyCode.Name
bindBtns[listeningFor].stroke.Color = C.Border
listeningFor = nil
end
return
end
if UIS:GetFocusedTextBox() then return end
if inp.KeyCode == binds.Minimize then
toggleUI()
elseif inp.KeyCode == binds.FrontJump then
local fn = toggleCallbacks.FrontJump
if fn then fn() end
elseif inp.KeyCode == binds.Fly then
local fn = toggleCallbacks.Fly
if fn then fn() end
elseif inp.KeyCode == binds.Noclip then
local fn = toggleCallbacks.Noclip
if fn then fn() end
elseif inp.KeyCode == binds.AutoFarm then
local fn = toggleCallbacks.AutoFarm
if fn then fn() end
end
end)
-- Heartbeat Loop
local rayP = RaycastParams.new()
rayP.FilterType = Enum.RaycastFilterType.Exclude
local hbConn = RunService.Heartbeat:Connect(function(dt)
if isDestroyed then return end
if not isMinimized then
UIS.MouseIconEnabled = true
local w, h = main.AbsoluteSize.X, main.AbsoluteSize.Y
for _, n in ipairs(nodes) do
n.x += n.vx * dt
n.y += n.vy * dt
if n.x < 8 then n.x = 8 n.vx = math.abs(n.vx) end
if n.x > w - 8 then n.x = w - 8 n.vx = -math.abs(n.vx) end
if n.y < 8 then n.y = 8 n.vy = math.abs(n.vy) end
if n.y > h - 8 then n.y = h - 8 n.vy = -math.abs(n.vy) end
n.dot.Position = UDim2.new(0, n.x, 0, n.y)
end
local idx = 0
for i = 1, #nodes do
for j = i + 1, #nodes do
local dx, dy = nodes[j].x - nodes[i].x, nodes[j].y - nodes[i].y
local dist = math.sqrt(dx * dx + dy * dy)
if dist < 125 then
idx += 1
local ln = lines[idx]
if not ln then
ln = Instance.new("Frame")
ln.AnchorPoint = Vector2.new(0.5, 0.5)
ln.BackgroundColor3 = C.Dim
ln.BorderSizePixel = 0
ln.ZIndex = 1
ln.Parent = bgCanvas
lines[idx] = ln
end
ln.Visible = true
ln.Position = UDim2.new(0, (nodes[i].x + nodes[j].x) * 0.5, 0, (nodes[i].y + nodes[j].y) * 0.5)
ln.Size = UDim2.new(0, dist, 0, 1)
ln.Rotation = math.deg(math.atan2(dy, dx))
ln.BackgroundTransparency = 0.45 + (dist / 125) * 0.5
end
end
end
for k = idx + 1, #lines do
lines[k].Visible = false
end
end
local ch = player.Character
local hum = ch and ch:FindFirstChildOfClass("Humanoid")
local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
if not hum or not hrp or hum.Health <= 0 then
stopFJ()
stopFly()
return
end
if state.Noclip then
setNoclip(true)
end
if state.Fly then
stopFJ()
hum.PlatformStand = true
if not flyVel or flyVel.Parent ~= hrp then
flyVel = Instance.new("BodyVelocity")
flyVel.MaxForce = Vector3.new(1e6, 1e6, 1e6)
flyVel.P = 5000
flyVel.Parent = hrp
end
if not flyGyro or flyGyro.Parent ~= hrp then
flyGyro = Instance.new("BodyGyro")
flyGyro.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
flyGyro.P = 9000
flyGyro.Parent = hrp
end
local cf = workspace.CurrentCamera and workspace.CurrentCamera.CFrame or hrp.CFrame
flyGyro.CFrame = cf
local dir = Vector3.zero
if UIS:IsKeyDown(Enum.KeyCode.W) then dir += cf.LookVector end
if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= cf.LookVector end
if UIS:IsKeyDown(Enum.KeyCode.D) then dir += cf.RightVector end
if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= cf.RightVector end
if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0, 1, 0) end
if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.LeftShift) then
dir -= Vector3.new(0, 1, 0)
end
flyVel.Velocity = dir.Magnitude > 0 and dir.Unit * cfg.FlySpeed or Vector3.zero
return
elseif flyVel then
stopFly()
end
if state.FrontJump then
local look = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.LookVector or hrp.CFrame.LookVector
local dir = Vector3.new(look.X, 0, look.Z)
if dir.Magnitude < 0.01 then
dir = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
end
dir = dir.Unit
if not fjVel or fjVel.Parent ~= hrp then
stopFJ()
fjVel = Instance.new("BodyVelocity")
fjVel.MaxForce = Vector3.new(1e6, 0, 1e6)
fjVel.P = 4000
fjVel.Parent = hrp
end
fjVel.Velocity = Vector3.new(dir.X * cfg.JumpSpeed, 0, dir.Z * cfg.JumpSpeed)
rayP.FilterDescendantsInstances = {ch}
local grounded = (hum.FloorMaterial ~= Enum.Material.Air) or (workspace:Raycast(hrp.Position, Vector3.new(0, -3.4, 0), rayP) ~= nil)
if grounded and (tick() - lastJumpTime) > 0.12 then
lastJumpTime = tick()
hum.Jump = true
hum:ChangeState(Enum.HumanoidStateType.Jumping)
end
elseif fjVel then
stopFJ()
end
end)
closeBtn.MouseButton1Click:Connect(function()
isDestroyed = true
hbConn:Disconnect()
inpConn:Disconnect()
stopFJ()
stopFly()
setNoclip(false)
updateFarmPlatform(false)
if currentEffect then currentEffect:Destroy() end
if currentAnimTrack then currentAnimTrack:Stop() end
modalBtn.Visible = false
gui:Destroy()
end)
