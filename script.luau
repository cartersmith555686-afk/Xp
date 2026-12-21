local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local cam = workspace.CurrentCamera
local pgui = player:WaitForChild("PlayerGui")
if pgui:FindFirstChild("NeonLocalPanel") then pgui.NeonLocalPanel:Destroy() end

local selectedPlayer = nil
local waypoints = {}
local savedCFrame = nil

local state = {
	Fly = false, Noclip = false, InfJump = false, ClickTP = false,
	ESP = false, Fullbright = false, Spin = false, LowGrav = false,
	BHop = false, SwimAir = false, Xray = false, RainbowChar = false,
	AntiAFK = true, WalkOnWater = false
}

local origLighting = {
	Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
	FogEnd = Lighting.FogEnd, Ambient = Lighting.Ambient
}

local function getChar()
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return c, h, r
end

local function teleportTo(cf)
	local _, _, r = getChar()
	if r and cf then
		r.AssemblyLinearVelocity = Vector3.zero
		r.CFrame = cf
	end
end
player.Idled:Connect(function()
	if state.AntiAFK then
		local vu = game:GetService("VirtualUser")
		vu:CaptureController()
		vu:ClickButton2(Vector2.new())
	end
end)

local flyBV, flyBG, waterPart
RunService.Stepped:Connect(function()
	local c, h, r = getChar()
	if not c or not r then return end
	if state.Noclip then
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") then p.CanCollide = false end
		end
	end
	if state.Spin then
		r.CFrame = r.CFrame * CFrame.Angles(0, math.rad(30), 0)
	end
	if state.BHop and h and h.FloorMaterial ~= Enum.Material.Air and h.MoveDirection.Magnitude > 0 then
		h:ChangeState(Enum.HumanoidStateType.Jumping)
	end
	if state.SwimAir and h then
		h:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
		h:ChangeState(Enum.HumanoidStateType.Swimming)
	end
	if state.WalkOnWater then
		if not waterPart then
			waterPart = Instance.new("Part", workspace)
			waterPart.Size = Vector3.new(30, 1, 30)
			waterPart.Anchored = true
			waterPart.Transparency = 1
		end
		waterPart.CFrame = CFrame.new(r.Position.X, -0.5, r.Position.Z)
	elseif waterPart then
		waterPart:Destroy()
		waterPart = nil
	end
end)
RunService.RenderStepped:Connect(function()
	local c, h, r = getChar()
	if state.Fly and h and r then
		if not flyBV or flyBV.Parent ~= r then
			flyBV = Instance.new("BodyVelocity", r)
			flyBV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
			flyBG = Instance.new("BodyGyro", r)
			flyBG.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
			flyBG.P = 9e4
		end
		local up = UserInputService:IsKeyDown(Enum.KeyCode.Space) and 1 or (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) and -1 or 0)
		flyBV.Velocity = (h.MoveDirection + Vector3.new(0, up, 0)) * 85
		flyBG.CFrame = CFrame.new(r.Position, r.Position + cam.CFrame.LookVector)
	else
		if flyBV then flyBV:Destroy(); flyBV = nil end
		if flyBG then flyBG:Destroy(); flyBG = nil end
	end
	if state.RainbowChar and c then
		local col = Color3.fromHSV((tick() * 0.5) % 1, 1, 1)
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") then p.Color = col end
		end
	end
end)

UserInputService.JumpRequest:Connect(function()
	if state.InfJump then
		local _, h = getChar()
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end)

mouse.Button1Down:Connect(function()
	if state.ClickTP and mouse.Target then
		teleportTo(CFrame.new(mouse.Hit.Position + Vector3.new(0, 3.5, 0)))
	end
end)

local function toggleESP(on)
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p.Character then
			local old = p.Character:FindFirstChild("AdminESP")
			if old then old:Destroy() end
			if on then
				local hl = Instance.new("Highlight", p.Character)
				hl.Name = "AdminESP"
				hl.FillColor = Color3.fromRGB(0, 225, 255)
				hl.OutlineColor = Color3.new(1, 1, 1)
				hl.FillTransparency = 0.45
			end
		end
	end
end
local gui = Instance.new("ScreenGui", pgui)
gui.Name = "NeonLocalPanel"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local tog = Instance.new("TextButton", gui)
tog.Size = UDim2.new(0, 105, 0, 34)
tog.Position = UDim2.new(0, 12, 0.5, -17)
tog.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
tog.Text = "⚡ PANEL"
tog.Font = Enum.Font.GothamBlack
tog.TextSize = 13
tog.TextColor3 = Color3.fromRGB(0, 225, 255)
tog.ZIndex = 20
Instance.new("UICorner", tog).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", tog).Color = Color3.fromRGB(0, 225, 255)

local main = Instance.new("Frame", gui)
main.Size = UDim2.new(0, 580, 0, 415)
main.Position = UDim2.new(0.5, -290, 0.5, -207)
main.BackgroundColor3 = Color3.fromRGB(14, 16, 23)
main.Visible = true
main.ZIndex = 5
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", main).Color = Color3.fromRGB(0, 225, 255)

local hdr = Instance.new("Frame", main)
hdr.Size = UDim2.new(1, 0, 0, 40)
hdr.BackgroundColor3 = Color3.fromRGB(22, 25, 36)
hdr.ZIndex = 6
Instance.new("UICorner", hdr).CornerRadius = UDim.new(0, 12)

local dragging, dragStart, startPos
hdr.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = i.Position
		startPos = main.Position
	end
end)
UserInputService.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local d = i.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)
local ttl = Instance.new("TextLabel", hdr)
ttl.Size = UDim2.new(0.45, 0, 1, 0)
ttl.Position = UDim2.new(0, 14, 0, 0)
ttl.BackgroundTransparency = 1
ttl.Text = "⚡ OVERLORD // LOCAL"
ttl.Font = Enum.Font.GothamBlack
ttl.TextSize = 13
ttl.TextColor3 = Color3.new(1, 1, 1)
ttl.TextXAlignment = Enum.TextXAlignment.Left
ttl.ZIndex = 7

local pCycleBtn = Instance.new("TextButton", hdr)
pCycleBtn.Size = UDim2.new(0, 155, 0, 26)
pCycleBtn.Position = UDim2.new(1, -198, 0.5, -13)
pCycleBtn.BackgroundColor3 = Color3.fromRGB(32, 37, 52)
pCycleBtn.Text = "Target: None"
pCycleBtn.Font = Enum.Font.GothamBold
pCycleBtn.TextSize = 11
pCycleBtn.TextColor3 = Color3.fromRGB(0, 225, 255)
pCycleBtn.ZIndex = 10
Instance.new("UICorner", pCycleBtn).CornerRadius = UDim.new(0, 6)

local pIdx = 0
pCycleBtn.Activated:Connect(function()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then table.insert(list, p) end
	end
	if #list == 0 then
		selectedPlayer = nil
		pCycleBtn.Text = "Target: None"
		return
	end
	pIdx = (pIdx % #list) + 1
	selectedPlayer = list[pIdx]
	pCycleBtn.Text = "Target: " .. selectedPlayer.Name
end)

local cls = Instance.new("TextButton", hdr)
cls.Size = UDim2.new(0, 28, 0, 28)
cls.Position = UDim2.new(1, -34, 0.5, -14)
cls.BackgroundColor3 = Color3.fromRGB(220, 53, 69)
cls.Text = "X"
cls.Font = Enum.Font.GothamBlack
cls.TextSize = 13
cls.TextColor3 = Color3.new(1, 1, 1)
cls.ZIndex = 15
Instance.new("UICorner", cls).CornerRadius = UDim.new(0, 6)

local function setPanelOpen(open)
	dragging = false
	main.Visible = open
end
cls.Activated:Connect(function() setPanelOpen(false) end)
tog.Activated:Connect(function() setPanelOpen(not main.Visible) end)
local tabSide = Instance.new("ScrollingFrame", main)
tabSide.Size = UDim2.new(0, 132, 1, -92)
tabSide.Position = UDim2.new(0, 8, 0, 46)
tabSide.BackgroundColor3 = Color3.fromRGB(20, 23, 33)
tabSide.ScrollBarThickness = 2
tabSide.AutomaticCanvasSize = Enum.AutomaticSize.Y
tabSide.ZIndex = 6
Instance.new("UICorner", tabSide).CornerRadius = UDim.new(0, 8)
local sLay = Instance.new("UIListLayout", tabSide)
sLay.Padding = UDim.new(0, 5)
local sPad = Instance.new("UIPadding", tabSide)
sPad.PaddingTop = UDim.new(0, 6)
sPad.PaddingLeft = UDim.new(0, 6)
sPad.PaddingRight = UDim.new(0, 6)

local tpBar = Instance.new("Frame", main)
tpBar.Size = UDim2.new(1, -16, 0, 34)
tpBar.Position = UDim2.new(0, 8, 1, -42)
tpBar.BackgroundColor3 = Color3.fromRGB(20, 23, 33)
tpBar.ZIndex = 6
Instance.new("UICorner", tpBar).CornerRadius = UDim.new(0, 8)

local coordBox = Instance.new("TextBox", tpBar)
coordBox.Size = UDim2.new(1, -135, 1, -8)
coordBox.Position = UDim2.new(0, 6, 0, 4)
coordBox.BackgroundColor3 = Color3.fromRGB(12, 14, 20)
coordBox.Text = ""
coordBox.PlaceholderText = "X,Y,Z | Waypoint Name | Speed #..."
coordBox.Font = Enum.Font.GothamSemibold
coordBox.TextSize = 12
coordBox.TextColor3 = Color3.new(1, 1, 1)
coordBox.ZIndex = 7
coordBox.ClearTextOnFocus = false
Instance.new("UICorner", coordBox).CornerRadius = UDim.new(0, 6)

local tpBtn = Instance.new("TextButton", tpBar)
tpBtn.Size = UDim2.new(0, 118, 1, -8)
tpBtn.Position = UDim2.new(1, -124, 0, 4)
tpBtn.BackgroundColor3 = Color3.fromRGB(0, 225, 255)
tpBtn.Text = "TP / SAVE"
tpBtn.Font = Enum.Font.GothamBlack
tpBtn.TextSize = 11
tpBtn.TextColor3 = Color3.fromRGB(10, 12, 18)
tpBtn.ZIndex = 8
Instance.new("UICorner", tpBtn).CornerRadius = UDim.new(0, 6)

local area = Instance.new("ScrollingFrame", main)
area.Size = UDim2.new(1, -156, 1, -92)
area.Position = UDim2.new(0, 148, 0, 46)
area.BackgroundColor3 = Color3.fromRGB(20, 23, 33)
area.ScrollBarThickness = 3
area.AutomaticCanvasSize = Enum.AutomaticSize.Y
area.ZIndex = 6
Instance.new("UICorner", area).CornerRadius = UDim.new(0, 8)
local grid = Instance.new("UIGridLayout", area)
grid.CellSize = UDim2.new(0, 195, 0, 34)
grid.CellPadding = UDim2.new(0, 6, 0, 6)
local aPad = Instance.new("UIPadding", area)
aPad.PaddingTop = UDim.new(0, 8)
aPad.PaddingLeft = UDim.new(0, 8)
local cats = {
	{N="🚀 Movement", K="M", I={"Fly Toggle","Noclip Toggle","Inf Jump","Auto BHop","Air Swim","Walk on Water","Speed (50)","Speed (120)","Normal Speed (16)","Jump (120)","Jump (220)","Normal Jump (50)"}},
	{N="📍 Teleports", K="T", I={"TP to Target","TP Behind Target","Save Spot","Load Spot","TP to Spawn","TP Sky (+300)","TP Void Saver","Click-TP Toggle"}},
	{N="👁️ Visuals & ESP", K="V", I={"Player ESP","X-Ray Map","Fullbright","Day Time","Sunset Time","Midnight","Remove Fog","Restore Lighting","FOV 110","FOV 70 (Default)"}},
	{N="🎥 Camera & Target", K="CAM", I={"Spectate Target","Stop Spectate","Orbit Target","Fling Into Target","Look At Target","Unlock 3rd Person"}},
	{N="🧍 Character", K="C", I={"Make Unflippable","Rainbow Body","Forcefield Body","Ghost Body","Normal Body","Freeze Self","Unfreeze Self","Sit","Lay Down","Spin Toggle","Reset Char"}},
	{N="🌍 World & Local", K="W", I={"Low Gravity (45)","Zero Gravity (5)","Normal Gravity","Open Doors (Local)","Close Doors (Local)","Delete Touch Killers","Spawn Local Platform","Clear Local Parts"}},
	{N="⚙️ Utility", K="U", I={"Anti-AFK: ON","Copy My Coords","Rejoin Server","FPS Boost (Low GFX)","Reset All Toggles"}}
}

local tBtns = {}
local currentCat = cats[1]
local orbitConn = nil

local function loadCat(cat)
	currentCat = cat
	for _, c in ipairs(area:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	for name, tb in pairs(tBtns) do
		tb.BackgroundColor3 = (name == cat.N) and Color3.fromRGB(0, 225, 255) or Color3.fromRGB(28, 32, 45)
		tb.TextColor3 = (name == cat.N) and Color3.fromRGB(10, 12, 18) or Color3.fromRGB(220, 225, 235)
	end
	local items = table.clone(cat.I)
	if cat.K == "T" then
		for wpName in pairs(waypoints) do
			table.insert(items, "WP: " .. wpName)
		end
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("SpawnLocation") then
				table.insert(items, "Spawn: " .. obj.Name)
			end
		end
	end
	for _, act in ipairs(items) do
		local b = Instance.new("TextButton", area)
		b.BackgroundColor3 = Color3.fromRGB(32, 37, 52)
		b.Text = act
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11
		b.TextColor3 = Color3.fromRGB(240, 245, 255)
		b.ZIndex = 7
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)

		b.Activated:Connect(function()
			local c, h, r = getChar()
			if cat.K == "M" then
				if act == "Fly Toggle" then state.Fly = not state.Fly; b.Text = "Fly: " .. (state.Fly and "ON" or "OFF")
				elseif act == "Noclip Toggle" then state.Noclip = not state.Noclip; b.Text = "Noclip: " .. (state.Noclip and "ON" or "OFF")
				elseif act == "Inf Jump" then state.InfJump = not state.InfJump; b.Text = "Inf Jump: " .. (state.InfJump and "ON" or "OFF")
				elseif act == "Auto BHop" then state.BHop = not state.BHop; b.Text = "BHop: " .. (state.BHop and "ON" or "OFF")
				elseif act == "Air Swim" then state.SwimAir = not state.SwimAir; if not state.SwimAir and h then h:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true) end
				elseif act == "Walk on Water" then state.WalkOnWater = not state.WalkOnWater; b.Text = "Water Walk: " .. (state.WalkOnWater and "ON" or "OFF")
				elseif act == "Speed (50)" and h then h.WalkSpeed = 50
				elseif act == "Speed (120)" and h then h.WalkSpeed = 120
				elseif act == "Normal Speed (16)" and h then h.WalkSpeed = 16
				elseif act == "Jump (120)" and h then h.UseJumpPower = true; h.JumpPower = 120
				elseif act == "Jump (220)" and h then h.UseJumpPower = true; h.JumpPower = 220
				elseif act == "Normal Jump (50)" and h then h.UseJumpPower = true; h.JumpPower = 50
				end
			elseif cat.K == "T" then
				local tr = selectedPlayer and selectedPlayer.Character and selectedPlayer.Character:FindFirstChild("HumanoidRootPart")
				if act == "TP to Target" and tr then teleportTo(tr.CFrame + Vector3.new(0, 3, 0))
				elseif act == "TP Behind Target" and tr then teleportTo(tr.CFrame * CFrame.new(0, 0, 4))
				elseif act == "Save Spot" and r then savedCFrame = r.CFrame; b.Text = "Saved!"
				elseif act == "Load Spot" and savedCFrame then teleportTo(savedCFrame)
				elseif act == "TP to Spawn" then local sp = workspace:FindFirstChildWhichIsA("SpawnLocation", true); if sp then teleportTo(sp.CFrame + Vector3.new(0, 4, 0)) end
				elseif act == "TP Sky (+300)" and r then teleportTo(r.CFrame + Vector3.new(0, 300, 0))
				elseif act == "TP Void Saver" then teleportTo(CFrame.new(0, 100, 0))
				elseif act == "Click-TP Toggle" then state.ClickTP = not state.ClickTP; b.Text = "Click-TP: " .. (state.ClickTP and "ON" or "OFF")
				elseif act:sub(1, 4) == "WP: " then local cf = waypoints[act:sub(5)]; if cf then teleportTo(cf) end
				elseif act:sub(1, 7) == "Spawn: " then local sn = act:sub(8); for _, o in ipairs(workspace:GetDescendants()) do if o:IsA("SpawnLocation") and o.Name == sn then teleportTo(o.CFrame + Vector3.new(0, 4, 0)) break end end
				end
			elseif cat.K == "V" then
				if act == "Player ESP" then state.ESP = not state.ESP; toggleESP(state.ESP)
				elseif act == "X-Ray Map" then state.Xray = not state.Xray; for _, p in ipairs(workspace:GetDescendants()) do if p:IsA("BasePart") and not p:IsDescendantOf(c) then p.LocalTransparencyModifier = state.Xray and 0.65 or 0 end end
				elseif act == "Fullbright" then state.Fullbright = not state.Fullbright; Lighting.Brightness = state.Fullbright and 3 or origLighting.Brightness; Lighting.Ambient = state.Fullbright and Color3.new(1,1,1) or origLighting.Ambient; Lighting.FogEnd = state.Fullbright and 1e6 or origLighting.FogEnd
				elseif act == "Day Time" then Lighting.ClockTime = 14
				elseif act == "Sunset Time" then Lighting.ClockTime = 18.5
				elseif act == "Midnight" then Lighting.ClockTime = 0
				elseif act == "Remove Fog" then Lighting.FogEnd = 1e6
				elseif act == "Restore Lighting" then Lighting.Brightness = origLighting.Brightness; Lighting.ClockTime = origLighting.ClockTime; Lighting.FogEnd = origLighting.FogEnd; Lighting.Ambient = origLighting.Ambient
				elseif act == "FOV 110" then cam.FieldOfView = 110
				elseif act == "FOV 70 (Default)" then cam.FieldOfView = 70
				end
			elseif cat.K == "CAM" then
				local th = selectedPlayer and selectedPlayer.Character and selectedPlayer.Character:FindFirstChildOfClass("Humanoid")
				local tr = selectedPlayer and selectedPlayer.Character and selectedPlayer.Character:FindFirstChild("HumanoidRootPart")
				if act == "Spectate Target" and th then cam.CameraSubject = th
				elseif act == "Stop Spectate" and h then cam.CameraSubject = h
				elseif act == "Orbit Target" then
					if orbitConn then orbitConn:Disconnect(); orbitConn = nil; b.Text = "Orbit Target" else
						local ang = 0; b.Text = "Stop Orbit"
						orbitConn = RunService.RenderStepped:Connect(function(dt) local tRoot = selectedPlayer and selectedPlayer.Character and selectedPlayer.Character:FindFirstChild("HumanoidRootPart"); if tRoot then ang += dt * 4; teleportTo(CFrame.new(tRoot.Position + Vector3.new(math.cos(ang)*7, 2, math.sin(ang)*7), tRoot.Position)) end end)
					end
				elseif act == "Fling Into Target" and tr and r then teleportTo(tr.CFrame); r.AssemblyLinearVelocity = Vector3.new(0, 400, 0)
				elseif act == "Look At Target" and tr and r then teleportTo(CFrame.new(r.Position, Vector3.new(tr.Position.X, r.Position.Y, tr.Position.Z)))
				elseif act == "Unlock 3rd Person" then player.CameraMaxZoomDistance = 400; player.CameraMode = Enum.CameraMode.Classic
				end
			elseif cat.K == "C" and c and h and r then
				if act == "Make Unflippable" then h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false); h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false); local bg = r:FindFirstChild("AntiFlipGyro") or Instance.new("BodyGyro", r); bg.Name = "AntiFlipGyro"; bg.MaxTorque = Vector3.new(4e5, 0, 4e5); bg.P = 1e4; bg.CFrame = CFrame.new()
				elseif act == "Rainbow Body" then state.RainbowChar = not state.RainbowChar
				elseif act == "Forcefield Body" then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.Material = Enum.Material.ForceField end end
				elseif act == "Ghost Body" then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.Transparency = 0.6 end end
				elseif act == "Normal Body" then state.RainbowChar = false; for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.Material = Enum.Material.Plastic; p.Transparency = 0 end end
				elseif act == "Freeze Self" then r.Anchored = true
				elseif act == "Unfreeze Self" then r.Anchored = false
				elseif act == "Sit" then h.Sit = true
				elseif act == "Lay Down" then r.CFrame = r.CFrame * CFrame.Angles(math.rad(90), 0, 0)
				elseif act == "Spin Toggle" then state.Spin = not state.Spin
				elseif act == "Reset Char" then h.Health = 0
				end
			elseif cat.K == "W" then
				if act == "Low Gravity (45)" then workspace.Gravity = 45
				elseif act == "Zero Gravity (5)" then workspace.Gravity = 5
				elseif act == "Normal Gravity" then workspace.Gravity = 196.2
				elseif act:find("Doors") then local open = act:find("Open") ~= nil; for _, d in ipairs(workspace:GetDescendants()) do if d:IsA("BasePart") and d.Name:lower():find("door") then d.Transparency = open and 0.7 or 0; d.CanCollide = not open end end
				elseif act == "Delete Touch Killers" then for _, ti in ipairs(workspace:GetDescendants()) do if ti:IsA("TouchTransmitter") and ti.Parent and ti.Parent.Name:lower():find("kill") then ti.Parent:Destroy() end end
				elseif act == "Spawn Local Platform" and r then local p = Instance.new("Part", workspace); p.Name = "LocalAdminPart"; p.Size = Vector3.new(16, 1, 16); p.Anchored = true; p.Material = Enum.Material.Neon; p.Color = Color3.fromRGB(0, 225, 255); p.CFrame = r.CFrame * CFrame.new(0, -3.5, 0)
				elseif act == "Clear Local Parts" then for _, p in ipairs(workspace:GetChildren()) do if p.Name == "LocalAdminPart" then p:Destroy() end end
				end
			elseif cat.K == "U" then
				if act:find("Anti-AFK") then state.AntiAFK = not state.AntiAFK; b.Text = "Anti-AFK: " .. (state.An
