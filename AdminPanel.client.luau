-- AdminPanel (LocalScript). Put in StarterPlayer > StarterPlayerScripts.
-- No RemoteEvents. Spawns, weapons and troll effects show only on your screen.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local RS = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local PPS = game:GetService("ProximityPromptService")

local me = Players.LocalPlayer
local mouse = me:GetMouse()

-- Empty = everyone can use it. Add UserIds to restrict, e.g. { [12345] = true }
local ALLOWED = {}
if next(ALLOWED) and not ALLOWED[me.UserId] then return end

local V3, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local folder = Instance.new("Folder")
folder.Name = "LocalAdminStuff"
folder.Parent = workspace

---------------- helpers ----------------
local function cam() return workspace.CurrentCamera end
local function char() return me.Character end
local function hum() return char() and char():FindFirstChildOfClass("Humanoid") end
local function root() return char() and char():FindFirstChild("HumanoidRootPart") end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function part(size, cf, color, parent, extra)
	local p = new("Part", {Size = size, CFrame = cf, Color = color, Anchored = true,
		CanCollide = false, Material = Enum.Material.SmoothPlastic}, nil)
	for k, v in pairs(extra or {}) do p[k] = v end
	p.Parent = parent or folder
	return p
end

-- remembers original values so they can be restored
local function patcher()
	local saved = {}
	local function set(obj, prop, value)
		saved[obj] = saved[obj] or {}
		if saved[obj][prop] == nil then saved[obj][prop] = {obj[prop]} end
		obj[prop] = value
	end
	local function restore()
		for obj, props in pairs(saved) do
			for prop, old in pairs(props) do pcall(function() obj[prop] = old[1] end) end
		end
		table.clear(saved)
	end
	return set, restore
end

local globalSet, globalRestore = patcher()

local function loop(signal, fn)
	local c = signal:Connect(fn)
	return function() c:Disconnect() end
end

local function every(seconds, fn)
	local alive = true
	task.spawn(function()
		while alive do fn() task.wait(seconds) end
	end)
	return function() alive = false end
end

local function tp(cf) if root() then root().CFrame = cf end end

---------------- GUI ----------------
local gui = new("ScreenGui", {Name = "AdminPanel", ResetOnSpawn = false, DisplayOrder = 50},
	me:WaitForChild("PlayerGui"))

local function corner(o) new("UICorner", {CornerRadius = UDim.new(0, 8)}, o) end

local function button(text, parent, props)
	local b = new("TextButton", {Text = text, BackgroundColor3 = rgb(40, 40, 52), TextColor3 = rgb(240, 240, 240),
		Font = Enum.Font.GothamMedium, TextSize = 13, TextWrapped = true, AutoButtonColor = true}, parent)
	for k, v in pairs(props or {}) do b[k] = v end
	corner(b)
	return b
end

local openBtn = button("⚡ PANEL", gui, {Size = UDim2.fromOffset(100, 36), Position = UDim2.new(0, 10, 0.5, -18)})
local openScale = new("UIScale", {}, openBtn)

local main = new("Frame", {Size = UDim2.fromOffset(560, 360), AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = rgb(22, 22, 30), Visible = false, Active = true}, gui)
corner(main)
local scale = new("UIScale", {}, main)

local status = new("TextBox", {Size = UDim2.new(1, -230, 0, 32), Position = UDim2.fromOffset(10, 4),
	BackgroundTransparency = 1, Text = "Admin Panel", TextColor3 = rgb(255, 210, 80), Font = Enum.Font.GothamBold,
	TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, TextEditable = false}, main)
local function say(t) status.Text = t end

local targetBtn = button("Target: none", main, {Size = UDim2.fromOffset(170, 28), Position = UDim2.new(1, -214, 0, 6)})
local closeBtn = button("X", main, {Size = UDim2.fromOffset(32, 28), Position = UDim2.new(1, -38, 0, 6),
	BackgroundColor3 = rgb(180, 50, 60)})

openBtn.Activated:Connect(function() main.Visible = not main.Visible end)
closeBtn.Activated:Connect(function() main.Visible = false end)

local function rescale()
	local v = gui.AbsoluteSize
	scale.Scale = math.min(1, (v.X - 16) / 560, (v.Y - 16) / 360)
	openScale.Scale = math.clamp(v.Y / 500, 0.8, 1)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
rescale()

local target
targetBtn.Activated:Connect(function()
	local list = Players:GetPlayers()
	table.remove(list, table.find(list, me))
	local i = table.find(list, target) or 0
	target = list[i + 1]
	targetBtn.Text = "Target: " .. (target and target.DisplayName or "none")
end)

local function tchar()
	local c = target and target.Character
	if c and c:FindFirstChild("HumanoidRootPart") then return c, c.HumanoidRootPart end
	say("Pick a target first (top button)")
end

local side = new("Frame", {Size = UDim2.new(0, 110, 1, -46), Position = UDim2.fromOffset(6, 40),
	BackgroundTransparency = 1}, main)
new("UIListLayout", {Padding = UDim.new(0, 4)}, side)

local pages = {}
local function tab(name)
	local page = new("ScrollingFrame", {Size = UDim2.new(1, -128, 1, -46), Position = UDim2.fromOffset(122, 40),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = #pages == 0}, main)
	new("UIGridLayout", {CellSize = UDim2.fromOffset(138, 36), CellPadding = UDim2.fromOffset(5, 5)}, page)
	table.insert(pages, page)
	button(name, side, {Size = UDim2.new(1, 0, 0, 34)}).Activated:Connect(function()
		for _, p in ipairs(pages) do p.Visible = p == page end
	end)
	return page
end

local function B(page, name, fn)
	button(name, page).Activated:Connect(function()
		local ok, err = pcall(fn)
		if not ok then say("Error: " .. tostring(err)) warn(err) end
	end)
end

-- toggle: fn() turns it on and returns a function that turns it off
local active = {}
local function T(page, name, fn)
	local b = button(name, page)
	local function off()
		if active[b] then
			pcall(active[b].stop)
			active[b] = nil
			b.BackgroundColor3 = rgb(40, 40, 52)
		end
	end
	b.Activated:Connect(function()
		if active[b] then off() return end
		local ok, stop = pcall(fn)
		if ok and stop then
			active[b] = {stop = stop, off = off}
			b.BackgroundColor3 = rgb(40, 140, 80)
		elseif not ok then say("Error: " .. tostring(stop)) warn(stop) end
	end)
end

local function allOff()
	local list = {}
	for _, a in pairs(active) do table.insert(list, a.off) end
	for _, off in ipairs(list) do off() end
end
me.CharacterRemoving:Connect(allOff)

---------------- 1. MOVEMENT ----------------
local move = tab("Movement")

local function flyMode(speed)
	local r, h = root(), hum()
	local bv = new("BodyVelocity", {MaxForce = V3(1, 1, 1) * 1e6, Velocity = V3()}, r)
	local bg = new("BodyGyro", {MaxTorque = V3(1, 1, 1) * 1e6, P = 1e4}, r)
	h.PlatformStand = true
	local stop = loop(RunService.RenderStepped, function()
		local look, d = cam().CFrame.LookVector, h.MoveDirection
		local flat = V3(look.X, 0, look.Z)
		if flat.Magnitude > 0 then flat = flat.Unit end
		bv.Velocity = (d + V3(0, look.Y * d:Dot(flat), 0)) * speed
		bg.CFrame = cam().CFrame
	end)
	return function() stop() bv:Destroy() bg:Destroy() h.PlatformStand = false end
end

local function noclip()
	local set, restore = patcher()
	local stop = loop(RunService.Stepped, function()
		if not char() then return end
		for _, p in ipairs(char():GetDescendants()) do
			if p:IsA("BasePart") and p.CanCollide then set(p, "CanCollide", false) end
		end
	end)
	return function() stop() restore() end
end

-- invisible platform that follows you (spider/water/swim helpers)
local function platform(shouldShow)
	local p = part(V3(6, 1, 6), CF(0, -1000, 0), rgb(0, 170, 255), folder, {Transparency = 1})
	local stop = loop(RunService.Heartbeat, function()
		local r, h = root(), hum()
		if not r then return end
		local feet = r.Position.Y - h.HipHeight - r.Size.Y / 2
		local y = shouldShow(r, h, feet)
		p.CanCollide = y ~= nil
		if y then p.CFrame = CF(r.Position.X, y - 0.5, r.Position.Z) end
	end)
	return function() stop() p:Destroy() end
end

T(move, "Fly", function() return flyMode(60) end)
T(move, "Super Fly", function() return flyMode(180) end)
T(move, "Noclip", noclip)
T(move, "Inf Jump", function()
	return loop(UIS.JumpRequest, function() if hum() then hum():ChangeState(Enum.HumanoidStateType.Jumping) end end)
end)
T(move, "Auto BHop", function()
	return loop(RunService.Heartbeat, function()
		local h = hum()
		if h and h.MoveDirection.Magnitude > 0 and h.FloorMaterial ~= Enum.Material.Air then h.Jump = true end
	end)
end)
T(move, "Spider Climb", function()
	return loop(RunService.Heartbeat, function()
		local r, h = root(), hum()
		if not r or h.MoveDirection.Magnitude == 0 then return end
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = {char(), folder}
		if workspace:Raycast(r.Position, h.MoveDirection * 3, params) then
			r.AssemblyLinearVelocity = V3(r.AssemblyLinearVelocity.X, 30, r.AssemblyLinearVelocity.Z)
		end
	end)
end)
T(move, "Air Swim", function()
	local h, old = hum(), workspace.Gravity
	workspace.Gravity = 0
	h:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
	local stop = loop(RunService.Heartbeat, function()
		h:ChangeState(Enum.HumanoidStateType.Swimming)
		if h.MoveDirection.Magnitude == 0 and not h.Jump then root().AssemblyLinearVelocity = V3() end
	end)
	return function()
		stop() workspace.Gravity = old
		h:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
		h:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end)
T(move, "Walk on Water", function()
	return platform(function(r, _, feet)
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = {char(), folder}
		params.IgnoreWater = false
		local hit = workspace:Raycast(r.Position, V3(0, -12, 0), params)
		if hit and hit.Material == Enum.Material.Water and feet >= hit.Position.Y - 1 then return hit.Position.Y end
	end)
end)
T(move, "Air Walk", function()
	local y
	return platform(function(_, _, feet) y = y or feet return y end)
end)
B(move, "Dash Forward", function() tp(root().CFrame + root().CFrame.LookVector * 30) end)
B(move, "Super Jump", function() root().AssemblyLinearVelocity = V3(0, 150, 0) end)
for _, s in ipairs({16, 32, 60, 120}) do
	B(move, "Speed " .. s, function() hum().WalkSpeed = s end)
end
for _, j in ipairs({50, 100, 200}) do
	B(move, "Jump " .. j, function() hum().UseJumpPower = true hum().JumpPower = j end)
end

---------------- 2. TELEPORTS ----------------
local tele = tab("Teleports")
local saved, waypoints, wpIndex, spawnIndex = nil, {}, 0, 0

local function tpTarget(offset)
	local _, r = tchar()
	if r then tp(r.CFrame * offset) end
end
B(tele, "TP to Target", function() tpTarget(CF(3, 0, 0)) end)
B(tele, "TP Behind", function() tpTarget(CF(0, 0, 4)) end)
B(tele, "TP Above", function() tpTarget(CF(0, 8, 0)) end)
B(tele, "Save Spot", function() saved = root().CFrame say("Spot saved") end)
B(tele, "Load Spot", function() if saved then tp(saved) end end)
B(tele, "Add Waypoint", function() table.insert(waypoints, root().CFrame) say("Waypoint " .. #waypoints) end)
B(tele, "Next Waypoint", function()
	if #waypoints > 0 then wpIndex = wpIndex % #waypoints + 1 tp(waypoints[wpIndex]) say("Waypoint " .. wpIndex) end
end)
B(tele, "Clear Waypoints", function() table.clear(waypoints) end)

local coords = new("TextBox", {PlaceholderText = "X, Y, Z", Text = "", BackgroundColor3 = rgb(10, 10, 14),
	TextColor3 = rgb(255, 255, 255), ClearTextOnFocus = false, TextSize = 13}, tele)
B(tele, "Go to Coords", function()
	local x, y, z = coords.Text:match("(-?[%d%.]+)[%s,]+(-?[%d%.]+)[%s,]+(-?[%d%.]+)")
	if x then tp(CF(tonumber(x), tonumber(y), tonumber(z))) else say("Type: X, Y, Z") end
end)
B(tele, "Next Spawn", function()
	local list = {}
	for _, s in ipairs(workspace:GetDescendants()) do
		if s:IsA("SpawnLocation") then table.insert(list, s) end
	end
	if #list > 0 then spawnIndex = spawnIndex % #list + 1 tp(list[spawnIndex].CFrame + V3(0, 5, 0)) end
end)
B(tele, "Sky TP", function()
	tp(root().CFrame + V3(0, 500, 0))
	local p = part(V3(60, 1, 60), root().CFrame - V3(0, 4, 0), rgb(120, 180, 255), folder, {CanCollide = true})
	Debris:AddItem(p, 120)
end)
T(tele, "Void Saver", function()
	local safe = root().CFrame
	return loop(RunService.Heartbeat, function()
		local r, h = root(), hum()
		if not r then return end
		if h.FloorMaterial ~= Enum.Material.Air then safe = r.CFrame end
		if r.Position.Y < workspace.FallenPartsDestroyHeight + 60 then
			r.AssemblyLinearVelocity = V3()
			tp(safe + V3(0, 3, 0))
		end
	end)
end)
T(tele, "Click-TP", function()
	return loop(mouse.Button1Down, function()
		if mouse.Target then tp(CF(mouse.Hit.Position + V3(0, 4, 0))) end
	end)
end)

---------------- 3. VISUALS ----------------
local vis = tab("Visuals")

local function perPlayer(make)
	local made = {}
	local stop = every(1, function()
		for _, p in ipairs(Players:GetPlayers()) do
			local c = p.Character
			if p ~= me and c and c:FindFirstChild("Head") and not (made[p] and made[p].Adornee and made[p].Adornee:IsDescendantOf(workspace)) then
				if made[p] then made[p]:Destroy() end
				made[p] = make(p, c)
			end
		end
	end)
	return function() stop() for _, o in pairs(made) do o:Destroy() end end
end

T(vis, "Player ESP", function()
	return perPlayer(function(_, c)
		return new("Highlight", {Adornee = c, FillColor = rgb(255, 60, 60), FillTransparency = 0.6}, gui)
	end)
end)
T(vis, "Name Tags ESP", function()
	return perPlayer(function(p, c)
		local bb = new("BillboardGui", {Adornee = c.Head, Size = UDim2.fromOffset(160, 24),
			StudsOffset = V3(0, 2.5, 0), AlwaysOnTop = true}, gui)
		new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = p.DisplayName,
			TextColor3 = rgb(255, 255, 0), TextStrokeTransparency = 0, TextSize = 14}, bb)
		return bb
	end)
end)
T(vis, "X-Ray", function()
	local set, restore = patcher()
	for _, p in ipairs(workspace:GetDescendants()) do
		if p:IsA("BasePart") and not p:IsA("Terrain") and not p.Parent:FindFirstChildOfClass("Humanoid") then
			set(p, "LocalTransparencyModifier", 0.7)
		end
	end
	return restore
end)
T(vis, "Fullbright", function()
	local set, restore = patcher()
	set(Lighting, "Brightness", 3)
	set(Lighting, "Ambient", rgb(200, 200, 200))
	set(Lighting, "GlobalShadows", false)
	set(Lighting, "FogEnd", 1e6)
	return restore
end)
T(vis, "Head Flashlight", function()
	local l = new("SpotLight", {Brightness = 5, Range = 60, Angle = 70}, char().Head)
	return function() l:Destroy() end
end)
T(vis, "Hide Others", function()
	local set, restore = patcher()
	local stop = loop(RunService.RenderStepped, function()
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= me and p.Character then
				for _, d in ipairs(p.Character:GetDescendants()) do
					if d:IsA("BasePart") then set(d, "LocalTransparencyModifier", 1) end
				end
			end
		end
	end)
	return function() stop() restore() end
end)
for _, t in ipairs({{"Day", 14}, {"Sunset", 18}, {"Night", 0}}) do
	B(vis, t[1], function() globalSet(Lighting, "ClockTime", t[2]) end)
end
B(vis, "No Fog", function() globalSet(Lighting, "FogEnd", 1e6) end)
for _, f in ipairs({70, 90, 120}) do
	B(vis, "FOV " .. f, function() cam().FieldOfView = f end)
end

---------------- 4. CAMERA & TARGET ----------------
local camTab = tab("Camera")
local function follow(fn)
	if not tchar() then return nil end
	local who = target
	return loop(RunService.RenderStepped, function()
		local c = who.Character
		if c and c:FindFirstChild("HumanoidRootPart") then fn(c.HumanoidRootPart, c) end
	end)
end
local function backToMe() cam().CameraType = Enum.CameraType.Custom cam().CameraSubject = hum() end

T(camTab, "Spectate", function()
	local stop = follow(function(_, c) cam().CameraSubject = c:FindFirstChildOfClass("Humanoid") end)
	return stop and function() stop() backToMe() end
end)
T(camTab, "Orbit Target", function()
	local a = 0
	local stop = follow(function(r)
		a += 0.02
		cam().CameraType = Enum.CameraType.Scriptable
		cam().CFrame = CFrame.lookAt(r.Position + V3(math.cos(a) * 12, 5, math.sin(a) * 12), r.Position)
	end)
	return stop and function() stop() backToMe() end
end)
T(camTab, "Attach", function() return follow(function(r) tp(r.CFrame * CF(0, 0, 3)) end) end)
T(camTab, "Look At", function()
	return follow(function(r)
		cam().CFrame = CFrame.lookAt(cam().CFrame.Position, r.Position)
	end)
end)
T(camTab, "3rd Person Unlock", function()
	local set, restore = patcher()
	set(me, "CameraMode", Enum.CameraMode.Classic)
	set(me, "CameraMaxZoomDistance", 500)
	return restore
end)
T(camTab, "Noclip Camera", function()
	local set, restore = patcher()
	set(me, "DevCameraOcclusionMode", Enum.DevCameraOcclusionMode.Invisicam)
	return restore
end)
B(camTab, "Reset Camera", backToMe)

---------------- 5. CHARACTER ----------------
local chr = tab("Character")
local function myParts(fn)
	for _, d in ipairs(char():GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then fn(d) end
	end
end

T(chr, "Unflippable", function()
	local h = hum()
	local states = {Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll}
	for _, s in ipairs(states) do h:SetStateEnabled(s, false) end
	return function() for _, s in ipairs(states) do h:SetStateEnabled(s, true) end end
end)
T(chr, "Rainbow Body", function()
	local set, restore = patcher()
	local stop = loop(RunService.RenderStepped, function()
		local c = Color3.fromHSV(os.clock() % 5 / 5, 1, 1)
		myParts(function(p) set(p, "Color", c) end)
	end)
	return function() stop() restore() end
end)
T(chr, "Neon Trail", function()
	local r = root()
	local a = new("Attachment", {Position = V3(0, 1, 0)}, r)
	local b = new("Attachment", {Position = V3(0, -1, 0)}, r)
	local t = new("Trail", {Attachment0 = a, Attachment1 = b, LightEmission = 1, Lifetime = 1,
		Color = ColorSequence.new(rgb(0, 255, 255), rgb(255, 0, 255))}, r)
	return function() t:Destroy() a:Destroy() b:Destroy() end
end)
T(chr, "Forcefield", function()
	local f = new("ForceField", {}, char())
	return function() f:Destroy() end
end)
local function fade(amount)
	return function()
		local set, restore = patcher()
		local stop = loop(RunService.RenderStepped, function()
			myParts(function(p) set(p, "LocalTransparencyModifier", amount) end)
		end)
		return function() stop() restore() end
	end
end
T(chr, "Ghost", fade(0.6))
T(chr, "Local Invisible", fade(1))
T(chr, "Freeze", function()
	local r = root()
	r.Anchored = true
	return function() r.Anchored = false end
end)
B(chr, "Sit", function() hum().Sit = true end)
T(chr, "Lay Down", function()
	local h = hum()
	h.PlatformStand = true
	tp(root().CFrame * CFrame.Angles(math.rad(90), 0, 0))
	return function() h.PlatformStand = false h:ChangeState(Enum.HumanoidStateType.GettingUp) end
end)
T(chr, "Spin", function()
	local s = new("BodyAngularVelocity", {AngularVelocity = V3(0, 25, 0), MaxTorque = V3(0, 1e6, 0)}, root())
	return function() s:Destroy() end
end)
T(chr, "Unkillable", function()
	say("Blocks touch killers only, not server damage")
	local set, restore = patcher()
	local stop = loop(RunService.Stepped, function()
		myParts(function(p) set(p, "CanTouch", false) end)
		if root() then set(root(), "CanTouch", false) end
	end)
	return function() stop() restore() end
end)

---------------- 6. WORLD & TOOLS ----------------
local world = tab("World/Tools")
for _, g in ipairs({{"Gravity Moon", 35}, {"Gravity Low", 90}, {"Gravity Normal", 196.2}, {"Gravity Heavy", 400}}) do
	B(world, g[1], function() workspace.Gravity = g[2] end)
end

local doorSet, doorRestore = patcher()
local function doors(open)
	if not open then doorRestore() return end
	local n = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			local model = d:FindFirstAncestorOfClass("Model")
			if d.Name:lower():find("door") or (model and model.Name:lower():find("door")) then
				doorSet(d, "CanCollide", false)
				doorSet(d, "Transparency", 0.8)
				n += 1
			end
		end
	end
	say("Opened " .. n .. " door parts")
end
B(world, "Open All Doors", function() doors(true) end)
B(world, "Close All Doors", function() doors(false) end)
B(world, "Delete Touch Killers", function()
	local n = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		local name = d.Name:lower()
		if d:IsA("BasePart") and (name:find("kill") or name:find("lava")) then d:Destroy() n += 1 end
	end
	say("Removed " .. n)
end)
B(world, "Platform", function()
	part(V3(10, 1, 10), CF(root().Position - V3(0, 3.5, 0)), rgb(80, 200, 120), folder, {CanCollide = true})
end)
B(world, "Stairs", function()
	local base = root().CFrame
	for i = 1, 20 do
		part(V3(8, 1, 3), base * CF(0, -3 + i, -i * 3), rgb(200, 160, 90), folder, {CanCollide = true})
	end
end)
B(world, "Clear Local Items", function() folder:ClearAllChildren() end)
T(world, "Auto-Click Tool", function()
	return every(0.1, function()
		local t = char() and char():FindFirstChildOfClass("Tool")
		if t then t:Activate() end
	end)
end)
B(world, "Equip All", function()
	for _, t in ipairs(me.Backpack:GetChildren()) do
		if t:IsA("Tool") then t.Parent = char() end
	end
end)
B(world, "Unequip All", function() hum():UnequipTools() end)
B(world, "Grab RS Tools", function()
	local n = 0
	for _, t in ipairs(RS:GetDescendants()) do
		if t:IsA("Tool") then t:Clone().Parent = me.Backpack n += 1 end
	end
	say("Copied " .. n .. " tools (local)")
end)

---------------- 7. FUN & TROLL (your screen only) ----------------
local fun = tab("Fun/Troll")

local function boom(pos)
	new("Explosion", {Position = pos, BlastPressure = 0, BlastRadius = 8, DestroyJointRadiusPercent = 0}, folder)
end
local function hideModel(m, seconds)
	local set, restore = patcher()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then set(d, "Transparency", 1) end
	end
	task.delay(seconds, restore)
end
local function ragdollCopy(c, color)
	c.Archivable = true
	local copy = c:Clone()
	for _, d in ipairs(copy:GetDescendants()) do
		if d:IsA("Script") or d:IsA("LocalScript") then d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = true
			if color then d.Color = color end
		end
	end
	copy.Parent = folder
	Debris:AddItem(copy, 4)
	return copy
end

B(fun, "Kill (local)", function()
	local c = tchar()
	if c then ragdollCopy(c):BreakJoints() hideModel(c, 4) end
end)
B(fun, "Explode (local)", function()
	local c, r = tchar()
	if c then
		local copy = ragdollCopy(c)
		copy:BreakJoints()
		for _, d in ipairs(copy:GetDescendants()) do
			if d:IsA("BasePart") then d.AssemblyLinearVelocity = V3(math.random(-40, 40), 60, math.random(-40, 40)) end
		end
		boom(r.Position)
		hideModel(c, 4)
	end
end)
T(fun, "Control (puppet)", function()
	local c, r = tchar()
	if not c then return nil end
	c.Archivable = true
	local copy = c:Clone()
	for _, d in ipairs(copy:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then d:Destroy()
		elseif d:IsA("BasePart") then d.Anchored = d.Name == "HumanoidRootPart" d.CanCollide = false end
	end
	copy.Parent = folder
	hideModel(c, 30)
	local offset = r.Position - root().Position
	local stop = loop(RunService.RenderStepped, function()
		if root() then copy:PivotTo(root().CFrame + offset) end
	end)
	cam().CameraSubject = copy:FindFirstChildOfClass("Humanoid")
	return function() stop() copy:Destroy() backToMe() end
end)
B(fun, "Skibidi Toilet", function()
	local c, r = tchar()
	c, r = c or char(), r or root()
	local m = new("Model", {}, folder)
	local white = rgb(245, 245, 245)
	local base = CF(r.Position - V3(0, 2, 0))
	part(V3(3, 2, 3), base, white, m)
	part(V3(3, 3, 1), base * CF(0, 2, 2), white, m)
	local head = c:FindFirstChild("Head")
	local h = head and part(V3(2, 2, 2), base * CF(0, 2.5, 0), head.Color, m, {Shape = Enum.PartType.Ball})
	hideModel(c, 8)
	local stop = loop(RunService.RenderStepped, function()
		if h then h.CFrame = base * CF(math.sin(os.clock() * 8), 2.5, 0) end
	end)
	task.delay(8, function() stop() m:Destroy() end)
end)
B(fun, "Grimace Shake", function()
	local c = tchar() or char()
	local r = c.HumanoidRootPart
	local cup = part(V3(1, 1.6, 1), r.CFrame * CF(0, 0.5, -1.5), rgb(130, 40, 200))
	task.delay(1.5, function()
		cup:Destroy()
		local copy = ragdollCopy(c, rgb(130, 40, 200))
		copy:BreakJoints()
		hideModel(c, 4)
	end)
end)
B(fun, "Confetti", function()
	for _ = 1, 80 do
		local p = part(V3(0.4, 0.1, 0.4), root().CFrame + V3(math.random(-8, 8), math.random(5, 14), math.random(-8, 8)),
			Color3.fromHSV(math.random(), 1, 1), folder, {Anchored = false})
		Debris:AddItem(p, 4)
	end
end)
T(fun, "Disco", function()
	local set, restore = patcher()
	local stop = every(0.25, function() set(Lighting, "Ambient", Color3.fromHSV(math.random(), 1, 1)) end)
	return function() stop() restore() end
end)
B(fun, "Fireworks", function()
	for i = 1, 6 do
		task.delay(i * 0.3, function()
			if root() then boom(root().Position + V3(math.random(-20, 20), 30, math.random(-20, 20))) end
		end)
	end
end)

local currentEmote
local function emote(r15, r6)
	local h = hum()
	if currentEmote then currentEmote:Stop() end
	local a = new("Animation", {AnimationId = "rbxassetid://" .. (h.RigType == Enum.HumanoidRigType.R15 and r15 or r6)}, nil)
	currentEmote = h:WaitForChild("Animator"):LoadAnimation(a)
	currentEmote.Priority = Enum.AnimationPriority.Action
	currentEmote:Play()
end
B(fun, "Dance 1", function() emote(507771019, 182435998) end)
B(fun, "Dance 2", function() emote(507776043, 182436842) end)
B(fun, "Dance 3", function() emote(507777268, 182436935) end)
B(fun, "Wave", function() emote(507770239, 128777973) end)
B(fun, "Cheer", function() emote(507770677, 129423030) end)
B(fun, "Laugh", function() emote(507770818, 129423131) end)
B(fun, "Stop Emote", function() if currentEmote then currentEmote:Stop() end end)

---------------- 8. SPAWNS, WEAPONS, UTILITY ----------------
local extra = tab("Spawns/Utility")

-- Vehicles drive by moving your character, so they work on PC and mobile
local ride
local function stopRide() if ride then ride() ride = nil end end
local function vehicle(name, color, size, speed, decorate)
	stopRide()
	local m = new("Model", {Name = name}, folder)
	local body = part(size, CF(), color, m)
	m.PrimaryPart = body
	local function add(s, offset, col, shape)
		return part(s, offset, col, m, shape and {Shape = shape})
	end
	for _, x in ipairs({-1, 1}) do
		for _, z in ipairs({-1, 1}) do
			add(V3(1, 2, 2), CF(x * size.X / 2, -size.Y / 2, z * size.Z / 3), rgb(20, 20, 20), Enum.PartType.Cylinder)
		end
	end
	decorate(add, size)
	local pos, look = root().Position, root().CFrame.LookVector * V3(1, 0, 1)
	local heli = name == "Heli"
	local stop = loop(RunService.RenderStepped, function(dt)
		local h, r = hum(), root()
		if not r then return end
		local d = h.MoveDirection
		if d.Magnitude > 0 then
			look = look:Lerp(d, name == "Drift Car" and 0.04 or 0.15)
			pos += d * speed * dt
		end
		if heli then pos += V3(0, cam().CFrame.LookVector.Y * d.Magnitude * speed * dt, 0) end
		local cf = CFrame.lookAt(pos, pos + look)
		m:PivotTo(cf)
		h.Sit = true
		r.CFrame = cf + V3(0, size.Y / 2 + 1.5, 0)
		r.AssemblyLinearVelocity = V3()
	end)
	ride = function() stop() m:Destroy() if hum() then hum().Sit = false end end
	say("Riding " .. name .. ". Tap Exit Vehicle to leave")
end
me.CharacterRemoving:Connect(stopRide)

B(extra, "Insert Tank", function()
	vehicle("Tank", rgb(75, 95, 50), V3(8, 2, 11), 25, function(add)
		add(V3(5, 2, 5), CF(0, 2, 1), rgb(65, 85, 45))
		add(V3(1, 1, 8), CF(0, 2, -5), rgb(40, 50, 30))
	end)
end)
B(extra, "Insert Lambo", function()
	vehicle("Lambo", rgb(255, 200, 0), V3(6, 1.5, 11), 90, function(add)
		add(V3(5, 1.2, 4), CF(0, 1.3, 1), rgb(30, 30, 40))
		add(V3(6, 0.3, 1), CF(0, 1.8, 5), rgb(255, 200, 0))
	end)
end)
B(extra, "Insert Heli", function()
	vehicle("Heli", rgb(40, 90, 200), V3(5, 3, 8), 60, function(add)
		add(V3(1, 1, 7), CF(0, 0, 7), rgb(40, 90, 200))
		add(V3(18, 0.2, 1), CF(0, 6, 0), rgb(20, 20, 20))
	end)
end)
B(extra, "Insert Motorcycle", function()
	vehicle("Motorcycle", rgb(200, 30, 30), V3(1.2, 1.2, 6), 75, function(add)
		add(V3(3, 0.3, 0.3), CF(0, 1.5, -2), rgb(30, 30, 30))
	end)
end)
B(extra, "Drift Car", function()
	vehicle("Drift Car", rgb(150, 40, 220), V3(6, 1.5, 10), 70, function(add)
		add(V3(5, 1.5, 4), CF(0, 1.4, 0), rgb(230, 230, 230))
	end)
end)
B(extra, "Taco Truck", function()
	vehicle("Taco Truck", rgb(240, 240, 220), V3(7, 6, 12), 35, function(add)
		add(V3(7.2, 1, 8), CF(0, 0.5, 1), rgb(230, 80, 40))
		add(V3(2, 2, 4), CF(0, 4, 1), rgb(240, 190, 70), Enum.PartType.Cylinder)
	end)
end)
B(extra, "Exit Vehicle", stopRide)
B(extra, "Spawn Tiger", function()
	local m = new("Model", {Name = "Tiger"}, folder)
	local orange, black = rgb(230, 130, 30), rgb(25, 25, 25)
	m.PrimaryPart = part(V3(2.5, 2, 5), CF(), orange, m)
	part(V3(2, 2, 2), CF(0, 1, -3), orange, m)
	for z = -1.5, 1.5, 1.5 do part(V3(2.6, 2.1, 0.4), CF(0, 0, z), black, m) end
	for _, x in ipairs({-0.8, 0.8}) do
		for _, z in ipairs({-2, 2}) do part(V3(0.7, 2, 0.7), CF(x, -2, z), orange, m) end
	end
	local pos = root().Position + V3(6, 0, 0)
	m:PivotTo(CF(pos))
	local c
	c = RunService.Heartbeat:Connect(function(dt)
		if not m.Parent then c:Disconnect() return end
		if not root() then return end
		local goal = V3(root().Position.X, root().Position.Y, root().Position.Z)
		if (goal - pos).Magnitude > 7 then
			pos += (goal - pos).Unit * 14 * dt
			m:PivotTo(CFrame.lookAt(pos, V3(goal.X, pos.Y, goal.Z)))
		end
	end)
end)

local function giveTool(name, size, color, onUse)
	local t = new("Tool", {Name = name, CanBeDropped = false}, nil)
	part(size, CF(), color, t, {Name = "Handle", Anchored = false})
	local ready = true
	t.Activated:Connect(function()
		if not ready then return end
		ready = false
		onUse(t)
		task.wait(0.4)
		ready = true
	end)
	t.Parent = me.Backpack
	say(name .. " added to backpack")
end
local function rocket(power)
	return function(t)
		local start = t.Handle.Position
		local dir = (mouse.Hit.Position - start).Unit
		local p = part(V3(0.6, 0.6, 2), CFrame.lookAt(start, start + dir), rgb(60, 60, 60))
		local travelled, c = 0, nil
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = {char(), folder}
		c = RunService.Heartbeat:Connect(function(dt)
			local step = dir * 120 * dt
			local hit = workspace:Raycast(p.Position, step, params)
			travelled += step.Magnitude
			p.CFrame += step
			if hit or travelled > 500 then
				c:Disconnect()
				for i = 1, power do boom(p.Position + V3((i - 1) * 4, 0, 0)) end
				p:Destroy()
			end
		end)
	end
end
local function whack(t)
	local grip = t.Grip
	t.Grip = grip * CFrame.Angles(math.rad(-80), 0, 0)
	for _, p in ipairs(Players:GetPlayers()) do
		local r = p ~= me and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r and root() and (r.Position - root().Position).Magnitude < 7 then
			local copy = ragdollCopy(p.Character)
			copy:BreakJoints()
			hideModel(p.Character, 4)
		end
	end
	task.wait(0.15)
	t.Grip = grip
end
B(extra, "Give RPG", function() giveTool("RPG", V3(1, 1, 4), rgb(70, 90, 60), rocket(1)) end)
B(extra, "Super RPG", function() giveTool("Super RPG", V3(1.4, 1.4, 5), rgb(200, 40, 40), rocket(6)) end)
B(extra, "Give Pan", function() giveTool("Pan", V3(2, 0.3, 3), rgb(50, 50, 55), whack) end)
B(extra, "Give Bat", function() giveTool("Bat", V3(0.5, 0.5, 4), rgb(160, 110, 60), whack) end)
B(extra, "Give C4", function()
	local charge
	giveTool("C4", V3(1.5, 0.8, 1), rgb(190, 180, 130), function()
		if charge then
			boom(charge.Position)
			charge:Destroy()
			charge = nil
		else
			charge = part(V3(1.5, 0.8, 1), CF(mouse.Hit.Position), rgb(190, 180, 130))
			say("C4 placed. Click again to detonate")
		end
	end)
end)
B(extra, "Click Balloon", function()
	local t = new("Tool", {Name = "Balloon", CanBeDropped = false}, nil)
	local handle = part(V3(0.3, 2, 0.3), CF(), rgb(255, 255, 255), t, {Name = "Handle", Anchored = false})
	local ball = part(V3(3, 3, 3), CF(0, 2.5, 0), rgb(255, 50, 50), t, {Shape = Enum.PartType.Ball, Anchored = false, Massless = true})
	new("WeldConstraint", {Part0 = handle, Part1 = ball}, handle)
	local old
	t.Equipped:Connect(function() old = workspace.Gravity workspace.Gravity = 30 end)
	t.Unequipped:Connect(function() if old then workspace.Gravity = old end end)
	t.Activated:Connect(function() if root() then root().AssemblyLinearVelocity = V3(0, 40, 0) end end)
	t.Parent = me.Backpack
end)

T(extra, "Instant Prompts", function()
	local set, restore = patcher()
	for _, p in ipairs(workspace:GetDescendants()) do
		if p:IsA("ProximityPrompt") then set(p, "HoldDuration", 0) end
	end
	local stop = loop(PPS.PromptShown, function(p) set(p, "HoldDuration", 0) end)
	return function() stop() restore() end
end)
B(extra, "Copy Coords", function()
	local p = root().Position
	local text = string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z)
	coords.Text = text
	status.Text = text
	status:CaptureFocus()
	status.SelectionStart, status.CursorPosition = 1, #text + 1
end)
B(extra, "Rejoin", function() TeleportService:Teleport(game.PlaceId, me) end)
B(extra, "FPS Boost", function()
	globalSet(Lighting, "GlobalShadows", false)
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles") then
			globalSet(d, "Enabled", false)
		end
	end
	say("FPS boost on. Reset All undoes it")
end)

local startGravity, startFov = workspace.Gravity, cam().FieldOfView
B(extra, "Reset All", function()
	allOff()
	stopRide()
	doorRestore()
	globalRestore()
	folder:ClearAllChildren()
	workspace.Gravity = startGravity
	cam().FieldOfView = startFov
	backToMe()
	if hum() then hum().WalkSpeed = 16 hum().JumpPower = 50 end
	if currentEmote then currentEmote:Stop() end
	say("Reset done")
end)
