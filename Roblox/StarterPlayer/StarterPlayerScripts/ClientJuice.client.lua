--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local coinEarned = remotes:WaitForChild("CoinEarned") :: RemoteEvent
local globalAlert = remotes:WaitForChild("GlobalAlert") :: RemoteEvent
local playerGui = player:WaitForChild("PlayerGui")

local hud = Instance.new("ScreenGui")
hud.Name = "GameHUD"
hud.ResetOnSpawn = false
hud.IgnoreGuiInset = true
hud.Parent = playerGui

local banner = Instance.new("Frame")
banner.Name = "AlertBanner"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, -100)
banner.Size = UDim2.new(0, 560, 0, 64)
banner.BackgroundColor3 = Color3.fromRGB(180, 25, 30)
banner.BorderSizePixel = 0
banner.Parent = hud
local bannerCorner = Instance.new("UICorner")
bannerCorner.CornerRadius = UDim.new(0, 14)
bannerCorner.Parent = banner
local bannerStroke = Instance.new("UIStroke")
bannerStroke.Thickness = 2
bannerStroke.Color = Color3.fromRGB(255, 115, 95)
bannerStroke.Parent = banner
local bannerText = Instance.new("TextLabel")
bannerText.Size = UDim2.fromScale(1, 1)
bannerText.BackgroundTransparency = 1
bannerText.TextColor3 = Color3.new(1, 1, 1)
bannerText.TextStrokeTransparency = 0.35
bannerText.TextScaled = true
bannerText.TextWrapped = true
bannerText.Font = Enum.Font.GothamBlack
bannerText.Parent = banner

local alertSequence = 0
local shakeConnection: RBXScriptConnection? = nil
local activePulse: Tween? = nil

local function playSound(soundName: string)
	local sounds = ReplicatedStorage:FindFirstChild("Sounds")
	local source = sounds and sounds:FindFirstChild(soundName)
	if not source or not source:IsA("Sound") then
		return
	end
	local sound = source:Clone()
	sound.Parent = hud
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	task.delay(15, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

local function showAlert(message: string, kind: string, duration: number)
	alertSequence += 1
	local sequence = alertSequence
	if shakeConnection then
		shakeConnection:Disconnect()
		shakeConnection = nil
	end
	if activePulse then
		activePulse:Cancel()
		activePulse = nil
	end
	local isAdmin = kind == "admin"
	bannerText.Text = message
	banner.BackgroundColor3 = if isAdmin then Color3.fromRGB(170, 115, 10) else Color3.fromRGB(180, 25, 30)
	bannerStroke.Color = if isAdmin then Color3.fromRGB(255, 220, 90) else Color3.fromRGB(255, 115, 95)
	TweenService:Create(banner, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, 24),
	}):Play()

	local pulseTween = TweenService:Create(
		bannerStroke,
		TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Transparency = 0.65, Thickness = 5 }
	)
	activePulse = pulseTween
	pulseTween:Play()
	if isAdmin then
		playSound("AdminHorn")
		local start = os.clock()
		shakeConnection = RunService.RenderStepped:Connect(function()
			local camera = workspace.CurrentCamera
			if camera and os.clock() - start < math.min(duration, 3) then
				camera.CFrame *= CFrame.new(
					(math.random() - 0.5) * 0.22,
					(math.random() - 0.5) * 0.22,
					0
				)
			end
		end)
	else
		playSound("AlertAlarm")
	end

	task.delay(math.max(1, duration), function()
		if sequence ~= alertSequence then
			pulseTween:Cancel()
			return
		end
		pulseTween:Cancel()
		if shakeConnection then
			shakeConnection:Disconnect()
			shakeConnection = nil
		end
		TweenService:Create(banner, TweenInfo.new(0.3), {
			Position = UDim2.new(0.5, 0, 0, -100),
		}):Play()
	end)
end

local function showCoinPopup(amount: number)
	local popup = Instance.new("TextLabel")
	popup.Name = "CoinPopup"
	popup.AnchorPoint = Vector2.new(0.5, 0.5)
	popup.Position = UDim2.new(0.76, math.random(-30, 30), 0.25, math.random(-15, 15))
	popup.Size = UDim2.fromOffset(180, 44)
	popup.BackgroundTransparency = 1
	popup.Text = string.format("+%d StarCoins", math.floor(amount))
	popup.TextColor3 = Color3.fromRGB(255, 225, 75)
	popup.TextStrokeTransparency = 0.2
	popup.TextScaled = true
	popup.Font = Enum.Font.GothamBlack
	popup.Parent = hud
	TweenService:Create(popup, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = popup.Position - UDim2.new(0, 0, 0, 70),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	task.delay(1.2, function()
		popup:Destroy()
	end)
end

coinEarned.OnClientEvent:Connect(function(amount: any)
	if type(amount) == "number" and amount > 0 then
		showCoinPopup(amount)
	end
end)

globalAlert.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= "table" or type(payload.Message) ~= "string" then
		return
	end
	local kind = if payload.Kind == "admin" then "admin" else "random"
	local duration = if type(payload.Duration) == "number" then math.clamp(payload.Duration, 1, 60) else 5
	showAlert(payload.Message, kind, duration)
end)
