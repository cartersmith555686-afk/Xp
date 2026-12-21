--[[  STATEVIEW FE TROLL SUITE
      Layer 1: namecall guard + kick suppression
      Layer 2: velocity movement (WalkSpeed stays 16 -> speed checks pass)
      Layer 3: eased CFrame teleport (no position snap)
      Layer 4: property re-apply loop (survives server resets)
      Layer 5: remote scanner for Security / Status / Keycard
      Needs: hookmetamethod, getnamecallmethod, queue_on_teleport
]]

if not hookmetamethod or not getnamecallmethod then
	return warn("[SV] bad executor")
end

local Players     = game:GetService("Players")
local RunService  = game:GetService("RunService")
local TweenService= game:GetService("TweenService")
local UIS         = game:GetService("UserInputService")
local TS          = game:GetService("TeleportService")
local LP          = Players.LocalPlayer

local S = {
	guard = true, fly = false, noclip = false,
	speed = 16, jump = 50, flySpeed = 70, tpTime = 0.28,
	clickTP = false,
}
local KickLog = {}

local function log(t)
	table.insert(KickLog, 1, os.date("%H:%M:%S ") .. t)
	if #KickLog > 12 then table.remove(KickLog) end
end

-- ============ LAYER 1: kick suppression ============
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
	local m = getnamecallmethod()
	if m == "Kick" and self == LP and S.guard then
		log("BLOCKED KICK: " .. tostring((...)))
		return
	end
	return oldNamecall(self, ...)
end))

-- ============ LAYER 4: re-apply loop ============
task.spawn(function()
	while task.wait(0.2) do
		local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if hum and S.guard then
			if S.fly then
				if hum.WalkSpeed ~= 0 then hum.WalkSpeed = 0 end
			elseif hum.WalkSpeed ~= S.speed then
				hum.WalkSpeed = S.speed
			end
			if hum.JumpPower ~= S.jump and not S.fly then hum.JumpPower = S.jump end
			if hum.UseJumpPower == false then hum.UseJumpPower = true end
		end
	end
end)

-- ============ LAYER 3: eased teleport ============
local function tpTo(pos, instant)
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	hrp.AssemblyLinearVelocity = Vector3.zero
	local goal = CFrame.new(pos + Vector3.new(0, 3, 0))
	if instant then
		hrp.CFrame = goal
	else
		TweenService:Create(hrp, TweenInfo.new(S.tpTime, Enum.EasingStyle.Linear), {CFrame = goal}):Play()
	end
end

-- ============ LAYER 2: fly on velocity ============
local bv, bg
local function flyOn()
	local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
	if not hrp or bv then return
	bv = Instance.new("BodyVelocity")
	bv.Name, bv.MaxForce, bv.Velocity = "SV_Vel", Vector3.new(1e5,1e5,1e5), Vector3.zero
	bv.Parent = hrp
	bg = Instance.new("BodyGyro")
	bg.Name, bg.MaxTorque, bg.P, bg.D = "SV_Gyro", Vector3.new(1e5,1e5,1e5), 9e3, 500
	bg.Parent = hrp
end
local function flyOff()
	if bv then bv:Destroy() bv = nil end
	if bg then bg:Destroy() bg = nil end
end

RunService.RenderStepped:Connect(function()
	if not S.fly or not bv or not bg then return end
	local cam = workspace.CurrentCamera
	local d = Vector3.zero
	if UIS:IsKeyDown(Enum.KeyCode.W) then d += cam.CFrame.LookVector end
	if UIS:IsKeyDown(Enum.KeyCode.S) then d -= cam.CFrame.LookVector end
	if UIS:IsKeyDown(Enum.KeyCode.A) then d -= cam.CFrame.RightVector end
	if UIS:IsKeyDown(Enum.KeyCode.D) then d += cam.CFrame.RightVector end
	if UIS:IsKeyDown(Enum.KeyCode.Space) then d += Vector3.yAxis end
	if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then d -= Vector3.yAxis end
	bv.Velocity = d.Magnitude > 0 and d.Unit * S.flySpeed or Vector3.zero
	bg.CFrame = cam.CFrame
end)

-- ============ noclip ============
RunService.Stepped:Connect(function()
	if not S.noclip or not LP.Character then return end
	for _, p in ipairs(LP.Character:GetDescendants()) do
		if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
	end
end)

-- ============ character respawn ============
LP.CharacterAdded:Connect(function()
	task.wait(1)
	bv, bg = nil, nil
	if S.fly then flyOn() end
end)

-- ============ LAYER 5: remote scan ============
local function scanRemotes()
	local hits = {}
	for _, d in ipairs(game:GetDescendants()) do
		if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
			local n = d.Name:lower()
			for _, k in ipairs({"secur","status","key","door","spawn","troll","admin","cmd","give","wanted","arrest"}) do
				if n:find(k) then table.insert(hits, d) break end
			end
		end
	end
	return hits
end

-- ============ GUI ============
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "SVSuite", false
gui.Parent = LP:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Size, main.Position = UDim2.fromOffset(230, 400), UDim2.new(0, 20, 0.5, -200)
main.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
main.BorderSizePixel, main.Active, main.Draggable = 0, true, true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Size, title.BackgroundTransparency = UDim2.new(1, 0, 0, 30), 1
title.Text, title.Font, title.TextSize = "STATEVIEW // SV", Enum.Font.GothamBold, 13
title.TextColor3, title.Parent = Color3.fromRGB(120, 200, 255), main

local list = Instance.new("ScrollingFrame")
list.Size, list.Position, list.BackgroundTransparency = UDim2.new(1, -16, 1, -40), UDim2.fromOffset(8, 34), 1
list.CanvasSize, list.ScrollBarThickness, list.BorderSizePixel = UDim2.new(0, 0, 0, 0), 3, 0
list.Parent = main
local lay = Instance.new("UIListLayout", list)
lay.Padding, lay.SortOrder = UDim.new(0, 5), Enum.SortOrder.LayoutOrder

local function btn(text, cb)
	local b = Instance.new("TextButton")
	b.Size, b.BackgroundColor3, b.Text = UDim2.new(1, 0, 0, 28), Color3.fromRGB(30, 30, 38), text
	b.TextColor3, b.Font, b.TextSize, b.BorderSizePixel = Color3.new(1,1,1), Enum.Font.Gotham, 12, 0
	b.Parent = list
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	b.MouseButton1Click:Connect(cb)
	return b
end

local function toggleBtn(text, key, onOff)
	local b = btn(text .. "  [OFF]", function()
		S[key] = not S[key]
		b.Text = text .. (S[key] and "  [ON]" or "  [OFF]")
		b.BackgroundColor3 = S[key] and Color3.fromRGB(40, 110, 70) or Color3.fromRGB(30, 30, 38)
		if onOff then onOff(S[key]) end
	end)
	return b
end

toggleBtn("Guard / Anti-Kick", "guard")
toggleBtn("Fly (WASD)", "fly", function(v) v and flyOn() or flyOff() end)
toggleBtn("Noclip", "noclip")
toggleBtn("Click TP", "clickTP")

btn("TP to Spawn", function()
	local sp = workspace:FindFirstChildOfClass("SpawnLocation")
	if sp then tpTo(sp.Position) end
end)

btn("Bring All Players", function()
	local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
	if not myHrp then return end
	for _ = 1, 4 do
		local i = 0
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and p.Character then
				local h = p.Character:FindFirstChild("HumanoidRootPart")
				if h then
					i += 1
					h.CFrame = myHrp.CFrame * CFrame.new(math.cos(i) * 5, 0, math.sin(i) * 5)
				end
			end
		end
		task.wait(0.05)
	end
end)

btn("Anchor All (freeze)", function()
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			local h = p.Character:FindFirstChild("HumanoidRootPart")
			if h then h.Anchored = not h.Anchored end
		end
	end
end)

btn("Scan Remotes -> Console", function()
	for _, r in ipairs(scanRemotes()) do
		print("[SV REMOTE]", r:GetFullName(), r.ClassName)
	end
	log("remotes dumped to console")
end)

btn("Print Kick Log", function()
	for _, l in ipairs(KickLog) do print("[SV]", l) end
end)

btn("Rejoin", function()
	TS:Teleport(game.PlaceId, LP)
end)

btn("Panic (restore defaults)", function()
	S.fly, S.noclip, S.speed, S.jump = false, false, 16, 50
	flyOff()
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			local h = p.Character:FindFirstChild("HumanoidRootPart")
			if h then h.Anchored = false end
		end
	end
end)

-- click TP
UIS.InputBegan:Connect(function(i, gp)
	if gp or not S.clickTP then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 and i.KeyCode == Enum.KeyCode.Unknown then
		local m = UIS:GetMouseLocation()
		local ray = workspace.CurrentCamera:ViewportPointToRay(m.X, m.Y)
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 5000)
		if hit then tpTo(hit.Position, true) end
	end
end)

-- hide bind
UIS.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then main.Visible = not main.Visible end
end)

if queue_on_teleport then
	pcall(queue_on_teleport, "-- re-exec your loader here")
end

log("loaded")
