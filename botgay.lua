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
KeyFrame.Size = UDim2.new(0, 300, 0, 195)
KeyFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
KeyFrame.BorderSizePixel = 0
KeyFrame.Active = true
KeyFrame.Draggable = true

local KeyUICorner = Instance.new("UICorner")
KeyUICorner.CornerRadius = UDim.new(0, 10)
KeyUICorner.Parent = KeyFrame

local KeyUIStroke = Instance.new("UIStroke")
KeyUIStroke.Color = Color3.fromRGB(0, 255, 255)
KeyUIStroke.Thickness = 1.5
KeyUIStroke.Parent = KeyFrame
local KeyTitle = Instance.new("TextLabel")
KeyTitle.Parent = KeyFrame
KeyTitle.BackgroundTransparency = 1
KeyTitle.Position = UDim2.new(0, 0, 0, 14)
KeyTitle.Size = UDim2.new(1, 0, 0, 28)
KeyTitle.Font = Enum.Font.GothamBold
KeyTitle.Text = "NHẬP KEY"
KeyTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
KeyTitle.TextSize = 18

local KeyStatus = Instance.new("TextLabel")
KeyStatus.Name = "KeyStatus"
KeyStatus.Parent = KeyFrame
KeyStatus.BackgroundTransparency = 1
KeyStatus.Position = UDim2.new(0.08, 0, 0, 42)
KeyStatus.Size = UDim2.new(0.84, 0, 0, 20)
KeyStatus.Font = Enum.Font.Gotham
KeyStatus.Text = ""
KeyStatus.TextColor3 = Color3.fromRGB(255, 190, 60)
KeyStatus.TextSize = 12
KeyStatus.TextWrapped = true

local KeyInput = Instance.new("TextBox")
KeyInput.Parent = KeyFrame
KeyInput.Position = UDim2.new(0.1, 0, 0, 70)
KeyInput.Size = UDim2.new(0.8, 0, 0, 35)
KeyInput.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
KeyInput.BorderSizePixel = 0
KeyInput.Font = Enum.Font.Gotham
KeyInput.PlaceholderText = "Nhập key vào đây..."
KeyInput.Text = ""
KeyInput.TextColor3 = Color3.fromRGB(255, 255, 255)
KeyInput.TextSize = 14

local KeyInputCorner = Instance.new("UICorner")
KeyInputCorner.CornerRadius = UDim.new(0, 6)
KeyInputCorner.Parent = KeyInput

local EnterButton = Instance.new("TextButton")
EnterButton.Parent = KeyFrame
EnterButton.Position = UDim2.new(0.1, 0, 0, 125)
EnterButton.Size = UDim2.new(0.8, 0, 0, 35)
EnterButton.BackgroundColor3 = Color3.fromRGB(0, 150, 255)
EnterButton.BorderSizePixel = 0
EnterButton.Font = Enum.Font.GothamBold
EnterButton.Text = "NHẬP"
EnterButton.TextColor3 = Color3.fromRGB(255, 255, 255)
EnterButton.TextSize = 16

local EnterCorner = Instance.new("UICorner")
EnterCorner.CornerRadius = UDim.new(0, 6)
EnterCorner.Parent = EnterButton

-- MENU CHÍNH
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Parent = ScreenGui
MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
MainFrame.Position = UDim2.new(0.5, 0, 1.5, 0)
MainFrame.Size = UDim2.new(0, 350, 0, 250)
MainFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Visible = false

local MainUICorner = Instance.new("UICorner")
MainUICorner.CornerRadius = UDim.new(0, 10)
MainUICorner.Parent = MainFrame

local MainUIStroke = Instance.new("UIStroke")
MainUIStroke.Color = Color3.fromRGB(255, 0, 0)
MainUIStroke.Thickness = 2
MainUIStroke.Parent = MainFrame

local MainTitle = Instance.new("TextLabel")
MainTitle.Parent = MainFrame
MainTitle.BackgroundTransparency = 1
MainTitle.Position = UDim2.new(0, 0, 0, 30)
MainTitle.Size = UDim2.new(1, 0, 0, 40)
MainTitle.Font = Enum.Font.GothamBold
MainTitle.Text = "SẼ GAY Ớ Ớ Ớ Ớ..."
MainTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
MainTitle.TextSize = 20

local RunButton = Instance.new("TextButton")
RunButton.Parent = MainFrame
RunButton.Position = UDim2.new(0.1, 0, 0, 100)
RunButton.Size = UDim2.new(0.35, 0, 0, 40)
RunButton.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
RunButton.BorderSizePixel = 0
RunButton.Font = Enum.Font.GothamBold
RunButton.Text = "CHẠY"
RunButton.TextColor3 = Color3.fromRGB(255, 255, 255)
RunButton.TextSize = 16

local RunCorner = Instance.new("UICorner")
RunCorner.CornerRadius = UDim.new(0, 6)
RunCorner.Parent = RunButton

local StopButton = Instance.new("TextButton")
StopButton.Parent = MainFrame
StopButton.Position = UDim2.new(0.55, 0, 0, 100)
StopButton.Size = UDim2.new(0.35, 0, 0, 40)
StopButton.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
StopButton.BorderSizePixel = 0
StopButton.Font = Enum.Font.GothamBold
StopButton.Text = "DỪNG"
StopButton.TextColor3 = Color3.fromRGB(255, 255, 255)
StopButton.TextSize = 16

local StopCorner = Instance.new("UICorner")
StopCorner.CornerRadius = UDim.new(0, 6)
StopCorner.Parent = StopButton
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
        RunButton.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
    else
        isRunning = true
        RunButton.Text = "ĐANG CHẠY..."
        RunButton.BackgroundColor3 = Color3.fromRGB(255, 165, 0)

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
                RunButton.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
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
    RunButton.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
end)
