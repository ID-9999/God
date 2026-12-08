local ApiBaseURL = "https://duanhackroblox.vercel.app"
-- Để trống nếu lấy script qua /api/payload trên server; chỉ điền khi muốn test tải thẳng từ URL
local FallbackPayloadURL = ""
-- (Tùy chọn) Điền rbxassetid://... ảnh nhân vật anime nam (VD: Sung Jin-Woo, Gojo, Itachi) để làm nền mờ
local AnimeBannerImage = ""

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer

-- Xóa UI cũ nếu chạy lại để tránh chồng chéo
local targetParent
local success, coreGui = pcall(function() return game:GetService("CoreGui") end)
if success and coreGui then
    local old = coreGui:FindFirstChild("ShadowAnimeWrapperUI")
    if old then old:Destroy() end
    targetParent = coreGui
else
    local pGui = player:WaitForChild("PlayerGui")
    local old = pGui:FindFirstChild("ShadowAnimeWrapperUI")
    if old then old:Destroy() end
    targetParent = pGui
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ShadowAnimeWrapperUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local okParent = pcall(function() ScreenGui.Parent = targetParent end)
if not okParent then ScreenGui.Parent = player:WaitForChild("PlayerGui") end

local scriptThread = nil
local isRunning = false
local isKeyVerified = false
local isCheckingKey = false
local currentVerifiedKey = ""

-- BẢNG MÀU DARK ANIME (SHADOW MONARCH)
local Theme = {
    BgDark = Color3.fromRGB(10, 10, 18),
    BgCard = Color3.fromRGB(17, 16, 30),
    BgInput = Color3.fromRGB(22, 20, 38),
    Violet = Color3.fromRGB(138, 43, 226),
    Cyan = Color3.fromRGB(0, 225, 255),
    Crimson = Color3.fromRGB(235, 35, 75),
    Emerald = Color3.fromRGB(0, 235, 165),
    Amber = Color3.fromRGB(255, 185, 50),
    TextMain = Color3.fromRGB(245, 247, 255),
    TextSub = Color3.fromRGB(150, 145, 185),
    StrokeDim = Color3.fromRGB(55, 48, 90)
}

-- HÀM KÉO THẢ MƯỢT (PC & MOBILE)
local function makeDraggable(frame, handle)
    handle = handle or frame
    local dragging, dragInput, dragStart, startPos = false, nil, nil, nil

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            TweenService:Create(frame, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            }):Play()
        end
    end)
end

-- HÀM TẠO GÓC VIỀN TACTICAL ANIME HUD
local function addCornerBrackets(parent, color)
    local brackets = {
        { Anchor = Vector2.new(0, 0), Pos = UDim2.new(0, 5, 0, 5) },
        { Anchor = Vector2.new(1, 0), Pos = UDim2.new(1, -5, 0, 5) },
        { Anchor = Vector2.new(0, 1), Pos = UDim2.new(0, 5, 1, -5) },
        { Anchor = Vector2.new(1, 1), Pos = UDim2.new(1, -5, 1, -5) }
    }
    for i, b in ipairs(brackets) do
        local h = Instance.new("Frame")
        h.BackgroundColor3 = color
        h.BorderSizePixel = 0
        h.BackgroundTransparency = 0.35
        h.AnchorPoint = b.Anchor
        h.Position = b.Pos
        h.Size = UDim2.new(0, 12, 0, 2)
h.Parent = parent

        local v = Instance.new("Frame")
        v.BackgroundColor3 = color
        v.BorderSizePixel = 0
        v.BackgroundTransparency = 0.35
        v.AnchorPoint = b.Anchor
        v.Position = b.Pos
        v.Size = UDim2.new(0, 2, 0, 12)
        v.Parent = parent
    end
end

-- HÀM HIỆU ỨNG HOVER NÚT
local function addButtonHover(btn, stroke, normalTrans, hoverTrans)
    btn.MouseEnter:Connect(function()
        if stroke then
            TweenService:Create(stroke, TweenInfo.new(0.2), { Transparency = hoverTrans or 0 }):Play()
        end
        TweenService:Create(btn, TweenInfo.new(0.2), { BackgroundTransparency = 0.05 }):Play()
    end)
    btn.MouseLeave:Connect(function()
        if stroke then
            TweenService:Create(stroke, TweenInfo.new(0.2), { Transparency = normalTrans or 0.35 }):Play()
        end
        TweenService:Create(btn, TweenInfo.new(0.2), { BackgroundTransparency = 0 }):Play()
    end)
end

-- HTTP & XÁC THỰC SERVER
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
        return false, "◆ Vui lòng nhập mã thức tỉnh (Key)!"
    end

    local userId = tostring(player.UserId)
    local encodedKey = HttpService:UrlEncode(cleanKey)
    local encodedUser = HttpService:UrlEncode(userId)
    local url = string.format("%s/api/checkkey?key=%s&userid=%s", ApiBaseURL, encodedKey, encodedUser)

    local ok, body = pcall(function()
        return httpGetSafe(url)
    end)

    if not ok or not body then
        return false, "◆ Không kết nối được máy chủ Hệ Thống!"
    end

    local status = tostring(body):gsub("^%s+", ""):gsub("%s+$", "")

    if status == "SUCCESS" then
        currentVerifiedKey = cleanKey
        return true, "◆ Thức tỉnh thành công! Đang mở cổng..."
    elseif status == "INVALID" then
        return false, "◆ Key không tồn tại hoặc không hợp lệ!"
    elseif status == "EXPIRED" then
        return false, "◆ Key đã hết hiệu lực!"
    elseif status == "USED" then
        return false, "◆ Key đã hết lượt sử dụng!"
    elseif status == "BOUND_OTHER" then
        return false, "◆ Key đã gắn với Thợ Săn khác!"
    elseif status == "RATE_LIMIT" then
        return false, "◆ Thao tác quá nhanh! Chờ 1 phút rồi thử lại."
    else
        return false, "◆ Phản hồi lỗi từ server: " .. status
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

-- ==========================================
-- 1. BẢNG NHẬP KEY (SHADOW GATE)
-- ==========================================
local KeyFrame = Instance.new("Frame")
KeyFrame.Name = "KeyFrame"
KeyFrame.Parent = ScreenGui
KeyFrame.AnchorPoint = Vector2.new(0.5, 0.5)
KeyFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
KeyFrame.Size = UDim2.new(0, 360, 0, 235)
KeyFrame.BackgroundColor3 = Theme.BgDark
KeyFrame.BorderSizePixel = 0
KeyFrame.Active = true
KeyFrame.ClipsDescendants = true

local KeyScale = Instance.new("UIScale")
KeyScale.Scale = 1
KeyScale.Parent =
KeyFrame

local KeyBgGrad = Instance.new("UIGradient")
KeyBgGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(18, 14, 34)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 9, 15))
})
KeyBgGrad.Rotation = 135
KeyBgGrad.Parent = KeyFrame

local KeyUICorner = Instance.new("UICorner")
KeyUICorner.CornerRadius = UDim.new(0, 8)
KeyUICorner.Parent = KeyFrame

local KeyUIStroke = Instance.new("UIStroke")
KeyUIStroke.Thickness = 2
KeyUIStroke.Color = Color3.fromRGB(255, 255, 255)
KeyUIStroke.Parent = KeyFrame

local KeyStrokeGrad = Instance.new("UIGradient")
KeyStrokeGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Theme.Cyan),
    ColorSequenceKeypoint.new(0.5, Theme.Violet),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 25, 65))
})
KeyStrokeGrad.Parent = KeyUIStroke

if AnimeBannerImage ~= "" then
    local KeyBanner = Instance.new("ImageLabel")
    KeyBanner.BackgroundTransparency = 1
    KeyBanner.Size = UDim2.new(1, 0, 1, 0)
    KeyBanner.Image = AnimeBannerImage
    KeyBanner.ImageTransparency = 0.85
    KeyBanner.ScaleType = Enum.ScaleType.Crop
    KeyBanner.Parent = KeyFrame
end

addCornerBrackets(KeyFrame, Theme.Cyan)

-- Header Bảng Key
local KeyHeader = Instance.new("Frame")
KeyHeader.BackgroundTransparency = 1
KeyHeader.Size = UDim2.new(1, 0, 0, 54)
KeyHeader.Parent = KeyFrame

local KeyAccentBar = Instance.new("Frame")
KeyAccentBar.BackgroundColor3 = Theme.Cyan
KeyAccentBar.BorderSizePixel = 0
KeyAccentBar.Position = UDim2.new(0, 16, 0, 14)
KeyAccentBar.Size = UDim2.new(0, 3, 0, 28)
KeyAccentBar.Parent = KeyHeader

local KeyTitle = Instance.new("TextLabel")
KeyTitle.Parent = KeyHeader
KeyTitle.BackgroundTransparency = 1
KeyTitle.Position = UDim2.new(0, 27, 0, 11)
KeyTitle.Size = UDim2.new(0, 220, 0, 20)
KeyTitle.Font = Enum.Font.GothamBlack
KeyTitle.Text = "「 SHADOW GATE 」"
KeyTitle.TextColor3 = Theme.TextMain
KeyTitle.TextSize = 16
KeyTitle.TextXAlignment = Enum.TextXAlignment.Left

local KeySubTitle = Instance.new("TextLabel")
KeySubTitle.Parent = KeyHeader
KeySubTitle.BackgroundTransparency = 1
KeySubTitle.Position = UDim2.new(0, 28, 0, 31)
KeySubTitle.Size = UDim2.new(0, 220, 0, 14)
KeySubTitle.Font = Enum.Font.GothamMedium
KeySubTitle.Text = "影の門 • XÁC THỰC THỢ SĂN"
KeySubTitle.TextColor3 = Theme.TextSub
KeySubTitle.TextSize = 10
KeySubTitle.TextXAlignment = Enum.TextXAlignment.Left

local RankBadge = Instance.new("TextLabel")
RankBadge.Parent = KeyHeader
RankBadge.AnchorPoint = Vector2.new(1, 0)
RankBadge.Position = UDim2.new(1, -16, 0, 16)
RankBadge.Size = UDim2.new(0, 74, 0, 22)
RankBadge.BackgroundColor3 = Color3.fromRGB(28, 20, 52)
RankBadge.Font = Enum.Font.GothamBold
RankBadge.Text = "RANK : S"
RankBadge.TextColor3 = Theme.Cyan
RankBadge.TextSize = 11

local RankCorner = Instance.new("UICorner")
RankCorner.CornerRadius = UDim.new(0, 4)
RankCorner.Parent = RankBadge

local RankStroke = Instance.new("UIStroke")
RankStroke.Color = Theme.Violet
RankStroke.Thickness = 1
RankStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
RankStroke.Parent = RankBadge

local KeyDivider = Instance.new("Frame")
KeyDivider.Parent = KeyFrame
KeyDivider.Position = UDim2.new(0.05, 0, 0, 54)
KeyDivider.Size = UDim2.new(0.9, 0, 0, 1)
KeyDivider.BackgroundColor3 = Theme.Violet
KeyDivider.BackgroundTransparency = 0.5
KeyDivider.BorderSizePixel = 0

local KeyStatus = Instance.new("TextLabel")
KeyStatus.Name = "KeyStatus"
KeyStatus.Parent = KeyFrame
KeyStatus.BackgroundTransparency = 1
KeyStatus.Position = UDim2.new(0.06, 0, 0, 62)
KeyStatus.Size = UDim2.new(0.88, 0, 0, 20)
KeyStatus.Font = Enum.Font.GothamMedium
KeyStatus.Text = "◆ Nhập mã thức tỉnh để truy cập Hệ Thống"
KeyStatus.TextColor3 = Theme.TextSub
KeyStatus.TextSize = 12
KeyStatus.TextWrapped = true
KeyStatus.TextXAlignment = Enum.TextXAlignment.Left

local KeyInput = Instance.new("TextBox")
KeyInput.Parent = KeyFrame
KeyInput.Position = UDim2.new(0.06, 0, 0, 88)
KeyInput.Size = UDim2.new(0.88, 0, 0, 42)
KeyInput.BackgroundColor3 = Theme.BgInput
KeyInput.BorderSizePixel = 0
KeyInput.Font =
Enum.Font.GothamMedium
KeyInput.PlaceholderText = "Nhập Key kích hoạt tại đây..."
KeyInput.PlaceholderColor3 = Color3.fromRGB(105, 100, 140)
KeyInput.Text = ""
KeyInput.TextColor3 = Theme.TextMain
KeyInput.TextSize = 13
KeyInput.ClearTextOnFocus = false
KeyInput.TextXAlignment = Enum.TextXAlignment.Left

local KeyInputPadding = Instance.new("UIPadding")
KeyInputPadding.PaddingLeft = UDim.new(0, 14)
KeyInputPadding.PaddingRight = UDim.new(0, 14)
KeyInputPadding.Parent = KeyInput

local KeyInputCorner = Instance.new("UICorner")
KeyInputCorner.CornerRadius = UDim.new(0, 6)
KeyInputCorner.Parent = KeyInput

local KeyInputStroke = Instance.new("UIStroke")
KeyInputStroke.Color = Theme.StrokeDim
KeyInputStroke.Thickness = 1.2
KeyInputStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
KeyInputStroke.Parent = KeyInput

KeyInput.Focused:Connect(function()
    TweenService:Create(KeyInputStroke, TweenInfo.new(0.2), { Color = Theme.Cyan, Thickness = 1.6 }):Play()
end)
KeyInput.FocusLost:Connect(function()
    TweenService:Create(KeyInputStroke, TweenInfo.new(0.2), { Color = Theme.StrokeDim, Thickness = 1.2 }):Play()
end)

local EnterButton = Instance.new("TextButton")
EnterButton.Parent = KeyFrame
EnterButton.Position = UDim2.new(0.06, 0, 0, 144)
EnterButton.Size = UDim2.new(0.88, 0, 0, 42)
EnterButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
EnterButton.BorderSizePixel = 0
EnterButton.AutoButtonColor = false
EnterButton.Font = Enum.Font.GothamBlack
EnterButton.Text = "⚡ THỨC TỈNH HỆ THỐNG"
EnterButton.TextColor3 = Theme.TextMain
EnterButton.TextSize = 14

local EnterGrad = Instance.new("UIGradient")
EnterGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(115, 35, 235)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 175, 240))
})
EnterGrad.Parent = EnterButton

local EnterCorner = Instance.new("UICorner")
EnterCorner.CornerRadius = UDim.new(0, 6)
EnterCorner.Parent = EnterButton

local EnterStroke = Instance.new("UIStroke")
EnterStroke.Color = Theme.Cyan
EnterStroke.Thickness = 1.2
EnterStroke.Transparency = 0.35
EnterStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
EnterStroke.Parent = EnterButton

addButtonHover(EnterButton, EnterStroke, 0.35, 0)

local KeyFooter = Instance.new("TextLabel")
KeyFooter.Parent = KeyFrame
KeyFooter.BackgroundTransparency = 1
KeyFooter.Position = UDim2.new(0, 0, 1, -28)
KeyFooter.Size = UDim2.new(1, 0, 0, 18)
KeyFooter.Font = Enum.Font.Gotham
KeyFooter.Text = "「 SHADOW PROTOCOL // AWAKENING 」"
KeyFooter.TextColor3 = Color3.fromRGB(95, 90, 130)
KeyFooter.TextSize = 10

makeDraggable(KeyFrame, KeyHeader)

-- ==========================================
-- 2. MENU CHÍNH (SHADOW MONARCH HUB)
-- ==========================================
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Parent = ScreenGui
MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
MainFrame.Position = UDim2.new(0.5, 0, 1.4, 0)
MainFrame.Size = UDim2.new(0, 400, 0, 260)
MainFrame.BackgroundColor3 = Theme.BgDark
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Visible = false
MainFrame.ClipsDescendants = true

local MainBgGrad = Instance.new("UIGradient")
MainBgGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 15, 38)),
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(11, 11, 20)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 10, 26))
})
MainBgGrad.Rotation = 125
MainBgGrad.Parent = MainFrame

local MainUICorner = Instance.new("UICorner")
MainUICorner.CornerRadius = UDim.new(0, 8)
MainUICorner.Parent = MainFrame

local MainUIStroke = Instance.new("UIStroke")
MainUIStroke.Color = Color3.fromRGB(255, 255, 255)
MainUIStroke.Thickness = 2
MainUIStroke.Parent = MainFrame

local MainStrokeGrad = Instance.new("UIGradient")
MainStrokeGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Theme.Violet),
    ColorSequenceKeypoint.new(0.5, Theme.Cyan),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(35, 20, 65))
})
MainStrokeGrad.Parent = MainUIStroke

if AnimeBannerImage ~= "" then
    local MainBanner =
Instance.new("ImageLabel")
    MainBanner.BackgroundTransparency = 1
    MainBanner.Size = UDim2.new(1, 0, 1, 0)
    MainBanner.Image = AnimeBannerImage
    MainBanner.ImageTransparency = 0.84
    MainBanner.ScaleType = Enum.ScaleType.Crop
    MainBanner.Parent = MainFrame
end

addCornerBrackets(MainFrame, Theme.Violet)

-- Header Menu Chính
local MainHeader = Instance.new("Frame")
MainHeader.BackgroundTransparency = 1
MainHeader.Size = UDim2.new(1, 0, 0, 56)
MainHeader.Parent = MainFrame

local MainAccent = Instance.new("Frame")
MainAccent.BackgroundColor3 = Theme.Violet
MainAccent.BorderSizePixel = 0
MainAccent.Position = UDim2.new(0, 16, 0, 14)
MainAccent.Size = UDim2.new(0, 4, 0, 30)
MainAccent.Parent = MainHeader

local MainTitle = Instance.new("TextLabel")
MainTitle.Parent = MainHeader
MainTitle.BackgroundTransparency = 1
MainTitle.Position = UDim2.new(0, 28, 0, 11)
MainTitle.Size = UDim2.new(0, 260, 0, 22)
MainTitle.Font = Enum.Font.GothamBlack
MainTitle.Text = "SHADOW MONARCH"
MainTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
MainTitle.TextSize = 18
MainTitle.TextXAlignment = Enum.TextXAlignment.Left

local TitleGrad = Instance.new("UIGradient")
TitleGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(1, Theme.Cyan)
})
TitleGrad.Parent = MainTitle

local MainSubTitle = Instance.new("TextLabel")
MainSubTitle.Parent = MainHeader
MainSubTitle.BackgroundTransparency = 1
MainSubTitle.Position = UDim2.new(0, 28, 0, 33)
MainSubTitle.Size = UDim2.new(0, 260, 0, 14)
MainSubTitle.Font = Enum.Font.GothamBold
MainSubTitle.Text = "「 闇の君主 」 • SYSTEM CONTROLLER"
MainSubTitle.TextColor3 = Color3.fromRGB(165, 130, 255)
MainSubTitle.TextSize = 10
MainSubTitle.TextXAlignment = Enum.TextXAlignment.Left

-- Nút Thu Gọn & Đóng
local MinBtn = Instance.new("TextButton")
MinBtn.Parent = MainHeader
MinBtn.AnchorPoint = Vector2.new(1, 0)
MinBtn.Position = UDim2.new(1, -50, 0, 15)
MinBtn.Size = UDim2.new(0, 28, 0, 26)
MinBtn.BackgroundColor3 = Theme.BgCard
MinBtn.Font = Enum.Font.GothamBold
MinBtn.Text = "—"
MinBtn.TextColor3 = Theme.TextSub
MinBtn.TextSize = 13

local MinCorner = Instance.new("UICorner")
MinCorner.CornerRadius = UDim.new(0, 5)
MinCorner.Parent = MinBtn

local MinStroke = Instance.new("UIStroke")
MinStroke.Color = Theme.StrokeDim
MinStroke.Thickness = 1
MinStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
MinStroke.Parent = MinBtn

local CloseBtn = Instance.new("TextButton")
CloseBtn.Parent = MainHeader
CloseBtn.AnchorPoint = Vector2.new(1, 0)
CloseBtn.Position = UDim2.new(1, -16, 0, 15)
CloseBtn.Size = UDim2.new(0, 28, 0, 26)
CloseBtn.BackgroundColor3 = Color3.fromRGB(40, 16, 28)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.Text = "✕"
CloseBtn.TextColor3 = Theme.Crimson
CloseBtn.TextSize = 13

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(0, 5)
CloseCorner.Parent = CloseBtn

local CloseStroke = Instance.new("UIStroke")
CloseStroke.Color = Theme.Crimson
CloseStroke.Thickness = 1
CloseStroke.Transparency = 0.4
CloseStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
CloseStroke.Parent = CloseBtn

local MainDivider = Instance.new("Frame")
MainDivider.Parent = MainFrame
MainDivider.Position = UDim2.new(0.04, 0, 0, 56)
MainDivider.Size = UDim2.new(0.92, 0, 0, 1)
MainDivider.BackgroundColor3 = Theme.Violet
MainDivider.BackgroundTransparency = 0.55
MainDivider.BorderSizePixel = 0

-- Khung HUD Trạng Thái Thợ Săn
local StatusCard = Instance.new("Frame")
StatusCard.Parent = MainFrame
StatusCard.Position = UDim2.new(0.05, 0, 0, 70)
StatusCard.Size = UDim2.new(0.9, 0, 0, 78)
StatusCard.BackgroundColor3 = Theme.BgCard
StatusCard.BorderSizePixel = 0

local StatusCardCorner = Instance.new("UICorner")
StatusCardCorner.CornerRadius = UDim.new(0, 6)
StatusCardCorner.Parent = StatusCard

local StatusCardStroke = Instance.new("UIStroke")
StatusCardStroke.Color = Theme.StrokeDim
StatusCardStroke.Thickness = 1
StatusCardStroke.Parent = StatusCard

local HunterLabel = Instance.new("TextLabel")
HunterLabel.Parent =
StatusCard
HunterLabel.BackgroundTransparency = 1
HunterLabel.Position = UDim2.new(0, 14, 0, 10)
HunterLabel.Size = UDim2.new(1, -28, 0, 18)
HunterLabel.Font = Enum.Font.GothamBold
HunterLabel.Text = string.format("HUNTER : %s (@%s)", player.DisplayName, player.Name)
HunterLabel.TextColor3 = Theme.TextMain
HunterLabel.TextSize = 12
HunterLabel.TextXAlignment = Enum.TextXAlignment.Left

local StateDot = Instance.new("Frame")
StateDot.Parent = StatusCard
StateDot.Position = UDim2.new(0, 14, 0, 36)
StateDot.Size = UDim2.new(0, 8, 0, 8)
StateDot.BackgroundColor3 = Theme.Cyan
StateDot.BorderSizePixel = 0

local StateDotCorner = Instance.new("UICorner")
StateDotCorner.CornerRadius = UDim.new(1, 0)
StateDotCorner.Parent = StateDot

local StateLabel = Instance.new("TextLabel")
StateLabel.Parent = StatusCard
StateLabel.BackgroundTransparency = 1
StateLabel.Position = UDim2.new(0, 28, 0, 31)
StateLabel.Size = UDim2.new(1, -42, 0, 18)
StateLabel.Font = Enum.Font.GothamMedium
StateLabel.Text = "TRẠNG THÁI : [ CHỜ MỆNH LỆNH ]"
StateLabel.TextColor3 = Theme.Cyan
StateLabel.TextSize = 12
StateLabel.TextXAlignment = Enum.TextXAlignment.Left

-- Thanh Năng Lượng (Mana Bar)
local ManaBarBg = Instance.new("Frame")
ManaBarBg.Parent = StatusCard
ManaBarBg.Position = UDim2.new(0, 14, 0, 58)
ManaBarBg.Size = UDim2.new(1, -28, 0, 6)
ManaBarBg.BackgroundColor3 = Color3.fromRGB(10, 10, 18)
ManaBarBg.BorderSizePixel = 0

local ManaBarBgCorner = Instance.new("UICorner")
ManaBarBgCorner.CornerRadius = UDim.new(1, 0)
ManaBarBgCorner.Parent = ManaBarBg

local ManaBarFill = Instance.new("Frame")
ManaBarFill.Parent = ManaBarBg
ManaBarFill.Size = UDim2.new(0.18, 0, 1, 0)
ManaBarFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
ManaBarFill.BorderSizePixel = 0

local ManaBarFillCorner = Instance.new("UICorner")
ManaBarFillCorner.CornerRadius = UDim.new(1, 0)
ManaBarFillCorner.Parent = ManaBarFill

local ManaGrad = Instance.new("UIGradient")
ManaGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Theme.Violet),
    ColorSequenceKeypoint.new(1, Theme.Cyan)
})
ManaGrad.Parent = ManaBarFill

-- Nút CHẠY & DỪNG
local RunButton = Instance.new("TextButton")
RunButton.Parent = MainFrame
RunButton.Position = UDim2.new(0.05, 0, 0, 164)
RunButton.Size = UDim2.new(0.43, 0, 0, 46)
RunButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
RunButton.BorderSizePixel = 0
RunButton.AutoButtonColor = false
RunButton.Font = Enum.Font.GothamBlack
RunButton.Text = "⚔ KHỞI CHẠY"
RunButton.TextColor3 = Theme.TextMain
RunButton.TextSize = 14

local RunGrad = Instance.new("UIGradient")
RunGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(95, 40, 230)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 180, 240))
})
RunGrad.Parent = RunButton

local RunCorner = Instance.new("UICorner")
RunCorner.CornerRadius = UDim.new(0, 6)
RunCorner.Parent = RunButton

local RunStroke = Instance.new("UIStroke")
RunStroke.Color = Theme.Cyan
RunStroke.Thickness = 1.3
RunStroke.Transparency = 0.35
RunStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
RunStroke.Parent = RunButton

addButtonHover(RunButton, RunStroke, 0.35, 0)

local StopButton = Instance.new("TextButton")
StopButton.Parent = MainFrame
StopButton.Position = UDim2.new(0.52, 0, 0, 164)
StopButton.Size = UDim2.new(0.43, 0, 0, 46)
StopButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
StopButton.BorderSizePixel = 0
StopButton.AutoButtonColor = false
StopButton.Font = Enum.Font.GothamBlack
StopButton.Text = "✖ DỪNG LẠI"
StopButton.TextColor3 = Theme.TextMain
StopButton.TextSize = 14

local StopGrad = Instance.new("UIGradient")
StopGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(195, 20, 65)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(95, 15, 45))
})
StopGrad.Parent = StopButton

local StopCorner = Instance.new("UICorner")
StopCorner.CornerRadius = UDim.new(0, 6)
StopCorner.Parent = StopButton

local StopStroke = Instance.new("UIStroke")
StopStroke.Color = Theme.Crimson
StopStroke.Thickness = 1.3
StopStroke.Transparency =
0.35
StopStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
StopStroke.Parent = StopButton

addButtonHover(StopButton, StopStroke, 0.35, 0)

-- Footer Menu Chính
local MainFooter = Instance.new("TextLabel")
MainFooter.Parent = MainFrame
MainFooter.BackgroundTransparency = 1
MainFooter.Position = UDim2.new(0.05, 0, 1, -32)
MainFooter.Size = UDim2.new(0.9, 0, 0, 20)
MainFooter.Font = Enum.Font.Gotham
MainFooter.Text = "◆ SHADOW CORE ONLINE                 [RightShift] Ẩn / Hiện"
MainFooter.TextColor3 = Color3.fromRGB(105, 100, 140)
MainFooter.TextSize = 10
MainFooter.TextXAlignment = Enum.TextXAlignment.Left

makeDraggable(MainFrame, MainHeader)

-- Nút Nổi Thu Gọn (Hỗ trợ cả Mobile & PC)
local FloatingBadge = Instance.new("TextButton")
FloatingBadge.Name = "ShadowMiniToggle"
FloatingBadge.Parent = ScreenGui
FloatingBadge.AnchorPoint = Vector2.new(0, 0.5)
FloatingBadge.Position = UDim2.new(0, 18, 0.5, 0)
FloatingBadge.Size = UDim2.new(0, 48, 0, 48)
FloatingBadge.BackgroundColor3 = Theme.BgDark
FloatingBadge.Font = Enum.Font.GothamBlack
FloatingBadge.Text = "「S」"
FloatingBadge.TextColor3 = Theme.Cyan
FloatingBadge.TextSize = 16
FloatingBadge.Visible = false

local FloatCorner = Instance.new("UICorner")
FloatCorner.CornerRadius = UDim.new(0, 10)
FloatCorner.Parent = FloatingBadge

local FloatStroke = Instance.new("UIStroke")
FloatStroke.Color = Theme.Violet
FloatStroke.Thickness = 2
FloatStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
FloatStroke.Parent = FloatingBadge

makeDraggable(FloatingBadge, FloatingBadge)

-- HIỆU ỨNG XOAY VIỀN AURA ANIME
local auraConn = RunService.RenderStepped:Connect(function(dt)
    KeyStrokeGrad.Rotation = (KeyStrokeGrad.Rotation + 75 * dt) % 360
    MainStrokeGrad.Rotation = (MainStrokeGrad.Rotation + 75 * dt) % 360
end)

-- ==========================================
-- 3. LOGIC CẬP NHẬT TRẠNG THÁI & SỰ KIỆN
-- ==========================================
local function setVisualRunningState(running, customMsg)
    if running then
        RunButton.Text = "⚡ ĐANG CHẠY..."
        RunGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 175, 140)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 195, 255))
        })
        StateDot.BackgroundColor3 = Theme.Emerald
        StateLabel.TextColor3 = Theme.Emerald
        StateLabel.Text = customMsg or "TRẠNG THÁI : [ ĐANG KÍCH HOẠT SỨC MẠNH ]"
        TweenService:Create(ManaBarFill, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Size = UDim2.new(1, 0, 1, 0)
        }):Play()
    else
        RunButton.Text = "⚔ KHỞI CHẠY"
        RunGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(95, 40, 230)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 180, 240))
        })
        StateDot.BackgroundColor3 = Theme.Cyan
        StateLabel.TextColor3 = Theme.Cyan
        StateLabel.Text = customMsg or "TRẠNG THÁI : [ CHỜ MỆNH LỆNH ]"
        TweenService:Create(ManaBarFill, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.new(0.18, 0, 1, 0)
        }):Play()
    end
end

-- Ẩn / Hiện UI
local isMinimized = false
local function toggleMinimize()
    if not isKeyVerified then return end
    isMinimized = not isMinimized
    MainFrame.Visible = not isMinimized
    FloatingBadge.Visible = isMinimized
end

MinBtn.MouseButton1Click:Connect(toggleMinimize)
FloatingBadge.MouseButton1Click:Connect(toggleMinimize)

local inputConn = UserInputService.InputBegan:Connect(function(input, gp)
    if not gp and input.KeyCode == Enum.KeyCode.RightShift then
        toggleMinimize()
    end
end)

CloseBtn.MouseButton1Click:Connect(function()
    if scriptThread then
        pcall(function() task.cancel(scriptThread) end)
        scriptThread = nil
    end
    ScreenGui:Destroy()
end)

ScreenGui.Destroying:Connect(function()
    if auraConn then auraConn:Disconnect() end
    if inputConn then inputConn:Disconnect() end
end)

-- KIỂM TRA KEY & CHUYỂN
CẢNH
EnterButton.MouseButton1Click:Connect(function()
    if isCheckingKey or isKeyVerified then return end
    isCheckingKey = true
    EnterButton.Text = "⏳ ĐANG XÁC THỰC..."
    KeyStatus.TextColor3 = Theme.Amber
    KeyStatus.Text = "◆ Đang kết nối tới cổng Hệ Thống..."

    task.spawn(function()
        local ok, msg = verifyKeyWithServer(KeyInput.Text)
        if not ok then
            isCheckingKey = false
            EnterButton.Text = "⚡ THỨC TỈNH HỆ THỐNG"
            KeyStatus.TextColor3 = Theme.Crimson
            KeyStatus.Text = msg
            return
        end

        isKeyVerified = true
        isCheckingKey = false
        KeyStatus.TextColor3 = Theme.Emerald
        KeyStatus.Text = msg

        TweenService:Create(KeyScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
            Scale = 0.75
        }):Play()
        local keyTweenOut = TweenService:Create(KeyFrame, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Position = UDim2.new(0.5, 0, -0.4, 0)
        })
        keyTweenOut:Play()

        task.wait(0.36)
        KeyFrame.Visible = false
        MainFrame.Visible = true

        local mainTweenIn = TweenService:Create(MainFrame, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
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
        setVisualRunningState(false, "TRẠNG THÁI : [ ĐÃ TẠM DỪNG ]")
    else
        isRunning = true
        setVisualRunningState(true)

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
                setVisualRunningState(false, "TRẠNG THÁI : [ LỖI KẾT NỐI PAYLOAD ]")
                StateLabel.TextColor3 = Theme.Crimson
                StateDot.BackgroundColor3 = Theme.Crimson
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
    setVisualRunningState(false, "TRẠNG THÁI : [ ĐÃ PHONG ẤN / DỪNG ]")
end)
