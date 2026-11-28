--[[
    NoPoon | Selamatkan Telur dari Lava
    Author: GGSIHLUH
    Safe zone: Vector3.new(-16.67, 83.61, 322.94)

    Menu Steal   : Auto Steal Egg, Rarity, Method
    Menu Animals : Auto Steal Animals, Rarity, Method (Teleport + Quick Step)

    Egg / hewan dideteksi otomatis lewat ProximityPrompt. Kalau ada yang tidak
    terbaca, tekan "Debug Info" di menu Steal (hasil ke console F9 + clipboard).
]]

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")

local LP = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")
repeat task.wait() until LP.Character

local CONFIG = {
    Name = "NoPoon",
    Author = "GGSIHLUH",
    Game = "Selamatkan Telur dari Lava",
    Version = "v1.0",
    Logo = "rbxassetid://85950909698725",
}

local SAFE = Vector3.new(-16.67, 83.61, 322.94)
local TWEEN_SPEED = 300

local State = {
    Egg = false,
    Animal = false,
    Busy = false,
    EggMethod = "Fast Tween",
    AnimalMethod = "Teleport + Quick Step",
    EggRar = nil,
    AnimalRar = nil,
    ZoneOnly = true,
    TweenPath = "Above",
    Status = "Idle",
    Stolen = 0,
    Target = "-",
}

local function running() return State.Egg or State.Animal end

----------------------------------------------------------------
-- UTIL
----------------------------------------------------------------
local function guiParent()
    local ok, r = pcall(function() return gethui and gethui() end)
    if ok and r then return r end
    ok, r = pcall(function() return game:GetService("CoreGui") end)
    if ok and r then return r end
    return PlayerGui
end
local GuiRoot = guiParent()

local function mount(gui)
    if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
    local ok = pcall(function() gui.Parent = GuiRoot end)
    if not ok or not gui.Parent then gui.Parent = PlayerGui end
end

do
    local o = GuiRoot:FindFirstChild("NoPoonLava")
    if o then o:Destroy() end
    local o2 = PlayerGui:FindFirstChild("NoPoonLava")
    if o2 then o2:Destroy() end
end

local function new(class, props, kids)
    local o = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v else o[k] = v end
    end
    for _, c in ipairs(kids or {}) do c.Parent = o end
    if parent then o.Parent = parent end
    return o
end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function stroke(c, t, tr)
    return new("UIStroke", { Color = c, Thickness = t or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function tween(o, t, props, style, dir)
    local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end
local function lower(s) return string.lower(tostring(s or "")) end
local function has(s, ...)
    s = lower(s)
    for _, w in ipairs({ ... }) do
        if s:find(w, 1, true) then return true end
    end
    return false
end

local function hrp()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function hum()
    local c = LP.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function alive()
    local h, r = hum(), hrp()
    return h and r and h.Health > 0
end

local Conns = {}

-- anti afk
table.insert(Conns, LP.Idled:Connect(function()
    pcall(function()
        VirtualUser:Button2Down(Vector2.new(0, 0), Workspace.CurrentCamera.CFrame)
        task.wait(1)
        VirtualUser:Button2Up(Vector2.new(0, 0), Workspace.CurrentCamera.CFrame)
    end)
end))

----------------------------------------------------------------
-- DETEKSI EGG / HEWAN
----------------------------------------------------------------
local Prompts, Bad = {}, {}
local function track(d)
    if d:IsA("ProximityPrompt") then Prompts[d] = true end
end
for _, d in ipairs(Workspace:GetDescendants()) do track(d) end
table.insert(Conns, Workspace.DescendantAdded:Connect(track))
table.insert(Conns, Workspace.DescendantRemoving:Connect(function(d)
    if Prompts[d] then Prompts[d] = nil end
end))

local function promptPart(p)
    local par = p.Parent
    if par and par:IsA("BasePart") then return par end
    if par and par:IsA("Attachment") and par.Parent and par.Parent:IsA("BasePart") then return par.Parent end
    local m = p:FindFirstAncestorOfClass("Model")
    if m then return m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true) end
    return nil
end

local function targetModel(p)
    return p:FindFirstAncestorOfClass("Model") or p.Parent
end

local function heldByPlayer(inst)
    local a = inst
    while a and a ~= Workspace do
        if Players:GetPlayerFromCharacter(a) then return true end
        a = a.Parent
    end
    return false
end

local function inBase(inst)
    local names = {}
    for _, pl in ipairs(Players:GetPlayers()) do
        names[lower(pl.Name)] = true
        names[lower(pl.DisplayName)] = true
    end
    local a = inst
    while a and a ~= Workspace do
        local n = lower(a.Name)
        if names[n] then return true end
        if (n:find("base", 1, true) and not n:find("baseplate", 1, true)) or n:find("plot", 1, true) or n:find("tycoon", 1, true) then
            return true
        end
        if a:GetAttribute("Owner") ~= nil or a:GetAttribute("OwnerId") ~= nil or a:GetAttribute("OwnerName") ~= nil or a:GetAttribute("OwnerUserId") ~= nil then
            return true
        end
        a = a.Parent
    end
    return false
end

local BLOCK_ACT = { "hatch", "place", "open", "sell", "put", "taruh", "tetas", "jual", "upgrade", "rebirth", "buy", "beli", "talk", "shop" }

local function isEggPrompt(p)
    if has(p.ActionText, table.unpack(BLOCK_ACT)) then return false end
    local m = targetModel(p)
    return has(p.ObjectText, "egg", "telur")
        or (m and has(m.Name, "egg", "telur"))
        or (p.Parent and has(p.Parent.Name, "egg", "telur"))
end

local ANIMAL_ACT = { "steal", "catch", "capture", "take", "grab", "pick", "tame", "rescue", "curi", "tangkap", "ambil", "selamat" }
local function isAnimalPrompt(p)
    if isEggPrompt(p) then return false end
    if has(p.ActionText, table.unpack(BLOCK_ACT)) then return false end
    local m = targetModel(p)
    if not m or not m:IsA("Model") then return false end
    if Players:GetPlayerFromCharacter(m) then return false end
    local living = m:FindFirstChildOfClass("Humanoid") or m:FindFirstChildWhichIsA("AnimationController", true)
    local nameHit = has(p.ObjectText, "animal", "hewan", "pet") or has(m.Name, "animal", "hewan", "pet")
    local actHit = false
    for _, w in ipairs(ANIMAL_ACT) do
        if has(p.ActionText, w) then actHit = true break end
    end
    return (living and actHit) or nameHit
end

local RAR = { "uncommon", "common", "rare", "epic", "legendary", "mythic", "secret", "celestial", "divine", "infinite" }
local function rarityIn(str)
    str = lower(str)
    for _, r in ipairs(RAR) do
        if str:find("%f[%a]" .. r) then return r end
    end
    return nil
end

local function rarityOf(p)
    local m = targetModel(p)
    local cands = {}
    for _, inst in ipairs({ m, p.Parent }) do
        if inst then
            for _, a in ipairs({ "Rarity", "rarity", "Tier", "EggRarity", "AnimalRarity" }) do
                local v = inst:GetAttribute(a)
                if v ~= nil then cands[#cands + 1] = tostring(v) end
            end
            cands[#cands + 1] = inst.Name
        end
    end
    cands[#cands + 1] = p.ObjectText
    if m then
        local n = 0
        for _, d in ipairs(m:GetDescendants()) do
            if d:IsA("TextLabel") then
                cands[#cands + 1] = d.Text
                n += 1
                if n > 12 then break end
            end
        end
        local a = m.Parent
        for _ = 1, 2 do
            if a and a ~= Workspace then
                cands[#cands + 1] = a.Name
                a = a.Parent
            end
        end
    end
    for _, s in ipairs(cands) do
        local r = rarityIn(s)
        if r then return r end
    end
    return "unknown"
end

local function listTargets(kind)
    local set = (kind == "Egg") and State.EggRar or State.AnimalRar
    local test = (kind == "Egg") and isEggPrompt or isAnimalPrompt
    local out, now = {}, os.clock()
    for p in pairs(Prompts) do
        if p.Parent and p.Enabled and not (Bad[p] and Bad[p] > now) and test(p) then
            local part = promptPart(p)
            if part and not heldByPlayer(p) and (not State.ZoneOnly or not inBase(p)) then
                local r = rarityOf(p)
                if set == nil or set[r] then
                    out[#out + 1] = { p = p, pos = part.Position, rarity = r }
                end
            end
        end
    end
    return out
end

----------------------------------------------------------------
-- GERAK + AMBIL
----------------------------------------------------------------
local function setPos(pos)
    local root = hrp()
    if not root then return false end
    root.CFrame = CFrame.new(pos) * root.CFrame.Rotation
    root.AssemblyLinearVelocity = Vector3.zero
    return true
end

local function flyTo(pos)
    while running() do
        local dt = RunService.Heartbeat:Wait()
        local root = hrp()
        if not root or not alive() then return false end
        local diff = pos - root.Position
        local d = diff.Magnitude
        if d <= 3 then
            setPos(pos)
            return true
        end
        setPos(root.Position + diff.Unit * math.min(d, TWEEN_SPEED * dt))
    end
    return false
end

local function grab(prompt)
    pcall(function()
        prompt.HoldDuration = 0
        prompt.RequiresLineOfSight = false
        prompt.MaxActivationDistance = 1000
    end)
    for _ = 1, 4 do
        if fireproximityprompt then
            pcall(fireproximityprompt, prompt)
        else
            pcall(function()
                prompt:InputHoldBegin()
                task.wait(0.05)
                prompt:InputHoldEnd()
            end)
        end
        task.wait(0.1)
        if not prompt.Parent or not prompt.Enabled then return true end
    end
    return not prompt.Parent or not prompt.Enabled
end

-- Quick Step: naik 100, maju 300, lalu ulang (turun, maju 100, naik 100, maju 300) sampai safe zone
local function flatDiff(from, to)
    return Vector3.new(to.X - from.X, 0, to.Z - from.Z)
end

local function quickStepToSafe()
    local root = hrp()
    if not root then return false end
    local baseY = root.Position.Y

    local function vertical(y)
        local r = hrp()
        if not r then return false end
        setPos(Vector3.new(r.Position.X, y, r.Position.Z))
        RunService.Heartbeat:Wait()
        return true
    end

    local function forward(dist)
        local moved = 0
        while moved < dist and running() do
            local r = hrp()
            if not r or not alive() then return false end
            local d = flatDiff(r.Position, SAFE)
            local rem = d.Magnitude
            if rem <= 3 then return true end
            local step = math.min(100, dist - moved, rem)
            setPos(r.Position + d.Unit * step)
            moved += step
            RunService.Heartbeat:Wait()
        end
        return true
    end

    if not vertical(baseY + 100) then return false end
    if not forward(300) then return false end
    local guard = 0
    while running() and guard < 200 do
        guard += 1
        local r = hrp()
        if not r or not alive() then return false end
        if flatDiff(r.Position, SAFE).Magnitude <= 3 then break end
        if not vertical(baseY) then return false end
        if not forward(100) then return false end
        if not vertical(baseY + 100) then return false end
        if not forward(300) then return false end
    end
    setPos(SAFE)
    return true
end

local function deliver(e, method)
    local root = hrp()
    if not root then return nil end
    local ok

    if method == "TP" or method == "Teleport + Quick Step" then
        setPos(e.pos + Vector3.new(0, 3, 0))
        task.wait(0.15)
        ok = grab(e.p)
        task.wait(0.15)
        if not running() or not alive() then return nil end
        if not ok then Bad[e.p] = os.clock() + 8 end
        State.Status = "Ke safe zone"
        if method == "TP" then
            setPos(SAFE)
        else
            if not quickStepToSafe() then return nil end
        end
        task.wait(0.4)
        return ok
    end

    -- Fast Tween
    local above = (State.TweenPath == "Above")
    local cur = root.Position
    local alt1 = above and (math.max(cur.Y, e.pos.Y) + 60) or (math.min(cur.Y, e.pos.Y) - 60)
    if not flyTo(Vector3.new(cur.X, alt1, cur.Z)) then return nil end
    if not flyTo(Vector3.new(e.pos.X, alt1, e.pos.Z)) then return nil end
    if not flyTo(e.pos + Vector3.new(0, 3, 0)) then return nil end
    ok = grab(e.p)
    task.wait(0.1)
    if not running() or not alive() then return nil end
    if not ok then Bad[e.p] = os.clock() + 8 end
    State.Status = "Ke safe zone"
    local p2 = hrp().Position
    local alt2 = above and (math.max(p2.Y, SAFE.Y) + 60) or (math.min(p2.Y, SAFE.Y) - 60)
    if not flyTo(Vector3.new(p2.X, alt2, p2.Z)) then return nil end
    if not flyTo(Vector3.new(SAFE.X, alt2, SAFE.Z)) then return nil end
    if not flyTo(SAFE) then return nil end
    task.wait(0.4)
    return ok
end

local function runCycle(kind)
    if not alive() then
        State.Status = "Waiting respawn"
        task.wait(1)
        return
    end
    local list = listTargets(kind)
    if #list == 0 then
        State.Status = (kind == "Egg") and "No eggs found" or "No animals found"
        State.Target = "-"
        task.wait(1)
        return
    end
    local root = hrp()
    table.sort(list, function(a, b)
        return (a.pos - root.Position).Magnitude < (b.pos - root.Position).Magnitude
    end)
    local e = list[1]
    State.Target = e.rarity
    State.Status = (kind == "Egg") and "Stealing egg" or "Stealing animal"
    local method = (kind == "Egg") and State.EggMethod or State.AnimalMethod
    local ok = deliver(e, method)
    if ok then State.Stolen += 1 end
end

local function startWorker()
    if State.Busy then return end
    task.spawn(function()
        State.Busy = true
        local turn = 1
        while running() do
            local kind
            if State.Egg and State.Animal then
                kind = (turn == 1) and "Egg" or "Animal"
                turn = 3 - turn
            else
                kind = State.Egg and "Egg" or "Animal"
            end
            local ok, err = pcall(runCycle, kind)
            if not ok then
                warn("[NoPoon] " .. tostring(err))
                task.wait(0.5)
            end
            task.wait(0.05)
        end
        State.Status = "Idle"
        State.Target = "-"
        State.Busy = false
    end)
end

table.insert(Conns, RunService.Stepped:Connect(function()
    if running() then
        local c = LP.Character
        if c then
            for _, p in ipairs(c:GetChildren()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end
end))

local function debugDump()
    local lines = {}
    local function add(s) lines[#lines + 1] = s end
    local total = 0
    for _ in pairs(Prompts) do total += 1 end
    add("== NoPoon Debug ==")
    add("Prompt total: " .. total)
    for _, kind in ipairs({ "Egg", "Animal" }) do
        local test = (kind == "Egg") and isEggPrompt or isAnimalPrompt
        local raw, shown = 0, 0
        for p in pairs(Prompts) do
            if test(p) then
                raw += 1
                if shown < 5 then
                    shown += 1
                    add(("  %s prompt: %s | Action=%s Object=%s | inBase=%s | rarity=%s"):format(kind, p:GetFullName(), p.ActionText, p.ObjectText, tostring(inBase(p)), rarityOf(p)))
                end
            end
        end
        add(kind .. " prompt (sebelum filter): " .. raw .. " | eligible: " .. #listTargets(kind))
    end
    local text = table.concat(lines, "\n")
    print(text)
    if setclipboard then pcall(setclipboard, text) end
end

----------------------------------------------------------------
-- UI (gaya Figgy, warna biru)
----------------------------------------------------------------
local ACCENT = Color3.fromRGB(59, 130, 246)
local C = {
    Bg = Color3.fromRGB(14, 16, 22),
    Side = Color3.fromRGB(17, 19, 26),
    Card = Color3.fromRGB(22, 25, 34),
    Tile = Color3.fromRGB(28, 32, 43),
    Box = Color3.fromRGB(30, 34, 46),
    Stroke = Color3.fromRGB(42, 47, 60),
    Text = Color3.fromRGB(234, 237, 244),
    Sub = Color3.fromRGB(127, 134, 152),
    Off = Color3.fromRGB(58, 63, 78),
    Accent = ACCENT,
}

local Main = new("ScreenGui", {
    Name = "NoPoonLava", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})
mount(Main)

local vp = Workspace.CurrentCamera.ViewportSize
local W = math.clamp(math.floor(vp.X * 0.74), 500, 780)
local H = math.clamp(math.floor(vp.Y * 0.82), 280, 390)
local SIDE_W = 124
local HEAD_H = 34
local FOOT_H = 20

local Win = new("Frame", {
    Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(W, H), BackgroundColor3 = C.Bg, BackgroundTransparency = 0.06, BorderSizePixel = 0,
    ClipsDescendants = true, Visible = false, Parent = Main,
}, { corner(10), stroke(C.Stroke, 1) })
local WinScale = new("UIScale", { Scale = 0.9, Parent = Win })

-- Header
local Header = new("Frame", { Size = UDim2.new(1, 0, 0, HEAD_H), BackgroundTransparency = 1, Parent = Win })
new("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.Stroke, BorderSizePixel = 0, Parent = Header })

local LogoOrb = new("Frame", {
    Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = C.Accent, BorderSizePixel = 0, Parent = Header,
}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(Color3.fromRGB(140, 185, 255), 1.5, 0.2) })
new("ImageLabel", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = CONFIG.Logo, ScaleType = Enum.ScaleType.Crop, Parent = LogoOrb,
}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })

local TitleBox = new("Frame", {
    Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -250, 1, 0), BackgroundTransparency = 1, Parent = Header,
}, {
    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 7),
        VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
    }),
})
new("TextLabel", {
    Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = string.upper(CONFIG.Name),
    Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = C.Text, LayoutOrder = 1, Parent = TitleBox,
})
new("TextLabel", {
    Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = "/  " .. CONFIG.Game,
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = C.Sub, LayoutOrder = 2, Parent = TitleBox,
})
local function chip(text, order)
    local f = new("Frame", {
        Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.Box, BorderSizePixel = 0,
        LayoutOrder = order, Parent = TitleBox,
    }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(C.Stroke, 1), new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
    local l = new("TextLabel", {
        Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = text,
        Font = Enum.Font.GothamMedium, TextSize = 9, TextColor3 = C.Text, Parent = f,
    })
    return f, l
end
chip(CONFIG.Version, 3)
local stChip, stLbl = chip("Idle", 4)
local stDot = new("Frame", {
    Position = UDim2.new(0, -2, 0.5, -3), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = C.Sub, BorderSizePixel = 0, Parent = stChip,
}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
stLbl.Position = UDim2.fromOffset(9, 0)

local CloseBtn = new("TextButton", {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(20, 20),
    BackgroundColor3 = C.Box, BorderSizePixel = 0, Text = "×", Font = Enum.Font.GothamMedium, TextSize = 15,
    TextColor3 = C.Text, AutoButtonColor = false, Parent = Header,
}, { corner(5), stroke(C.Stroke, 1) })

local function searchField(parent, props)
    local f = new("Frame", props, { corner(7), stroke(C.Stroke, 1) })
    f.BackgroundColor3 = C.Box
    f.BorderSizePixel = 0
    f.Parent = parent
    -- ikon search (lingkaran + gagang)
    new("Frame", {
        Position = UDim2.fromOffset(9, 7), Size = UDim2.fromOffset(8, 8), BackgroundTransparency = 1, Parent = f,
    }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(C.Sub, 1.2) })
    new("Frame", {
        Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(4, 1.4), Rotation = 45, BackgroundColor3 = C.Sub, BorderSizePixel = 0, Parent = f,
    })
    local tb = new("TextBox", {
        Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -30, 1, 0), BackgroundTransparency = 1, Text = "",
        PlaceholderText = "Search", PlaceholderColor3 = C.Sub, TextColor3 = C.Text, Font = Enum.Font.Gotham, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, Parent = f,
    })
    return tb
end

local HeadSearch = searchField(Header, {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -34, 0.5, 0), Size = UDim2.fromOffset(140, 22),
})

do -- drag window via header
    local dragging, dragStart, startPos
    Header.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = i.Position
            startPos = Win.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    table.insert(Conns, UserInputService.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - dragStart
            Win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end))
end

-- Sidebar
local Side = new("Frame", {
    Position = UDim2.fromOffset(0, HEAD_H), Size = UDim2.new(0, SIDE_W, 1, -(HEAD_H + FOOT_H)),
    BackgroundColor3 = C.Side, BackgroundTransparency = 0.3, BorderSizePixel = 0, Parent = Win,
})
new("Frame", { Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = C.Stroke, BorderSizePixel = 0, Parent = Side })
local SideSearch = searchField(Side, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 22) })

local NavList = new("Frame", {
    Position = UDim2.fromOffset(8, 38), Size = UDim2.new(1, -16, 1, -100), BackgroundTransparency = 1, Parent = Side,
}, { new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }) })

-- Profil bawah
local Profile = new("Frame", {
    AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 34), BackgroundTransparency = 1, Parent = Side,
})
local Avatar = new("ImageLabel", {
    Position = UDim2.fromOffset(0, 3), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = C.Box, BorderSizePixel = 0, Image = "", Parent = Profile,
}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(C.Stroke, 1) })
new("TextLabel", {
    Position = UDim2.fromOffset(34, 3), Size = UDim2.new(1, -34, 0, 14), BackgroundTransparency = 1, Text = LP.DisplayName,
    Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = C.Text, TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd, Parent = Profile,
})
new("TextLabel", {
    Position = UDim2.fromOffset(34, 17), Size = UDim2.new(1, -34, 0, 12), BackgroundTransparency = 1, Text = "@" .. LP.Name,
    Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd, Parent = Profile,
})
task.spawn(function()
    local ok, img = pcall(function()
        return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
    end)
    if ok and img then Avatar.Image = img end
end)

-- Footer
local Footer = new("Frame", {
    AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, FOOT_H), BackgroundTransparency = 1, Parent = Win,
})
new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.Stroke, BorderSizePixel = 0, Parent = Footer })
new("TextLabel", {
    Position = UDim2.fromOffset(SIDE_W + 8, 0), Size = UDim2.new(0.5, 0, 1, 0), BackgroundTransparency = 1, Text = "by " .. CONFIG.Author,
    Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Left, Parent = Footer,
})
new("TextLabel", {
    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0.4, 0, 1, 0), BackgroundTransparency = 1,
    Text = CONFIG.Name .. " Hub", Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Right, Parent = Footer,
})

-- Konten
local Content = new("Frame", {
    Position = UDim2.fromOffset(SIDE_W + 10, HEAD_H + 8), Size = UDim2.new(1, -(SIDE_W + 20), 1, -(HEAD_H + FOOT_H + 14)),
    BackgroundTransparency = 1, Parent = Win,
})
local PageTitle = new("TextLabel", {
    Size = UDim2.fromOffset(200, 22), BackgroundTransparency = 1, Text = "Steal", Font = Enum.Font.GothamBold,
    TextSize = 17, TextColor3 = C.Text, TextXAlignment = Enum.TextXAlignment.Left, Parent = Content,
})
local Pill = new("TextButton", {
    Position = UDim2.fromOffset(0, 27), Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X,
    BackgroundColor3 = C.Accent, BorderSizePixel = 0, Text = "Automation", Font = Enum.Font.GothamMedium, TextSize = 10,
    TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, Parent = Content,
}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }) })
new("TextLabel", {
    Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, -4, 0, 14), BackgroundTransparency = 1, Text = "AUTOMATION",
    Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Left, Parent = Content,
})
new("TextLabel", {
    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 56), Size = UDim2.fromOffset(12, 14), BackgroundTransparency = 1,
    Text = "▾", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = C.Sub, Parent = Content,
})
local PageHolder = new("Frame", {
    Position = UDim2.fromOffset(0, 76), Size = UDim2.new(1, 0, 1, -76), BackgroundTransparency = 1, ClipsDescendants = true, Parent = Content,
})

local Pages, PageRows, NavBtns = {}, {}, {}
local CurrentPage

local function makePage(key)
    local sf = new("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.Stroke, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false, Parent = PageHolder,
    }, { new("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }) })
    local function col(xs, xo, ws, wo)
        return new("Frame", {
            Position = UDim2.new(xs, xo, 0, 0), Size = UDim2.new(ws, wo, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, Parent = sf,
        }, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
    end
    Pages[key] = { frame = sf, L = col(0, 0, 0.5, -4), R = col(0.5, 4, 0.5, -4) }
    PageRows[key] = {}
end

-- Popup dropdown
local function openPopup(anchor, build, rows)
    local catcher = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 40, Parent = Win })
    local rel = anchor.AbsolutePosition - Win.AbsolutePosition
    local lh = rows * 26 + 8
    local y = rel.Y + anchor.AbsoluteSize.Y + 3
    if y + lh > H - 4 then y = math.max(4, rel.Y - lh - 3) end
    local list = new("ScrollingFrame", {
        Position = UDim2.fromOffset(rel.X, y), Size = UDim2.fromOffset(anchor.AbsoluteSize.X, math.min(lh, 170)),
        BackgroundColor3 = Color3.fromRGB(24, 27, 37), BorderSizePixel = 0, ScrollBarThickness = 2,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 41, Parent = Win,
    }, {
        corner(7), stroke(C.Stroke, 1),
        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
        new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }),
    })
    local function close()
        catcher:Destroy()
        list:Destroy()
    end
    catcher.Activated:Connect(close)
    build(list, close)
end

local RAR_OPTIONS = { "All", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret", "Celestial", "Divine", "Infinite" }

-- Card
local function makeCard(page, colKey, title, iconFn)
    local card = {}
    local frame = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.Card, BackgroundTransparency = 0.25,
        BorderSizePixel = 0, Parent = Pages[page][colKey],
    }, {
        corner(8), stroke(C.Stroke, 1),
        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
        new("UIPadding", { PaddingBottom = UDim.new(0, 6) }),
    })
    local head = new("TextButton", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Text = "", LayoutOrder = 1, Parent = frame })
    local iconHolder = new("Frame", { Position = UDim2.fromOffset(10, 7), Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, Parent = head })
    if iconFn then iconFn(iconHolder, C.Sub) end
    new("TextLabel", {
        Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -56, 1, 0), BackgroundTransparency = 1, Text = string.upper(title),
        Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = C.Text, TextXAlignment = Enum.TextXAlignment.Left, Parent = head,
    })
    local chev = new("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(12, 12),
        BackgroundTransparency = 1, Text = "▾", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = C.Sub, Parent = head,
    })
    local body = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2, Parent = frame,
    }, {
        new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
        new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
    })
    local open = true
    head.Activated:Connect(function()
        open = not open
        body.Visible = open
        tween(chev, 0.2, { Rotation = open and 0 or -90 })
    end)

    local order = 0
    local function row(name, h)
        order += 1
        local r = new("Frame", { Size = UDim2.new(1, 0, 0, h or 30), BackgroundTransparency = 1, LayoutOrder = order, Parent = body })
        table.insert(PageRows[page], { r, name })
        return r
    end
    local function rowLabel(r, text, w)
        return new("TextLabel", {
            Size = UDim2.new(w or 0.5, 0, 1, 0), BackgroundTransparency = 1, Text = text, Font = Enum.Font.Gotham,
            TextSize = 11, TextColor3 = C.Text, TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, Parent = r,
        })
    end
    local function dropBox(r, text, w)
        local box = new("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(w or 0.52, 0, 0, 22),
            BackgroundColor3 = C.Box, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Parent = r,
        }, { corner(6), stroke(C.Stroke, 1) })
        local val = new("TextLabel", {
            Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -22, 1, 0), BackgroundTransparency = 1, Text = text,
            Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.Text, TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, Parent = box,
        })
        new("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0), Size = UDim2.fromOffset(12, 12),
            BackgroundTransparency = 1, Text = "▾", Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = C.Sub, Parent = box,
        })
        return box, val
    end

    function card:Toggle(name, default, cb)
        local state = default and true or false
        local r = row(name)
        rowLabel(r, name, 0.7)
        local sw = new("Frame", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(34, 18),
            BackgroundColor3 = state and C.Accent or C.Off, BorderSizePixel = 0, Parent = r,
        }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
        local knob = new("Frame", {
            AnchorPoint = Vector2.new(0, 0.5), Position = state and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
            Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = sw,
        }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
        local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = r })
        hit.Activated:Connect(function()
            state = not state
            tween(sw, 0.2, { BackgroundColor3 = state and C.Accent or C.Off })
            tween(knob, 0.2, { Position = state and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0) })
            if cb then task.spawn(cb, state) end
        end)
    end

    function card:Dropdown(name, options, default, cb)
        local current = default or options[1]
        local r = row(name)
        rowLabel(r, name, 0.44)
        local box, val = dropBox(r, current)
        box.Activated:Connect(function()
            openPopup(box, function(list, close)
                for k, opt in ipairs(options) do
                    local b = new("TextButton", {
                        Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Text = opt, Font = Enum.Font.Gotham, TextSize = 11,
                        TextColor3 = (opt == current) and C.Accent or C.Sub, AutoButtonColor = false, LayoutOrder = k, ZIndex = 42, Parent = list,
                    })
                    b.Activated:Connect(function()
                        current = opt
                        val.Text = opt
                        if cb then task.spawn(cb, opt) end
                        close()
                    end)
                end
            end, #options)
        end)
    end

    -- multi pilih (All eksklusif)
    function card:Multi(name, options, cb)
        local selected = { All = true }
        local r = row(name)
        rowLabel(r, name, 0.44)
        local box, val = dropBox(r, "All")
        local function summary()
            if selected.All then return "All" end
            local t = {}
            for _, o in ipairs(options) do
                if selected[o] then t[#t + 1] = o end
            end
            return table.concat(t, ", ")
        end
        box.Activated:Connect(function()
            openPopup(box, function(list)
                local buttons = {}
                local function refresh()
                    for o, b in pairs(buttons) do
                        b.TextColor3 = selected[o] and C.Accent or C.Sub
                        b.Check.Visible = selected[o] == true
                    end
                    val.Text = summary()
                end
                for k, opt in ipairs(options) do
                    local b = new("TextButton", {
                        Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Text = "  " .. opt, Font = Enum.Font.Gotham, TextSize = 11,
                        TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, LayoutOrder = k, ZIndex = 42, Parent = list,
                    })
                    new("TextLabel", {
                        Name = "Check", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(12, 12),
                        BackgroundTransparency = 1, Text = "✓", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = C.Accent, ZIndex = 43, Parent = b,
                    })
                    buttons[opt] = b
                    b.Activated:Connect(function()
                        if opt == "All" then
                            selected = { All = true }
                        else
                            selected.All = nil
                            selected[opt] = (not selected[opt]) or nil
                            local any = false
                            for _, o in ipairs(options) do
                                if selected[o] then any = true end
                            end
                            if not any then selected = { All = true } end
                        end
                        refresh()
                        if cb then task.spawn(cb, selected) end
                    end)
                end
                refresh()
            end, #options)
        end)
    end

    function card:Button(name, cb)
        local r = row(name, 32)
        local b = new("TextButton", {
            Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = C.Box, BorderSizePixel = 0,
            Text = name, Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = C.Text, AutoButtonColor = false, Parent = r,
        }, { corner(6), stroke(C.Stroke, 1) })
        b.Activated:Connect(function()
            b.BackgroundColor3 = C.Accent
            tween(b, 0.3, { BackgroundColor3 = C.Box })
            if cb then task.spawn(cb) end
        end)
    end

    -- tile statistik 2x2: icon + label + value + sub
    function card:Tiles(defs)
        order += 1
        local grid = new("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = body,
        }, {
            new("UIGridLayout", {
                CellSize = UDim2.new(0.5, -3, 0, 42), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder,
            }),
            new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }),
        })
        local setters = {}
        for k, d in ipairs(defs) do
            local t = new("Frame", { BackgroundColor3 = C.Tile, BackgroundTransparency = 0.2, BorderSizePixel = 0, LayoutOrder = k, Parent = grid }, { corner(7), stroke(C.Stroke, 1, 0.3) })
            local ic = new("Frame", {
                Position = UDim2.fromOffset(7, 11), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = C.Accent, BackgroundTransparency = 0.8,
                BorderSizePixel = 0, Parent = t,
            }, { corner(5) })
            new("TextLabel", {
                Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = d.glyph, Font = Enum.Font.GothamBold, TextSize = 11,
                TextColor3 = C.Accent, Parent = ic,
            })
            new("TextLabel", {
                Position = UDim2.fromOffset(33, 4), Size = UDim2.new(1, -38, 0, 10), BackgroundTransparency = 1, Text = string.upper(d.label),
                Font = Enum.Font.GothamBold, TextSize = 8, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Left, Parent = t,
            })
            local v = new("TextLabel", {
                Position = UDim2.fromOffset(33, 14), Size = UDim2.new(1, -38, 0, 14), BackgroundTransparency = 1, Text = "-",
                Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = C.Text, TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd, Parent = t,
            })
            local s = new("TextLabel", {
                Position = UDim2.fromOffset(33, 28), Size = UDim2.new(1, -38, 0, 10), BackgroundTransparency = 1, Text = d.sub or "",
                Font = Enum.Font.Gotham, TextSize = 8, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd, Parent = t,
            })
            setters[d.label] = function(value, sub)
                v.Text = tostring(value)
                if sub then s.Text = sub end
            end
        end
        return setters
    end

    return card
end

----------------------------------------------------------------
-- IKON (digambar dengan frame)
----------------------------------------------------------------
local function eggIcon(parent, color)
    new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 13), BackgroundTransparency = 1, Parent = parent,
    }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(color, 1.4) })
end
local function pawIcon(parent, color)
    local function dot(x, y, w, h)
        new("Frame", {
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color, BorderSizePixel = 0, Parent = parent,
        }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
    end
    dot(3, 7, 8, 6)
    dot(0, 4, 3, 3)
    dot(5.5, 1, 3, 3)
    dot(11, 4, 3, 3)
end
local function targetIcon(parent, color)
    new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, Parent = parent,
    }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(color, 1.4) })
    new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = color, BorderSizePixel = 0, Parent = parent,
    }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
end

----------------------------------------------------------------
-- ISI HALAMAN
----------------------------------------------------------------
makePage("steal")
makePage("animals")

local function toRarSet(sel)
    if sel.All then return nil end
    local set = {}
    for k in pairs(sel) do set[lower(k)] = true end
    return set
end

local EggTiles, AnimalTiles
do
    local a = makeCard("steal", "L", "Auto Steal", eggIcon)
    EggTiles = a:Tiles({
        { label = "Stolen", glyph = "↓", sub = "this session" },
        { label = "Status", glyph = "◔", sub = "Auto Steal off" },
        { label = "Speed", glyph = "»", sub = "walk speed" },
        { label = "Target", glyph = "◎", sub = "rarity" },
    })
    a:Toggle("Auto Steal", false, function(v)
        State.Egg = v
        if v then startWorker() end
    end)
    a:Dropdown("Method", { "Fast Tween", "TP" }, "Fast Tween", function(v) State.EggMethod = v end)

    local f = makeCard("steal", "R", "Filter", function(p, col)
        new("Frame", { Position = UDim2.fromOffset(1, 2), Size = UDim2.fromOffset(12, 3), BackgroundColor3 = col, BorderSizePixel = 0, Parent = p })
        new("Frame", { Position = UDim2.fromOffset(3, 6), Size = UDim2.fromOffset(8, 3), BackgroundColor3 = col, BorderSizePixel = 0, Parent = p })
        new("Frame", { Position = UDim2.fromOffset(5, 10), Size = UDim2.fromOffset(4, 3), BackgroundColor3 = col, BorderSizePixel = 0, Parent = p })
    end)
    f:Multi("Rarities", RAR_OPTIONS, function(sel) State.EggRar = toRarSet(sel) end)
    f:Dropdown("Tween Path", { "Above", "Below" }, "Above", function(v) State.TweenPath = v end)
    f:Toggle("Zone Only", true, function(v) State.ZoneOnly = v end)
    f:Button("Debug Info", debugDump)
end

do
    local a = makeCard("animals", "L", "Auto Steal Animals", pawIcon)
    AnimalTiles = a:Tiles({
        { label = "Stolen", glyph = "↓", sub = "this session" },
        { label = "Status", glyph = "◔", sub = "Auto Steal off" },
        { label = "Speed", glyph = "»", sub = "walk speed" },
        { label = "Target", glyph = "◎", sub = "rarity" },
    })
    a:Toggle("Auto Steal Animals", false, function(v)
        State.Animal = v
        if v then startWorker() end
    end)
    a:Dropdown("Select Methods", { "Teleport + Quick Step", "Fast Tween", "TP" }, "Teleport + Quick Step", function(v) State.AnimalMethod = v end)

    local f = makeCard("animals", "R", "Filter", function(p, col)
        new("Frame", { Position = UDim2.fromOffset(1, 2), Size = UDim2.fromOffset(12, 3), BackgroundColor3 = col, BorderSizePixel = 0, Parent = p })
        new("Frame", { Position = UDim2.fromOffset(3, 6), Size = UDim2.fromOffset(8, 3), BackgroundColor3 = col, BorderSizePixel = 0, Parent = p })
        new("Frame", { Position = UDim2.fromOffset(5, 10), Size = UDim2.fromOffset(4, 3), BackgroundColor3 = col, BorderSizePixel = 0, Parent = p })
    end)
    f:Multi("Select Rarity", RAR_OPTIONS, function(sel) State.AnimalRar = toRarSet(sel) end)
end

-- Navigasi
local pageMeta = {
    steal = { title = "Steal", icon = eggIcon, text = "Steal" },
    animals = { title = "Animals", icon = pawIcon, text = "Animals" },
}

local function showPage(key)
    CurrentPage = key
    for k, p in pairs(Pages) do p.frame.Visible = (k == key) end
    PageTitle.Text = pageMeta[key].title
    for k, b in pairs(NavBtns) do
        local on = (k == key)
        tween(b, 0.15, { BackgroundTransparency = on and 0.7 or 1 })
        b.Label.TextColor3 = on and C.Text or C.Sub
    end
    HeadSearch.Text = ""
    SideSearch.Text = ""
    for _, e in ipairs(PageRows[key] or {}) do e[1].Visible = true end
end

for i, key in ipairs({ "steal", "animals" }) do
    local meta = pageMeta[key]
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = C.Accent, BackgroundTransparency = 1, BorderSizePixel = 0, Text = "",
        AutoButtonColor = false, LayoutOrder = i, Parent = NavList,
    }, { corner(7) })
    local ico = new("Frame", { Position = UDim2.fromOffset(9, 7), Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, Parent = b })
    meta.icon(ico, C.Accent)
    new("TextLabel", {
        Name = "Label", Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -34, 1, 0), BackgroundTransparency = 1, Text = meta.text,
        Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Left, Parent = b,
    })
    NavBtns[key] = b
    b.Activated:Connect(function() showPage(key) end)
end

local function applySearch(q)
    q = lower(q)
    for _, e in ipairs(PageRows[CurrentPage] or {}) do
        e[1].Visible = (q == "" or string.find(lower(e[2]), q, 1, true) ~= nil)
    end
end
HeadSearch:GetPropertyChangedSignal("Text"):Connect(function() applySearch(HeadSearch.Text) end)
SideSearch:GetPropertyChangedSignal("Text"):Connect(function() applySearch(SideSearch.Text) end)

----------------------------------------------------------------
-- FLOATING ICON (buka/tutup)
----------------------------------------------------------------
local shown = true
local function SetShown(v)
    shown = v
    if v then
        Win.Visible = true
        tween(WinScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
    else
        local tw = tween(WinScale, 0.2, { Scale = 0.9 })
        tw.Completed:Connect(function()
            if not shown then Win.Visible = false end
        end)
    end
end
CloseBtn.Activated:Connect(function() SetShown(false) end)

local Glow = new("Frame", {
    Position = UDim2.new(0, 9, 0.4, -6), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = C.Accent, BackgroundTransparency = 0.75,
    BorderSizePixel = 0, Parent = Main,
}, { corner(18) })
local Float = new("ImageButton", {
    Position = UDim2.new(0, 15, 0.4, 0), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = Color3.fromRGB(8, 12, 22),
    BackgroundTransparency = 0.2, Image = CONFIG.Logo, ScaleType = Enum.ScaleType.Fit, AutoButtonColor = false, ZIndex = 2, Parent = Main,
}, { corner(12), stroke(C.Accent, 2.5) })

local function followGlow()
    Glow.Position = UDim2.new(Float.Position.X.Scale, Float.Position.X.Offset - 6, Float.Position.Y.Scale, Float.Position.Y.Offset - 6)
end
task.spawn(function()
    while Main.Parent do
        tween(Glow, 1.1, { BackgroundTransparency = 0.9 }, Enum.EasingStyle.Sine)
        task.wait(1.1)
        tween(Glow, 1.1, { BackgroundTransparency = 0.7 }, Enum.EasingStyle.Sine)
        task.wait(1.1)
    end
end)

do
    local fdrag, fstart, fpos, moved
    Float.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            fdrag, moved = true, false
            fstart, fpos = i.Position, Float.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then
                    fdrag = false
                    if not moved then SetShown(not shown) end
                end
            end)
        end
    end)
    table.insert(Conns, UserInputService.InputChanged:Connect(function(i)
        if fdrag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - fstart
            if d.Magnitude > 6 then moved = true end
            if moved then
                Float.Position = UDim2.new(fpos.X.Scale, fpos.X.Offset + d.X, fpos.Y.Scale, fpos.Y.Offset + d.Y)
                followGlow()
            end
        end
    end))
end

----------------------------------------------------------------
-- UPDATE STATUS
----------------------------------------------------------------
task.spawn(function()
    while Main.Parent do
        local h = hum()
        local speed = h and math.floor(h.WalkSpeed + 0.5) or 0
        stLbl.Text = State.Status
        stDot.BackgroundColor3 = running() and Color3.fromRGB(80, 220, 120) or C.Sub

        EggTiles["Stolen"](State.Stolen)
        EggTiles["Status"](State.Status, State.Egg and "Auto Steal on" or "Auto Steal off")
        EggTiles["Speed"](speed, "walk speed")
        EggTiles["Target"](State.Target, "rarity")

        AnimalTiles["Stolen"](State.Stolen)
        AnimalTiles["Status"](State.Status, State.Animal and "Auto Steal on" or "Auto Steal off")
        AnimalTiles["Speed"](speed, "walk speed")
        AnimalTiles["Target"](State.Target, "rarity")
        task.wait(0.25)
    end
end)

Main.Destroying:Connect(function()
    State.Egg, State.Animal = false, false
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
end)

showPage("steal")
Win.Visible = true
tween(WinScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
