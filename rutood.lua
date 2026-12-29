if getgenv().SpectateCleanup then
    pcall(getgenv().SpectateCleanup)
    getgenv().SpectateCleanup = nil
end

local Players = cloneref(game:GetService("Players"))
local ws = cloneref(game:GetService("Workspace"))
local uis = cloneref(game:GetService("UserInputService"))
local rs = cloneref(game:GetService("RunService"))
local hs = cloneref(game:GetService("HttpService"))
local ts = cloneref(game:GetService("TweenService"))

local lp = Players.LocalPlayer
local cam = ws.CurrentCamera

local allyFile = "spectate_allies.json"
local allies = {}
local friends = {}
local conns = {}
local charConns = {}
local target = nil
local targetCharConn = nil
local rows = {}
local espObjs = {}
local minimized = false
local alive = true

local espOn = true
local friendEspOn = true
local allyEspOn = true
local onlyFaOn = false
local notifyOn = true

local colOther = Color3.fromRGB(235, 90, 90)
local colFriend = Color3.fromRGB(70, 225, 130)
local colAlly = Color3.fromRGB(255, 205, 65)
local colTarget = Color3.fromRGB(85, 175, 255)

local function loadAllies()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then return end
    local ok, raw = pcall(function()
        if isfile(allyFile) then
            return readfile(allyFile)
        end
        return nil
    end)
    if not ok or not raw or raw == "" then return end
    local decodedOk, tbl = pcall(function()
        return hs:JSONDecode(raw)
    end)
    if decodedOk and type(tbl) == "table" then
        for k, v in tbl do
            if v then
                allies[tostring(k)] = true
            end
        end
    end
end

local function saveAllies()
    if type(writefile) ~= "function" then return end
    pcall(function()
        writefile(allyFile, hs:JSONEncode(allies))
    end)
end

loadAllies()

local function isAlly(plr)
    return plr ~= nil and allies[tostring(plr.UserId)] == true
end

local function isFriend(plr)
    return plr ~= nil and friends[plr.UserId] == true
end

local function isFa(plr)
    return isAlly(plr) or isFriend(plr)
end

local function getRole(plr)
    if plr == target then return "target" end
    if isAlly(plr) then return "ally" end
    if isFriend(plr) then return "friend" end
    return "other"
end

local function getRoleColor(role)
    if role == "target" then return colTarget end
    if role == "ally" then return colAlly end
    if role == "friend" then return colFriend end
    return colOther
end

local function getSubject(plr)
    local chr = plr and plr.Character
    if not chr then return nil end
    return chr:FindFirstChildOfClass("Humanoid") or chr:FindFirstChild("HumanoidRootPart")
end

local gui = Instance.new("ScreenGui")
gui.Name = "SpectateESP_" .. tostring(math.random(1000, 9999))
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = gethui()

local espFolder = Instance.new("Folder")
espFolder.Name = "ESPObjects"
espFolder.Parent = gui

local notifHolder = Instance.new("Frame")
notifHolder.Size = UDim2.new(0, 260, 1, -24)
notifHolder.Position = UDim2.new(1, -274, 0, 12)
notifHolder.BackgroundTransparency = 1
notifHolder.Parent = gui

local notifLayout = Instance.new("UIListLayout")
notifLayout.Padding = UDim.new(0, 6)
notifLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
notifLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
notifLayout.SortOrder = Enum.SortOrder.LayoutOrder
notifLayout.Parent = notifHolder

local notifOrder = 0
local function pushNotify(text, accent)
    if not notifyOn or not alive then return end
    notifOrder += 1
    local card = Instance.new("Frame")
    card.LayoutOrder = notifOrder
    card.Size = UDim2.new(1, 0, 0, 42)
    card.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
    card.BackgroundTransparency = 0.08
    card.BorderSizePixel = 0
    card.Parent = notifHolder
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

    local stroke = Instance.new("UIStroke")
    stroke.Color = accent
    stroke.Thickness = 1.2
    stroke.Transparency = 0.25
    stroke.Parent = card

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0, 4, 1, -12)
    bar.Position = UDim2.new(0, 6, 0, 6)
    bar.BackgroundColor3 = accent
    bar.BorderSizePixel = 0
    bar.Parent = card
    Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 3)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -24, 1, -8)
    lbl.Position = UDim2.new(0, 16, 0, 4)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(235, 238, 246)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = card

    task.delay(4, function()
        if not card or not card.Parent then return end
        local fade = ts:Create(card, TweenInfo.new(0.25), { BackgroundTransparency = 1 })
        local fadeTxt = ts:Create(lbl, TweenInfo.new(0.25), { TextTransparency = 1 })
        local fadeBar = ts:Create(bar, TweenInfo.new(0.25), { BackgroundTransparency = 1 })
        local fadeStr = ts:Create(stroke, TweenInfo.new(0.25), { Transparency = 1 })
        fade:Play()
        fadeTxt:Play()
        fadeBar:Play()
        fadeStr:Play()
        fade.Completed:Wait()
        if card and card.Parent then
            card:Destroy()
        end
    end)
end

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 290, 0, 444)
main.Position = UDim2.new(0, 24, 0.5, -222)
main.BackgroundColor3 = Color3.fromRGB(18, 19, 24)
main.BorderSizePixel = 0
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(52, 56, 70)
mainStroke.Thickness = 1
mainStroke.Parent = main

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 36)
top.BackgroundColor3 = Color3.fromRGB(25, 27, 35)
top.BorderSizePixel = 0
top.Parent = main
Instance.new("UICorner", top).CornerRadius = UDim.new(0, 10)

local topFix = Instance.new("Frame")
topFix.Size = UDim2.new(1, 0, 0, 10)
topFix.Position = UDim2.new(0, 0, 1, -10)
topFix.BackgroundColor3 = Color3.fromRGB(25, 27, 35)
topFix.BorderSizePixel = 0
topFix.Parent = top

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -76, 1, 0)
title.Position = UDim2.new(0, 12, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Spectate & ESP"
title.TextColor3 = Color3.fromRGB(235, 238, 245)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = top

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 26, 0, 26)
minBtn.Position = UDim2.new(1, -58, 0.5, -13)
minBtn.BackgroundColor3 = Color3.fromRGB(38, 41, 52)
minBtn.BorderSizePixel = 0
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(220, 224, 235)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 14
minBtn.Parent = top
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 26, 0, 26)
closeBtn.Position = UDim2.new(1, -29, 0.5, -13)
closeBtn.BackgroundColor3 = Color3.fromRGB(165, 52, 62)
closeBtn.BorderSizePixel = 0
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 12
closeBtn.Parent = top
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

local body = Instance.new("Frame")
body.Size = UDim2.new(1, 0, 1, -36)
body.Position = UDim2.new(0, 0, 0, 36)
body.BackgroundTransparency = 1
body.Parent = main

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -20, 0, 20)
status.Position = UDim2.new(0, 10, 0, 8)
status.BackgroundTransparency = 1
status.Text = "Viewing: Self"
status.TextColor3 = Color3.fromRGB(130, 195, 255)
status.Font = Enum.Font.GothamMedium
status.TextSize = 12
status.TextTruncate = Enum.TextTruncate.AtEnd
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = body

local togglesFrame1 = Instance.new("Frame")
togglesFrame1.Size = UDim2.new(1, -20, 0, 28)
togglesFrame1.Position = UDim2.new(0, 10, 0, 32)
togglesFrame1.BackgroundTransparency = 1
togglesFrame1.Parent = body

local togglesFrame2 = Instance.new("Frame")
togglesFrame2.Size = UDim2.new(1, -20, 0, 28)
togglesFrame2.Position = UDim2.new(0, 10, 0, 64)
togglesFrame2.BackgroundTransparency = 1
togglesFrame2.Parent = body

local function makeToggle(parent, txt, pos, size)
    local b = Instance.new("TextButton")
    b.Size = size
    b.Position = pos
    b.BorderSizePixel = 0
    b.Text = txt
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.Parent = parent
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local espBtn = makeToggle(togglesFrame1, "ESP: ON", UDim2.new(0, 0, 0, 0), UDim2.new(0.32, -3, 1, 0))
local friendBtn = makeToggle(togglesFrame1, "Friends: ON", UDim2.new(0.32, 2, 0, 0), UDim2.new(0.36, -4, 1, 0))
local allyBtn = makeToggle(togglesFrame1, "Allies: ON", UDim2.new(0.68, 2, 0, 0), UDim2.new(0.32, -2, 1, 0))

local onlyFaBtn = makeToggle(togglesFrame2, "Only F/A: OFF", UDim2.new(0, 0, 0, 0), UDim2.new(0.5, -3, 1, 0))
local notifyBtn = makeToggle(togglesFrame2, "Notify: ON", UDim2.new(0.5, 3, 0, 0), UDim2.new(0.5, -3, 1, 0))

local function styleToggles()
    espBtn.Text = espOn and "ESP: ON" or "ESP: OFF"
    espBtn.BackgroundColor3 = espOn and Color3.fromRGB(46, 108, 196) or Color3.fromRGB(40, 43, 55)

    friendBtn.Text = friendEspOn and "Friends: ON" or "Friends: OFF"
    friendBtn.BackgroundColor3 = friendEspOn and Color3.fromRGB(42, 148, 88) or Color3.fromRGB(40, 43, 55)

    allyBtn.Text = allyEspOn and "Allies: ON" or "Allies: OFF"
    allyBtn.BackgroundColor3 = allyEspOn and Color3.fromRGB(190, 145, 36) or Color3.fromRGB(40, 43, 55)

    onlyFaBtn.Text = onlyFaOn and "Only F/A: ON" or "Only F/A: OFF"
    onlyFaBtn.BackgroundColor3 = onlyFaOn and Color3.fromRGB(130, 82, 200) or Color3.fromRGB(40, 43, 55)

    notifyBtn.Text = notifyOn and "Notify: ON" or "Notify: OFF"
    notifyBtn.BackgroundColor3 = notifyOn and Color3.fromRGB(50, 130, 150) or Color3.fromRGB(40, 43, 55)
end
styleToggles()

local search = Instance.new("TextBox")
search.Size = UDim2.new(1, -20, 0, 30)
search.Position = UDim2.new(0, 10, 0, 98)
search.BackgroundColor3 = Color3.fromRGB(28, 30, 39)
search.BorderSizePixel = 0
search.PlaceholderText = "Search player..."
search.PlaceholderColor3 = Color3.fromRGB(120, 126, 145)
search.Text = ""
search.TextColor3 = Color3.fromRGB(235, 238, 245)
search.Font = Enum.Font.Gotham
search.TextSize = 12
search.ClearTextOnFocus = false
search.Parent = body
Instance.new("UICorner", search).CornerRadius = UDim.new(0, 7)

local searchPad = Instance.new("UIPadding")
searchPad.PaddingLeft = UDim.new(0, 9)
searchPad.PaddingRight = UDim.new(0, 9)
searchPad.Parent = search

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -20, 1, -182)
list.Position = UDim2.new(0, 10, 0, 134)
list.BackgroundColor3 = Color3.fromRGB(22, 24, 31)
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.ScrollBarImageColor3 = Color3.fromRGB(80, 88, 110)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.Parent = body
Instance.new("UICorner", list).CornerRadius = UDim.new(0, 8)

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 4)
listLayout.SortOrder = Enum.SortOrder.Name
listLayout.Parent = list

local listPad = Instance.new("UIPadding")
listPad.PaddingTop = UDim.new(0, 6)
listPad.PaddingBottom = UDim.new(0, 6)
listPad.PaddingLeft = UDim.new(0, 6)
listPad.PaddingRight = UDim.new(0, 6)
listPad.Parent = list

local controls = Instance.new("Frame")
controls.Size = UDim2.new(1, -20, 0, 32)
controls.Position = UDim2.new(0, 10, 1, -40)
controls.BackgroundTransparency = 1
controls.Parent = body

local function makeBtn(txt, pos, size, bg)
    local b = Instance.new("TextButton")
    b.Size = size
    b.Position = pos
    b.BackgroundColor3 = bg
    b.BorderSizePixel = 0
    b.Text = txt
    b.TextColor3 = Color3.fromRGB(240, 242, 248)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.Parent = controls
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
    return b
end

local prevBtn = makeBtn("< Prev", UDim2.new(0, 0, 0, 0), UDim2.new(0.3, -3, 1, 0), Color3.fromRGB(40, 44, 58))
local resetBtn = makeBtn("Self", UDim2.new(0.3, 3, 0, 0), UDim2.new(0.4, -6, 1, 0), Color3.fromRGB(46, 108, 196))
local nextBtn = makeBtn("Next >", UDim2.new(0.7, 3, 0, 0), UDim2.new(0.3, -3, 1, 0), Color3.fromRGB(40, 44, 58))

local function shouldShowEsp(plr)
    if plr == lp then return false end
    if isAlly(plr) then return allyEspOn end
    if isFriend(plr) then return friendEspOn end
    if onlyFaOn then return false end
    return espOn
end

local function removeEsp(plr)
    local obj = espObjs[plr]
    if obj then
        if obj.hl and obj.hl.Parent then obj.hl:Destroy() end
        if obj.bb and obj.bb.Parent then obj.bb:Destroy() end
        espObjs[plr] = nil
    end
end

local function attachEsp(plr)
    removeEsp(plr)
    if plr == lp then return end
    local chr = plr.Character
    if not chr then return end
    local adornee = chr:FindFirstChild("Head") or chr:FindFirstChild("HumanoidRootPart")

    local hl = Instance.new("Highlight")
    hl.Name = "HL_" .. plr.UserId
    hl.Adornee = chr
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.FillTransparency = 0.72
    hl.OutlineTransparency = 0.1
    hl.Enabled = false
    hl.Parent = espFolder

    local bb = Instance.new("BillboardGui")
    bb.Name = "BB_" .. plr.UserId
    bb.Adornee = adornee
    bb.Size = UDim2.new(0, 180, 0, 34)
    bb.StudsOffset = Vector3.new(0, 2.6, 0)
    bb.AlwaysOnTop = true
    bb.Enabled = false
    bb.Parent = espFolder

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextStrokeTransparency = 0.35
    lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    lbl.Text = plr.DisplayName
    lbl.Parent = bb

    espObjs[plr] = { hl = hl, bb = bb, lbl = lbl }
end

local function updateRowVisual(plr)
    local row = rows[plr]
    if not row then return end
    local ally = isAlly(plr)
    local frnd = isFriend(plr)
    local tag = ""
    if ally then
        tag = "[A] "
    elseif frnd then
        tag = "[F] "
    end
    row.btn.Text = "  " .. tag .. plr.DisplayName .. " (@" .. plr.Name .. ")"
    if plr == target then
        row.btn.BackgroundColor3 = Color3.fromRGB(46, 108, 196)
        row.btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    else
        row.btn.BackgroundColor3 = Color3.fromRGB(31, 34, 44)
        if ally then
            row.btn.TextColor3 = colAlly
        elseif frnd then
            row.btn.TextColor3 = colFriend
        else
            row.btn.TextColor3 = Color3.fromRGB(220, 224, 235)
        end
    end
    row.allyBtn.BackgroundColor3 = ally and Color3.fromRGB(190, 145, 36) or Color3.fromRGB(42, 46, 60)
    row.allyBtn.TextColor3 = ally and Color3.fromRGB(20, 20, 20) or Color3.fromRGB(200, 205, 220)
end

local function updateHighlights()
    for plr in rows do
        updateRowVisual(plr)
    end
end

local function applyFilter()
    local q = search.Text:lower()
    for plr, row in rows do
        local passFa = not onlyFaOn or isFa(plr)
        local passQuery = q == "" or plr.Name:lower():find(q, 1, true) ~= nil or plr.DisplayName:lower():find(q, 1, true) ~= nil
        row.holder.Visible = passFa and passQuery
    end
end

local function updateEspFrame()
    local myChr = lp.Character
    local myRoot = myChr and myChr:FindFirstChild("HumanoidRootPart")
    for plr, obj in espObjs do
        if not plr.Parent or not plr.Character then
            obj.hl.Enabled = false
            obj.bb.Enabled = false
        else
            local show = shouldShowEsp(plr)
            local role = getRole(plr)
            local col = getRoleColor(role)
            obj.hl.Enabled = show
            obj.hl.Adornee = plr.Character
            obj.hl.FillColor = col
            obj.hl.OutlineColor = col

            local head = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChild("HumanoidRootPart")
            if show and head then
                obj.bb.Adornee = head
                obj.bb.Enabled = true
                local prefix = ""
                if isAlly(plr) then
                    prefix = "[A] "
                elseif isFriend(plr) then
                    prefix = "[F] "
                end
                local distTxt = ""
                if myRoot then
                    local d = math.floor((myRoot.Position - head.Position).Magnitude)
                    distTxt = "\n" .. tostring(d) .. "m"
                end
                obj.lbl.TextColor3 = col
                obj.lbl.Text = prefix .. plr.DisplayName .. distTxt
            else
                obj.bb.Enabled = false
            end
        end
    end
end

local function checkFriend(plr, isNewJoin)
    if plr == lp then return end
    if friends[plr.UserId] ~= nil then
        if isNewJoin and plr.Parent then
            if isAlly(plr) then
                pushNotify("[A] " .. plr.DisplayName .. " joined", colAlly)
            elseif isFriend(plr) then
                pushNotify("[F] " .. plr.DisplayName .. " joined", colFriend)
            end
        end
        return
    end
    task.spawn(function()
        local ok, res = pcall(function()
            return lp:IsFriendsWith(plr.UserId)
        end)
        if not alive then return end
        friends[plr.UserId] = ok and res == true or false
        updateRowVisual(plr)
        applyFilter()
        updateEspFrame()
        if isNewJoin and plr.Parent then
            if isAlly(plr) then
                pushNotify("[A] " .. plr.DisplayName .. " joined", colAlly)
            elseif isFriend(plr) then
                pushNotify("[F] " .. plr.DisplayName .. " joined", colFriend)
            end
        end
    end)
end

local function spectate(plr)
    if targetCharConn then
        targetCharConn:Disconnect()
        targetCharConn = nil
    end
    cam = ws.CurrentCamera
    if not plr or plr == lp or not plr.Parent then
        target = nil
        local selfSub = getSubject(lp)
        if cam and selfSub then
            cam.CameraSubject = selfSub
        end
        status.Text = "Viewing: Self"
        updateHighlights()
        updateEspFrame()
        return
    end
    target = plr
    local sub = getSubject(plr)
    if cam and sub then
        cam.CameraSubject = sub
    end
    status.Text = "Viewing: " .. plr.DisplayName .. " (@" .. plr.Name .. ")"
    updateHighlights()
    updateEspFrame()

    targetCharConn = plr.CharacterAdded:Connect(function(chr)
        if not alive or target ~= plr then return end
        local hum = chr:WaitForChild("Humanoid", 5)
        if hum and target == plr and ws.CurrentCamera then
            ws.CurrentCamera.CameraSubject = hum
        end
    end)
end

local function getOtherPlayers(onlyFiltered)
    local res = {}
    for _, plr in Players:GetPlayers() do
        if plr ~= lp and (not onlyFiltered or not onlyFaOn or isFa(plr)) then
            table.insert(res, plr)
        end
    end
    table.sort(res, function(a, b)
        return a.Name:lower() < b.Name:lower()
    end)
    return res
end

local function addRow(plr, isNewJoin)
    if plr == lp or rows[plr] then return end
    local holder = Instance.new("Frame")
    holder.Name = plr.Name:lower()
    holder.Size = UDim2.new(1, 0, 0, 30)
    holder.BackgroundTransparency = 1
    holder.Parent = list

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -34, 1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(31, 34, 44)
    btn.BorderSizePixel = 0
    btn.Text = "  " .. plr.DisplayName .. " (@" .. plr.Name .. ")"
    btn.TextColor3 = Color3.fromRGB(220, 224, 235)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 12
    btn.TextTruncate = Enum.TextTruncate.AtEnd
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.Parent = holder
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local aBtn = Instance.new("TextButton")
    aBtn.Size = UDim2.new(0, 28, 1, 0)
    aBtn.Position = UDim2.new(1, -28, 0, 0)
    aBtn.BackgroundColor3 = Color3.fromRGB(42, 46, 60)
    aBtn.BorderSizePixel = 0
    aBtn.Text = "A"
    aBtn.TextColor3 = Color3.fromRGB(200, 205, 220)
    aBtn.Font = Enum.Font.GothamBold
    aBtn.TextSize = 12
    aBtn.Parent = holder
    Instance.new("UICorner", aBtn).CornerRadius = UDim.new(0, 6)

    btn.MouseButton1Click:Connect(function()
        if target == plr then
            spectate(nil)
        else
            spectate(plr)
        end
    end)

    aBtn.MouseButton1Click:Connect(function()
        local key = tostring(plr.UserId)
        if allies[key] then
            allies[key] = nil
        else
            allies[key] = true
        end
        saveAllies()
        updateRowVisual(plr)
        applyFilter()
        updateEspFrame()
    end)

    rows[plr] = { holder = holder, btn = btn, allyBtn = aBtn }
    attachEsp(plr)
    charConns[plr] = plr.CharacterAdded:Connect(function()
        task.wait(0.2)
        if alive and plr.Parent then
            attachEsp(plr)
            updateEspFrame()
        end
    end)
    checkFriend(plr, isNewJoin)
    updateRowVisual(plr)
    applyFilter()
end

local function removeRow(plr)
    if plr ~= lp then
        if isAlly(plr) then
            pushNotify("[A] " .. plr.DisplayName .. " left", colAlly)
        elseif isFriend(plr) then
            pushNotify("[F] " .. plr.DisplayName .. " left", colFriend)
        end
    end
    local row = rows[plr]
    if row then
        row.holder:Destroy()
        rows[plr] = nil
    end
    local cc = charConns[plr]
    if cc then
        cc:Disconnect()
        charConns[plr] = nil
    end
    removeEsp(plr)
    if target == plr then
        spectate(nil)
    end
end

for _, plr in getOtherPlayers(false) do
    addRow(plr, false)
end

table.insert(conns, Players.PlayerAdded:Connect(function(plr)
    addRow(plr, true)
end))
table.insert(conns, Players.PlayerRemoving:Connect(removeRow))
table.insert(conns, search:GetPropertyChangedSignal("Text"):Connect(applyFilter))

table.insert(conns, espBtn.MouseButton1Click:Connect(function()
    espOn = not espOn
    styleToggles()
    updateEspFrame()
end))

table.insert(conns, friendBtn.MouseButton1Click:Connect(function()
    friendEspOn = not friendEspOn
    styleToggles()
    updateEspFrame()
end))

table.insert(conns, allyBtn.MouseButton1Click:Connect(function()
    allyEspOn = not allyEspOn
    styleToggles()
    updateEspFrame()
end))

table.insert(conns, onlyFaBtn.MouseButton1Click:Connect(function()
    onlyFaOn = not onlyFaOn
    styleToggles()
    applyFilter()
    updateEspFrame()
end))

table.insert(conns, notifyBtn.MouseButton1Click:Connect(function()
    notifyOn = not notifyOn
    styleToggles()
end))

table.insert(conns, resetBtn.MouseButton1Click:Connect(function()
    spectate(nil)
end))

local function cycle(dir)
    local plrs = getOtherPlayers(true)
    if #plrs == 0 then
        spectate(nil)
        return
    end
    local idx = 0
    for i, p in plrs do
        if p == target then
            idx = i
            break
        end
    end
    if idx == 0 then
        spectate(dir > 0 and plrs[1] or plrs[#plrs])
    else
        local nextIdx = ((idx - 1 + dir) % #plrs) + 1
        spectate(plrs[nextIdx])
    end
end

table.insert(conns, prevBtn.MouseButton1Click:Connect(function()
    cycle(-1)
end))

table.insert(conns, nextBtn.MouseButton1Click:Connect(function()
    cycle(1)
end))

table.insert(conns, minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    main.Size = minimized and UDim2.new(0, 290, 0, 36) or UDim2.new(0, 290, 0, 444)
    minBtn.Text = minimized and "+" or "-"
end))

local dragging = false
local dragStart = nil
local startPos = nil

table.insert(conns, top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
    end
end))

table.insert(conns, uis.InputChanged:Connect(function(input)
    if not dragging then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end))

table.insert(conns, uis.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end))

local lastTick = 0
table.insert(conns, rs.Heartbeat:Connect(function()
    local now = os.clock()
    if now - lastTick < 0.12 then return end
    lastTick = now
    updateEspFrame()
end))

local function cleanup()
    alive = false
    spectate(nil)
    if targetCharConn then
        targetCharConn:Disconnect()
        targetCharConn = nil
    end
    for _, cc in charConns do
        if cc and cc.Connected then
            cc:Disconnect()
        end
    end
    table.clear(charConns)
    for plr in espObjs do
        removeEsp(plr)
    end
    for _, c in conns do
        if c and c.Connected then
            c:Disconnect()
        end
    end
    table.clear(conns)
    if gui and gui.Parent then
        gui:Destroy()
    end
end

table.insert(conns, closeBtn.MouseButton1Click:Connect(function()
    cleanup()
    if getgenv().SpectateCleanup == cleanup then
        getgenv().SpectateCleanup = nil
    end
end))

getgenv().SpectateCleanup = cleanup
