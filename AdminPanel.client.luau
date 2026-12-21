--[[ SV DEBUG BUILD — finds the break point, does not stay silent ]]

local Players  = game:GetService("Players")
local LP       = Players.LocalPlayer
local REPORT   = {}

local function say(t)
	table.insert(REPORT, t)
	print("[SVDBG] " .. t)
end

say("executor: " .. tostring((function()
	local ok, r = pcall(function() return identifyexecutor and identifyexecutor() end)
	return ok and r or "unknown"
end)()))

for _, f in ipairs({"hookmetamethod","newcclosure","getnamecallmethod","getrawmetatable","setreadonly","queue_on_teleport","gethui"}) do
	say(f .. " = " .. tostring((function()
		local ok, v = pcall(function() return type(_G[f]) end)
		return ok and v or "err"
	end)()))
end

say("PlaceId: " .. game.PlaceId)
if game.PlaceId ~= 3421472751 then say("!! not Stateview (3421472751)") end
if not game:IsLoaded() then say("waiting for game load...") game.Loaded:Wait() end

-- GUI parent, three fallbacks
local host
pcall(function() host = LP:WaitForChild("PlayerGui", 8) end)
if not host and gethui then pcall(function() host = gethui() end) end
if not host then pcall(function() host = game:GetService("CoreGui") end) end
if not host then return say("FATAL: no GUI host") end
say("gui host: " .. tostring(host))

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "SVDBG", false, true
local pOk, pErr = pcall(function() gui.Parent = host end)
if not pOk then
	say("gui parent failed: " .. tostring(pErr))
	pcall(function() gui.Parent = game:GetService("CoreGui") end)
end

local main = Instance.new("Frame")
main.Size, main.Position = UDim2.fromOffset(250, 420), UDim2.new(0, 20, 0.5, -210)
main.BackgroundColor3, main.BorderSizePixel = Color3.fromRGB(18, 18, 22), 0
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 8)

local head = Instance.new("TextLabel")
head.Size, head.BackgroundTransparency = UDim2.new(1, 0, 0, 26), 1
head.Text, head.Font, head.TextColor3 = "SV DEBUG", Enum.Font.GothamBold, Color3.fromRGB(120, 200, 255)
head.Parent = main

local panel = Instance.new("TextLabel")
panel.Size, panel.Position = UDim2.new(1, -12, 0, 130), UDim2.fromOffset(6, 28)
panel.BackgroundColor3, panel.TextXAlignment, panel.TextYAlignment = Color3.fromRGB(10, 10, 12), Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
panel.TextColor3, panel.Font, panel.TextSize, panel.TextWrapped = Color3.fromRGB(180, 255, 180), Enum.Font.Code, 10, true
panel.Text = "booting..."
panel.Parent = main

local function refresh() panel.Text = table.concat(REPORT, "\n") end
refresh()

local list = Instance.new("Frame")
list.Size, list.Position, list.BackgroundTransparency = UDim2.new(1, -12, 1, -166), UDim2.fromOffset(6, 162), 1
list.Parent = main
local lay = Instance.new("UIListLayout", list)
lay.Padding = UDim.new(0, 4)

local function btn(text, cb)
	local b = Instance.new("TextButton")
	b.Size, b.BackgroundColor3, b.Text = UDim2.new(1, 0, 0, 26), Color3.fromRGB(32, 32, 40), text
	b.TextColor3, b.Font, b.TextSize, b.BorderSizePixel = Color3.new(1,1,1), Enum.Font.Gotham, 11, 0
	b.Parent = list
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	b.MouseButton1Click:Connect(function()
		local ok, err = pcall(cb)
		say((ok and "OK: " or "ERR: ") .. text .. (err and (" -> " .. tostring(err)) or ""))
		refresh()
	end)
	return b
end

-- touch + mouse drag
do
	local dragging, start, origin
	head.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, start, origin = true, i.Position, main.Position
		end
	end)
	game:GetService("UserInputService").InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			main.Position = UDim2.fromOffset(origin.X.Offset + (i.Position.X - start.X), origin.Y.Offset + (i.Position.Y - start.Y))
		end
	end)
	game:GetService("UserInputService").InputEnded:Connect(function() dragging = false end)
end

-- hook test, both signatures
local hookOk = false
if type(hookmetamethod) == "function" then
	local fn = function(self, ...) return oldNC(self, ...) end
	local ok = pcall(function()
		if type(newcclosure) == "function" then
			local wrapped = newcclosure(function(self, ...) return oldNC(self, ...) end)
			oldNC = hookmetamethod(game, "__namecall", wrapped)
		else
			oldNC = hookmetamethod(game, "__namecall", function(self, ...) return oldNC(self, ...) end)
		end
		hookOk = true
	end)
	say("hookmetamethod: " .. (hookOk and "PASS" or "FAIL"))
else
	say("hookmetamethod: MISSING")
end

-- real kick hook (only if the test passed)
if hookOk then
	local old = oldNC
	oldNC = hookmetamethod(game, "__namecall", function(self, ...)
		if getnamecallmethod() == "Kick" and self == LP then
			say("kick blocked: " .. tostring((...)))
			refresh()
			return
		end
		return old(self, ...)
	end)
end
refresh()

btn("Test: print character", function()
	local c = LP.Character
	assert(c, "no Character - respawn first")
	print("[SVDBG] char:", c:GetFullName(), "HRP:", tostring(c:FindFirstChild("HumanoidRootPart")))
end)

btn("Test: raw CFrame teleport", function()
	local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
	assert(hrp, "no HRP")
	local sp = workspace:FindFirstChildOfClass("SpawnLocation")
	assert(sp, "no spawn")
	hrp.CFrame = CFrame.new(sp.Position + Vector3.new(0, 3, 0))
end)

btn("Test: BodyVelocity fly", function()
	local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
	assert(hrp, "no HRP")
	local v = Instance.new("BodyVelocity")
	v.MaxForce, v.Velocity, v.Parent = Vector3.new(1e5,1e5,1e5), Vector3.new(0, 40, 0), hrp
	task.delay(2, function() v:Destroy() end)
end)

btn("Test: dump remotes", function()
	local n = 0
	for _, d in ipairs(game:GetDescendants()) do
		if d:IsA("RemoteEvent") then n += 1 print("[REMOTE]", d:GetFullName()) end
	end
	say("remotes found: " .. n)
end)

btn("Copy report", function()
	if setclipboard then
		pcall(setclipboard, table.concat(REPORT, "\n"))
		say("copied")
	else
		say("no setclipboard")
	end
end)

say("ready — tap the tests")
refresh()
