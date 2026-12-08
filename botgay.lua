local ApiBaseURL = "https://duanhackroblox.vercel.app"
-- Để trống nếu lấy script qua /api/payload trên server; chỉ điền khi muốn test tải thẳng từ URL
local FallbackPayloadURL = ""

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CustomWrapperUI"
ScreenGui.ResetOnSpawn = false
local success, _ = pcall(function() ScreenGui.Parent = game:GetService("CoreGui") end)
if not success then ScreenGui.Parent = player:WaitForChild("PlayerGui") end

local scriptThread = nil
local isRunning = false
local isKeyVerified = false
local isCheckingKey = false
local currentVerifiedKey = ""

local function httpGetSafe(url)
    if typeof(game.HttpGet) == "function" then
        return game:HttpGet(url)
    end
    if syn and syn.request then
        local res = syn.request({ Url = url, Method = "GET" })
        return res and res.Body
    end
    if http and http.request then
        local res = http.request({ Url = url, Method = "GET" })
        return res and res.Body
    end
    if request then
        local res = request({ Url = url, Method = "GET" })
        return res and res.Body
    end
    error("Executor không hỗ trợ HttpGet / request")
end

local function verifyKeyWithServer(inputKey)
    local cleanKey = tostring(inputKey or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if cleanKey == "" then
        return false, "Vui lòng nhập key!"
    end

    local userId = tostring(player.UserId)
    local encodedKey = HttpService:UrlEncode(cleanKey)
    local encodedUser = HttpService:UrlEncode(userId)
    local url = string.format("%s/api/checkkey?key=%s&userid=%s", ApiBaseURL, encodedKey, encodedUser)

    local ok, body = pcall(function()
        return httpGetSafe(url)
    end)

    if not ok or not body then
        return false, "Không kết nối được server kiểm tra key!"
    end

    local status = tostring(body):gsub("^%s+", ""):gsub("%s+$", "")

    if status == "SUCCESS" then
        currentVerifiedKey = cleanKey
        return true, "Key hợp lệ! Đang mở khóa..."
    elseif status == "INVALID" then
        return false, "Key không tồn tại hoặc sai!"
    elseif status == "EXPIRED" then
        return false, "Key đã hết hạn!"
    elseif status == "USED" then
        return false, "Key đã hết lượt sử dụng!"
    elseif status == "BOUND_OTHER" then
        return false, "Key đã gắn với tài khoản khác!"
    elseif status == "RATE_LIMIT" then
        return false, "Thử quá nhanh, đợi 1 phút rồi thử lại!"
    else
        return false, "Phản hồi lỗi từ server: " .. status
    end
end

local function fetchProtectedPayload()
    if currentVerifiedKey == "" then
        error("Chưa có key hợp lệ.")
    end

    local payloadEndpoint = string.format(
        "%s/api/payload?key=%s&userid=%s",
        ApiBaseURL,
        HttpService:UrlEncode(currentVerifiedKey),
        HttpService:UrlEncode(tostring(player.UserId))
    )

    local source = httpGetSafe(payloadEndpoint)
    if (type(source) ~= "string" or source == "") and FallbackPayloadURL ~= "" then
        source = httpGetSafe(FallbackPayloadURL)
    end
    return source
end

-- BẢNG NHẬP KEY
local KeyFrame = Instance.new("Frame")
KeyFrame.Name = "KeyFrame"
KeyFrame.Parent = ScreenGui
KeyFrame.AnchorPoint = Vector2.new(0.5, 0.5)
KeyFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
KeyFrame.Size = UDim2.new(0, 330, 0, 220)
KeyFrame.BackgroundColor3 = Color3.fromRGB(12, 12, 20)
KeyFrame.BorderSizePixel = 0
KeyFrame.Active = true
KeyFrame.Draggable = true

local KeyBgGradient = Instance.new("UIGradient")
KeyBgGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 18, 44)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 10, 16))
})
KeyBgGradient.Rotation = 135
KeyBgGradient.Parent = KeyFrame

local KeyUICorner = Instance.new("UICorner")
KeyUICorner.CornerRadius = UDim.new(0, 6)
KeyUICorner.Parent = KeyFrame

local KeyUIStroke = Instance.new("UIStroke")
KeyUIStroke.Color = Color3.fromRGB(255, 255, 255)
KeyUIStroke.Thickness = 2
KeyUIStroke.Parent = KeyFrame

local KeyStrokeGradient = Instance.new("UIGradient")
KeyStrokeGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 225, 255)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(138, 43, 226)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(35, 25, 70))
})
KeyStrokeGradient.Rotation = 35
KeyStrokeGradient.Parent = KeyUIStroke

local KeyAccentBar = Instance.new("Frame")
KeyAccentBar.Parent = KeyFrame
KeyAccentBar.BackgroundColor3 = Color3.fromRGB(0, 225, 255)
KeyAccentBar.BorderSizePixel = 0
KeyAccentBar.Position = UDim2.new(0, 18, 0, 15)
KeyAccentBar.Size = UDim2.new(0, 3, 0, 30)

local KeyTitle = Instance.new("TextLabel")
KeyTitle.Parent = KeyFrame
KeyTitle.BackgroundTransparency = 1
KeyTitle.Position = UDim2.new(0, 28, 0, 13)
KeyTitle.Size = UDim2.new(1, -115, 0, 20)
KeyTitle.Font = Enum.Font.GothamBlack
KeyTitle.Text = "[ NHẬP KEY ]"
KeyTitle.TextColor3 = Color3.fromRGB(245, 248, 255)
KeyTitle.TextSize = 16
KeyTitle.TextXAlignment = Enum.TextXAlignment.Left

local KeySubTitle = Instance.new("TextLabel")
KeySubTitle.Parent = KeyFrame
KeySubTitle.BackgroundTransparency = 1
KeySubTitle.Position = UDim2.new(0, 29, 0, 33)
KeySubTitle.Size = UDim2.new(1, -115, 0, 14)
KeySubTitle.Font = Enum.Font.GothamMedium
KeySubTitle.Text = "SHADOW GATE // SYSTEM"
KeySubTitle.TextColor3 = Color3.fromRGB(145, 135, 185)
KeySubTitle.TextSize = 10
KeySubTitle.TextXAlignment = Enum.TextXAlignment.Left

local KeyRankTag = Instance.new("TextLabel")
KeyRankTag.Parent = KeyFrame
KeyRankTag.BackgroundColor3 = Color3.fromRGB(26, 18, 48)
KeyRankTag.Position = UDim2.new(1, -86, 0, 18)
KeyRankTag.Size = UDim2.new(0, 68, 0, 22)
KeyRankTag.Font = Enum.Font.GothamBold
KeyRankTag.Text = "RANK : S"
KeyRankTag.TextColor3 = Color3.fromRGB(0, 225, 255)
KeyRankTag.TextSize = 11

local KeyRankCorner = Instance.new("UICorner")
KeyRankCorner.CornerRadius = UDim.new(0, 4)
KeyRankCorner.Parent = KeyRankTag

local KeyRankStroke = Instance.new("UIStroke")
KeyRankStroke.Color = Color3.fromRGB(138, 43, 226)
KeyRankStroke.Thickness = 1
KeyRankStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
KeyRankStroke.Parent = KeyRankTag

local KeyDivider = Instance.new("Frame")
KeyDivider.Parent = KeyFrame
KeyDivider.BackgroundColor3 = Color3.fromRGB(138, 43, 226)
KeyDivider.BackgroundTransparency = 0.55
KeyDivider.BorderSizePixel = 0
KeyDivider.Position = UDim2.new(0, 18, 0, 54)
KeyDivider.Size = UDim2.new(1, -36, 0, 1)

local KeyStatus = Instance.new("TextLabel")
KeyStatus.Name = "KeyStatus"
KeyStatus.Parent = KeyFrame
KeyStatus.BackgroundTransparency = 1
KeyStatus.Position = UDim2.new(0, 18, 0, 60)
KeyStatus.Size = UDim2.new(1, -36, 0, 20)
KeyStatus.Font = Enum.Font.GothamMedium
KeyStatus.Text = ""
KeyStatus.TextColor3 = Color3.fromRGB(255, 190, 60)
KeyStatus.TextSize = 12
KeyStatus.TextWrapped = true

local KeyInput = Instance.new("TextBox")
KeyInput.Parent = KeyFrame
KeyInput.Position = UDim2.new(0, 18, 0, 86)
KeyInput.Size = UDim2.new(1, -36, 0, 38)
KeyInput.BackgroundColor3 = Color3.fromRGB(20, 18, 34)
KeyInput.BorderSizePixel = 0
KeyInput.Font = Enum.Font.GothamMedium
KeyInput.PlaceholderText = "Nhập key vào đây..."
KeyInput.PlaceholderColor3 = Color3.fromRGB(105, 100, 140)
KeyInput.Text = ""
KeyInput.TextColor3 = Color3.fromRGB(255, 255, 255)
KeyInput.TextSize = 13

local KeyInputCorner = Instance.new("UICorner")
KeyInputCorner.CornerRadius = UDim.new(0, 5)
KeyInputCorner.Parent = KeyInput

local KeyInputStroke = Instance.new("UIStroke")
KeyInputStroke.Color = Color3.fromRGB(75, 60, 135)
KeyInputStroke.Thickness = 1.2
KeyInputStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
KeyInputStroke.Parent = KeyInput

local EnterButton = Instance.new("TextButton")
EnterButton.Parent = KeyFrame
EnterButton.Position = UDim2.new(0, 18, 0, 138)
EnterButton.Size = UDim2.new(1, -36, 0, 38)
EnterButton.BackgroundColor3 = Color3.fromRGB(95, 45, 225)
EnterButton.BorderSizePixel = 0
EnterButton.Font = Enum.Font.GothamBlack
EnterButton.Text = "NHẬP"
EnterButton.TextColor3 = Color3.fromRGB(255, 255, 255)
EnterButton.TextSize = 15

local EnterGrad = Instance.new("UIGradient")
EnterGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(165, 185, 255))
})
EnterGrad.Rotation = 90
EnterGrad.Parent = EnterButton

local EnterCorner = Instance.new("UICorner")
EnterCorner.CornerRadius = UDim.new(0, 5)
EnterCorner.Parent = EnterButton

local EnterStroke = Instance.new("UIStroke")
EnterStroke.Color = Color3.fromRGB(0, 220, 255)
EnterStroke.Thickness = 1.2
EnterStroke.Transparency = 0.25
EnterStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
EnterStroke.Parent = EnterButton

local KeyFooter = Instance.new("TextLabel")
KeyFooter.Parent = KeyFrame
KeyFooter.BackgroundTransparency = 1
KeyFooter.Position = UDim2.new(0, 0, 1, -28)
KeyFooter.Size = UDim2.new(1, 0, 0, 16)
KeyFooter.Font = Enum.Font.Gotham
KeyFooter.Text = "[ AWAKENING PROTOCOL ]"
KeyFooter.TextColor3 = Color3.fromRGB(90, 85, 125)
KeyFooter.TextSize = 10

-- MENU CHÍNH
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Parent = ScreenGui
MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
MainFrame.Position = UDim2.new(0.5, 0, 1.5, 0)
MainFrame.Size = UDim2.new(0, 370, 0, 245)
MainFrame.BackgroundColor3 = Color3.fromRGB(11, 11, 18)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Visible = false

local MainBgGradient = Instance.new("UIGradient")
MainBgGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 16, 42)),
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(11, 11, 19)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(22, 11, 28))
})
MainBgGradient.Rotation = 130
MainBgGradient.Parent = MainFrame

local MainUICorner = Instance.new("UICorner")
MainUICorner.CornerRadius = UDim.new(0, 6)
MainUICorner.Parent = MainFrame

local MainUIStroke = Instance.new("UIStroke")
MainUIStroke.Color = Color3.fromRGB(255, 255, 255)
MainUIStroke.Thickness = 2
MainUIStroke.Parent = MainFrame

local MainStrokeGradient = Instance.new("UIGradient")
MainStrokeGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(230, 35, 75)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(135, 45, 245)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 215, 255))
})
MainStrokeGradient.Rotation = 35
MainStrokeGradient.Parent = MainUIStroke

local MainAccentBar = Instance.new("Frame")
MainAccentBar.Parent = MainFrame
MainAccentBar.BackgroundColor3 = Color3.fromRGB(155, 50, 255)
MainAccentBar.BorderSizePixel = 0
MainAccentBar.Position = UDim2.new(0, 20, 0, 18)
MainAccentBar.Size = UDim2.new(0, 4, 0, 32)

local MainTitle = Instance.new("TextLabel")
MainTitle.Parent = MainFrame
MainTitle.BackgroundTransparency = 1
MainTitle.Position = UDim2.new(0, 32, 0, 15)
MainTitle.Size = UDim2.new(1, -130, 0, 22)
MainTitle.Font = Enum.Font.GothamBlack
MainTitle.Text = "SHADOW MONARCH"
MainTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
MainTitle.TextSize = 18
MainTitle.TextXAlignment = Enum.TextXAlignment.Left

local MainTitleGrad = Instance.new("UIGradient")
MainTitleGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 225, 255))
})
MainTitleGrad.Parent = MainTitle

local MainSubTitle = Instance.new("TextLabel")
MainSubTitle.Parent = MainFrame
MainSubTitle.BackgroundTransparency = 1
MainSubTitle.Position = UDim2.new(0, 32, 0, 37)
MainSubTitle.Size = UDim2.new(1, -130, 0, 14)
MainSubTitle.Font = Enum.Font.GothamBold
MainSubTitle.Text = "DARK ANIME // CORE SYSTEM"
MainSubTitle.TextColor3 = Color3.fromRGB(165, 125, 255)
MainSubTitle.TextSize = 10
MainSubTitle.TextXAlignment = Enum.TextXAlignment.Left

local MainBadge = Instance.new("TextLabel")
MainBadge.Parent = MainFrame
MainBadge.BackgroundColor3 = Color3.fromRGB(28, 16, 44)
MainBadge.Position = UDim2.new(1, -96, 0, 21)
MainBadge.Size = UDim2.new(0, 76, 0, 24)
MainBadge.Font = Enum.Font.GothamBold
MainBadge.Text = "AWAKENED"
MainBadge.TextColor3 = Color3.fromRGB(235, 65, 110)
MainBadge.TextSize = 10

local MainBadgeCorner = Instance.new("UICorner")
MainBadgeCorner.CornerRadius = UDim.new(0, 4)
MainBadgeCorner.Parent = MainBadge

local MainBadgeStroke = Instance.new("UIStroke")
MainBadgeStroke.Color = Color3.fromRGB(230, 35, 75)
MainBadgeStroke.Thickness = 1
MainBadgeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
MainBadgeStroke.Parent = MainBadge

local MainDivider = Instance.new("Frame")
MainDivider.Parent = MainFrame
MainDivider.BackgroundColor3 = Color3.fromRGB(138, 43, 226)
MainDivider.BackgroundTransparency = 0.55
MainDivider.BorderSizePixel = 0
MainDivider.Position = UDim2.new(0, 20, 0, 62)
MainDivider.Size = UDim2.new(1, -40, 0, 1)

local MainHudBox = Instance.new("Frame")
MainHudBox.Parent = MainFrame
MainHudBox.BackgroundColor3 = Color3.fromRGB(17, 16, 30)
MainHudBox.BorderSizePixel = 0
MainHudBox.Position = UDim2.new(0, 20, 0, 76)
MainHudBox.Size = UDim2.new(1, -40, 0, 44)

local MainHudCorner = Instance.new("UICorner")
MainHudCorner.CornerRadius = UDim.new(0, 5)
MainHudCorner.Parent = MainHudBox

local MainHudStroke = Instance.new("UIStroke")
MainHudStroke.Color = Color3.fromRGB(55, 45, 95)
MainHudStroke.Thickness = 1
MainHudStroke.Parent = MainHudBox

local MainHudText = Instance.new("TextLabel")
MainHudText.Parent = MainHudBox
MainHudText.BackgroundTransparency = 1
MainHudText.Size = UDim2.new(1, 0, 1, 0)
MainHudText.Font = Enum.Font.GothamBold
MainHudText.Text = "[ SHADOW PROTOCOL // READY ]"
MainHudText.TextColor3 = Color3.fromRGB(0, 220, 255)
MainHudText.TextSize = 11

local RunButton = Instance.new("TextButton")
RunButton.Parent = MainFrame
RunButton.Position = UDim2.new(0, 20, 0, 138)
RunButton.Size = UDim2.new(0.5, -26, 0, 44)
RunButton.BackgroundColor3 = Color3.fromRGB(85, 45, 225)
RunButton.BorderSizePixel = 0
RunButton.Font = Enum.Font.GothamBlack
RunButton.Text = "CHẠY"
RunButton.TextColor3 = Color3.fromRGB(255, 255, 255)
RunButton.TextSize = 15

local RunGrad = Instance.new("UIGradient")
RunGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(165, 185, 255))
})
RunGrad.Rotation = 90
RunGrad.Parent = RunButton

local RunCorner = Instance.new("UICorner")
RunCorner.CornerRadius = UDim.new(0, 5)
RunCorner.Parent = RunButton

local RunStroke = Instance.new("UIStroke")
RunStroke.Color = Color3.fromRGB(0, 225, 255)
RunStroke.Thickness = 1.2
RunStroke.Transparency = 0.25
RunStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
RunStroke.Parent = RunButton

local StopButton = Instance.new("TextButton")
StopButton.Parent = MainFrame
StopButton.Position = UDim2.new(0.5, 6, 0, 138)
StopButton.Size = UDim2.new(0.5, -26, 0, 44)
StopButton.BackgroundColor3 = Color3.fromRGB(195, 25, 65)
StopButton.BorderSizePixel = 0
StopButton.Font = Enum.Font.GothamBlack
StopButton.Text = "DỪNG"
StopButton.TextColor3 = Color3.fromRGB(255, 255, 255)
StopButton.TextSize = 15

local StopGrad = Instance.new("UIGradient")
StopGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(185, 155, 175))
})
StopGrad.Rotation = 90
StopGrad.Parent = StopButton

local StopCorner = Instance.new("UICorner")
StopCorner.CornerRadius = UDim.new(0, 5)
StopCorner.Parent = StopButton

local StopStroke = Instance.new("UIStroke")
StopStroke.Color = Color3.fromRGB(255, 65, 105)
StopStroke.Thickness = 1.2
StopStroke.Transparency = 0.25
StopStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
StopStroke.Parent = StopButton

local MainFooter = Instance.new("TextLabel")
MainFooter.Parent = MainFrame
MainFooter.BackgroundTransparency = 1
MainFooter.Position = UDim2.new(0, 0, 1, -30)
MainFooter.Size = UDim2.new(1, 0, 0, 16)
MainFooter.Font = Enum.Font.Gotham
MainFooter.Text = "[ SHADOW SYSTEM // ONLINE ]"
MainFooter.TextColor3 = Color3.fromRGB(95, 90, 130)
MainFooter.TextSize = 10

-- KIỂM TRA KEY & CHUYỂN CẢNH
EnterButton.MouseButton1Click:Connect(function()
    if isCheckingKey or isKeyVerified then return end
    isCheckingKey = true
    EnterButton.Text = "ĐANG KIỂM TRA..."
    KeyStatus.TextColor3 = Color3.fromRGB(255, 220, 100)
    KeyStatus.Text = "Đang xác thực key..."

    task.spawn(function()
        local ok, msg = verifyKeyWithServer(KeyInput.Text)
        if not ok then
            isCheckingKey = false
            EnterButton.Text = "NHẬP"
            KeyStatus.TextColor3 = Color3.fromRGB(255, 80, 80)
            KeyStatus.Text = msg
            return
        end

        isKeyVerified = true
        isCheckingKey = false
        KeyStatus.TextColor3 = Color3.fromRGB(80, 255, 140)
        KeyStatus.Text = msg

        local keyTweenOut = TweenService:Create(KeyFrame, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = UDim2.new(0.5, 0, -0.5, 0),
            BackgroundTransparency = 1
        })
        keyTweenOut:Play()

        task.wait(0.4)
        KeyFrame.Visible = false
        MainFrame.Visible = true

        local mainTweenIn = TweenService:Create(MainFrame, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = UDim2.new(0.5, 0, 0.5, 0)
        })
        mainTweenIn:Play()
    end)
end)

-- LOGIC CHẠY / DỪNG (CHỈ CHẠY KHI ĐÃ XÁC THỰC KEY)
local function toggleScript()
    if not isKeyVerified then
        warn("Chưa xác thực key hợp lệ!")
        return
    end

    if isRunning then
        if scriptThread then
            pcall(function() task.cancel(scriptThread) end)
            scriptThread = nil
        end
        isRunning = false
        RunButton.Text = "CHẠY"
        RunButton.BackgroundColor3 = Color3.fromRGB(85, 45, 225)
    else
        isRunning = true
        RunButton.Text = "ĐANG CHẠY..."
        RunButton.BackgroundColor3 = Color3.fromRGB(0, 175, 215)

        scriptThread = task.spawn(function()
            local ok, err = pcall(function()
                local source = fetchProtectedPayload()
                if type(source) ~= "string" or source == "" then
                    error("Không tải được nội dung script bên trong.")
                end

                local func = loadstring(source)
                if type(func) == "function" then
                    func()
                else
                    error("Lỗi biên dịch script bên trong.")
                end
            end)

            if not ok then
                warn("Lỗi thực thi script: " .. tostring(err))
                isRunning = false
                RunButton.Text = "CHẠY"
                RunButton.BackgroundColor3 = Color3.fromRGB(85, 45, 225)
            end
        end)
    end
end

RunButton.MouseButton1Click:Connect(function()
    toggleScript()
end)

StopButton.MouseButton1Click:Connect(function()
    if not isKeyVerified then return end
    if scriptThread then
        pcall(function() task.cancel(scriptThread) end)
        scriptThread = nil
    end
    isRunning = false
    RunButton.Text = "CHẠY"
    RunButton.BackgroundColor3 = Color3.fromRGB(85, 45, 225)
end)
