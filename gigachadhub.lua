local function svc(n)
    local s = game:GetService(n)
    if cloneref then
        local ok, r = pcall(cloneref, s)
        if ok and r then return r end
    end
    return s
end

local Players, RS, RunService = svc("Players"), svc("ReplicatedStorage"), svc("RunService")
local Workspace, VirtualUser, TweenService = svc("Workspace"), svc("VirtualUser"), svc("TweenService")
local UIS, TeleportService, HttpService = svc("UserInputService"), svc("TeleportService"), svc("HttpService")

local lp = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.GigachadBFCleanup then pcall(env.GigachadBFCleanup) end

local SAVE_FILE = "gigachadhub_cfg.json"
local Cfg = {
    Farm = false, Height = 9, Bring = true, AutoHaki = true,
    Stats = false, StatType = "Melee",
    FruitESP = false, AutoFruit = false, AutoStore = false,
    PlayerESP = false,
    Speed = 16, Jump = 50, InfJump = false, Noclip = false,
}
local SAVED = { "Height", "Bring", "AutoHaki", "StatType", "Speed", "Jump" }

pcall(function()
    if isfile and readfile and isfile(SAVE_FILE) then
        local d = HttpService:JSONDecode(readfile(SAVE_FILE))
        for _, k in ipairs(SAVED) do
            if d[k] ~= nil then Cfg[k] = d[k] end
        end
    end
end)

local function save()
    if not writefile then return end
    local d = {}
    for _, k in ipairs(SAVED) do d[k] = Cfg[k] end
    pcall(writefile, SAVE_FILE, HttpService:JSONEncode(d))
end

local running = true
local conns, espObjs = {}, {}
local function track(c) conns[#conns + 1] = c return c end

local function root() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end
local CommF = RS:WaitForChild("Remotes"):WaitForChild("CommF_")

-- ===== ui layer: rayfield first, custom fallback =====
local UI = {}

local function httpGet(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" and #body > 100 then return body end
    local req = request or http_request or (syn and syn.request) or (http and http.request)
    if req then
        local ok2, res = pcall(req, { Url = url, Method = "GET" })
        if ok2 and res and type(res.Body) == "string" and #res.Body > 100 then return res.Body end
    end
end

local function loadRayfield()
    if not loadstring then return end
    local urls = {
        "https://sirius.menu/rayfield",
        "https://raw.githubusercontent.com/SiriusSoftwareLtd/Rayfield/main/source.lua",
    }
    for _, u in ipairs(urls) do
        local src = httpGet(u)
        if src then
            local ok, lib = pcall(function() return loadstring(src)() end)
            if ok and type(lib) == "table" and lib.CreateWindow then return lib end
        end
    end
end

local function guiParent()
    if gethui then
        local ok, g = pcall(gethui)
        if ok and g then return g end
    end
    local ok, cg = pcall(function() return svc("CoreGui") end)
    if ok and cg then
        local t = Instance.new("Folder")
        local okp = pcall(function() t.Parent = cg end)
        t:Destroy()
        if okp then return cg end
    end
    return lp:WaitForChild("PlayerGui")
end

local function buildRayfield(Rayfield)
    local Window = Rayfield:CreateWindow({
        Name = "gigachad hub | blox fruits",
        LoadingTitle = "gigachad hub",
        LoadingSubtitle = "carregando",
        ConfigurationSaving = { Enabled = false },
        Discord = { Enabled = false },
        KeySystem = false,
    })
    UI.name = "rayfield"
    function UI.notify(t)
        pcall(function() Rayfield:Notify({ Title = "gigachad hub", Content = t, Duration = 3 }) end)
    end
    function UI.destroy() pcall(function() Rayfield:Destroy() end) end
    function UI.tab(name)
        local T = Window:CreateTab(name, 4483362458)
        local t = {}
        function t.toggle(label, key)
            T:CreateToggle({
                Name = label, CurrentValue = Cfg[key],
                Callback = function(v) Cfg[key] = v save() end,
            })
        end
        function t.slider(label, key, min, max)
            T:CreateSlider({
                Name = label, Range = { min, max }, Increment = 1, Suffix = "",
                CurrentValue = Cfg[key],
                Callback = function(v) Cfg[key] = v save() end,
            })
        end
        function t.button(label, cb)
            T:CreateButton({ Name = label, Callback = function() cb() end })
        end
        function t.cycle(label, key, list)
            T:CreateDropdown({
                Name = label, Options = list, CurrentOption = { Cfg[key] },
                MultipleOptions = false,
                Callback = function(o)
                    local v = type(o) == "table" and o[1] or o
                    if v then Cfg[key] = v save() end
                end,
            })
        end
        return t
    end
end

local function buildFallback()
    UI.name = "fallback"
    local gui = Instance.new("ScreenGui")
    gui.Name = "GigachadHub"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.Parent = guiParent()

    local main = Instance.new("Frame")
    main.Size = UDim2.fromOffset(400, 250)
    main.Position = UDim2.new(0.5, -200, 0.5, -125)
    main.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
    main.BorderSizePixel = 0
    main.Parent = gui
    Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)

    local header = Instance.new("TextLabel")
    header.Size = UDim2.new(1, 0, 0, 32)
    header.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
    header.BorderSizePixel = 0
    header.Text = "  gigachad hub  |  blox fruits"
    header.TextXAlignment = Enum.TextXAlignment.Left
    header.TextColor3 = Color3.new(1, 1, 1)
    header.Font = Enum.Font.GothamBold
    header.TextSize = 13
    header.Parent = main
    Instance.new("UICorner", header).CornerRadius = UDim.new(0, 10)

    local function draggable(handle, target, onTap)
        local dragging, startPos, startInput, moved = false, nil, nil, false
        handle.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging, moved = true, false
                startPos, startInput = target.Position, i.Position
            end
        end)
        track(UIS.InputChanged:Connect(function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                local d = i.Position - startInput
                if d.Magnitude > 6 then moved = true end
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end))
        track(UIS.InputEnded:Connect(function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
                if not moved and onTap then onTap() end
            end
        end))
    end
    draggable(header, main)

    local fab = Instance.new("TextButton")
    fab.Size = UDim2.fromOffset(44, 44)
    fab.Position = UDim2.new(0, 12, 0.5, -22)
    fab.BackgroundColor3 = Color3.fromRGB(70, 90, 160)
    fab.Text = "G"
    fab.TextColor3 = Color3.new(1, 1, 1)
    fab.Font = Enum.Font.GothamBold
    fab.TextSize = 20
    fab.AutoButtonColor = false
    fab.Parent = gui
    Instance.new("UICorner", fab).CornerRadius = UDim.new(1, 0)
    draggable(fab, fab, function() main.Visible = not main.Visible end)

    local sidebar = Instance.new("Frame")
    sidebar.Size = UDim2.new(0, 96, 1, -40)
    sidebar.Position = UDim2.fromOffset(6, 36)
    sidebar.BackgroundTransparency = 1
    sidebar.Parent = main
    Instance.new("UIListLayout", sidebar).Padding = UDim.new(0, 5)

    local pages, tabBtns = {}, {}
    local function select(name)
        for n, p in pairs(pages) do p.Visible = (n == name) end
        for n, b in pairs(tabBtns) do
            b.BackgroundColor3 = (n == name) and Color3.fromRGB(70, 90, 160) or Color3.fromRGB(38, 38, 46)
        end
    end

    local first
    function UI.notify(t)
        pcall(function()
            svc("StarterGui"):SetCore("SendNotification", { Title = "gigachad hub", Text = t, Duration = 3 })
        end)
    end
    function UI.destroy() pcall(function() gui:Destroy() end) end

    local function btn(page, text, color)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -6, 0, 34)
        b.BackgroundColor3 = color or Color3.fromRGB(38, 38, 46)
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Font = Enum.Font.Gotham
        b.TextSize = 13
        b.Text = text
        b.Parent = page
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        return b
    end

    function UI.tab(name)
        local tb = Instance.new("TextButton")
        tb.Size = UDim2.new(1, 0, 0, 34)
        tb.BackgroundColor3 = Color3.fromRGB(38, 38, 46)
        tb.TextColor3 = Color3.new(1, 1, 1)
        tb.Font = Enum.Font.Gotham
        tb.TextSize = 13
        tb.Text = name
        tb.Parent = sidebar
        Instance.new("UICorner", tb).CornerRadius = UDim.new(0, 6)
        tabBtns[name] = tb

        local page = Instance.new("ScrollingFrame")
        page.Size = UDim2.new(1, -116, 1, -44)
        page.Position = UDim2.fromOffset(108, 38)
        page.BackgroundTransparency = 1
        page.BorderSizePixel = 0
        page.ScrollBarThickness = 3
        page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        page.CanvasSize = UDim2.new()
        page.Visible = false
        page.Parent = main
        Instance.new("UIListLayout", page).Padding = UDim.new(0, 5)
        pages[name] = page
        tb.MouseButton1Click:Connect(function() select(name) end)
        if not first then first = name task.defer(function() select(first) end) end

        local t = {}
        function t.toggle(label, key)
            local b = btn(page, "")
            local function paint()
                b.Text = label .. ": " .. (Cfg[key] and "on" or "off")
                b.BackgroundColor3 = Cfg[key] and Color3.fromRGB(55, 110, 70) or Color3.fromRGB(38, 38, 46)
            end
            paint()
            b.MouseButton1Click:Connect(function() Cfg[key] = not Cfg[key] paint() save() end)
        end
        function t.button(label, cb)
            local b = btn(page, label)
            b.MouseButton1Click:Connect(function() cb() end)
        end
        function t.cycle(label, key, list)
            local b = btn(page, label .. ": " .. tostring(Cfg[key]))
            b.MouseButton1Click:Connect(function()
                local i = table.find(list, Cfg[key]) or 0
                Cfg[key] = list[i % #list + 1]
                b.Text = label .. ": " .. tostring(Cfg[key])
                save()
            end)
        end
        function t.slider(label, key, min, max)
            local f = Instance.new("Frame")
            f.Size = UDim2.new(1, -6, 0, 46)
            f.BackgroundColor3 = Color3.fromRGB(38, 38, 46)
            f.Parent = page
            Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
            local l = Instance.new("TextLabel")
            l.Size = UDim2.new(1, -12, 0, 20)
            l.Position = UDim2.fromOffset(8, 3)
            l.BackgroundTransparency = 1
            l.TextXAlignment = Enum.TextXAlignment.Left
            l.TextColor3 = Color3.new(1, 1, 1)
            l.Font = Enum.Font.Gotham
            l.TextSize = 12
            l.Parent = f
            local bar = Instance.new("Frame")
            bar.Size = UDim2.new(1, -16, 0, 8)
            bar.Position = UDim2.fromOffset(8, 30)
            bar.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
            bar.BorderSizePixel = 0
            bar.Parent = f
            Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
            local fill = Instance.new("Frame")
            fill.BackgroundColor3 = Color3.fromRGB(90, 120, 220)
            fill.BorderSizePixel = 0
            fill.Parent = bar
            Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
            local function render()
                fill.Size = UDim2.fromScale(math.clamp((Cfg[key] - min) / (max - min), 0, 1), 1)
                l.Text = label .. ": " .. Cfg[key]
            end
            render()
            local sliding = false
            local function setFrom(x)
                local a = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
                Cfg[key] = math.floor(min + (max - min) * a + 0.5)
                render()
            end
            f.InputBegan:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                    sliding = true
                    setFrom(i.Position.X)
                end
            end)
            track(UIS.InputChanged:Connect(function(i)
                if sliding and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                    setFrom(i.Position.X)
                end
            end))
            track(UIS.InputEnded:Connect(function(i)
                if sliding and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
                    sliding = false
                    save()
                end
            end))
        end
        return t
    end
end

local Rayfield = loadRayfield()
if Rayfield then
    local ok = pcall(buildRayfield, Rayfield)
    if not ok then
        pcall(function() Rayfield:Destroy() end)
        UI = {}
        buildFallback()
    end
else
    buildFallback()
end

local function notify(t) if UI.notify then UI.notify(t) end end

-- ===== core loops =====
track(lp.Idled:Connect(function()
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end))

track(RunService.Stepped:Connect(function()
    if not (Cfg.Farm or Cfg.Noclip) then return end
    local c = lp.Character
    if not c then return end
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") then p.CanCollide = false end
    end
end))

track(RunService.Heartbeat:Connect(function()
    local h = hum()
    if not h then return end
    if Cfg.Speed > 16 and h.WalkSpeed ~= Cfg.Speed then h.WalkSpeed = Cfg.Speed end
    if Cfg.Jump > 50 and h.JumpPower ~= Cfg.Jump then
        h.UseJumpPower = true
        h.JumpPower = Cfg.Jump
    end
end))

track(UIS.JumpRequest:Connect(function()
    if not Cfg.InfJump then return end
    local h = hum()
    if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
end))

local function tweenTo(cf)
    local r = root()
    if not r then return end
    local dist = (r.Position - cf.Position).Magnitude
    if dist < 5 then r.CFrame = cf return end
    local t = TweenService:Create(r, TweenInfo.new(dist / 250, Enum.EasingStyle.Linear), { CFrame = cf })
    local alive = true
    local done = t.Completed:Connect(function() alive = false end)
    t:Play()
    while alive and running and (Cfg.Farm or Cfg.AutoFruit) do task.wait() end
    t:Cancel()
    done:Disconnect()
end

-- ===== farm =====
local Quests
pcall(function() Quests = require(RS:WaitForChild("Quests", 5)) end)

local function pickQuest()
    if not Quests then return end
    local lvl = lp.Data.Level.Value
    local bGiver, bIdx, bQ
    for giver, tiers in pairs(Quests) do
        for idx, q in pairs(tiers) do
            if type(q) == "table" and q.LevelReq and q.Task and q.LevelReq <= lvl then
                local multi = false
                for _, n in pairs(q.Task) do
                    if n > 1 then multi = true end
                end
                if multi and (not bQ or q.LevelReq > bQ.LevelReq) then
                    bGiver, bIdx, bQ = giver, idx, q
                end
            end
        end
    end
    return bGiver, bIdx, bQ
end

local function questActive()
    local ok, v = pcall(function() return lp.PlayerGui.Main.Quest.Visible end)
    return ok and v
end

local function findMob(name)
    local folder = Workspace:FindFirstChild("Enemies")
    if not folder then return end
    local r, best, bd = root(), nil, math.huge
    for _, m in ipairs(folder:GetChildren()) do
        local h, mr = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
        if m.Name == name and h and mr and h.Health > 0 then
            local d = r and (mr.Position - r.Position).Magnitude or 0
            if d < bd then best, bd = m, d end
        end
    end
    return best
end

local function findSpawn(name)
    local wo = Workspace:FindFirstChild("_WorldOrigin")
    local sp = wo and wo:FindFirstChild("EnemySpawns")
    if not sp then return end
    for _, p in ipairs(sp:GetChildren()) do
        if p:IsA("BasePart") and string.find(p.Name, name, 1, true) then return p end
    end
end

local function equipWeapon()
    local c, h = lp.Character, hum()
    if not (c and h) then return end
    local tool = c:FindFirstChildOfClass("Tool")
    if tool and tool.ToolTip == Cfg.StatType then return tool end
    for _, t in ipairs(lp.Backpack:GetChildren()) do
        if t:IsA("Tool") and t.ToolTip == Cfg.StatType then
            h:EquipTool(t)
            return t
        end
    end
    if tool then return tool end
    local any = lp.Backpack:FindFirstChildOfClass("Tool")
    if any then h:EquipTool(any) end
    return any
end

local function hasHaki()
    local c = lp.Character
    return c ~= nil and c:FindFirstChild("HasBuso") ~= nil
end

local function bringMobs(name, target)
    local folder = Workspace:FindFirstChild("Enemies")
    if not folder then return end
    for _, m in ipairs(folder:GetChildren()) do
        local h, mr = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
        if m.Name == name and h and mr and h.Health > 0 and (mr.Position - target.Position).Magnitude < 300 then
            mr.CFrame = target.CFrame
            mr.CanCollide = false
        end
    end
end

local function swing(tool)
    if tool and tool.Parent then pcall(function() tool:Activate() end) end
    pcall(function() VirtualUser:Button1Down(Vector2.new(900, 500)) end)
    pcall(function() VirtualUser:Button1Up(Vector2.new(900, 500)) end)
end

task.spawn(function()
    while running and task.wait(0.1) do
        if Cfg.Farm then
            pcall(function()
                local giver, idx, q = pickQuest()
                if not q then return end
                local mobName = next(q.Task)

                if not questActive() then
                    CommF:InvokeServer("StartQuest", giver, idx)
                    task.wait(0.4)
                end
                if Cfg.AutoHaki and not hasHaki() then
                    CommF:InvokeServer("Buso")
                end

                local mob = findMob(mobName)
                if mob then
                    local tool = equipWeapon()
                    local mr = mob.HumanoidRootPart
                    local mh = mob:FindFirstChildOfClass("Humanoid")
                    while running and Cfg.Farm and mob.Parent and mh.Health > 0 do
                        local r = root()
                        if not r then break end
                        if Cfg.Bring then bringMobs(mobName, mr) end
                        r.CFrame = CFrame.new(mr.Position + Vector3.new(0, Cfg.Height, 0), mr.Position)
                        r.AssemblyLinearVelocity = Vector3.zero
                        swing(tool)
                        task.wait()
                    end
                else
                    local sp = findSpawn(mobName)
                    if sp then tweenTo(sp.CFrame + Vector3.new(0, Cfg.Height, 0)) end
                end
            end)
   
