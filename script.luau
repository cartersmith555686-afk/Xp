local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local InsertService = game:GetService("InsertService")

local Tools = ServerStorage:FindFirstChild("AdminTools") or Instance.new("Folder", ServerStorage)
Tools.Name = "AdminTools"
local Vehicles = ServerStorage:FindFirstChild("AdminVehicles") or Instance.new("Folder", ServerStorage)
Vehicles.Name = "AdminVehicles"

local BANNED = {}

local GEAR_IDS = {
	["F3X"] = 144950355,
	["RPG"] = 32356064,
	["Super RPG"] = 90718505,
	["Pan"] = 24346755,
	["Fanta"] = 10472779,
	["Bomb"] = 11563251,
	["Fire Extinguisher"] = 31839411,
	["C4"] = 11999247
}

local function getTargets(sender, targetName)
	if targetName == "ALL" then return Players:GetPlayers() end
	if targetName == "OTHERS" then
		local t = {}
		for _, p in ipairs(Players:GetPlayers()) do if p ~= sender then table.insert(t, p) end end
		return t
	end
	local p = Players:FindFirstChild(targetName)
	return p and {p} or {}
end

local function toggleDoors(open)
	for _, d in ipairs(CollectionService:GetTagged("AdminDoor")) do
		if d:IsA("BasePart") then d.Transparency = open and 0.7 or 0; d.CanCollide = not open end
	end
end

local function toggleJail(target, jail)
	local tag = "AdminJail_" .. target.UserId
	local old = workspace:FindFirstChild(tag)
	if old then old:Destroy() end
	if not jail then return end
	local r = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
	if not r then return end
	local m = Instance.new("Model", workspace); m.Name = tag
	local cf = r.CFrame
	local specs = {
		{Vector3.new(8,1,8), Vector3.new(0,-3.5,0)}, {Vector3.new(8,1,8), Vector3.new(0,4.5,0)},
		{Vector3.new(8,8,1), Vector3.new(0,0.5,3.5)}, {Vector3.new(8,8,1), Vector3.new(0,0.5,-3.5)},
		{Vector3.new(1,8,8), Vector3.new(3.5,0.5,0)}, {Vector3.new(1,8,8), Vector3.new(-3.5,0.5,0)}
	}
	for _, s in ipairs(specs) do
		local p = Instance.new("Part", m); p.Anchored = true; p.Size = s[1]; p.CFrame = cf * CFrame.new(s[2])
		p.Material = Enum.Material.ForceField; p.Color = Color3.fromRGB(0, 225, 255); p.Transparency = 0.4
	end
end

local function insertById(sender, targs, rawId)
	local id = tonumber(tostring(rawId):match("%d+"))
	if not id then return false, "Invalid ID" end
	local ok, container = pcall(function() return InsertService:LoadAsset(id) end)
	if not ok or not container then return false, "Failed / Private" end

	local myRoot = sender.Character and sender.Character:FindFirstChild("HumanoidRootPart")
	local foundTool = container:IsA("Tool") and container or container:FindFirstChildWhichIsA("Tool", true)

	if foundTool then
		for _, t in ipairs(targs) do
			local bp = t:FindFirstChild("Backpack")
			if bp then foundTool:Clone().Parent = bp end
		end
		container:Destroy()
		return true, "Gave Tool #" .. id
	end

	for _, child in ipairs(container:GetChildren()) do
		child.Parent = workspace
		if myRoot then
			local cf = myRoot.CFrame * CFrame.new(0, 4, -12)
			if child:IsA("Model") then child:PivotTo(cf) elseif child:IsA("BasePart") then child.CFrame = cf end
		end
	end
	container:Destroy()
	return true, "Spawned #" .. id
end

local function giveNamedTool(sender, targs, key)
	local custom = Tools:FindFirstChild(key)
	if custom then
		for _, t in ipairs(targs) do
			local bp = t:FindFirstChild("Backpack")
			if bp then custom:Clone().Parent = bp end
		end
		return
	end
	local id = GEAR_IDS[key]
	if id then
		insertById(sender, targs, id)
	end
end

local function buildUI(player)
	local pgui = player:WaitForChild("PlayerGui")
	if pgui:FindFirstChild("NeonAdminPanel") then return end

	local target = player.Name
	local gui = Instance.new("ScreenGui", pgui)
	gui.Name = "NeonAdminPanel"; gui.ResetOnSpawn = false

	local tog = Instance.new("TextButton", gui)
	tog.Size = UDim2.new(0, 110, 0, 32); tog.Position = UDim2.new(0, 14, 0.5, -16)
	tog.BackgroundColor3 = Color3.fromRGB(18, 20, 28); tog.Text = "⚡ ADMIN"
	tog.Font = Enum.Font.GothamBold; tog.TextSize = 13; tog.TextColor3 = Color3.fromRGB(0, 225, 255)
	Instance.new("UICorner", tog).CornerRadius = UDim.new(0, 8)
	Instance.new("UIStroke", tog).Color = Color3.fromRGB(0, 225, 255)

	local main = Instance.new("Frame", gui)
	main.Size = UDim2.new(0, 560, 0, 405); main.Position = UDim2.new(0.5, -280, 0.5, -202)
	main.BackgroundColor3 = Color3.fromRGB(15, 17, 24); main.Active = true; main.Draggable = true
	Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
	Instance.new("UIStroke", main).Color = Color3.fromRGB(0, 225, 255)

	local hdr = Instance.new("Frame", main)
	hdr.Size = UDim2.new(1, 0, 0, 40); hdr.BackgroundColor3 = Color3.fromRGB(22, 25, 36)
	Instance.new("UICorner", hdr).CornerRadius = UDim.new(0, 12)

	local ttl = Instance.new("TextLabel", hdr)
	ttl.Size = UDim2.new(0.5, 0, 1, 0); ttl.Position = UDim2.new(0, 14, 0, 0); ttl.BackgroundTransparency = 1
	ttl.Text = "⚡ OVERLORD // " .. player.Name:upper(); ttl.Font = Enum.Font.GothamBlack; ttl.TextSize = 13
	ttl.TextColor3 = Color3.new(1, 1, 1); ttl.TextXAlignment = Enum.TextXAlignment.Left

	local f3xBtn = Instance.new("TextButton", hdr)
	f3xBtn.Size = UDim2.new(0, 110, 0, 26); f3xBtn.Position = UDim2.new(1, -148, 0.5, -13)
	f3xBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 216); f3xBtn.Text = "+ OWNER F3X"
	f3xBtn.Font = Enum.Font.GothamBold; f3xBtn.TextSize = 11; f3xBtn.TextColor3 = Color3.fromRGB(10, 12, 18)
	Instance.new("UICorner", f3xBtn).CornerRadius = UDim.new(0, 6)
	f3xBtn.MouseButton1Click:Connect(function()
		giveNamedTool(player, {player}, "F3X")
	end)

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
		local opts = {"ALL", "OTHERS"}
		for _, p in ipairs(Players:GetPlayers()) do table.insert(opts, p.Name) end
		for _, n in ipairs(opts) do
			local b = Instance.new("TextButton", side)
			b.Size = UDim2.new(1, -6, 0, 26); b.Font = Enum.Font.GothamSemibold; b.TextSize = 11
			b.BackgroundColor3 = (target == n) and Color3.fromRGB(0, 180, 216) or Color3.fromRGB(30, 34, 48)
			b.TextColor3 = (target == n) and Color3.fromRGB(10, 12, 18) or Color3.fromRGB(230, 235, 245)
			b.Text = (n == player.Name) and (n .. " (Me)") or n
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
			b.MouseButton1Click:Connect(function() target = n; refreshPlayers() end)
		end
	end
	Players.PlayerAdded:Connect(refreshPlayers); Players.PlayerRemoving:Connect(refreshPlayers); refreshPlayers()
	local idBar = Instance.new("Frame", main)
	idBar.Size = UDim2.new(1, -16, 0, 34); idBar.Position = UDim2.new(0, 8, 1, -42)
	idBar.BackgroundColor3 = Color3.fromRGB(20, 23, 33)
	Instance.new("UICorner", idBar).CornerRadius = UDim.new(0, 8)

	local idBox = Instance.new("TextBox", idBar)
	idBox.Size = UDim2.new(1, -135, 1, -8); idBox.Position = UDim2.new(0, 6, 0, 4)
	idBox.BackgroundColor3 = Color3.fromRGB(12, 14, 20); idBox.Text = ""
	idBox.PlaceholderText = "Enter Asset / Gear ID (e.g. 16688968)..."
	idBox.Font = Enum.Font.GothamSemibold; idBox.TextSize = 12; idBox.TextColor3 = Color3.new(1, 1, 1)
	idBox.ClearTextOnFocus = false
	Instance.new("UICorner", idBox).CornerRadius = UDim.new(0, 6)

	local idBtn = Instance.new("TextButton", idBar)
	idBtn.Size = UDim2.new(0, 118, 1, -8); idBtn.Position = UDim2.new(1, -124, 0, 4)
	idBtn.BackgroundColor3 = Color3.fromRGB(0, 225, 255); idBtn.Text = "SPAWN ID"
	idBtn.Font = Enum.Font.GothamBlack; idBtn.TextSize = 11; idBtn.TextColor3 = Color3.fromRGB(10, 12, 18)
	Instance.new("UICorner", idBtn).CornerRadius = UDim.new(0, 6)

	idBtn.MouseButton1Click:Connect(function()
		local ok, msg = insertById(player, getTargets(player, target), idBox.Text)
		idBtn.Text = msg
		idBtn.BackgroundColor3 = ok and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(220, 53, 69)
		task.delay(2, function()
			if idBtn.Parent then
				idBtn.Text = "SPAWN ID"
				idBtn.BackgroundColor3 = Color3.fromRGB(0, 225, 255)
			end
		end)
	end)

	local tabBar = Instance.new("Frame", main)
	tabBar.Size = UDim2.new(1, -160, 0, 28); tabBar.Position = UDim2.new(0, 150, 0, 45); tabBar.BackgroundTransparency = 1
	local tLay = Instance.new("UIListLayout", tabBar); tLay.FillDirection = Enum.FillDirection.Horizontal; tLay.Padding = UDim.new(0, 5)

	local area = Instance.new("ScrollingFrame", main)
	area.Size = UDim2.new(1, -160, 1, -128); area.Position = UDim2.new(0, 150, 0, 78)
	area.BackgroundColor3 = Color3.fromRGB(20, 23, 33); area.ScrollBarThickness = 3; area.AutomaticCanvasSize = Enum.AutomaticSize.Y
	Instance.new("UICorner", area).CornerRadius = UDim.new(0, 8)
	local grid = Instance.new("UIGridLayout", area); grid.CellSize = UDim2.new(0, 185, 0, 34); grid.CellPadding = UDim.new(0, 6, 0, 6)

	local cats = {
		{N="Chaos & Player", K="P", I={"Kill","Explode","Make Unflippable","God","UnGod","Heal","Respawn","Speed Boost","Jump Boost","Fling","Open Door","Close Door"}},
		{N="Moderation", K="M", I={"Kick","Server Ban","Unban All","Freeze","Unfreeze","Jail","Unjail","Bring","Goto"}},
		{N="Weapons & Items", K="W", I={"Owner F3X","Give RPG","Super RPG","Give Pan","Give Fanta","Give Bomb","Give Fire Extinguisher","Give C4"}},
		{N="Vehicles", K="V", I={"Insert Lambo","Insert Heli","Insert Motorcycle","Insert Drift Car","Insert Tank","Insert Taco Truck"}}
	}
	local tBtns = {}

	local function loadCat(cat)
		for _, c in ipairs(area:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		for name, tb in pairs(tBtns) do
			tb.BackgroundColor3 = (name == cat.N) and Color3.fromRGB(0, 225, 255) or Color3.fromRGB(28, 32, 45)
			tb.TextColor3 = (name == cat.N) and Color3.fromRGB(10, 12, 18) or Color3.fromRGB(220, 225, 235)
		end
		for _, act in ipairs(cat.I) do
			local b = Instance.new("TextButton", area)
			b.BackgroundColor3 = (act == "Kick" or act == "Server Ban") and Color3.fromRGB(135, 32, 44) or Color3.fromRGB(32, 37, 52)
			b.Text = act; b.Font = Enum.Font.GothamBold; b.TextSize = 12; b.TextColor3 = Color3.fromRGB(240, 245, 255)
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)

			b.MouseButton1Click:Connect(function()
				local targs = getTargets(player, target)
				local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if cat.K == "P" then
					if act == "Open Door" then toggleDoors(true) return elseif act == "Close Door" then toggleDoors(false) return end
					for _, t in ipairs(targs) do
						if act == "Respawn" then t:LoadCharacter() continue end
						local c = t.Character; local h = c and c:FindFirstChildOfClass("Humanoid"); local r = c and c:FindFirstChild("HumanoidRootPart")
						if h and r then
							if act == "Kill" then h.Health = 0
							elseif act == "Explode" then local e = Instance.new("Explosion", workspace); e.Position = r.Position
							elseif act == "God" then h.MaxHealth = math.huge; h.Health = math.huge
							elseif act == "UnGod" then h.MaxHealth = 100; h.Health = 100
							elseif act == "Heal" then h.Health = h.MaxHealth
							elseif act == "Make Unflippable" then
								h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false); h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
								local bg = r:FindFirstChild("AntiFlipGyro") or Instance.new("BodyGyro", r)
								bg.Name = "AntiFlipGyro"; bg.MaxTorque = Vector3.new(4e5, 0, 4e5); bg.P = 1e4; bg.CFrame = CFrame.new()
							elseif act == "Speed Boost" then h.WalkSpeed = (h.WalkSpeed == 16) and 65 or 16
							elseif act == "Jump Boost" then h.UseJumpPower = true; h.JumpPower = (h.JumpPower == 50) and 130 or 50
							elseif act == "Fling" then r.AssemblyLinearVelocity = Vector3.new(math.random(-200, 200), 350, math.random(-200, 200))
							end
						end
					end
				elseif cat.K == "M" then
					if act == "Unban All" then table.clear(BANNED) return end
					for _, t in ipairs(targs) do
						local r = t.Character and t.Character:FindFirstChild("HumanoidRootPart")
						if act == "Kick" then t:Kick("Kicked by an Admin.")
						elseif act == "Server Ban" then BANNED[t.UserId] = true; t:Kick("Banned from this server by an Admin.")
						elseif act == "Freeze" and r then r.Anchored = true
						elseif act == "Unfreeze" and r then r.Anchored = false
						elseif act == "Jail" then toggleJail(t, true)
						elseif act == "Unjail" then toggleJail(t, false)
						elseif act == "Bring" and r and myRoot then r.CFrame = myRoot.CFrame * CFrame.new(0, 0, -5)
						elseif act == "Goto" and r and myRoot then myRoot.CFrame = r.CFrame * CFrame.new(0, 0, -5)
						end
					end
				elseif cat.K == "W" then
					local map = {["Owner F3X"]="F3X",["Give RPG"]="RPG",["Super RPG"]="Super RPG",["Give Pan"]="Pan",["Give Fanta"]="Fanta",["Give Bomb"]="Bomb",["Give Fire Extinguisher"]="Fire Extinguisher",["Give C4"]="C4"}
					local key = map[act]
					if key then giveNamedTool(player, targs, key) end
				elseif cat.K == "V" then
					local map = {["Insert Lambo"]="Lambo",["Insert Heli"]="Heli",["Insert Motorcycle"]="Motorcycle",["Insert Drift Car"]="Drift Car",["Insert Tank"]="Tank",["Insert Taco Truck"]="Taco Truck"}
					local tpl = Vehicles:FindFirstChild(map[act] or "")
					if tpl and myRoot then
						local cl = tpl:Clone(); cl.Parent = workspace
						local cf = myRoot.CFrame * CFrame.new(0, 4, -14)
						if cl:IsA("Model") then cl:PivotTo(cf) elseif cl:IsA("BasePart") then cl.CFrame = cf end
					end
				end
			end)
		end
	end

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
end

Players.PlayerAdded:Connect(function(p)
	if BANNED[p.UserId] then p:Kick("You are banned from this server.") return end
	if not p.Character then p.CharacterAdded:Wait() end
	buildUI(p)
end)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(function()
		if not p.Character then p.CharacterAdded:Wait() end
		buildUI(p)
	end)
end
