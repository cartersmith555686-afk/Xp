local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local pgui = player:WaitForChild("PlayerGui")
if pgui:FindFirstChild("NeonLocalPanel") then pgui.NeonLocalPanel:Destroy() end

local selectedPlayer = nil
local waypoints = {}
local savedCFrame = nil

-- Active Toggles State
local state = {
	Fly = false,
	Noclip = false,
	InfJump = false,
	ClickTP = false,
	ESP = false,
	Fullbright = false,
	Spin = false,
	LowGrav = false
}

local origLighting = {
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	FogEnd = Lighting.FogEnd,
	Ambient = Lighting.Ambient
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

-- Fly, Noclip, Spin, & ESP Loops
local flyBV, flyBG
RunService.Stepped:Connect(function()
	local c, _, r = getChar()
	if not c or not r then return end
	if state.Noclip then
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") then p.CanCollide = false end
		end
	end
	if state.Spin then
		r.CFrame = r.CFrame * CFrame.Angles(0, math.rad(25), 0)
	end
end)

RunService.RenderStepped:Connect(function()
	local _, h, r = getChar()
	if state.Fly and h and r then
		local cam = workspace.CurrentCamera
		if not flyBV or flyBV.Parent ~= r then
			flyBV = Instance.new("BodyVelocity", r)
			flyBV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
			flyBG = Instance.new("BodyGyro", r)
			flyBG.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
			flyBG.P = 9e4
		end
		local dir = h.MoveDirection
		local up = UserInputService:IsKeyDown(Enum.KeyCode.Space) and 1 or (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) and -1 or 0)
		local look = cam.CFrame.LookVector
		local moveVec = (dir.Magnitude > 0 and (cam.CFrame:VectorToWorldSpace(Vector3.new(0, 0, -1)) * 0 + dir) or Vector3.zero)
		flyBV.Velocity = (moveVec + Vector3.new(0, up, 0)) * 75
		flyBG.CFrame = CFrame.new(r.Position, r.Position + look)
	else
		if flyBV then flyBV:Destroy(); flyBV = nil end
		if flyBG then flyBG:Destroy(); flyBG = nil end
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
				hl.FillTransparency = 0.5
			end
		end
	end
end

-- Build UI
local gui = Instance.new("ScreenGui", pgui)
gui.Name = "NeonLocalPanel"; gui.ResetOnSpawn = false

local tog = Instance.new("TextButton", gui)
tog.Size = UDim2.new(0, 110, 0, 32); tog.Position = UDim2.new(0, 14, 0.5, -16)
tog.BackgroundColor3 = Color3.fromRGB(18, 20, 28); tog.Text = "⚡ PANEL"
tog.Font = Enum.Font.GothamBold; tog.TextSize = 13; tog.TextColor3 = Color3.fromRGB(0, 225, 255)
Instance.new("UICorner", tog).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", tog).Color = Color3.fromRGB(0, 225, 255)

local main = Instance.new("Frame", gui)
main.Size = UDim2.new(0, 560, 0, 400); main.Position = UDim2.new(0.5, -280, 0.5, -200)
main.BackgroundColor3 = Color3.fromRGB(15, 17, 24)
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", main).Color = Color3.fromRGB(0, 225, 255)

local hdr = Instance.new("Frame", main)
hdr.Size = UDim2.new(1, 0, 0, 40); hdr.BackgroundColor3 = Color3.fromRGB(22, 25, 36)
Instance.new("UICorner", hdr).CornerRadius = UDim.new(0, 12)

-- Smooth PC & Mobile Dragging on Header
local dragging, dragStart, startPos
hdr.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging = true; dragStart = i.Position; startPos = main.Position
	end
end)
UserInputService.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local d = i.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)

local ttl = Instance.new("TextLabel", hdr)
ttl.Size = UDim2.new(0.7, 0, 1, 0); ttl.Position = UDim2.new(0, 14, 0, 0); ttl.BackgroundTransparency = 1
ttl.Text = "⚡ LOCAL OVERLORD // " .. player.Name:upper(); ttl.Font = Enum.Font.GothamBlack; ttl.TextSize = 13
ttl.TextColor3 = Color3.new(1, 1, 1); ttl.TextXAlignment = Enum.TextXAlignment.Left

local cls = Instance.new("TextButton", hdr)
cls.Size = UDim2.new(0, 26, 0, 26); cls.Position = UDim2.new(1, -32, 0.5, -13)
cls.BackgroundColor3 = Color3.fromRGB(220, 53, 69); cls.Text = "X"
cls.Font = Enum.Font.GothamBold; cls.TextSize = 12; cls.TextColor3 = Color3.new(1, 1, 1)
Instance.new("UICorner", cls).CornerRadius = UDim.new(0, 6)
local side = Instance.new("ScrollingFrame", main)
side.Size = UDim2.new(0, 135, 1, -92); side.Position = UDim2.new(0, 8, 0, 45)
side.BackgroundColor3 = Color3.fromRGB(20, 23, 33); side.ScrollBarThickness = 3
side.AutomaticCanvasSize = Enum.AutomaticSize.Y
Instance.new("UICorner", side).CornerRadius = UDim.new(0, 8)
Instance.new("UIListLayout", side).Padding = UDim.new(0, 4)

local function refreshPlayers()
	if not side.Parent then return end
	for _, c in ipairs(side:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then
			local b = Instance.new("TextButton", side)
			b.Size = UDim2.new(1, -6, 0, 26); b.Font = Enum.Font.GothamSemibold; b.TextSize = 11
			b.BackgroundColor3 = (selectedPlayer == p) and Color3.fromRGB(0, 180, 216) or Color3.fromRGB(30, 34, 48)
			b.TextColor3 = (selectedPlayer == p) and Color3.fromRGB(10, 12, 18) or Color3.fromRGB(230, 235, 245)
			b.Text = p.Name
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
			b.MouseButton1Click:Connect(function() selectedPlayer = p; refreshPlayers() end)
		end
	end
end
Players.PlayerAdded:Connect(refreshPlayers); Players.PlayerRemoving:Connect(refreshPlayers); refreshPlayers()

-- Bottom Custom Waypoint / Coordinate Teleport Bar
local tpBar = Instance.new("Frame", main)
tpBar.Size = UDim2.new(1, -16, 0, 34); tpBar.Position = UDim2.new(0, 8, 1, -42)
tpBar.BackgroundColor3 = Color3.fromRGB(20, 23, 33)
Instance.new("UICorner", tpBar).CornerRadius = UDim.new(0, 8)

local coordBox = Instance.new("TextBox", tpBar)
coordBox.Size = UDim2.new(1, -135, 1, -8); coordBox.Position = UDim2.new(0, 6, 0, 4)
coordBox.BackgroundColor3 = Color3.fromRGB(12, 14, 20); coordBox.Text = ""
coordBox.PlaceholderText = "X, Y, Z or Waypoint Name..."
coordBox.Font = Enum.Font.GothamSemibold; coordBox.TextSize = 12; coordBox.TextColor3 = Color3.new(1, 1, 1)
coordBox.ClearTextOnFocus = false
Instance.new("UICorner", coordBox).CornerRadius = UDim.new(0, 6)

local tpBtn = Instance.new("TextButton", tpBar)
tpBtn.Size = UDim2.new(0, 118, 1, -8); tpBtn.Position = UDim2.new(1, -124, 0, 4)
tpBtn.BackgroundColor3 = Color3.fromRGB(0, 225, 255); tpBtn.Text = "TP / SAVE"
tpBtn.Font = Enum.Font.GothamBlack; tpBtn.TextSize = 11; tpBtn.TextColor3 = Color3.fromRGB(10, 12, 18)
Instance.new("UICorner", tpBtn).CornerRadius = UDim.new(0, 6)

local tabBar = Instance.new("Frame", main)
tabBar.Size = UDim2.new(1, -160, 0, 28); tabBar.Position = UDim2.new(0, 150, 0, 45); tabBar.BackgroundTransparency = 1
local tLay = Instance.new("UIListLayout", tabBar); tLay.FillDirection = Enum.FillDirection.Horizontal; tLay.Padding = UDim.new(0, 5)

local area = Instance.new("ScrollingFrame", main)
area.Size = UDim2.new(1, -160, 1, -128); area.Position = UDim2.new(0, 150, 0, 78)
area.BackgroundColor3 = Color3.fromRGB(20, 23, 33); area.ScrollBarThickness = 3; area.AutomaticCanvasSize = Enum.AutomaticSize.Y
Instance.new("UICorner", area).CornerRadius = UDim.new(0, 8)
local grid = Instance.new("UIGridLayout", area); grid.CellSize = UDim2.new(0, 185, 0, 34); grid.CellPadding = UDim.new(0, 6, 0, 6)

local cats = {
	{N="Movement", K="M", I={"Fly Toggle","Noclip Toggle","Inf Jump","Speed (65)","Normal Speed","Jump (130)","Normal Jump","Low Gravity","Spin Toggle"}},
	{N="Teleports", K="T", I={"TP to Player","Save Spot","Load Spot","TP to Spawn","TP Sky (+250)","Click-TP Toggle"}},
	{N="World & Visuals", K="W", I={"Player ESP","Fullbright","Day Time","Night Time","Remove Fog","Open Doors (Local)","Close Doors (Local)"}},
	{N="Character", K="C", I={"Make Unflippable","Freeze Self","Unfreeze Self","Sit","Fling Self","Reset Char"}}
}
local tBtns = {}
local currentCat = cats[1]

local function loadCat(cat)
	currentCat = cat
	for _, c in ipairs(area:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
	for name, tb in pairs(tBtns) do
		tb.BackgroundColor3 = (name == cat.N) and Color3.fromRGB(0, 225, 255) or Color3.fromRGB(28, 32, 45)
		tb.TextColor3 = (name == cat.N) and Color3.fromRGB(10, 12, 18) or Color3.fromRGB(220, 225, 235)
	end

	local items = table.clone(cat.I)
	if cat.K == "T" then
		for wpName, _ in pairs(waypoints) do table.insert(items, "WP: " .. wpName) end
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("SpawnLocation") then table.insert(items, "Spawn: " .. obj.Name) end
		end
	end

	for _, act in ipairs(items) do
		local b = Instance.new("TextButton", area)
		b.BackgroundColor3 = Color3.fromRGB(32, 37, 52); b.Text = act; b.Font = Enum.Font.GothamBold
		b.TextSize = 12; b.TextColor3 = Color3.fromRGB(240, 245, 255)
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)

		b.MouseButton1Click:Connect(function()
			local _, h, r = getChar()
			if cat.K == "M" then
				if act == "Fly Toggle" then state.Fly = not state.Fly; b.Text = "Fly: " .. (state.Fly and "ON" or "OFF")
				elseif act == "Noclip Toggle" then state.Noclip = not state.Noclip; b.Text = "Noclip: " .. (state.Noclip and "ON" or "OFF")
				elseif act == "Inf Jump" then state.InfJump = not state.InfJump; b.Text = "Inf Jump: " .. (state.InfJump and "ON" or "OFF")
				elseif act == "Speed (65)" and h then h.WalkSpeed = 65
				elseif act == "Normal Speed" and h then h.WalkSpeed = 16
				elseif act == "Jump (130)" and h then h.UseJumpPower = true; h.JumpPower = 130
				elseif act == "Normal Jump" and h then h.UseJumpPower = true; h.JumpPower = 50
				elseif act == "Low Gravity" then state.LowGrav = not state.LowGrav; workspace.Gravity = state.LowGrav and 45 or 196.2
				elseif act == "Spin Toggle" then state.Spin = not state.Spin
				end
			elseif cat.K == "T" then
				if act == "TP to Player" and selectedPlayer and selectedPlayer.Character then
					local tr = selectedPlayer.Character:FindFirstChild("HumanoidRootPart")
					if tr then teleportTo(tr.CFrame * CFrame.new(0, 0, -4)) end
				elseif act == "Save Spot" and r then savedCFrame = r.CFrame; b.Text = "Spot Saved!"
				elseif act == "Load Spot" and savedCFrame then teleportTo(savedCFrame)
				elseif act == "TP to Spawn" then
					local sp = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
					if sp then teleportTo(sp.CFrame + Vector3.new(0, 4, 0)) end
				elseif act == "TP Sky (+250)" and r then teleportTo(r.CFrame + Vector3.new(0, 250, 0))
				elseif act == "Click-TP Toggle" then state.ClickTP = not state.ClickTP; b.Text = "Click-TP: " .. (state.ClickTP and "ON" or "OFF")
				elseif act:sub(1, 4) == "WP: " then
					local cf = waypoints[act:sub(5)]
					if cf then teleportTo(cf) end
				elseif act:sub(1, 7) == "Spawn: " then
					local sName = act:sub(8)
					for _, obj in ipairs(workspace:GetDescendants()) do
						if obj:IsA("SpawnLocation") and obj.Name == sName then teleportTo(obj.CFrame + Vector3.new(0, 4, 0)) break end
					end
				end
			elseif cat.K == "W" then
				if act == "Player ESP" then state.ESP = not state.ESP; toggleESP(state.ESP)
				elseif act == "Fullbright" then
					state.Fullbright = not state.Fullbright
					Lighting.Brightness = state.Fullbright and 3 or origLighting.Brightness
					Lighting.Ambient = state.Fullbright and Color3.new(1, 1, 1) or origLighting.Ambient
					Lighting.FogEnd = state.Fullbright and 1e5 or origLighting.FogEnd
				elseif act == "Day Time" then Lighting.ClockTime = 14
				elseif act == "Night Time" then Lighting.ClockTime = 0
				elseif act == "Remove Fog" then Lighting.FogEnd = 1e6
				elseif act:find("Doors") then
					local open = act:find("Open") ~= nil
					for _, d in ipairs(workspace:GetDescendants()) do
						if d:IsA("BasePart") and d.Name:lower():find("door") then d.Transparency = open and 0.7 or 0; d.CanCollide = not open end
					end
				end
			elseif cat.K == "C" then
				if act == "Make Unflippable" and h and r then
					h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false); h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
					local bg = r:FindFirstChild("AntiFlipGyro") or Instance.new("BodyGyro", r)
					bg.Name = "AntiFlipGyro"; bg.MaxTorque = Vector3.new(4e5, 0, 4e5); bg.P = 1e4; bg.CFrame = CFrame.new()
				elseif act == "Freeze Self" and r then r.Anchored = true
				elseif act == "Unfreeze Self" and r then r.Anchored = false
				elseif act == "Sit" and h then h.Sit = true
				elseif act == "Fling Self" and r then r.AssemblyLinearVelocity = Vector3.new(math.random(-150, 150), 300, math.random(-150, 150))
				elseif act == "Reset Char" and h then h.Health = 0
				end
			end
		end)
	end
end

tpBtn.MouseButton1Click:Connect(function()
	local txt = coordBox.Text
	local x, y, z = txt:match("([%-%.%d]+)[,%s]+([%-%.%d]+)[,%s]+([%-%.%d]+)")
	if x and y and z then
		teleportTo(CFrame.new(tonumber(x), tonumber(y), tonumber(z)))
	elseif txt ~= "" then
		local _, _, r = getChar()
		if r then
			waypoints[txt] = r.CFrame
			coordBox.Text = ""
			if currentCat.K == "T" then loadCat(currentCat) end
		end
	end
end)

for _, cat in ipairs(cats) do
	local tb = Instance.new("TextButton", tabBar)
	tb.Size = UDim2.new(0, 92, 1, 0); tb.BackgroundColor3 = Color3.fromRGB(28, 32, 45); tb.Text = cat.N
	tb.Font = Enum.Font.GothamBold; tb.TextSize = 10; tb.TextColor3 = Color3.fromRGB(220, 225, 235)
	Instance.new("UICorner", tb).CornerRadius = UDim.new(0, 6)
	tBtns[cat.N] = tb
	tb.MouseButton1Click:Connect(function() loadCat(cat) end)
end

loadCat(cats[1])
tog.MouseButton1Click:Connect(function() main.Visible = not main.Visible end)
cls.MouseButton1Click:Connect(function() main.Visible = false end)
