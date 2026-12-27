--// DRAGON HUB  v1.0  — "Red Dragon" edition (UI เขียนเอง ไม่ใช้ไลบรารี)
--// แนวคิด: โทนดำ + แดงเลือดมังกร  ลวดลายทุกอย่างมีที่มา
--//   เส้นไฟแดงด้านบน = ลมหายใจมังกร (มีแสงวิ่ง), มุมสามเหลี่ยมแดง = กรงเล็บ,
--//   ลายเฉียงที่หัว = เกล็ด, ตราโลโก้จางๆ เป็นลายน้ำ, สวิตช์ที่เปิดจะเรืองแสงแดง

local LOGO_URL  = "https://raw.githubusercontent.com/dragon2012y-create/effective-funicular/refs/heads/main/file_00000000a6049211a704ea35deee5948.png"
local LOGO_FILE = "DragonHub_logo_square.png"
local GUI_NAME  = "DragonHubSquare"

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextService  = game:GetService("TextService")
local Stats        = game:GetService("Stats")
local LocalPlayer  = Players.LocalPlayer

-- รันซ้ำ = ลบตัวเก่าก่อน
if getgenv and getgenv().DragonSquareUnload then pcall(getgenv().DragonSquareUnload) end
local parentGui = (gethui and gethui()) or game:GetService("CoreGui")
pcall(function()
    local old = parentGui:FindFirstChild(GUI_NAME)
    if old then old:Destroy() end
end)

----------------------------------------------------------------
-- สี / ฟอนต์ / ตัวช่วยสร้าง UI
----------------------------------------------------------------
local C = {
    bg     = Color3.fromRGB(10, 10, 13),
    side   = Color3.fromRGB(8, 8, 10),
    panel  = Color3.fromRGB(17, 17, 21),
    panel2 = Color3.fromRGB(24, 24, 29),
    line   = Color3.fromRGB(33, 33, 40),
    lineHi = Color3.fromRGB(58, 58, 68),
    red    = Color3.fromRGB(232, 52, 60),
    redHot = Color3.fromRGB(255, 92, 98),
    redDeep= Color3.fromRGB(150, 24, 32),
    redDim = Color3.fromRGB(38, 17, 20),
    text   = Color3.fromRGB(238, 238, 244),
    sub    = Color3.fromRGB(152, 152, 164),
    mute   = Color3.fromRGB(98, 98, 110),
    green  = Color3.fromRGB(86, 200, 125),
}
local BOLD, MED = Enum.Font.GothamBold, Enum.Font.GothamMedium
local EASE, DIR = Enum.EasingStyle, Enum.EasingDirection
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local conns = {}
local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(conns, c)
    return c
end

local function new(class, props, kids)
    local o = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v else o[k] = v end
    end
    for _, ch in ipairs(kids or {}) do ch.Parent = o end
    if parent then o.Parent = parent end
    return o
end

local function stroke(color, thick, trans)
    return new("UIStroke", {
        Color = color, Thickness = thick or 1, Transparency = trans or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

local function tween(o, t, props, style, dir)
    local tw = TweenService:Create(o, TweenInfo.new(t, style or EASE.Quint, dir or DIR.Out), props)
    tw:Play()
    return tw
end

local function text(parent, txt, x, y, w, h, size, color, font, align)
    return new("TextLabel", {
        Text = txt, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundTransparency = 1, TextColor3 = color or C.text, Font = font or MED,
        TextSize = size or 15, TextXAlignment = align or LEFT, TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd, Parent = parent,
    })
end

local function rect(parent, x, y, w, h, color, z)
    return new("Frame", {
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z or 1, Parent = parent,
    })
end

-- เฟดโปร่งใสด้วย UIGradient: จาก a -> b (0 = ทึบ, 1 = โปร่ง) ตามแนวนอน (rot = 0) หรือแนวตั้ง (rot = 90)
local function fadeGrad(frame, a, b, rot, mid)
    local seq = mid and NumberSequence.new({
        NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(mid[1], mid[2]), NumberSequenceKeypoint.new(1, b),
    }) or NumberSequence.new(a, b)
    return new("UIGradient", { Rotation = rot or 0, Transparency = seq, Parent = frame })
end

-- ปุ่มแบน: เปลี่ยนสีตอนชี้/กด (ไม่มีเด้ง)
local function flatFx(btn, normal, hover, press)
    connect(btn.MouseEnter, function() tween(btn, 0.12, { BackgroundColor3 = hover }) end)
    connect(btn.MouseLeave, function() tween(btn, 0.18, { BackgroundColor3 = normal }) end)
    connect(btn.MouseButton1Down, function() tween(btn, 0.06, { BackgroundColor3 = press }) end)
    connect(btn.MouseButton1Up, function() tween(btn, 0.12, { BackgroundColor3 = hover }) end)
end

-- โหลดรูปจากลิงก์ -> เซฟเป็นไฟล์ -> ใช้ซ้ำ (ต้องมี writefile / getcustomasset)
local function getImage(url, file)
    local ok, asset = pcall(function()
        if not (isfile and isfile(file)) then writefile(file, game:HttpGet(url)) end
        return (getcustomasset or getsynasset)(file)
    end)
    if ok and asset and asset ~= "" then return asset end
    return nil
end

----------------------------------------------------------------
-- ไอคอนเส้นบาง (วาดด้วย Frame เปลี่ยนสีได้)
----------------------------------------------------------------
local function drawIcon(parent, kind, px, x, y, color)
    local ic = { parts = {} }
    local box = new("Frame", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(px, px), Parent = parent,
    })
    ic.box = box
    local k = px / 24
    local th = math.max(1.5, px / 13)
    local function add(f) table.insert(ic.parts, f) return f end
    local function line(cx, cy, len, rot)
        add(new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx * k, cy * k),
            Size = UDim2.fromOffset(len * k, th), Rotation = rot or 0, BackgroundColor3 = color, BorderSizePixel = 0, Parent = box,
        }))
    end
    local function sq(cx, cy, s)
        add(new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx * k, cy * k),
            Size = UDim2.fromOffset(s * k, s * k), BackgroundColor3 = color, BorderSizePixel = 0, Parent = box,
        }))
    end
    if kind == "sliders" then
        line(12, 6, 18); line(12, 12, 18); line(12, 18, 18)
        sq(8, 6, 5); sq(16, 12, 5); sq(10, 18, 5)
    elseif kind == "gear" then
        local ring = new("Frame", {
            BackgroundTransparency = 1, Position = UDim2.fromOffset(5 * k, 5 * k), Size = UDim2.fromOffset(14 * k, 14 * k), Parent = box,
        }, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
        local st = stroke(color, th); st.Parent = ring
        local hub = new("Frame", {
            BackgroundTransparency = 1, Position = UDim2.fromOffset(9.5 * k, 9.5 * k), Size = UDim2.fromOffset(5 * k, 5 * k), Parent = box,
        }, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
        local st2 = stroke(color, th); st2.Parent = hub
        ic.strokes = { st, st2 }
        for i = 0, 7 do
            local a = math.rad(i * 45)
            add(new("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset((12 + 9.3 * math.sin(a)) * k, (12 - 9.3 * math.cos(a)) * k),
                Size = UDim2.fromOffset(3 * k, 4 * k), Rotation = i * 45, BackgroundColor3 = color, BorderSizePixel = 0, Parent = box,
            }))
        end
    end
    function ic.fade(c, t)
        for _, f in ipairs(ic.parts) do tween(f, t or 0.2, { BackgroundColor3 = c }) end
        for _, s in ipairs(ic.strokes or {}) do tween(s, t or 0.2, { Color = c }) end
    end
    return ic
end

----------------------------------------------------------------
-- หน้าต่างหลัก
--   Root = ตัวที่ลาก/ซูม/ซ่อน (ไม่ตัดขอบ จึงวางแสงเรืองและมุมนอกกรอบได้)
--   Win  = ตัวหน้าต่างจริง (ตัดขอบ ใช้วางลวดลายที่ล้นขอบไม่ได้)
----------------------------------------------------------------
local W, H = 800, 410
local SBW, HEAD, FOOT = 176, 68, 30

local Gui = new("ScreenGui", {
    Name = GUI_NAME, ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})
if syn and syn.protect_gui then pcall(syn.protect_gui, Gui) end
Gui.Parent = parentGui

local Root = new("Frame", {
    Name = "Root", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Visible = false, Parent = Gui,
})

-- แสงเรืองรอบหน้าต่าง (กรอบแดงโปร่งสองชั้น ขยับจังหวะหายใจ)
local glowA = new("Frame", {
    Position = UDim2.fromOffset(-3, -3), Size = UDim2.fromOffset(W + 6, H + 6), BackgroundTransparency = 1, Parent = Root,
}, {})
local glowAS = stroke(C.red, 3, 0.9); glowAS.Parent = glowA
local glowB = new("Frame", {
    Position = UDim2.fromOffset(-8, -8), Size = UDim2.fromOffset(W + 16, H + 16), BackgroundTransparency = 1, Parent = Root,
}, {})
local glowBS = stroke(C.red, 6, 0.965); glowBS.Parent = glowB

local Win = new("Frame", {
    Name = "Window", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.bg, BorderSizePixel = 0,
    ClipsDescendants = true, Parent = Root,
}, { stroke(C.line, 1) })

-- สเกลพอดีจอ + ซูมนิดๆ ตอนเปิด/ปิด (ไม่ใช้ CanvasGroup ตัวหนังสือจะได้ไม่เบลอ)
local scaleObj = new("UIScale", { Parent = Root })
local userScale, baseScale = 1, 1
local popV = Instance.new("NumberValue")
popV.Value = 1
local function applyScale() scaleObj.Scale = baseScale * popV.Value end
connect(popV.Changed, applyScale)
local function fitScale()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local s = math.min((vp.X - 36) / W, (vp.Y - 36) / H, 1.3)
    baseScale = math.max(0.4, s * userScale)
    applyScale()
end
fitScale()
if workspace.CurrentCamera then
    connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), fitScale)
end

-- แผ่นสีพื้นที่เฟดเข้า/ออก
local Cover = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.bg, BackgroundTransparency = 1,
    BorderSizePixel = 0, ZIndex = 100, Visible = false, Parent = Win,
})

----------------------------------------------------------------
-- ลากย้ายแบบไหลลื่น
----------------------------------------------------------------
local locked = false
local function makeDraggable(handle, target, onTap)
    local dragging, moved, startPos, origin, goal = false, false, nil, nil, nil
    connect(handle.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, moved, startPos, origin, goal = true, false, i.Position, target.Position, nil
            local ch
            ch = i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if ch then ch:Disconnect() end
                    if not moved and onTap then onTap() end
                end
            end)
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and not locked
            and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startPos
            if d.Magnitude > 6 then moved = true end
            if moved then
                goal = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
            end
        end
    end)
    connect(RunService.RenderStepped, function(dt)
        if not goal then return end
        local nxt = target.Position:Lerp(goal, 1 - math.exp(-dt * 24))
        if math.abs(nxt.X.Offset - goal.X.Offset) + math.abs(nxt.Y.Offset - goal.Y.Offset) < 0.5 then
            nxt = goal
            if not dragging then goal = nil end
        end
        target.Position = nxt
    end)
end

----------------------------------------------------------------
-- ลวดลายตกแต่งหน้าต่าง
----------------------------------------------------------------
-- 1) พื้นหัวหน้าต่างอมแดงจางๆ + ลายเกล็ดเฉียง
local headBg = new("Frame", {
    Position = UDim2.fromOffset(SBW, 0), Size = UDim2.fromOffset(W - SBW, HEAD), BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0, ClipsDescendants = true, Parent = Win,
}, { new("UIGradient", {
    Color = ColorSequence.new(Color3.fromRGB(30, 15, 18), Color3.fromRGB(11, 11, 14)),
}) })
for i = 0, 26 do
    new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(i * 24 - 6, HEAD / 2),
        Size = UDim2.fromOffset(1, 130), Rotation = 28, BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.955, BorderSizePixel = 0, Parent = headBg,
    })
end

-- 2) เส้นไฟแดงด้านบน (เข้มซ้าย จางขวา) + แสงเรืองใต้เส้น + แสงวิ่ง
local hot = rect(Win, 0, 0, W, 2, C.red, 6)
fadeGrad(hot, 0, 0.85, 0, { 0.55, 0.2 })
local hotGlow = rect(Win, 0, 2, W, 16, C.red, 2)
fadeGrad(hotGlow, 0.86, 1, 90)
local sweep = rect(Win, -120, 0, 120, 2, C.redHot, 7)
new("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
    }), Parent = sweep,
})

-- 3) กรงเล็บ: สามเหลี่ยมแดงที่มุมขวาบน + มุมซ้ายล่าง (วงสี่เหลี่ยมหมุน 45° ที่มุม โดนตัดขอบเหลือครึ่ง)
local function claw(cx, cy)
    new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(26, 26),
        Rotation = 45, BackgroundColor3 = C.red, BorderSizePixel = 0, ZIndex = 8, Parent = Win,
    })
    new("Frame", {   -- แถบดำบางๆ ขนานกรงเล็บ ให้ดูมีชั้น
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(40, 40),
        Rotation = 45, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 7, Parent = Win,
    }, { stroke(C.redDeep, 1) })
end
claw(W, 0)
claw(0, H)

-- 4) มุมเล็งนอกกรอบ (ติดกับ Root ไม่โดนตัดขอบ)
local function bracket(ax, ay)
    local ox = ax == 0 and -8 or 8
    local oy = ay == 0 and -8 or 8
    local col = C.red
    local function seg(w, h)
        new("Frame", {
            AnchorPoint = Vector2.new(ax, ay), Position = UDim2.new(ax, ox, ay, oy), Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = col, BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = Root,
        })
    end
    seg(18, 2); seg(2, 18)
end
bracket(0, 0); bracket(1, 0); bracket(0, 1); bracket(1, 1)

----------------------------------------------------------------
-- แถบข้าง: แบรนด์ / เมนู / ข้อมูลผู้เล่น
----------------------------------------------------------------
local Side = new("Frame", {
    Size = UDim2.fromOffset(SBW, H), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = Win,
}, { new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(13, 11, 14), Color3.fromRGB(6, 6, 8)) }) })
rect(Win, SBW - 1, 0, 1, H, C.line, 3)

local logoImgs, wmImgs = {}, {}
local function makeLogo(parent, size, x, y, borderColor)
    local box = new("Frame", {
        Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(x, y),
        BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = parent,
    }, { stroke(borderColor or C.lineHi, 1) })
    text(box, "D", 0, 0, size, size, math.floor(size * 0.55), C.red, BOLD, CENTER)   -- ตัวสำรองถ้าโหลดรูปไม่ได้
    local img = new("ImageLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, Image = "", Parent = box,
    })
    table.insert(logoImgs, img)
    return box
end

-- ลายน้ำโลโก้ (จางมาก) ใต้เมนู
local function watermark(parent, x, y, size, trans)
    local img = new("ImageLabel", {
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1,
        ImageTransparency = trans, ScaleType = Enum.ScaleType.Fit, Image = "", ZIndex = 1, Parent = parent,
    })
    table.insert(wmImgs, img)
    return img
end
watermark(Side, -14, 150, 205, 0.9)

local brandLogo = makeLogo(Side, 38, 16, 15)
local brandStroke = brandLogo:FindFirstChildOfClass("UIStroke")
new("TextLabel", {
    Text = 'DRAGON <font color="rgb(232,52,60)">HUB</font>', RichText = true,
    Position = UDim2.fromOffset(64, 14), Size = UDim2.fromOffset(106, 22), BackgroundTransparency = 1,
    TextColor3 = C.text, Font = BOLD, TextSize = 17, TextXAlignment = LEFT, Parent = Side,
})
text(Side, "v1.0", 64, 35, 100, 16, 12, C.mute, MED)
rect(Side, 0, HEAD, SBW, 1, C.line)

local TopDrag = new("Frame", { Size = UDim2.fromOffset(W, HEAD), BackgroundTransparency = 1, ZIndex = 2, Parent = Win })
makeDraggable(TopDrag, Root)

-- หัวข้อ "เมนู" มีเส้นจางต่อท้าย
text(Side, "เมนู", 18, 84, 40, 16, 12, C.mute, BOLD)
fadeGrad(rect(Side, 52, 92, SBW - 52 - 14, 1, C.lineHi), 0, 1)

-- ไฮไลต์เมนูที่เลือก (เลื่อนไปมา) ไล่เฉดแดง -> โปร่ง
local navPill = new("Frame", {
    Visible = false, Position = UDim2.fromOffset(8, 106), Size = UDim2.fromOffset(SBW - 16, 40),
    BackgroundColor3 = Color3.fromRGB(70, 20, 25), BorderSizePixel = 0, Parent = Side,
})
fadeGrad(navPill, 0.2, 1, 0)
local navBar = rect(navPill, 0, 0, 3, 40, C.red)
local navBarGlow = new("Frame", {
    Position = UDim2.fromOffset(-4, 0), Size = UDim2.fromOffset(8, 40), BackgroundColor3 = C.red,
    BackgroundTransparency = 0.8, BorderSizePixel = 0, Parent = navPill,
})

local pages, navs, currentPage, firstShow = {}, {}, nil, true
local headTitle, headSub

local function addTab(key, name, kind, y)
    local b = new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(8, y), Size = UDim2.fromOffset(SBW - 16, 40), ZIndex = 2, Parent = Side,
    })
    local ic = drawIcon(b, kind, 20, 16, 10, C.sub)
    local lb = text(b, name, 46, 0, SBW - 64, 40, 16, C.sub, BOLD)
    connect(b.MouseEnter, function()
        if currentPage ~= key then
            tween(lb, 0.12, { TextColor3 = C.text })
            tween(lb, 0.18, { Position = UDim2.fromOffset(50, 0) })
        end
    end)
    connect(b.MouseLeave, function()
        if currentPage ~= key then
            tween(lb, 0.18, { TextColor3 = C.sub })
            tween(lb, 0.2, { Position = UDim2.fromOffset(46, 0) })
        end
    end)
    navs[key] = { btn = b, icon = ic, label = lb, y = y, name = name }
    return b
end

-- ข้อมูลผู้เล่นมุมล่างซ้าย
rect(Side, 0, H - 72, SBW, 1, C.line)
local avatar = new("ImageLabel", {
    Position = UDim2.fromOffset(16, H - 58), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = C.panel2,
    BorderSizePixel = 0, Image = "", Parent = Side,
}, { stroke(C.lineHi, 1) })
task.spawn(function()
    local ok, img = pcall(function()
        return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
    end)
    if ok and img then avatar.Image = img end
end)
text(Side, LocalPlayer.DisplayName, 58, H - 59, SBW - 70, 18, 14, C.text, BOLD)
local onlineDot = rect(Side, 58, H - 36, 6, 6, C.green)
text(Side, "ออนไลน์", 70, H - 41, SBW - 82, 16, 12, C.sub, MED)

----------------------------------------------------------------
-- ส่วนหัว (ชื่อหน้า + ปุ่มย่อ/ปิด) และส่วนท้าย (FPS/Ping + ปุ่มลัด)
----------------------------------------------------------------
headTitle = text(Win, "", SBW + 22, 13, 300, 28, 22, C.text, BOLD)
headSub = text(Win, "", SBW + 22, 42, 340, 18, 13, C.sub, MED)
rect(Win, SBW, HEAD, W - SBW, 1, C.line, 3)

local shown = false
local setShown

local function iconBtn(x, hoverColor, draw)
    local b = new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundColor3 = C.bg, BackgroundTransparency = 0.2, BorderSizePixel = 0,
        Position = UDim2.fromOffset(x, 19), Size = UDim2.fromOffset(30, 30), ZIndex = 9, Parent = Win,
    }, { stroke(C.line, 1) })
    flatFx(b, C.bg, hoverColor, hoverColor)
    draw(b)
    return b
end
local minBtn = iconBtn(W - 92, C.panel2, function(b)
    rect(b, 9, 14, 12, 2, C.text, 10)
end)
local closeBtn = iconBtn(W - 56, C.redDeep, function(b)
    for _, rot in ipairs({ 45, -45 }) do
        new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(15, 15), Size = UDim2.fromOffset(16, 2),
            Rotation = rot, BackgroundColor3 = C.text, BorderSizePixel = 0, ZIndex = 10, Parent = b,
        })
    end
end)

rect(Win, SBW, H - FOOT, W - SBW, 1, C.line, 3)
local stat = text(Win, "FPS --   PING --", SBW + 22, H - FOOT + 1, 240, FOOT - 1, 12, C.mute, MED)
local keyChip = new("Frame", {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -30, 0, H - FOOT / 2 + 0.5), Size = UDim2.fromOffset(58, 18),
    BackgroundColor3 = C.panel, BorderSizePixel = 0, Parent = Win,
}, { stroke(C.lineHi, 1) })
text(keyChip, "RCTRL", 0, 0, 58, 18, 11, C.sub, BOLD, CENTER)
text(Win, "ซ่อน / แสดง", W - 30 - 58 - 8 - 90, H - FOOT + 1, 90, FOOT - 1, 12, C.mute, MED, RIGHT)

----------------------------------------------------------------
-- เนื้อหา: หน้า / กลุ่ม / แถว
----------------------------------------------------------------
local Content = new("Frame", {
    Position = UDim2.fromOffset(SBW, HEAD + 1), Size = UDim2.fromOffset(W - SBW, H - HEAD - 1 - FOOT),
    BackgroundTransparency = 1, ClipsDescendants = true, Parent = Win,
})
watermark(Content, W - SBW - 190, H - HEAD - FOOT - 190, 230, 0.93)
local PageCover = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.bg, BackgroundTransparency = 1,
    BorderSizePixel = 0, ZIndex = 50, Visible = false, Parent = Content,
})
local pageToken = 0

local function newPage(key, title, sub)
    local sc = new("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.redDeep, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 2, Parent = Content,
    }, {
        new("UIListLayout", { Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder }),
        new("UIPadding", {
            PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18),
            PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 18),
        }),
    })
    -- 2 ฝั่ง: ซ้าย | ขวา (เส้นแบ่งกลางวาดไว้ที่ Content)
    local cols = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        LayoutOrder = 1, Parent = sc,
    }, { new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14),
        SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Top,
    }) })
    local function column(order)
        return new("Frame", {
            Size = UDim2.new(0.5, -7, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
            LayoutOrder = order, Parent = cols,
        }, { new("UIListLayout", { Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder }) })
    end
    pages[key] = { scroll = sc, title = title, sub = sub, n = 0, col = { column(1), column(2) } }
    return pages[key]
end

local function showPage(key)
    local changed = (key ~= currentPage)
    currentPage = key
    for k, pg in pairs(pages) do pg.scroll.Visible = (k == key) end
    for k, n in pairs(navs) do
        local sel = (k == key)
        tween(n.label, 0.2, { TextColor3 = sel and C.text or C.sub, Position = UDim2.fromOffset(sel and 50 or 46, 0) })
        n.icon.fade(sel and C.red or C.sub, 0.2)
    end
    local n = navs[key]
    if n then
        navPill.Visible = true
        local target = UDim2.fromOffset(8, n.y)
        if firstShow then navPill.Position = target else tween(navPill, 0.35, { Position = target }) end
    end
    headTitle.Text = pages[key].title
    headSub.Text = pages[key].sub
    if changed and not firstShow then
        pageToken = pageToken + 1
        local my = pageToken
        PageCover.Visible = true
        PageCover.BackgroundTransparency = 0
        pages[key].scroll.Position = UDim2.fromOffset(0, 12)
        tween(pages[key].scroll, 0.45, { Position = UDim2.new() })
        tween(PageCover, 0.3, { BackgroundTransparency = 1 }).Completed:Connect(function()
            if my == pageToken then PageCover.Visible = false end
        end)
    end
    firstShow = false
end

-- กลุ่ม = หัวข้อ ("//" แดง + ชื่อ + เส้นจาง) + แผงเดียวที่รวมหลายแถว
local function section(page, title, col)
    page.n = page.n + 1
    local holder = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        LayoutOrder = page.n, Parent = (col and page.col[col]) or page.scroll,
    }, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
    local head = new("Frame", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, LayoutOrder = 1, Parent = holder })
    text(head, "//", 0, 0, 16, 18, 14, C.red, BOLD)
    local tw = TextService:GetTextSize(title, 13, BOLD, Vector2.new(1000, 18)).X
    text(head, title, 20, 0, tw + 4, 18, 13, C.text, BOLD)
    local lineX = 20 + tw + 12
    local ln = new("Frame", {
        Position = UDim2.fromOffset(lineX, 9), Size = UDim2.new(1, -lineX, 0, 1), BackgroundColor3 = C.lineHi,
        BorderSizePixel = 0, Parent = head,
    })
    fadeGrad(ln, 0, 1, 0)

    -- แผง: outer (กรอบ + มุมตกแต่ง) ครอบ body (จัดแถว)
    local outer = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.panel,
        BorderSizePixel = 0, LayoutOrder = 2, Parent = holder,
    }, { stroke(C.line, 1) })
    local body = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = outer,
    }, { new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
    -- มุมแดงเล็กๆ ซ้ายบน / ขวาล่าง
    for _, c in ipairs({ { 0, 0 }, { 1, 1 } }) do
        local ax, ay = c[1], c[2]
        for _, wh in ipairs({ { 10, 2 }, { 2, 10 } }) do
            new("Frame", {
                AnchorPoint = Vector2.new(ax, ay), Position = UDim2.fromScale(ax, ay), Size = UDim2.fromOffset(wh[1], wh[2]),
                BackgroundColor3 = C.red, BorderSizePixel = 0, ZIndex = 5, Parent = outer,
            })
        end
    end
    return { panel = body, count = 0 }
end

local function newRow(sec, h)
    sec.count = sec.count + 1
    local order = sec.count * 2
    if sec.count > 1 then
        new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.line, BorderSizePixel = 0, LayoutOrder = order - 1, Parent = sec.panel })
    end
    return new("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, LayoutOrder = order, Parent = sec.panel })
end

local function rowTitle(row, title, desc, rightReserve)
    local width = -(32 + (rightReserve or 0))          -- เว้นที่ด้านขวาไว้ให้ตัวควบคุม
    local lab = new("TextLabel", {
        Text = title, BackgroundTransparency = 1, TextColor3 = C.text, Font = BOLD, TextSize = 16,
        TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row, ZIndex = 3,
        Position = UDim2.fromOffset(16, desc and 8 or 0),
        Size = desc and UDim2.new(1, width, 0, 22) or UDim2.new(1, width, 1, 0),
    })
    if desc then
        new("TextLabel", {
            Text = desc, Position = UDim2.fromOffset(16, 29), Size = UDim2.new(1, width, 0, 16), ZIndex = 3,
            BackgroundTransparency = 1, TextColor3 = C.sub, Font = MED, TextSize = 13, TextXAlignment = LEFT,
            TextTruncate = Enum.TextTruncate.AtEnd, Parent = row,
        })
    end
    return lab
end

-- สวิตช์ ON/OFF: เปิด = แดง เรืองแสง + แถบแดงซ้ายแถว + พื้นแถวอมแดง
local function addToggle(sec, title, desc, default, cb)
    local row = newRow(sec, desc and 54 or 46)
    local wash = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.red, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = row,
    })
    fadeGrad(wash, 0.8, 1, 0)
    local bar = new("Frame", {
        Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = C.red, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2, Parent = row,
    })
    rowTitle(row, title, desc, 72)

    local TW, TH = 58, 26
    local glow = new("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(TW + 8, TH + 8),
        BackgroundTransparency = 1, Parent = row,
    })
    local gs = stroke(C.red, 4, 1); gs.Parent = glow
    local track = new("TextButton", {
        Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0),
        Size = UDim2.fromOffset(TW, TH), BackgroundColor3 = C.panel2, BorderSizePixel = 0, ZIndex = 3, Parent = row,
    })
    local ts = stroke(C.lineHi, 1)
    ts.Parent = track
    local onLb = text(track, "ON", 8, 0, 28, TH, 11, Color3.new(1, 1, 1), BOLD)
    onLb.TextTransparency = 1
    local offLb = text(track, "OFF", TW - 8 - 28, 0, 28, TH, 11, C.mute, BOLD, RIGHT)
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(18, 18),
        BackgroundColor3 = C.sub, BorderSizePixel = 0, ZIndex = 4, Parent = track,
    })
    local state = false
    local function set(v, silent)
        state = v
        tween(track, 0.2, { BackgroundColor3 = v and C.red or C.panel2 })
        tween(ts, 0.2, { Color = v and C.redHot or C.lineHi })
        tween(gs, 0.25, { Transparency = v and 0.72 or 1 })
        tween(wash, 0.25, { BackgroundTransparency = v and 0 or 1 })
        tween(bar, 0.25, { BackgroundTransparency = v and 0 or 1 })
        tween(onLb, 0.2, { TextTransparency = v and 0 or 1 })
        tween(offLb, 0.2, { TextTransparency = v and 1 or 0 })
        tween(knob, 0.24, {
            Position = v and UDim2.new(1, -22, 0.5, 0) or UDim2.new(0, 4, 0.5, 0),
            BackgroundColor3 = v and Color3.new(1, 1, 1) or C.sub,
        })
        if not silent then cb(v) end
    end
    connect(track.Activated, function() set(not state) end)
    if default then set(true, true) cb(true) end
    return set
end

-- ช่องพิมพ์ตัวเลข (ค่าจะใช้ตอนออกจากช่อง ไม่ต้องกด Enter)
local function addNumber(sec, title, desc, default, cb)
    local row = newRow(sec, desc and 54 or 46)
    rowTitle(row, title, desc, 120)
    local current = default
    local box = new("TextBox", {
        Text = tostring(default), PlaceholderText = "ตัวเลข", PlaceholderColor3 = C.mute, ClearTextOnFocus = true,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(100, 30),
        BackgroundColor3 = C.bg, BorderSizePixel = 0, TextColor3 = C.text, Font = BOLD, TextSize = 16, ZIndex = 3, Parent = row,
    })
    local bs = stroke(C.lineHi, 1)
    bs.Parent = box
    -- เส้นแดงใต้ช่องตอนพิมพ์
    local under = rect(box, 0, 28, 100, 2, C.red, 4)
    under.Size = UDim2.fromOffset(0, 2)
    connect(box.MouseEnter, function() if not box:IsFocused() then tween(bs, 0.12, { Color = C.sub }) end end)
    connect(box.MouseLeave, function() if not box:IsFocused() then tween(bs, 0.18, { Color = C.lineHi }) end end)
    connect(box.Focused, function()
        tween(bs, 0.12, { Color = C.red })
        tween(under, 0.3, { Size = UDim2.fromOffset(100, 2) })
    end)
    connect(box.FocusLost, function()
        tween(bs, 0.18, { Color = C.lineHi })
        tween(under, 0.2, { Size = UDim2.fromOffset(0, 2) })
        local n = tonumber(box.Text)
        if n and n == n and n >= 0 then
            current = math.min(n, 1e5)
            cb(current)
        end
        box.Text = tostring(current)
    end)
    return box
end

-- สไลเดอร์ (ค่ามีผลตอนปล่อยนิ้ว)
local function addSlider(sec, title, min, max, default, fmt, onRelease)
    local row = newRow(sec, 62)
    new("TextLabel", {
        Text = title, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -110, 0, 24), BackgroundTransparency = 1,
        TextColor3 = C.text, Font = BOLD, TextSize = 16, TextXAlignment = LEFT, ZIndex = 3, Parent = row,
    })
    local chip = new("Frame", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 8), Size = UDim2.fromOffset(62, 24),
        BackgroundColor3 = C.bg, BorderSizePixel = 0, Parent = row,
    }, { stroke(C.lineHi, 1) })
    local val = text(chip, fmt(default), 0, 0, 62, 24, 13, C.text, BOLD, CENTER)
    local track = new("Frame", {
        Position = UDim2.fromOffset(16, 46), Size = UDim2.new(1, -32, 0, 4), BackgroundColor3 = C.line, BorderSizePixel = 0, Parent = row,
    })
    for _, f in ipairs({ 0.25, 0.5, 0.75 }) do   -- ขีดบอกระยะ
        new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(f, 0, 1, 3), Size = UDim2.fromOffset(1, 4),
            BackgroundColor3 = C.lineHi, BorderSizePixel = 0, Parent = track,
        })
    end
    local frac = (default - min) / (max - min)
    local fill = new("Frame", { Size = UDim2.fromScale(frac, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = track },
        { new("UIGradient", { Color = ColorSequence.new(C.redDeep, C.redHot) }) })
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(frac, 0, 0.5, 0), Size = UDim2.fromOffset(10, 18),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2, Parent = track,
    }, { stroke(C.red, 1) })
    local hit = new("TextButton", {
        Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 28), ZIndex = 4, Parent = row,
    })
    local dragging, value = false, default
    local function setFromX(x)
        local f = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        value = math.floor((min + f * (max - min)) * 100 + 0.5) / 100
        fill.Size = UDim2.fromScale(f, 1)
        knob.Position = UDim2.new(f, 0, 0.5, 0)
        val.Text = fmt(value)
    end
    connect(hit.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            tween(knob, 0.12, { Size = UDim2.fromOffset(12, 22) })
            setFromX(i.Position.X)
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            setFromX(i.Position.X)
        end
    end)
    connect(UIS.InputEnded, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            tween(knob, 0.15, { Size = UDim2.fromOffset(10, 18) })
            onRelease(value)
        end
    end)
end

local function addButton(sec, label, cb, danger)
    local row = newRow(sec, 56)
    local b = new("TextButton", {
        Text = label, AutoButtonColor = false, Font = BOLD, TextSize = 16, TextColor3 = danger and C.redHot or C.text,
        BackgroundColor3 = C.panel2, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 36),
        ZIndex = 3, Parent = row,
    })
    local bs = stroke(danger and C.redDeep or C.line, 1)
    bs.Parent = b
    local hoverBg = danger and C.redDim or Color3.fromRGB(30, 30, 36)
    connect(b.MouseEnter, function()
        tween(b, 0.12, { BackgroundColor3 = hoverBg })
        tween(bs, 0.12, { Color = danger and C.red or C.lineHi })
    end)
    connect(b.MouseLeave, function()
        tween(b, 0.18, { BackgroundColor3 = C.panel2 })
        tween(bs, 0.18, { Color = danger and C.redDeep or C.line })
    end)
    connect(b.MouseButton1Down, function() tween(b, 0.06, { BackgroundColor3 = C.redDim }) end)
    connect(b.MouseButton1Up, function() tween(b, 0.12, { BackgroundColor3 = hoverBg }) end)
    connect(b.Activated, cb)
end

local function addInfo(sec, title, desc, chipText)
    local row = newRow(sec, desc and 54 or 46)
    rowTitle(row, title, desc, 130)
    local chip = new("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(110, 26),
        BackgroundColor3 = C.bg, BorderSizePixel = 0, Parent = row,
    }, { stroke(C.lineHi, 1) })
    text(chip, chipText, 0, 0, 110, 26, 13, C.sub, BOLD, CENTER)
end

----------------------------------------------------------------
-- การ์ดโมดูล (แทนแถวธรรมดา): แท็ก / ไอคอนรหัส / ชื่อ / คำอธิบาย / ตัวควบคุมด้านล่าง
-- เปิดใช้งาน = กรอบแดง + พื้นอมแดง + แถบแดงซ้าย + ไอคอนสว่าง
----------------------------------------------------------------
local CARD_H = 124
local BLACKISH = Color3.fromRGB(9, 9, 12)

local function newCard(page, col, tag, code, title, desc, withStatus)
    page.n = page.n + 1
    page.cn = (page.cn or 0) + 1
    local f = new("Frame", {
        Size = UDim2.new(1, 0, 0, CARD_H), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
        ClipsDescendants = true, LayoutOrder = page.n, Parent = page.col[col],
    }, { new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(26, 26, 32), Color3.fromRGB(13, 13, 17)) }) })
    local st = stroke(C.line, 1); st.Parent = f

    -- ลายเฉียงบางๆ ให้พื้นการ์ดดูมีมิติ
    for i = 0, 8 do
        new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(i * 46 + 18, CARD_H / 2), Size = UDim2.fromOffset(1, 170),
            Rotation = 28, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.968, BorderSizePixel = 0, Parent = f,
        })
    end
    local wash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.red, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = f })
    fadeGrad(wash, 0.78, 1, 0)
    local bar = rect(f, 0, 0, 3, CARD_H, C.red, 3)
    bar.BackgroundTransparency = 1

    -- เลขลำดับใหญ่จางๆ มุมขวาบน
    new("TextLabel", {
        Text = string.format("%02d", page.cn), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 2),
        Size = UDim2.fromOffset(90, 52), BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 0.93,
        Font = BOLD, TextSize = 46, TextXAlignment = RIGHT, Parent = f,
    })
    text(f, "//  " .. tag, 14, 9, 160, 14, 11, C.red, BOLD)

    local tile = new("Frame", {
        Position = UDim2.fromOffset(14, 32), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = BLACKISH,
        BorderSizePixel = 0, ZIndex = 2, Parent = f,
    }, { stroke(C.lineHi, 1) })
    local tileS = tile:FindFirstChildOfClass("UIStroke")
    local tileT = text(tile, code, 0, 0, 42, 42, 12, C.sub, BOLD, CENTER)
    tileT.ZIndex = 3
    -- มุมเล็งเล็กๆ ที่ไอคอน
    for _, c in ipairs({ { 0, 0 }, { 1, 1 } }) do
        for _, wh in ipairs({ { 6, 2 }, { 2, 6 } }) do
            new("Frame", {
                AnchorPoint = Vector2.new(c[1], c[2]), Position = UDim2.new(c[1], c[1] == 0 and -2 or 2, c[2], c[2] == 0 and -2 or 2),
                Size = UDim2.fromOffset(wh[1], wh[2]), BackgroundColor3 = C.red, BorderSizePixel = 0, ZIndex = 4, Parent = tile,
            })
        end
    end

    new("TextLabel", {
        Text = title, Position = UDim2.fromOffset(68, 30), Size = UDim2.new(1, -84, 0, 24), BackgroundTransparency = 1,
        TextColor3 = C.text, Font = BOLD, TextSize = 18, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f,
    })
    new("TextLabel", {
        Text = desc, Position = UDim2.fromOffset(68, 55), Size = UDim2.new(1, -84, 0, 16), BackgroundTransparency = 1,
        TextColor3 = C.sub, Font = MED, TextSize = 12, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f,
    })
    local statusTx = withStatus and text(f, "• STANDBY", 14, 88, 140, 24, 12, C.mute, BOLD) or nil

    local c = { frame = f }
    function c.visual(v)
        tween(st, 0.2, { Color = v and C.red or C.line })
        tween(wash, 0.25, { BackgroundTransparency = v and 0 or 1 })
        tween(bar, 0.25, { BackgroundTransparency = v and 0 or 1 })
        tween(tile, 0.2, { BackgroundColor3 = v and C.redDeep or BLACKISH })
        tween(tileS, 0.2, { Color = v and C.redHot or C.lineHi })
        tween(tileT, 0.2, { TextColor3 = v and Color3.new(1, 1, 1) or C.sub })
        if statusTx then
            statusTx.Text = v and "• ACTIVE" or "• STANDBY"
            tween(statusTx, 0.2, { TextColor3 = v and C.redHot or C.mute })
        end
    end
    return c
end

-- สวิตช์ ON/OFF มุมขวาล่างของการ์ด
local function cardToggle(c, default, cb)
    local TW, TH = 58, 26
    local glow = new("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0, 100), Size = UDim2.fromOffset(TW + 8, TH + 8),
        BackgroundTransparency = 1, Parent = c.frame,
    })
    local gs = stroke(C.red, 4, 1); gs.Parent = glow
    local track = new("TextButton", {
        Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, 100),
        Size = UDim2.fromOffset(TW, TH), BackgroundColor3 = C.panel2, BorderSizePixel = 0, ZIndex = 3, Parent = c.frame,
    })
    local ts = stroke(C.lineHi, 1); ts.Parent = track
    local onLb = text(track, "ON", 8, 0, 28, TH, 11, Color3.new(1, 1, 1), BOLD)
    onLb.TextTransparency = 1
    local offLb = text(track, "OFF", TW - 8 - 28, 0, 28, TH, 11, C.mute, BOLD, RIGHT)
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(18, 18),
        BackgroundColor3 = C.sub, BorderSizePixel = 0, ZIndex = 4, Parent = track,
    })
    local state = false
    local function set(v, silent)
        state = v
        c.visual(v)
        tween(track, 0.2, { BackgroundColor3 = v and C.red or C.panel2 })
        tween(ts, 0.2, { Color = v and C.redHot or C.lineHi })
        tween(gs, 0.25, { Transparency = v and 0.72 or 1 })
        tween(onLb, 0.2, { TextTransparency = v and 0 or 1 })
        tween(offLb, 0.2, { TextTransparency = v and 1 or 0 })
        tween(knob, 0.24, {
            Position = v and UDim2.new(1, -22, 0.5, 0) or UDim2.new(0, 4, 0.5, 0),
            BackgroundColor3 = v and Color3.new(1, 1, 1) or C.sub,
        })
        if not silent then cb(v) end
    end
    connect(track.Activated, function() set(not state) end)
    if default then set(true, true) cb(true) end
    return set
end

-- ช่องพิมพ์ตัวเลขมุมซ้ายล่างของการ์ด
local function cardNumber(c, default, cb)
    local current = default
    local box = new("TextBox", {
        Text = tostring(default), PlaceholderText = "ตัวเลข", PlaceholderColor3 = C.mute, ClearTextOnFocus = true,
        Position = UDim2.fromOffset(14, 86), Size = UDim2.fromOffset(112, 28), BackgroundColor3 = BLACKISH, BorderSizePixel = 0,
        TextColor3 = C.text, Font = BOLD, TextSize = 16, ZIndex = 3, Parent = c.frame,
    })
    local bs = stroke(C.lineHi, 1); bs.Parent = box
    local under = rect(box, 0, 26, 112, 2, C.red, 4)
    under.Size = UDim2.fromOffset(0, 2)
    connect(box.MouseEnter, function() if not box:IsFocused() then tween(bs, 0.12, { Color = C.sub }) end end)
    connect(box.MouseLeave, function() if not box:IsFocused() then tween(bs, 0.18, { Color = C.lineHi }) end end)
    connect(box.Focused, function()
        tween(bs, 0.12, { Color = C.red })
        tween(under, 0.3, { Size = UDim2.fromOffset(112, 2) })
    end)
    connect(box.FocusLost, function()
        tween(bs, 0.18, { Color = C.lineHi })
        tween(under, 0.2, { Size = UDim2.fromOffset(0, 2) })
        local n = tonumber(box.Text)
        if n and n == n and n >= 0 then
            current = math.min(n, 1e5)
            cb(current)
        end
        box.Text = tostring(current)
    end)
    return box
end

-- สไลเดอร์ในการ์ด (ค่ามีผลตอนปล่อยนิ้ว)
local function cardSlider(c, min, max, default, fmt, onRelease)
    local chip = new("Frame", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 34), Size = UDim2.fromOffset(64, 24),
        BackgroundColor3 = BLACKISH, BorderSizePixel = 0, ZIndex = 3, Parent = c.frame,
    }, { stroke(C.lineHi, 1) })
    local val = text(chip, fmt(default), 0, 0, 64, 24, 13, C.text, BOLD, CENTER)
    val.ZIndex = 4
    local track = new("Frame", {
        Position = UDim2.new(0, 14, 0, 100), Size = UDim2.new(1, -28, 0, 4), BackgroundColor3 = C.line, BorderSizePixel = 0, ZIndex = 3, Parent = c.frame,
    })
    for _, f in ipairs({ 0.25, 0.5, 0.75 }) do
        new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(f, 0, 1, 3), Size = UDim2.fromOffset(1, 4),
            BackgroundColor3 = C.lineHi, BorderSizePixel = 0, Parent = track,
        })
    end
    local frac = (default - min) / (max - min)
    local fill = new("Frame", { Size = UDim2.fromScale(frac, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = track },
        { new("UIGradient", { Color = ColorSequence.new(C.redDeep, C.redHot) }) })
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(frac, 0, 0.5, 0), Size = UDim2.fromOffset(10, 18),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4, Parent = track,
    }, { stroke(C.red, 1) })
    local hit = new("TextButton", {
        Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 86), Size = UDim2.new(1, 0, 0, 32), ZIndex = 5, Parent = c.frame,
    })
    local dragging, value = false, default
    local function setFromX(x)
        local f = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        value = math.floor((min + f * (max - min)) * 100 + 0.5) / 100
        fill.Size = UDim2.fromScale(f, 1)
        knob.Position = UDim2.new(f, 0, 0.5, 0)
        val.Text = fmt(value)
    end
    connect(hit.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            c.visual(true)
            tween(knob, 0.12, { Size = UDim2.fromOffset(12, 22) })
            setFromX(i.Position.X)
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            setFromX(i.Position.X)
        end
    end)
    connect(UIS.InputEnded, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            c.visual(false)
            tween(knob, 0.15, { Size = UDim2.fromOffset(10, 18) })
            onRelease(value)
        end
    end)
end

-- ชิปข้อความมุมขวาล่าง (ข้อมูลอย่างเดียว)
local function cardChip(c, label)
    local chip = new("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, 100), Size = UDim2.fromOffset(118, 26),
        BackgroundColor3 = BLACKISH, BorderSizePixel = 0, ZIndex = 3, Parent = c.frame,
    }, { stroke(C.lineHi, 1) })
    local t = text(chip, label, 0, 0, 118, 26, 13, C.sub, BOLD, CENTER)
    t.ZIndex = 4
end

-- ปุ่มเต็มความกว้างล่างการ์ด
local function cardButton(c, label, cb, danger)
    local b = new("TextButton", {
        Text = label, AutoButtonColor = false, Font = BOLD, TextSize = 15, TextColor3 = danger and C.redHot or C.text,
        BackgroundColor3 = danger and C.redDim or C.panel2, BorderSizePixel = 0, Position = UDim2.fromOffset(14, 84),
        Size = UDim2.new(1, -28, 0, 30), ZIndex = 3, Parent = c.frame,
    })
    local bs = stroke(danger and C.redDeep or C.line, 1); bs.Parent = b
    local normal = danger and C.redDim or C.panel2
    local hover = danger and Color3.fromRGB(64, 22, 27) or Color3.fromRGB(30, 30, 36)
    connect(b.MouseEnter, function() tween(b, 0.12, { BackgroundColor3 = hover }) tween(bs, 0.12, { Color = danger and C.red or C.lineHi }) end)
    connect(b.MouseLeave, function() tween(b, 0.18, { BackgroundColor3 = normal }) tween(bs, 0.18, { Color = danger and C.redDeep or C.line }) end)
    connect(b.MouseButton1Down, function() tween(b, 0.06, { BackgroundColor3 = C.redDeep }) end)
    connect(b.MouseButton1Up, function() tween(b, 0.12, { BackgroundColor3 = hover }) end)
    connect(b.Activated, cb)
end

----------------------------------------------------------------
-- ปุ่มโลโก้ลอย (ตอนซ่อน UI) มีวงแดงเต้นเป็นจังหวะ + เปิด/ปิดหน้าต่าง
----------------------------------------------------------------
local Float = new("Frame", {
    Name = "Float", Position = UDim2.new(0, 20, 0.4, 0), Size = UDim2.fromOffset(52, 52),
    BackgroundTransparency = 1, Visible = false, Parent = Gui,
})
local floatRing = new("Frame", {
    Position = UDim2.fromOffset(-5, -5), Size = UDim2.fromOffset(62, 62), BackgroundTransparency = 1, Parent = Float,
})
local floatRingS = stroke(C.red, 2, 0.6); floatRingS.Parent = floatRing
local floatBox = makeLogo(Float, 52, 0, 0, C.red)
local floatScale = new("UIScale", { Parent = Float })
local floatHit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = Float })

local showToken = 0
setShown = function(v)
    shown = v
    showToken = showToken + 1
    local my = showToken
    if v then
        Float.Visible = false
        Root.Visible = true
        Cover.Visible = true
        Cover.BackgroundTransparency = 0
        popV.Value = 0.95
        hot.Size = UDim2.fromOffset(0, 2)               -- เส้นไฟแดงลากออกมาตอนเปิด
        tween(hot, 0.7, { Size = UDim2.fromOffset(W, 2) }, EASE.Quart)
        tween(popV, 0.4, { Value = 1 })
        tween(Cover, 0.32, { BackgroundTransparency = 1 }).Completed:Connect(function()
            if my == showToken then Cover.Visible = false end
        end)
    else
        Cover.Visible = true
        tween(Cover, 0.16, { BackgroundTransparency = 0 }, EASE.Quad, DIR.In)
        tween(popV, 0.16, { Value = 0.95 }, EASE.Quad, DIR.In)
        task.delay(0.17, function()
            if my ~= showToken then return end
            Root.Visible = false
            Cover.Visible = false
            popV.Value = 1
            Float.Visible = true
            floatScale.Scale = 0.6
            tween(floatScale, 0.3, { Scale = 1 })
        end)
    end
end

makeDraggable(floatHit, Float, function() setShown(true) end)
connect(minBtn.Activated, function() setShown(false) end)
connect(closeBtn.Activated, function() setShown(false) end)
connect(UIS.InputBegan, function(i, gp)
    if gp then return end
    if i.KeyCode == Enum.KeyCode.RightControl then setShown(not shown) end
end)

-- แอนิเมชันตกแต่ง + FPS/Ping (เฉพาะตอนเมนู/ปุ่มลอยแสดงอยู่)
do
    local frames, acc = 0, 0
    connect(RunService.RenderStepped, function(dt)
        local t = os.clock()
        if Float.Visible then
            floatRingS.Transparency = 0.55 + 0.3 * math.sin(t * 3)
        end
        if not Root.Visible then return end
        -- แสงวิ่งบนเส้นไฟแดง
        sweep.Position = UDim2.fromOffset(((t * 0.3) % 1) * (W + 240) - 120, 0)
        -- แสงเรืองหายใจ
        local br = 0.5 + 0.5 * math.sin(t * 1.6)
        glowAS.Transparency = 0.86 + 0.08 * br
        glowBS.Transparency = 0.95 + 0.03 * br
        if brandStroke then brandStroke.Color = C.redDeep:Lerp(C.red, br) end
        onlineDot.BackgroundTransparency = 0.35 * (0.5 + 0.5 * math.sin(t * 3))

        frames = frames + 1
        acc = acc + dt
        if acc >= 0.5 then
            local fps = math.floor(frames / acc + 0.5)
            frames, acc = 0, 0
            local ping = "--"
            pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) .. "ms" end)
            stat.Text = ("FPS %d   PING %s"):format(fps, ping)
            stat.TextColor3 = fps < 30 and C.redHot or C.mute
        end
    end)
end

----------------------------------------------------------------
-- เอฟเฟกต์ตกแต่งเพิ่ม: แสงวิ่งรอบกรอบ / เส้นสแกน
-- (ทำงานเฉพาะตอนเมนูแสดงอยู่ ไม่ขวางการกด)
----------------------------------------------------------------
do
    -- 1) แสงวิ่งรอบกรอบหน้าต่าง
    local comet = new("Frame", {
        Name = "Comet", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        BorderSizePixel = 0, ZIndex = 40, Active = false, Parent = Root,
    })
    local cometStroke = new("UIStroke", {
        Thickness = 2, Color = Color3.new(1, 1, 1),
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = comet,
    })
    local cometGrad = new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, C.red), ColorSequenceKeypoint.new(0.5, C.redHot), ColorSequenceKeypoint.new(1, C.red),
        }),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 1),
            NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.65, 1), NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = cometStroke,
    })

    -- 3) เส้นสแกนจางๆ กวาดลงจากหัวไปท้ายพื้นที่เนื้อหา
    local scan = new("Frame", {
        Position = UDim2.fromOffset(SBW, HEAD), Size = UDim2.fromOffset(W - SBW, 26),
        BackgroundColor3 = C.red, BorderSizePixel = 0, ZIndex = 29, Active = false, Parent = Win,
    })
    new("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.92), NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = scan,
    })
    local scanTop, scanBottom = HEAD, H - FOOT - 26

    connect(RunService.RenderStepped, function(dt)
        if not Root.Visible then return end
        local t = os.clock()
        cometGrad.Rotation = (t * 70) % 360
        scan.Position = UDim2.fromOffset(SBW, scanTop + ((t * 0.16) % 1) * (scanBottom - scanTop))
    end)
end

----------------------------------------------------------------
-- ฟังก์ชันที่ใช้งานได้จริง
----------------------------------------------------------------
local S = { speed = false, speedVal = 32 }
local origWalk = nil

local function getHum()
    local ch = LocalPlayer.Character
    return ch and ch:FindFirstChildOfClass("Humanoid")
end

connect(RunService.Heartbeat, function()
    local hum = getHum()
    if not hum then return end
    if S.speed then
        if not origWalk then origWalk = hum.WalkSpeed end
        if hum.WalkSpeed ~= S.speedVal then hum.WalkSpeed = S.speedVal end
    elseif origWalk then
        hum.WalkSpeed = origWalk
        origWalk = nil
    end
end)
connect(LocalPlayer.CharacterAdded, function() origWalk = nil end)

----------------------------------------------------------------
-- สร้างหน้า
----------------------------------------------------------------
local pFunc = newPage("func", "ฟังก์ชัน", "ปรับการเคลื่อนไหวของตัวละคร")
local pSet  = newPage("settings", "ตั้งค่า", "หน้าต่างและระบบ")
addTab("func", "ฟังก์ชัน", "sliders", 106)
addTab("settings", "ตั้งค่า", "gear", 150)
for k, n in pairs(navs) do connect(n.btn.Activated, function() showPage(k) end) end

-- หน้าฟังก์ชัน: วิ่งเร็ว
local cRun = newCard(pFunc, 1, "MOVEMENT", "SPD", "วิ่งเร็ว", "ใส่ความเร็วเท่าไรก็ได้")
cardNumber(cRun, 32, function(n) S.speedVal = n end)
cardToggle(cRun, false, function(v) S.speed = v end)

-- หน้าตั้งค่า
local cLock = newCard(pSet, 1, "WINDOW", "LCK", "ล็อกตำแหน่ง", "กันเผลอลากหน้าต่าง", true)
cardToggle(cLock, false, function(v) locked = v end)

local cScale = newCard(pSet, 1, "WINDOW", "SCL", "ขนาด UI", "ปรับขนาดหน้าต่าง")
cardSlider(cScale, 0.6, 1.3, 1, function(v) return string.format("%.2fx", v) end, function(v)
    userScale = v
    fitScale()
end)

local cKey = newCard(pSet, 2, "KEYBIND", "KEY", "เปิด / ปิดเมนู", "มือถือ: แตะโลโก้ที่ลอยอยู่")
cardChip(cKey, "RightControl")

local cDanger = newCard(pSet, 2, "SYSTEM", "OFF", "ปิดสคริปต์", "ลบ UI ออกทั้งหมด")
local function unload()
    S.speed = false
    local hum = getHum()
    if hum and origWalk then hum.WalkSpeed = origWalk end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() popV:Destroy() end)
    pcall(function() Gui:Destroy() end)
    if getgenv then getgenv().DragonSquareUnload = nil end
end
cardButton(cDanger, "ปิดสคริปต์ (ลบ UI)", unload, true)
if getgenv then getgenv().DragonSquareUnload = unload end

-- เส้นแบ่ง 2 ฝั่งตรงกลาง: เส้นแดงบางไล่จางหัวท้าย + เพชรเล็กหัว/กลาง/ท้าย
do
    local cx = math.floor((W - SBW) / 2)
    local ch = H - HEAD - 1 - FOOT
    local line = rect(Content, cx, 14, 1, ch - 28, C.red, 3)
    fadeGrad(line, 1, 1, 90, { 0.5, 0.05 })
    for _, y in ipairs({ 14, ch / 2, ch - 14 }) do
        new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx + 0.5, y), Size = UDim2.fromOffset(7, 7),
            Rotation = 45, BackgroundColor3 = C.red, BorderSizePixel = 0, ZIndex = 4, Parent = Content,
        })
    end
end

----------------------------------------------------------------
-- โหลดโลโก้จากลิงก์ (ไม่ได้ก็ใช้ตัว D สำรอง) แล้วเปิดเมนู
----------------------------------------------------------------
task.spawn(function()
    local asset = getImage(LOGO_URL, LOGO_FILE)
    if asset then
        for _, im in ipairs(logoImgs) do im.Image = asset end
        for _, im in ipairs(wmImgs) do im.Image = asset end
    end
end)

showPage("func")
setShown(true)
