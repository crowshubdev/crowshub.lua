-- ═══════════════════════════════════════════════════════════════
--  CROWS HUB | UNIVERSAL v9.0
--  Меню: Wind UI (как в Crows Lite / Demonology) + прямоугольная
--  кнопка открытия (размер меняется в Settings) + кейбинд с
--  захватом клавиши (логика Пульса: SetToggleKey).
--  Фичи v8.0: Speed / Jump / Inf Jump / Noclip / FOV / Anti-AFK,
--  Anti-Fling v6 (порт из Crows Lite), Anti-Aim Spin/Jitter (Пульс),
--  SkidFling (Vision Hub), Dual Weapon v3 (Overdrive, любой Tool),
--  Custom Cursor v2 (шаблоны Overdrive).
--  НОВОЕ в v9.0:
--  • Speed Glitch (Пульс) — разгон в воздухе (порт out.lua 26526)
--  • Speed Glitch (Овердрайв) — рывок при прыжке + OnlyActivateOn
--    Sideways (порт Overdrive 27134)
--  • Invisibility (Пульс) — телепорт под карту −200000 с локальным
--    восстановлением позиции (порт модуля Invisibility out.lua 30011)
--  • ESP: чамсы Highlight + слайдер яркости (Overdrive 15639),
--    Box + ник с дистанцией (Шитаро), шрифт таблички Jura
--  • Spectate (Vertex-стиль): выбор игрока, камера следует за ним
--  • Fling Tool (Шитаро): Tool «fling», клик по игроку под мышью
--  • Мультифлинг: список игроков >1, флинг по очереди с паузами
--  • Язык RU/EN: переводится весь интерфейс и уведомления
--    (кроме названия кнопки открытия «CROWS HUB»)
--  Шрифт меню: Jura (шрифт Overdrive) через WindUI:SetFont.
-- ═══════════════════════════════════════════════════════════════
print("[CU] START — Crows Hub Universal v9.0")

getgenv().CU_RUN = true
-- глушим прошлые инстансы
pcall(function()
    if game.CoreGui:FindFirstChild("CrowsHub") then game.CoreGui.CrowsHub:Destroy() end
end)
pcall(function()
    local root = (type(gethui) == "function") and gethui() or game:GetService("CoreGui")
    for _, nm in ipairs({ "CU_Cursor", "CWH_Cursor" }) do
        local g = root:FindFirstChild(nm)
        if g then g:Destroy() end
    end
end)

-- ═══ SERVICES ═══
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local StarterGui = game:GetService("StarterGui")
local LocalPlayer = Players.LocalPlayer

local function getChar(p) return p and p.Character end
local function getHum(c) return c and c:FindFirstChildOfClass("Humanoid") end
local function getHRP(c) return c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart) end

local function Notify(t, c, s, d)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = t or "Crows Hub",
            Text = tostring(c or (s or "")):sub(1, 190),
            Duration = d or 3,
        })
    end)
end

-- ═══ СОСТОЯНИЕ ═══
local CFG = {
    ws = false, WS = 16,        -- скорость
    jp = false, JP = 50,        -- прыжок
    inf = false,                -- inf jump
    nc = false,                 -- noclip
    fovOn = false, FV = 70,     -- FOV
    anti = false,               -- anti-afk
    fk = false,                 -- fling kill (юла)
    bp = false,                 -- bring parts
    hs = false,                 -- head spin
    afOn = true, afMaxVel = 500,-- анти-флинг v6
    afClearMovers = true, afEnemyCollide = true,
    flinging = false,           -- идёт флинг (анти-флинг его не трогает)
    spin = false, jit = false,  -- анти-аим
    spinSpeed = 22, jitDelay = 0.08, jitAngle = 180,
    dualOn = false,             -- dual weapon
    ccOn = false, ccSize = 40, ccSpeed = 180,
    ccMode = "Right", ccDevice = "Auto",
    ccTemplate = "Default", ccCustomId = "",
    btnW = 150, btnH = 42,      -- размер кнопки открытия
    keyName = "RightShift",
    sgP = false, sgPMax = 120, sgPAccel = 60,   -- Speed Glitch (Пульс)
    sgO = false, sgOInt = 16, sgOSide = false,  -- Speed Glitch (Овердрайв)
    esp = false, espBright = 60, espColor = "Green",
    espBox = false, espName = false,            -- Box / ник (Шитаро)
    spec = false, specName = "",                -- Spectate (Vertex)
    inv = false,                                -- Invisibility (Пульс)
    flTool = false,                             -- Fling Tool (Шитаро)
    lang = "ru",                                -- язык интерфейса
    run = true,
}

-- ═══ ЯЗЫК / LANGUAGE ═══
-- L(ru, en) — текст по текущему языку (читает CFG.lang КАЖДЫЙ раз,
-- поэтому уведомления тоже переводятся на лету).
local function L(ru, en)
    if CFG.lang == "en" then return en end
    return ru
end
local LANG_FILE = "crows_universal_lang.txt"
pcall(function()
    if isfile and readfile and isfile(LANG_FILE) then
        local s = tostring(readfile(LANG_FILE) or ""):gsub("%s+", "")
        if s == "en" or s == "ru" then CFG.lang = s end
    end
end)
local function saveLang()
    pcall(function()
        if writefile then writefile(LANG_FILE, CFG.lang) end
    end)
end

-- ═══ БАЗОВЫЕ ЦИКЛЫ (из v7.0) ═══
RunService.Stepped:Connect(function()
    pcall(function()
        local char = getChar(LocalPlayer)
        local hum = getHum(char)
        if hum then
            if CFG.ws then
                if hum.WalkSpeed ~= CFG.WS then hum.WalkSpeed = CFG.WS end
            else
                hum.WalkSpeed = 16
            end
            if CFG.jp then
                hum.UseJumpPower = true
                if hum.JumpPower ~= CFG.JP then hum.JumpPower = CFG.JP end
            end
        end
        if CFG.nc and char then
            for _, v in pairs(char:GetChildren()) do
                if v:IsA("BasePart") then v.CanCollide = false end
            end
        end
    end)
end)

RunService.RenderStepped:Connect(function(dt)
    -- Fling Kill (Юла): крутим себя
    if CFG.fk then
        local char = getChar(LocalPlayer)
        local hrp = getHRP(char)
        local hum = getHum(char)
        if hrp and hum then
            hum.PlatformStand = true
            hrp.RotVelocity = Vector3.new(0, 500, 0)
        end
    end
    -- Bring Parts (Магнит)
    if CFG.bp then
        local char = getChar(LocalPlayer)
        local hrp = getHRP(char)
        if hrp then
            for _, v in pairs(workspace:GetDescendants()) do
                if v:IsA("BasePart") and not v.Anchored then
                    if (v.Position - hrp.Position).Magnitude < 50 then
                        v.CFrame = hrp.CFrame
                    end
                end
            end
        end
    end
    -- Head Spin (Крутилка головы)
    if CFG.hs then
        local char = getChar(LocalPlayer)
        local head = char and char:FindFirstChild("Head")
        if head then
            head.CFrame = head.CFrame * CFrame.Angles(0, math.rad(25), 0)
        end
    end
end)

UserInputService.JumpRequest:Connect(function()
    if CFG.inf and getgenv().CU_RUN then
        local hum = getHum(getChar(LocalPlayer))
        if hum and hum.Health > 0 then
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
        end
    end
end)

-- Anti-AFK (как в v7.0: прыжок раз в 60 c)
task.spawn(function()
    while getgenv().CU_RUN and task.wait(60) do
        if CFG.anti then
            pcall(function()
                local hum = getHum(getChar(LocalPlayer))
                if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
            end)
        end
    end
end)

-- FOV: держим значение, пока включено
task.spawn(function()
    while getgenv().CU_RUN and task.wait(0.2) do
        if CFG.fovOn then
            pcall(function()
                local cam = workspace.CurrentCamera
                if cam and cam.FieldOfView ~= CFG.FV then cam.FieldOfView = CFG.FV end
            end)
        end
    end
end)

-- ═══ ANTI-FLING v6 (порт из Crows Lite MM2) ═══
-- 1) снос чужих BodyMovers на себе (наш флинг-инструмент не трогаем)
-- 2) чужим частям CanCollide off + обнуление скорости HRP
-- 3) сброс аномальной своей скорости
-- Пауза во время SkidFling и Fling Kill — иначе они ломаются.
task.spawn(function()
    while getgenv().CU_RUN and task.wait(0.05) do
        if CFG.afOn and not CFG.flinging and not CFG.fk then
            pcall(function()
                local char = getChar(LocalPlayer)
                local hrp = getHRP(char)
                if not hrp then return end

                if CFG.afClearMovers then
                    for _, obj in pairs(char:GetDescendants()) do
                        if obj:IsA("BodyVelocity") or obj:IsA("BodyAngularVelocity")
                            or obj:IsA("BodyThrust") or obj:IsA("BodyGyro")
                            or obj:IsA("LinearVelocity") or obj:IsA("AngularVelocity")
                            or obj:IsA("VectorForce") or obj:IsA("Torque") then
                            if obj.Name ~= "CWH_EpixVel" then
                                obj:Destroy()
                            end
                        end
                    end
                end

                if CFG.afEnemyCollide then
                    for _, other in ipairs(Players:GetPlayers()) do
                        if other ~= LocalPlayer and other.Character then
                            for _, part in ipairs(other.Character:GetChildren()) do
                                if part:IsA("BasePart") and part.CanCollide then
                                    part.CanCollide = false
                                    if part.Name == "HumanoidRootPart" then
                                        part.Velocity = Vector3.zero
                                        part.RotVelocity = Vector3.zero
                                    end
                                end
                            end
                        end
                    end
                end

                local vel = hrp.AssemblyLinearVelocity or hrp.Velocity
                local rot = hrp.AssemblyAngularVelocity or hrp.RotVelocity
                if vel and vel.Magnitude > CFG.afMaxVel then
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.Velocity = Vector3.zero
                end
                if rot and rot.Magnitude > CFG.afMaxVel then
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    hrp.RotVelocity = Vector3.zero
                end
            end)
        end
    end
end)

-- ═══ ANTI-AIM (как у Пульса: Spin — плавное вращение, Jitter — рывки) ═══
local aaJitT, aaJitSide = 0, 1
RunService.RenderStepped:Connect(function(dt)
    if not (CFG.spin or CFG.jit) then return end
    if CFG.inv then return end -- при инвизе CFrame уже управляется им
    local char = getChar(LocalPlayer)
    local hrp = getHRP(char)
    local hum = getHum(char)
    if not (hrp and hum) or hum.Health <= 0 or hum.PlatformStand then return end
    if CFG.jit then
        aaJitT = aaJitT + dt
        if aaJitT >= CFG.jitDelay then
            aaJitT = 0
            aaJitSide = -aaJitSide
            hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(aaJitSide * CFG.jitAngle), 0)
        end
    else
        hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(CFG.spinSpeed * dt), 0)
    end
end)

-- ═══ SPEED GLITCH (ПУЛЬС) — порт out.lua 26526-26611 ═══
-- Разгон в воздухе: пока летишь (Jumping/Freefall) и двигаешься,
-- горизонтальная скорость нарастает (accel/сек) до Glitch Speed.
-- Только что приземлился (≤0.25с) — импульс ещё дожимается.
-- Стоишь на земле >0.3с — буст сбрасывается.
local sgP_cur, sgP_air, sgP_landAt = 0, false, 0
RunService.Heartbeat:Connect(function(h)
    if not CFG.sgP or CFG.inv or CFG.flinging then
        if sgP_cur ~= 0 or sgP_air then
            sgP_cur, sgP_air = 0, false
        end
        return
    end
    pcall(function()
        local char = getChar(LocalPlayer)
        local hum = getHum(char)
        local hrp = getHRP(char)
        if not (hum and hrp) or hum.Health <= 0 then return end
        local st = hum:GetState()
        if st == Enum.HumanoidStateType.Climbing
            or st == Enum.HumanoidStateType.Swimming
            or st == Enum.HumanoidStateType.Seated
            or st == Enum.HumanoidStateType.Dead then
            sgP_cur, sgP_air = 0, false
            return
        end
        h = math.min(h or 0.016666666666666666, 0.1)
        local now = os.clock()
        local inAir = st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping
        local md = hum.MoveDirection
        local k = Vector3.new(md.X, 0, md.Z)
        local moving = k.Magnitude > 0.1
        local y = hrp.AssemblyLinearVelocity
        local Q = Vector3.new(y.X, 0, y.Z)
        local E = Q.Magnitude
        if inAir then
            sgP_air = true
            if moving then
                if sgP_cur < hum.WalkSpeed then
                    sgP_cur = hum.WalkSpeed
                end
                if E > sgP_cur and E <= CFG.sgPMax then
                    sgP_cur = E
                end
                if sgP_cur < CFG.sgPMax then
                    sgP_cur = math.min(CFG.sgPMax, sgP_cur + CFG.sgPAccel * h)
                end
            end
        else
            if sgP_air then
                sgP_air, sgP_landAt = false, now
            end
            if now - sgP_landAt > 0.3 then
                sgP_cur = 0
            end
        end
        if sgP_cur > 0 and moving and (inAir or now - sgP_landAt <= 0.25) and E < sgP_cur + 1 then
            local v = k.Unit * sgP_cur
            if (Q - v).Magnitude > 0.5 then
                hrp.AssemblyLinearVelocity = Vector3.new(v.X, y.Y, v.Z)
            end
        end
    end)
end)

-- ═══ SPEED GLITCH (ОВЕРДРАЙВ) — порт renamed-1.lua 27134-27210 ═══
-- Один импульс при КАЖДОМ прыжке: AssemblyLinearVelocity +=
-- MoveDirection * (Intensity / 2). Опция OnlyActivateOnSideways:
-- рывок только при движении вбок (|dot(dir, RightVector)| > 0.7).
-- Стоишь на месте — сбрасываем добавленную скорость (как в Overdrive).
local sgO_boosted = false
RunService.Heartbeat:Connect(function()
    if not CFG.sgO or CFG.inv or CFG.flinging then
        sgO_boosted = false
        return
    end
    pcall(function()
        local char = getChar(LocalPlayer)
        local hum = getHum(char)
        local hrp = getHRP(char)
        if not (hum and hrp) or hum.Health <= 0 then return end
        local md = hum.MoveDirection
        if md.Magnitude <= 0.15 then
            if sgO_boosted then
                hrp.AssemblyLinearVelocity = Vector3.zero
                sgO_boosted = false
            end
            return
        end
        local st = hum:GetState()
        if st == Enum.HumanoidStateType.Jumping then
            if not sgO_boosted then
                sgO_boosted = true
                if CFG.sgOSide then
                    local d = math.abs(md.Unit:Dot(hrp.CFrame.RightVector))
                    if d <= 0.7 then return end
                end
                hrp.AssemblyLinearVelocity += md * (CFG.sgOInt / 2)
            end
        else
            sgO_boosted = false
        end
    end)
end)

-- ═══ SKID FLING (Vision Hub, порт из full) ═══
local function SkidFling(TargetPlayer)
    if not TargetPlayer or not TargetPlayer.Character then return end

    local Character = LocalPlayer and LocalPlayer.Character
    local Humanoid = Character and (Character:FindFirstChildOfClass("Humanoid") or Character:FindFirstChild("Humanoid"))
    local RootPart = Character and (Character:FindFirstChild("HumanoidRootPart") or Character.PrimaryPart)

    local TCharacter = TargetPlayer and TargetPlayer.Character
    local THumanoid, TRootPart, THead, Accessory, Handle

    if TCharacter and TCharacter:FindFirstChildOfClass("Humanoid") then
        THumanoid = TCharacter:FindFirstChildOfClass("Humanoid")
    end
    if THumanoid then
        TRootPart = TCharacter:FindFirstChild("HumanoidRootPart") or TCharacter.PrimaryPart or THumanoid.RootPart
    end
    if TCharacter and TCharacter:FindFirstChild("Head") then
        THead = TCharacter.Head
    end
    if TCharacter and TCharacter:FindFirstChildOfClass("Accessory") then
        Accessory = TCharacter:FindFirstChildOfClass("Accessory")
    end
    if Accessory and Accessory:FindFirstChild("Handle") then
        Handle = Accessory.Handle
    end

    if Character and Humanoid and RootPart then
        getgenv().CU_FlingStop = false

        if RootPart.Velocity.Magnitude < 50 then
            getgenv().CU_OldPos = RootPart.CFrame
        end

        local CurrentCam = workspace.CurrentCamera
        if THead then
            CurrentCam.CameraSubject = THead
        elseif not THead and Handle then
            CurrentCam.CameraSubject = Handle
        elseif THumanoid and TRootPart then
            CurrentCam.CameraSubject = THumanoid
        end
        if not (TCharacter and TCharacter:FindFirstChildWhichIsA("BasePart")) then
            return
        end

        local FPos = function(BasePart, Pos, Ang)
            if getgenv().CU_FlingStop then return end
            RootPart.CFrame = CFrame.new(BasePart.Position) * Pos * Ang
            pcall(function()
                if Character and Character.PrimaryPart then
                    Character:SetPrimaryPartCFrame(CFrame.new(BasePart.Position) * Pos * Ang)
                end
            end)
            RootPart.Velocity = Vector3.new(9e7, 9e7 * 10, 9e7)
            RootPart.RotVelocity = Vector3.new(9e8, 9e8, 9e8)
        end

        local SFBasePart = function(BasePart)
            local TimeToWait = 2
            local Time = tick()
            local Angle = 0
            repeat
                if getgenv().CU_FlingStop then break end
                if RootPart and THumanoid then
                    if BasePart.Velocity.Magnitude < 50 then
                        Angle = Angle + 100
                        FPos(BasePart, CFrame.new(0, 1.5, 0) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
                        task.wait()
                        if getgenv().CU_FlingStop then break end
                        FPos(BasePart, CFrame.new(0, -1.5, 0) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
                        task.wait()
                        if getgenv().CU_FlingStop then break end
                        FPos(BasePart, CFrame.new(2.25, 1.5, -2.25) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
                        task.wait()
                        if getgenv().CU_FlingStop then break end
                        FPos(BasePart, CFrame.new(-2.25, -1.5, 2.25) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
                        task.wait()
                        if getgenv().CU_FlingStop then break end
                        FPos(BasePart, CFrame.new(0, 1.5, 0) + THumanoid.MoveDirection, CFrame.Angles(math.rad(Angle), 0, 0))
                        task.wait()
                        if getgenv().CU_FlingStop then break end
                        FPos(BasePart, CFrame.new(0, -1.5, 0) + THumanoid.MoveDirection, CFrame.Angles(math.rad(Angle), 0, 0))
                        task.wait()
                    else
                        FPos(BasePart, CFrame.new(0, 1.5, THumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0))
                        task.wait()
                        if getgenv().CU_FlingStop then break end
                        FPos(BasePart, CFrame.new(0, -1.5, -THumanoid.WalkSpeed), CFrame.Angles(0, 0, 0))
                        task.wait()
                        if getgenv().CU_FlingStop then break end
                        FPos(BasePart, CFrame.new(0, 1.5, THumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0))
                        task.wait()
                        if getgenv().CU_FlingStop then break end
                        FPos(BasePart, CFrame.new(0, 1.5, TRootPart and TRootPart.Velocity.Magnitude / 1.25 or 0), CFrame.Angles(math.rad(90), 0, 0))
                        task.wait()
                        if getgenv().CU_FlingStop then break end
                        FPos(BasePart, CFrame.new(0, -1.5, -(TRootPart and TRootPart.Velocity.Magnitude / 1.25 or 0)), CFrame.Angles(0, 0, 0))
                        task.wait()
                        if getgenv().CU_FlingStop then break end
                        FPos(BasePart, CFrame.new(0, 1.5, TRootPart and TRootPart.Velocity.Magnitude / 1.25 or 0), CFrame.Angles(math.rad(90), 0, 0))
                        task.wait()
                        if getgenv().CU_FlingStop then break end
                        FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(90), 0, 0))
                        task.wait()
                        if getgenv().CU_FlingStop then break end
                        FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
                        task.wait()
                        if getgenv().CU_FlingStop then break end
                        FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(-90), 0, 0))
                        task.wait()
                        if getgenv().CU_FlingStop then break end
                        FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
                        task.wait()
                    end
                else
                    break
                end
            until BasePart.Velocity.Magnitude > 500 or BasePart.Parent ~= TargetPlayer.Character
                or TargetPlayer.Parent ~= Players or TargetPlayer.Character ~= TCharacter
                or (THumanoid and THumanoid.Sit) or (Humanoid and Humanoid.Health <= 0)
                or tick() > Time + TimeToWait
        end

        if not getgenv().CU_FPDH then
            getgenv().CU_FPDH = workspace.FallenPartsDestroyHeight
        end
        workspace.FallenPartsDestroyHeight = 0 / 0

        local BV = Instance.new("BodyVelocity")
        BV.Name = "CWH_EpixVel"
        BV.Parent = RootPart
        BV.Velocity = Vector3.new(9e8, 9e8, 9e8)
        BV.MaxForce = Vector3.new(1 / 0, 1 / 0, 1 / 0)

        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)

        if TRootPart and THead then
            if (TRootPart.CFrame.p - THead.CFrame.p).Magnitude > 5 then
                SFBasePart(THead)
            else
                SFBasePart(TRootPart)
            end
        elseif TRootPart and not THead then
            SFBasePart(TRootPart)
        elseif not TRootPart and THead then
            SFBasePart(THead)
        elseif not TRootPart and not THead and Accessory and Handle then
            SFBasePart(Handle)
        end

        if BV and BV.Parent then BV:Destroy() end
        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
        if workspace.CurrentCamera and Humanoid then
            workspace.CurrentCamera.CameraSubject = Humanoid
        end

        -- возврат на исходную позицию
        repeat
            if getgenv().CU_FlingStop then break end
            if getgenv().CU_OldPos then
                RootPart.CFrame = getgenv().CU_OldPos * CFrame.new(0, .5, 0)
                pcall(function()
                    if Character and Character.PrimaryPart then
                        Character:SetPrimaryPartCFrame(getgenv().CU_OldPos * CFrame.new(0, .5, 0))
                    end
                end)
            end
            Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
            for _, x in ipairs(Character:GetChildren()) do
                if x:IsA("BasePart") then
                    x.Velocity, x.RotVelocity = Vector3.new(), Vector3.new()
                end
            end
            task.wait()
        until not getgenv().CU_OldPos or (RootPart.Position - getgenv().CU_OldPos.p).Magnitude < 25

        if getgenv().CU_FPDH then
            workspace.FallenPartsDestroyHeight = getgenv().CU_FPDH
        end

        getgenv().CU_OldPos = nil
    end
end

-- мультифлинг: список + очередь + защитник от зависшего флинга
local flingList = {}
local flingQueue = {}
local flingStart = 0

local function doFling(plr)
    if CFG.flinging then
        Notify("Fling", L("Уже идёт флинг — жми Стоп", "Already flinging — press Stop"), nil, 2)
        return
    end
    if not plr or plr == LocalPlayer then return end
    CFG.flinging = true
    flingStart = os.clock()
    getgenv().CU_FlingStop = false
    Notify("Fling", L("Флинг: ", "Fling: ") .. plr.Name, nil, 3)
    task.spawn(function()
        pcall(SkidFling, plr)
        CFG.flinging = false
    end)
end

local function stopFling()
    getgenv().CU_FlingStop = true
    CFG.flinging = false
    task.spawn(function()
        local char = getChar(LocalPlayer)
        local hrp = getHRP(char)
        local hum = getHum(char)
        if hrp then
            pcall(function()
                for _, obj in pairs(char:GetDescendants()) do
                    if obj:IsA("BodyVelocity") or obj:IsA("BodyAngularVelocity")
                        or obj:IsA("LinearVelocity") or obj:IsA("AngularVelocity") then
                        obj:Destroy()
                    end
                end
                hrp.AssemblyAngularVelocity = Vector3.zero
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.Velocity = Vector3.zero
                hrp.RotVelocity = Vector3.zero
            end)
        end
        if hum then
            pcall(function()
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                hum.PlatformStand = false
            end)
        end
        if workspace.CurrentCamera and hum then
            pcall(function() workspace.CurrentCamera.CameraSubject = hum end)
        end
    end)
    Notify("Fling", L("Стоп", "Stop"), nil, 2)
end

-- процессор очереди мультифлинга: запускает следующий флинг, когда
-- предыдущий закончился; зависший флинг (>12с) принудительно стопится
task.spawn(function()
    while getgenv().CU_RUN and task.wait(0.25) do
        pcall(function()
            if CFG.flinging and flingStart > 0 and os.clock() - flingStart > 12 then
                getgenv().CU_FlingStop = true
            end
            if #flingQueue > 0 and not CFG.flinging then
                local name = table.remove(flingQueue, 1)
                local p = Players:FindFirstChild(tostring(name))
                if p then
                    doFling(p)
                else
                    Notify("Fling", L("Игрок вышел: ", "Player left: ") .. tostring(name), nil, 2)
                end
            end
        end)
    end
end)

-- ═══ ESP (Overdrive Highlight + Шитаро Box/Ник) ═══
-- Чамс: Highlight (AlwaysOnTop) как в Overdrive 15639 — Outline 0.25,
-- FillTransparency из слайдера «яркость» (0 = почти невидимый, 100 = плотный).
-- Box: BoxHandleAdornment (Шитаро 15605) поверх модели, Transparency 0.7.
-- Ник: BillboardGui над головой — ник + метры, шрифт Overdrive Jura.
local ESP_COLORS = {
    Red = Color3.fromRGB(255, 64, 64),
    Green = Color3.fromRGB(64, 255, 110),
    Blue = Color3.fromRGB(64, 150, 255),
    Yellow = Color3.fromRGB(255, 230, 60),
    White = Color3.fromRGB(240, 240, 240),
    Pink = Color3.fromRGB(255, 100, 200),
    Purple = Color3.fromRGB(170, 90, 255),
    Cyan = Color3.fromRGB(60, 255, 230),
}
local function espGetColor()
    return ESP_COLORS[CFG.espColor] or ESP_COLORS.Green
end

local function espWipe(char)
    if not char then return end
    for _, nm in ipairs({ "CU_ESP_HL", "CU_ESP_BOX", "CU_ESP_NAME" }) do
        local d = char:FindFirstChild(nm)
        if d then pcall(function() d:Destroy() end) end
    end
end

local function espWipeAll()
    for _, pl in ipairs(Players:GetPlayers()) do
        espWipe(pl.Character)
    end
end

local function espWipeBox(char)
    if not char then return end
    local box = char:FindFirstChild("CU_ESP_BOX")
    if box then pcall(function() box:Destroy() end) end
end

local function espWipeName(char)
    if not char then return end
    local bb = char:FindFirstChild("CU_ESP_NAME")
    if bb then pcall(function() bb:Destroy() end) end
end

local function espAdorn(pl)
    local char = pl.Character
    if not char or not char:FindFirstChildOfClass("Humanoid") then return end
    local col = espGetColor()
    local fillT = math.clamp(1 - CFG.espBright / 100, 0.05, 0.95)

    -- чамс (Overdrive: Highlight, AlwaysOnTop)
    local hl = char:FindFirstChild("CU_ESP_HL")
    if not hl then
        hl = Instance.new("Highlight")
        hl.Name = "CU_ESP_HL"
        hl.Adornee = char
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Parent = char
    end
    hl.FillColor = col
    hl.OutlineColor = col
    hl.FillTransparency = fillT
    hl.OutlineTransparency = 0.25

    -- бокс (Шитаро: BoxHandleAdornment)
    local hrp = getHRP(char)
    if CFG.espBox and hrp then
        local box = char:FindFirstChild("CU_ESP_BOX")
        if not box then
            box = Instance.new("BoxHandleAdornment")
            box.Name = "CU_ESP_BOX"
            box.AlwaysOnTop = true
            box.ZIndex = 10
            box.Adornee = hrp
            box.Parent = char
        end
        local ok, ext = pcall(function() return char:GetExtentsSize() end)
        box.Size = (ok and ext or Vector3.new(4, 6, 2)) + Vector3.new(1, 1, 1)
        box.Transparency = 0.7
        box.Color3 = col
        box.Visible = true
    else
        espWipeBox(char)
    end

    -- ник + дистанция (BillboardGui, шрифт Overdrive Jura)
    local head = char:FindFirstChild("Head") or hrp
    if CFG.espName and head then
        local bb = char:FindFirstChild("CU_ESP_NAME")
        if not bb then
            bb = Instance.new("BillboardGui")
            bb.Name = "CU_ESP_NAME"
            bb.Size = UDim2.new(0, 220, 0, 30)
            bb.StudsOffset = Vector3.new(0, 2.4, 0)
            bb.AlwaysOnTop = true
            bb.Adornee = head
            bb.Parent = char
            local tl = Instance.new("TextLabel")
            tl.Name = "TxT"
            tl.Size = UDim2.fromScale(1, 1)
            tl.BackgroundTransparency = 1
            tl.Font = Enum.Font.Jura
            tl.TextScaled = true
            tl.TextStrokeTransparency = 0.4
            tl.Parent = bb
        end
        local tl2 = bb:FindFirstChild("TxT")
        if tl2 then
            tl2.TextColor3 = col
            local myHrp = getHRP(getChar(LocalPlayer))
            local dist = ""
            if hrp and myHrp then
                dist = " | " .. math.floor((hrp.Position - myHrp.Position).Magnitude + 0.5) .. "m"
            end
            tl2.Text = pl.Name .. dist
        end
        bb.Adornee = head
    else
        espWipeName(char)
    end
end

local espWas = false
task.spawn(function()
    while getgenv().CU_RUN and task.wait(0.3) do
        pcall(function()
            if CFG.esp then
                espWas = true
                for _, pl in ipairs(Players:GetPlayers()) do
                    if pl ~= LocalPlayer then
                        espAdorn(pl)
                    end
                end
            elseif espWas then
                espWas = false
                espWipeAll()
            end
        end)
    end
end)

-- ═══ SPECTATE (Vertex-стиль: выбрал игрока — камера следует за ним) ═══
local specWas = false
task.spawn(function()
    while getgenv().CU_RUN and task.wait(0.25) do
        pcall(function()
            local cam = workspace.CurrentCamera
            if not cam then return end
            if CFG.spec and CFG.specName ~= "" then
                local t = Players:FindFirstChild(tostring(CFG.specName))
                local hum = t and t.Character and t.Character:FindFirstChildOfClass("Humanoid")
                if hum then
                    if cam.CameraSubject ~= hum then cam.CameraSubject = hum end
                    specWas = true
                end
            else
                if specWas then
                    local hum = getHum(getChar(LocalPlayer))
                    if hum and cam.CameraSubject ~= hum then cam.CameraSubject = hum end
                    specWas = false
                end
            end
        end)
    end
end)

-- ═══ INVISIBILITY (ПУЛЬС) — порт out.lua 30011-30318 ═══
-- Пока ты стоишь на земле: клиент телепортирует персонажа на -200000
-- studs вниз (сервер/игроки видят пустоту), а локально RenderStep сразу
-- возвращает тебя на место — ты остаёшься где стоял и видишь себя
-- полупрозрачным (LocalTransparencyModifier 0.5). Первое движение
-- прекращает телепорт — персонаж возвращается сам.
-- FallenPartsDestroyHeight глушится на время инвиза (как у Пульса 0/0).
local invParts = {}
local invReal, invSent = nil, nil
local invK, invRestoreFlag = false, false
local invFPDH = nil
local invJitterConn, invJitUntil, invJitFlip = nil, 0, false

local function invCollect()
    invParts = {}
    local char = getChar(LocalPlayer)
    if not char then return end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") and d.Transparency == 0 then
            local near = (d.Name == "Head") or (d.Parent and d.Parent:IsA("Accessory")) or false
            invParts[#invParts + 1] = { p = d, near = near }
        end
    end
end

local function invTransp(v)
    pcall(function()
        for _, it in ipairs(invParts) do
            if it.p and it.p.Parent then
                it.p.LocalTransparencyModifier = v and 0.5 or 0
            end
        end
    end)
end

-- стабилизатор после вкл/выкл (Пульс q(): ±0.03 по Stepped, только стоя)
local function invJitterStart(sec)
    invJitUntil = math.max(invJitUntil, os.clock() + (sec or 0.5))
    if invJitterConn then return end
    invJitterConn = RunService.Stepped:Connect(function()
        local hum = getHum(getChar(LocalPlayer))
        local hrp = getHRP(getChar(LocalPlayer))
        if os.clock() > invJitUntil or not (hum and hrp and hrp.Parent) or hum.Health <= 0 then
            if invJitterConn then
                pcall(function() invJitterConn:Disconnect() end)
                invJitterConn = nil
            end
            return
        end
        if hum.MoveDirection.Magnitude > 0.01 then return end
        invJitFlip = not invJitFlip
        pcall(function()
            hrp.CFrame = hrp.CFrame
                * CFrame.new(0, invJitFlip and 0.03 or -0.03, 0)
                * CFrame.Angles(0, invJitFlip and 0.01 or -0.01, 0)
        end)
    end)
end

local invRay, invRayChar = nil, nil
local function invGrounded(hrp)
    if not invRay then
        invRay = RaycastParams.new()
        invRay.FilterType = Enum.RaycastFilterType.Exclude
    end
    local char = getChar(LocalPlayer)
    if invRayChar ~= char then
        invRayChar = char
        invRay.FilterDescendantsInstances = { char }
    end
    return workspace:Raycast(hrp.Position, Vector3.new(0, -5, 0), invRay) ~= nil
end

local function invFirstPerson()
    local cam = workspace.CurrentCamera
    if not cam then return false, nil end
    local pos = cam.CFrame.Position
    if LocalPlayer.CameraMode == Enum.CameraMode.LockFirstPerson then
        return true, pos
    end
    local char = getChar(LocalPlayer)
    local head = char and char:FindFirstChild("Head")
    if head and (head.Position - pos).Magnitude < 1.5 then
        return true, pos
    end
    return false, pos
end

-- проверка «первого лица» нужна Ghost-бинду
RunService:BindToRenderStep("CUInvisGhost", Enum.RenderPriority.Camera.Value + 1, function()
    if not CFG.inv then return end
    local fp, pos = invFirstPerson()
    pcall(function()
        for _, it in ipairs(invParts) do
            local part = it.p
            if part and part.Parent then
                local t = 0.5
                if fp then
                    if it.near then
                        t = 1
                    else
                        local d = pos and (part.Position - pos).Magnitude or 99
                        if d < 1.2 then
                            t = 1
                        elseif d < 2.4 then
                            t = math.max(0.5, 1 - (d - 1.2) / 1.2)
                        end
                    end
                end
                part.LocalTransparencyModifier = t
            end
        end
    end)
end)

RunService:BindToRenderStep("CUInvisRestore", Enum.RenderPriority.Camera.Value - 1, function()
    if invRestoreFlag and invReal then
        local hrp = getHRP(getChar(LocalPlayer))
        if hrp and hrp.Parent then
            if not invSent or (hrp.Position - invSent).Magnitude < 2 then
                pcall(function() hrp.CFrame = invReal end)
            end
        end
        invRestoreFlag = false
    end
end)

RunService.Heartbeat:Connect(function()
    pcall(function()
        -- FallenPartsDestroyHeight: глушим на время инвиза (0/0 как у Пульса)
        if CFG.inv then
            if invFPDH == nil then
                local cur = workspace.FallenPartsDestroyHeight
                if cur == cur then -- NaN != NaN: не сохраняем 0/0 от флинга
                    invFPDH = cur
                end
                workspace.FallenPartsDestroyHeight = 0 / 0
            end
        elseif invFPDH ~= nil then
            workspace.FallenPartsDestroyHeight = invFPDH
            invFPDH = nil
        end

        if not CFG.inv or CFG.flinging then
            invSent, invRestoreFlag = nil, false
            return
        end
        local char = getChar(LocalPlayer)
        local hum = getHum(char)
        local hrp = getHRP(char)
        if not (hum and hrp and hrp.Parent) or hum.Health <= 0 then return end
        local st = hum:GetState()
        if st == Enum.HumanoidStateType.Climbing
            or st == Enum.HumanoidStateType.Swimming
            or st == Enum.HumanoidStateType.Seated
            or st == Enum.HumanoidStateType.Dead then
            return
        end
        local moving = hum.MoveDirection.Magnitude > 0.01
        local grounded = invGrounded(hrp)
        invReal = hrp.CFrame
        if grounded and not moving then
            invK = not invK -- чередуем −200000 / −199999.5 (анти-хеш Пульса)
            local down = invK and -199999.5 or -200000
            pcall(function() hrp.CFrame = hrp.CFrame * CFrame.new(0, down, 0) end)
            invSent = hrp.Position
            invRestoreFlag = true
        end
    end)
end)

local function invisOff()
    CFG.inv = false
    invTransp(false)
    pcall(function()
        local hrp = getHRP(getChar(LocalPlayer))
        if hrp and hrp.Parent then
            local real = invReal or hrp.CFrame
            pcall(function() hrp.CFrame = real end)
            pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
            pcall(function() hrp.AssemblyAngularVelocity = Vector3.zero end)
        end
    end)
    invJitterStart(0.5)
    if invFPDH ~= nil then
        pcall(function() workspace.FallenPartsDestroyHeight = invFPDH end)
        invFPDH = nil
    end
    invReal, invSent = nil, nil
end

-- ═══ FLING TOOL (ШИТАРО) — таргетинг из shitaro-new.lua 43992-44064 ═══
-- Tool «fling» в рюкзаке: клик = флинг игрока под мышью; если под
-- мышью никого нет — ближайший к курсору в 110 px (как в Шитаро).
local flingToolInst = nil

local function removeFlingTool()
    if flingToolInst then
        pcall(function() flingToolInst:Destroy() end)
        flingToolInst = nil
    end
    pcall(function()
        local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
        if bp then
            local t = bp:FindFirstChild("fling")
            if t then t:Destroy() end
        end
        local c = getChar(LocalPlayer)
        if c then
            local t = c:FindFirstChild("fling")
            if t then t:Destroy() end
        end
    end)
end

local function shitaroTarget()
    local mouse = LocalPlayer:GetMouse()
    -- 1) игрок под курсором (walk-up по родителям, как в Шитаро)
    local t = mouse.Target
    if t then
        local o = t
        while o and o ~= workspace do
            local pl = Players:GetPlayerFromCharacter(o)
            if pl and pl ~= LocalPlayer then return pl end
            o = o.Parent
        end
    end
    -- 2) ближайший к курсору в 110 px (порт расчёта Шитаро)
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local mpos = Vector2.new(mouse.X, mouse.Y)
    local best, bd = nil, 110
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LocalPlayer and pl.Character then
            local part = pl.Character:FindFirstChild("HumanoidRootPart")
                or pl.Character:FindFirstChild("Head")
            if part then
                local sp, on = cam:WorldToViewportPoint(part.Position)
                if on then
                    local d = (Vector2.new(sp.X, sp.Y) - mpos).Magnitude
                    if d < bd then
                        bd, best = d, pl
                    end
                end
            end
        end
    end
    return best
end

local function makeFlingTool()
    removeFlingTool()
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if not bp then return end
    local tool = Instance.new("Tool")
    tool.Name = "fling"
    tool.RequiresHandle = false
    tool.CanBeDropped = false
    tool.Activated:Connect(function()
        local pl = shitaroTarget()
        if pl then
            doFling(pl)
        else
            Notify("Fling", L("Нет игрока под курсором", "No player under cursor"), nil, 2)
        end
    end)
    tool.Parent = bp
    flingToolInst = tool
end

-- ═══ DUAL WEAPON v3 (Overdrive; УНИВЕРСАЛЬНО: любой Tool в руках) ═══
-- Клонируем RightGrip (его создаёт движок при экипировке) в левую руку:
-- Part0 = LeftHand, Part1 = клон Handle → второе оружие в правильной позе.
-- Анимация 2464917949 держит левую руку поднятой.
local dualHandle, dualGrip, dualTrack = nil, nil, nil

local dualAnim = Instance.new("Animation")
dualAnim.AnimationId = "rbxassetid://2464917949" -- Overdrive: поднятая левая рука

local function removeDual()
    if dualGrip then pcall(function() dualGrip:Destroy() end) end
    if dualHandle then pcall(function() dualHandle:Destroy() end) end
    dualGrip, dualHandle = nil, nil
    if dualTrack then
        pcall(function() dualTrack:Stop(0.1) end)
        dualTrack = nil
    end
end

local function dualPlayTrack()
    if dualTrack then
        local playing = true
        pcall(function() playing = dualTrack.IsPlaying end)
        if not playing then
            pcall(function() dualTrack:Play(0.15) end)
        end
        return
    end
    local hum = getHum(getChar(LocalPlayer))
    if not hum then return end
    local animator = hum:FindFirstChildOfClass("Animator") or hum
    local ok, tr = pcall(function() return animator:LoadAnimation(dualAnim) end)
    if not ok or not tr then
        Notify("Dual", L("Анимация руки не загрузилась (клип недоступен)", "Arm animation failed to load (clip unavailable)"), nil, 3)
        return
    end
    pcall(function() tr.Priority = Enum.AnimationPriority.Action end)
    pcall(function() tr.Looped = true end)
    dualTrack = tr
    pcall(function() tr:Play(0.15) end)
end

-- УНИВЕРСАЛЬНО: первый Tool, который прямо сейчас в руках (работает на
-- любом плейсе — MM2, аим-тренеры и т.д.), а не только Knife/Gun
local function dualGetTool(char)
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") then return t end
    end
    return nil
end

local function addDual()
    removeDual()
    local char = getChar(LocalPlayer)
    if not char then return end

    local tool = dualGetTool(char)
    if not tool then return end

    local handle = tool:FindFirstChild("Handle")
    if not handle then return end

    local rightHand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
    local leftHand = char:FindFirstChild("LeftHand") or char:FindFirstChild("Left Arm")
    if not (rightHand and leftHand) then return end

    -- RightGrip появляется чуть позже экипировки — цикл повторит попытку
    local rightGrip = rightHand:FindFirstChild("RightGrip")
    if not rightGrip or not (rightGrip:IsA("Weld") or rightGrip:IsA("Motor6D")) then return end

    local handleClone = handle:Clone()
    handleClone.Name = "Handle1"
    handleClone.CanCollide = false
    handleClone.Massless = true
    for _, d in ipairs(handleClone:GetChildren()) do
        if d:IsA("TouchTransmitter") or d:IsA("Script") or d:IsA("LocalScript") then
            d:Destroy()
        end
    end
    handleClone.Parent = tool

    local gripClone = rightGrip:Clone()
    gripClone.Name = "LeftGrip"
    gripClone.Part0 = leftHand
    gripClone.Part1 = handleClone
    gripClone.Parent = leftHand

    dualHandle, dualGrip = handleClone, gripClone
    dualPlayTrack()
end

task.spawn(function()
    while getgenv().CU_RUN and task.wait(0.1) do
        if CFG.dualOn then
            local char = getChar(LocalPlayer)
            local tool = char and dualGetTool(char)
            if tool then
                local alive = dualHandle and dualHandle.Parent and dualGrip and dualGrip.Parent
                if not alive then
                    pcall(addDual)
                elseif dualTrack then
                    local playing = true
                    pcall(function() playing = dualTrack.IsPlaying end)
                    if not playing then
                        pcall(function() dualTrack:Play(0.15) end)
                    end
                end
            else
                if dualHandle or dualGrip or dualTrack then
                    removeDual()
                end
            end
        else
            if dualHandle or dualGrip or dualTrack then
                removeDual()
            end
        end
    end
end)

LocalPlayer.CharacterAdded:Connect(function()
    dualHandle, dualGrip, dualTrack = nil, nil, nil
    -- инвиз: пересобираем список видимых частей нового персонажа
    invParts = {}
    invReal, invSent = nil, nil
    task.spawn(function()
        task.wait(0.6)
        invCollect()
    end)
    -- fling tool: пересоздаём, если включён
    if CFG.flTool then
        task.spawn(function()
            task.wait(0.5)
            pcall(makeFlingTool)
        end)
    end
end)

-- ═══ CUSTOM CURSOR v2 (шаблоны Overdrive) ═══
-- Телефон/планшет: картинка ставится на ПРИЦЕЛ ИГРЫ (PlayerGui.GameTopbar.
-- Crosshair — механика Overdrive; если прицела нет — наш в центре экрана).
-- ПК/ноут: наш прицел за мышью.
local CU_TEMPLATES = {
    ["Classic"] = "rbxassetid://18132700169",
    ["Red Triangle Dot"] = "rbxassetid://18131839526",
    ["Heart"] = "rbxassetid://18131801840",
    ["Glowing Heart"] = "rbxassetid://18132672452",
    ["Pixel Heart"] = "rbxassetid://18132681170",
    ["Kitten"] = "rbxassetid://5998624778",
    ["Cyan Dynamic"] = "rbxassetid://18131864164",
    ["Circle Dot"] = "rbxassetid://18131860988",
    ["Pink Dynamic"] = "rbxassetid://358650766",
    ["Glowing Dot"] = "rbxassetid://10891594349",
    ["Heart V2"] = "rbxassetid://18131809504",
    ["Star"] = "rbxassetid://18131815592",
    ["Glowing Crucifix"] = "rbxassetid://18131910001",
    ["Purple Dot"] = "rbxassetid://118359280121214",
}
local ccRot, ccPingpong = 0, 1

local function ccResolveImage()
    if CFG.ccTemplate == "Custom (ID)" then
        local s = tostring(CFG.ccCustomId or ""):gsub("%s+", "")
        if s == "" then return nil end
        if not s:find("rbxassetid") then s = "rbxassetid://" .. s end
        return s
    end
    return CU_TEMPLATES[CFG.ccTemplate]
end

local ccCHCache, ccCHOrig = nil, nil
local function ccGetCrosshair()
    if ccCHCache and ccCHCache.Parent then return ccCHCache end
    local ok, ch = pcall(function()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local top = pg and pg:FindFirstChild("GameTopbar")
        return top and top:FindFirstChild("Crosshair", true)
    end)
    if ok and ch then
        ccCHCache = ch
        ccCHOrig = { image = ch.Image, size = ch.Size, rot = ch.Rotation }
    end
    return (ok and ch) or nil
end
local function ccRestoreCrosshair()
    if ccCHCache and ccCHCache.Parent and ccCHOrig then
        pcall(function()
            ccCHCache.Image = ccCHOrig.image
            ccCHCache.Size = ccCHOrig.size
            ccCHCache.Rotation = ccCHOrig.rot
        end)
    end
    ccCHCache, ccCHOrig = nil, nil
end

local ccGui = Instance.new("ScreenGui")
ccGui.Name = "CU_Cursor"
ccGui.Parent = gethui and gethui() or CoreGui
ccGui.ResetOnSpawn = false
ccGui.IgnoreGuiInset = true
ccGui.DisplayOrder = 9999
ccGui.Enabled = false

local ccHolder = Instance.new("Frame")
ccHolder.BackgroundTransparency = 1
ccHolder.AnchorPoint = Vector2.new(0.5, 0.5)
ccHolder.Size = UDim2.fromOffset(CFG.ccSize, CFG.ccSize)
ccHolder.Parent = ccGui

local function ccLine(pos)
    local f = Instance.new("Frame")
    f.BackgroundColor3 = Color3.fromRGB(0, 255, 120)
    f.BorderSizePixel = 0
    f.Parent = ccHolder
    if pos == "t" then
        f.Size = UDim2.new(0, 2, 0.4, 0) f.Position = UDim2.new(0.5, -1, 0, 0)
    elseif pos == "b" then
        f.Size = UDim2.new(0, 2, 0.4, 0) f.Position = UDim2.new(0.5, -1, 0.6, 0)
    elseif pos == "l" then
        f.Size = UDim2.new(0.4, 0, 0, 2) f.Position = UDim2.new(0, 0, 0.5, -1)
    else
        f.Size = UDim2.new(0.4, 0, 0, 2) f.Position = UDim2.new(0.6, 0, 0.5, -1)
    end
end
ccLine("t") ccLine("b") ccLine("l") ccLine("r")

local ccDot = Instance.new("Frame")
ccDot.BackgroundColor3 = Color3.new(1, 1, 1)
ccDot.BorderSizePixel = 0
ccDot.Size = UDim2.fromOffset(3, 3)
ccDot.Position = UDim2.new(0.5, -1.5, 0.5, -1.5)
ccDot.Parent = ccHolder

local ccImage = nil
local function ccApplyImage(id)
    id = tostring(id or ""):gsub("%s+", "")
    if id == "" then
        if ccImage then ccImage.Visible = false end
        for _, ch in ipairs(ccHolder:GetChildren()) do
            if ch:IsA("Frame") then ch.Visible = true end
        end
        return
    end
    if not id:find("rbxassetid") then id = "rbxassetid://" .. id end
    if not ccImage then
        ccImage = Instance.new("ImageLabel")
        ccImage.BackgroundTransparency = 1
        ccImage.Size = UDim2.fromScale(1, 1)
        ccImage.Parent = ccHolder
    end
    ccImage.Image = id
    ccImage.Visible = true
    for _, ch in ipairs(ccHolder:GetChildren()) do
        if ch:IsA("Frame") then ch.Visible = false end
    end
end

local function ccCurrentDevice()
    local dev = CFG.ccDevice
    if dev == "Auto" then
        dev = UserInputService.TouchEnabled and "Phone" or "PC"
    end
    return dev
end

RunService.RenderStepped:Connect(function(dt)
    if not CFG.ccOn then return end
    local dev = ccCurrentDevice()

    if CFG.ccMode == "Right" then
        ccRot = (ccRot + CFG.ccSpeed * dt) % 360
    elseif CFG.ccMode == "Left" then
        ccRot = (ccRot - CFG.ccSpeed * dt) % 360
    else
        ccRot = ccRot + CFG.ccSpeed * dt * ccPingpong
        if ccRot >= 90 then ccRot = 90 ccPingpong = -1 end
        if ccRot <= -90 then ccRot = -90 ccPingpong = 1 end
    end

    if dev == "Phone" then
        -- картинка на прицел игры (Overdrive), если прицел есть
        local img = ccResolveImage()
        if img then
            local ch = ccGetCrosshair()
            if ch then
                ccGui.Enabled = false
                pcall(function()
                    ch.Image = img
                    ch.Size = UDim2.fromOffset(CFG.ccSize, CFG.ccSize)
                    ch.Rotation = ccRot
                end)
                return
            end
        end
        -- прицела игры нет — наш прицел в центре
        ccRestoreCrosshair()
        ccGui.Enabled = true
        local vp = workspace.CurrentCamera.ViewportSize
        ccHolder.Position = UDim2.fromOffset(vp.X / 2, vp.Y / 2)
        ccHolder.Rotation = ccRot
        return
    end

    -- ПК: наш прицел за мышью
    ccRestoreCrosshair()
    ccGui.Enabled = true
    local m = UserInputService:GetMouseLocation()
    ccHolder.Position = UDim2.fromOffset(m.X, m.Y)
    ccHolder.Rotation = ccRot
end)

-- ═══ WIND UI LOADER (как в Demonology / Crows Lite — 4 зеркала) ═══
local WINDUI_SOURCES = {
    "https://raw.githubusercontent.com/KevinScripts2024/Gkfkfkdlwsk/refs/heads/main/wind%20(1).txt",
    "https://cdn.jsdelivr.net/gh/KevinScripts2024/Gkfkfkdlwsk@main/wind%20(1).txt",
    "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
    "https://cdn.jsdelivr.net/gh/Footagesus/WindUI@main/dist/main.lua",
}
local WindUI = nil
for attempt = 1, 3 do
    for _, url in ipairs(WINDUI_SOURCES) do
        if WindUI then break end
        local ok, src = pcall(function()
            return game:HttpGet(url)
        end)
        if ok and type(src) == "string" and #src > 1000 then
            local chunk = loadstring(src)
            if chunk then
                local ok2, res = pcall(chunk)
                if ok2 and type(res) == "table" and type(res.CreateWindow) == "function" then
                    WindUI = res
                    print("[CU] Wind UI OK, попытка " .. attempt .. ": " .. url)
                    break
                end
            end
        end
    end
    if WindUI then break end
    warn("[CU] GUI попытка " .. attempt .. " не удалась, повтор...")
    task.wait(2)
end

local Window = nil

if not WindUI then
    warn("[CU] Меню недоступно (Wind UI не загрузился) — фичи работают без UI")
    Notify("Crows Hub", "Wind UI не загрузился — фичи работают, меню недоступно", nil, 6)
    print("[CU] DONE (без UI)")
    return
end

-- ═══ BUILD UI (пересобирается при смене языка) ═══
local buildUI, rebuildUI -- forward declarations (нужны друг другу)

buildUI = function()
    -- ═══ ОКНО ═══
    local okWin = pcall(function()
        Window = WindUI:CreateWindow({
            Title = "Crows Hub",
            Author = "Universal v9.0 | " .. (CFG.lang == "en" and "EN" or "RU"),
            Icon = "sparkles",
            Folder = "CrowsUniversal",
            Size = UDim2.fromOffset(560, 380),
            ToggleKey = Enum.KeyCode.RightShift,
            SideBarWidth = 155,
        })
    end)
    if not okWin or not Window then
        warn("[CU] CreateWindow с иконкой упал — пробую без иконки")
        pcall(function()
            Window = WindUI:CreateWindow({
                Title = "Crows Hub",
                Author = "Universal v9.0",
                Folder = "CrowsUniversal",
                Size = UDim2.fromOffset(560, 380),
                ToggleKey = Enum.KeyCode.RightShift,
                SideBarWidth = 155,
            })
        end)
    end
    if not Window then
        warn("[CU] Окно не создалось")
        return
    end
    getgenv().CU_Window = Window

    -- прямоугольная кнопка открытия «CROWS HUB» (как в Demonology)
    -- НАЗВАНИЕ КНОПКИ НЕ ПЕРЕВОДИТСЯ (требование)
    pcall(function()
        Window:EditOpenButton({
            Title = "CROWS HUB",
            Enabled = true,
            Draggable = true,
            OnlyMobile = false,
            CornerRadius = UDim.new(0, 8),
            StrokeThickness = 2,
        })
    end)
    pcall(function() Window:SetToggleKey(Enum.KeyCode.RightShift) end)

    -- шрифт всего меню = шрифт Overdrive (Jura) через WindUI:SetFont
    pcall(function()
        if WindUI.SetFont then
            WindUI:SetFont("rbxasset://fonts/families/Jura.json")
        end
    end)

    -- ═══ ХЕЛПЕРЫ UI (Value + Default — совместимость обеих версий WindUI) ═══
    local function sect(tab, t)
        pcall(function() tab:Section({ Title = t }) end)
    end
    local function para(tab, o)
        pcall(function() tab:Paragraph({ Title = o.Title, Content = o.Content or "" }) end)
    end
    local function btn(tab, o)
        pcall(function()
            tab:Button({
                Title = o.Title,
                Desc = o.Desc,
                Callback = function() if o.Callback then pcall(o.Callback) end end,
            })
        end)
    end
    local function tog(tab, o)
        local ref = nil
        pcall(function()
            ref = tab:Toggle({
                Title = o.Title,
                Desc = o.Desc,
                Value = o.Value == true,
                Default = o.Value == true,
                Callback = function(v) if o.Callback then pcall(o.Callback, v) end end,
            })
        end)
        return ref or {}
    end
    local function sld(tab, o) -- слайдер: {Title, Desc, Min, Max, Def, Step, Callback}
        pcall(function()
            tab:Slider({
                Title = o.Title,
                Desc = o.Desc,
                Step = o.Step or 1,
                Value = { Min = o.Min, Max = o.Max, Default = o.Def },
                Min = o.Min, Max = o.Max, Default = o.Def,
                Callback = function(v) if o.Callback then pcall(o.Callback, v) end end,
            })
        end)
    end
    local function addNum(tab, title, desc, min, max, def, setter)
        sld(tab, { Title = title, Desc = desc, Min = min, Max = max, Def = def, Step = 1, Callback = setter })
        pcall(function()
            tab:Input({
                Title = title .. L(" (вписать)", " (type in)"),
                Placeholder = L("число ", "number ") .. min .. "-" .. max,
                Callback = function(txt)
                    local digits = tostring(txt or ""):gsub("[^%d]", "")
                    local n = tonumber(digits)
                    if n then
                        n = math.clamp(n, min, max)
                        setter(n)
                        Notify("Crows Hub", title .. ": " .. n, nil, 2)
                    end
                end,
            })
        end)
    end
    local function drop(tab, o)
        local ref = nil
        pcall(function()
            ref = tab:Dropdown({
                Title = o.Title,
                Desc = o.Desc,
                Values = o.Values,
                Value = o.Value or o.Values[1],
                Default = o.Value or o.Values[1],
                Callback = function(v) if o.Callback then pcall(o.Callback, v) end end,
            })
        end)
        return ref or {}
    end

    -- ═══ СПИСОК ИГРОКОВ (для флинга и spectate) ═══
    local function playerNames()
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then list[#list + 1] = p.Name end
        end
        if #list == 0 then list[1] = L("(нет игроков)", "(no players)") end
        return list
    end

    local flingDropdownRef, specDropdownRef = nil, nil

    -- ═══ ВКЛАДКА ИГРОК ═══
    local TabMain = Window:Tab({ Title = L("Игрок", "Player"), Icon = "user-round", Desc = L("Скорость, прыжок, noclip, FOV, инвиз, спид глитч", "Speed, jump, noclip, FOV, invis, speed glitch") })
    sect(TabMain, L("Движение", "Movement"))
    tog(TabMain, {
        Title = "Toggle Speed",
        Desc = L("Своя скорость ходьбы", "Custom walk speed"),
        Value = CFG.ws,
        Callback = function(v) CFG.ws = v end,
    })
    addNum(TabMain, "Speed Value", L("Студов/сек", "Studs/sec"), 16, 100, 16, function(n) CFG.WS = n end)
    tog(TabMain, {
        Title = "Toggle Jump",
        Desc = L("Своя сила прыжка", "Custom jump power"),
        Value = CFG.jp,
        Callback = function(v) CFG.jp = v end,
    })
    addNum(TabMain, "Jump Value", L("Сила прыжка", "Jump power"), 20, 300, 50, function(n) CFG.JP = n end)
    tog(TabMain, {
        Title = "Inf Jump",
        Desc = L("Бесконечный прыжок", "Infinite jump"),
        Value = CFG.inf,
        Callback = function(v) CFG.inf = v end,
    })
    tog(TabMain, {
        Title = L("Noclip (Сквозь стены)", "Noclip (Through walls)"),
        Desc = L("Проходишь через любые стены", "Walk through any walls"),
        Value = CFG.nc,
        Callback = function(v) CFG.nc = v end,
    })

    sect(TabMain, L("Speed Glitch (Пульс)", "Speed Glitch (Pulse)"))
    tog(TabMain, {
        Title = L("Speed Glitch (Пульс)", "Speed Glitch (Pulse)"),
        Desc = L("Разгон в воздухе: пока летишь и двигаешься, скорость нарастает до максимума (порт Пульс Хаба)", "Air acceleration: while airborne and moving, speed ramps up to the max (Pulse Hub port)"),
        Value = CFG.sgP,
        Callback = function(v) CFG.sgP = v end,
    })
    sld(TabMain, {
        Title = L("Glitch Speed (макс. скорость)", "Glitch Speed (max)"),
        Desc = L("Потолок разгона", "Acceleration ceiling"),
        Min = 30, Max = 300, Def = CFG.sgPMax, Step = 1,
        Callback = function(v) CFG.sgPMax = v end,
    })
    sld(TabMain, {
        Title = L("Glitch Acceleration (разгон)", "Glitch Acceleration"),
        Desc = L("Скорость разгона в воздухе (в секунду)", "Air acceleration rate (per second)"),
        Min = 10, Max = 300, Def = CFG.sgPAccel, Step = 1,
        Callback = function(v) CFG.sgPAccel = v end,
    })

    sect(TabMain, L("Speed Glitch (Овердрайв)", "Speed Glitch (Overdrive)"))
    tog(TabMain, {
        Title = L("Speed Glitch (Овердрайв)", "Speed Glitch (Overdrive)"),
        Desc = L("Один рывок вперёд при каждом прыжке (порт Overdrive)", "One forward impulse on every jump (Overdrive port)"),
        Value = CFG.sgO,
        Callback = function(v) CFG.sgO = v end,
    })
    sld(TabMain, {
        Title = "Intensity",
        Desc = L("Сила рывка (делится на 2, как в Overdrive)", "Impulse strength (divided by 2, like Overdrive)"),
        Min = 1, Max = 255, Def = CFG.sgOInt, Step = 1,
        Callback = function(v) CFG.sgOInt = v end,
    })
    tog(TabMain, {
        Title = "Only Activate On Sideways",
        Desc = L("Рывок только при движении вбок (как в Overdrive)", "Impulse only when strafing sideways (like Overdrive)"),
        Value = CFG.sgOSide,
        Callback = function(v) CFG.sgOSide = v end,
    })
    para(TabMain, {
        Title = L("Разница режимов", "Mode difference"),
        Content = L("Пульс: скорость нарастает, пока ты в воздухе (разгон accel/сек до Glitch Speed). Овердрайв: одиночный импульс при прыжке (Intensity/2). Можно включить оба сразу.", "Pulse: speed ramps while airborne (accel per second up to Glitch Speed). Overdrive: a single impulse per jump (Intensity/2). Both can be on at once."),
    })

    sect(TabMain, L("Invisibility (Пульс)", "Invisibility (Pulse)"))
    tog(TabMain, {
        Title = L("Invisibility (Инвиз)", "Invisibility"),
        Desc = L("Стоишь на месте → для других ты под картой. Двинулся → вернулся.", "Stand still → others see you under the map. Move → you return."),
        Value = CFG.inv,
        Callback = function(v)
            CFG.inv = v
            if v then
                pcall(invCollect)
                pcall(invJitterStart, 0.5)
                Notify("Invis", L("Инвиз ВКЛ: стой на месте — персонаж уйдёт под карту. Первое движение вернёт тебя.", "Invis ON: stand still — your character goes under the map. First movement returns you."), nil, 5)
            else
                pcall(invisOff)
                Notify("Invis", L("Инвиз ВЫКЛ", "Invis OFF"), nil, 3)
            end
        end,
    })
    para(TabMain, {
        Title = L("Как работает", "How it works"),
        Content = L("Клиент отправляет позицию на −200000 studs вниз, а локально ты остаёшься на месте (видишь себя полупрозрачным). Первое движение возвращает персонажа. Во время флинга инвиз ставится на паузу.", "The client sends your position 200000 studs down while you stay locally in place (you see yourself semi-transparent). First movement returns your character. Pauses during a fling."),
    })

    sect(TabMain, L("Камера и прочее", "Camera and misc"))
    tog(TabMain, {
        Title = L("Держать FOV", "Keep FOV"),
        Desc = L("Постоянно поддерживать значение FOV", "Keep the FOV value constantly"),
        Value = CFG.fovOn,
        Callback = function(v) CFG.fovOn = v end,
    })
    addNum(TabMain, "FOV Value", "30-120", 30, 120, 70, function(n) CFG.FV = n end)
    tog(TabMain, {
        Title = L("Anti-AFK (Анти-кик)", "Anti-AFK (Anti-kick)"),
        Desc = L("Прыжок раз в 60 секунд", "Jump every 60 seconds"),
        Value = CFG.anti,
        Callback = function(v) CFG.anti = v end,
    })

    -- ═══ ВКЛАДКА HVH ═══
    local TabHvH = Window:Tab({ Title = "HvH", Icon = "swords", Desc = L("Юла, магнит, SkidFling, мультифлинг, Fling Tool", "Spin, magnet, SkidFling, multi-fling, Fling Tool") })
    sect(TabHvH, L("Троллинг", "Trolling"))
    tog(TabHvH, {
        Title = L("Fling Kill (Юла)", "Fling Kill (Spinner)"),
        Desc = L("Крутит тебя (PlatformStand + вращение)", "Spins you (PlatformStand + rotation)"),
        Value = CFG.fk,
        Callback = function(v)
            CFG.fk = v
            if not v then
                pcall(function()
                    local hum = getHum(getChar(LocalPlayer))
                    if hum then hum.PlatformStand = false end
                    local hrp = getHRP(getChar(LocalPlayer))
                    if hrp then hrp.RotVelocity = Vector3.zero end
                end)
            end
        end,
    })
    tog(TabHvH, {
        Title = L("Bring Parts (Магнит)", "Bring Parts (Magnet)"),
        Desc = L("Притягивает незакреплённые части в радиусе 50", "Pulls unanchored parts within radius 50"),
        Value = CFG.bp,
        Callback = function(v) CFG.bp = v end,
    })
    tog(TabHvH, {
        Title = L("Head Spin (Крутилка головы)", "Head Spin"),
        Desc = L("Вращает голову", "Rotates the head"),
        Value = CFG.hs,
        Callback = function(v) CFG.hs = v end,
    })
    btn(TabHvH, {
        Title = "💀 Instant Reset",
        Desc = L("Мгновенно убить персонажа", "Kill your character instantly"),
        Callback = function()
            pcall(function()
                local hum = getHum(getChar(LocalPlayer))
                if hum then hum.Health = 0 end
            end)
        end,
    })

    sect(TabHvH, "SkidFling (Vision Hub)")
    local flingTargetName = nil
    flingDropdownRef = drop(TabHvH, {
        Title = L("Игрок", "Player"),
        Desc = L("Кого выбросить с карты", "Who to fling off the map"),
        Values = playerNames(),
        Callback = function(v) flingTargetName = v end,
    })
    btn(TabHvH, {
        Title = L("Флинг выбранного", "Fling the selected"),
        Desc = L("SkidFling: выбрасывает игрока с карты", "SkidFling: throws the player off the map"),
        Callback = function()
            local p = flingTargetName and Players:FindFirstChild(tostring(flingTargetName))
            if p then
                doFling(p)
            else
                Notify("Fling", L("Игрок не найден — обнови список", "Player not found — refresh the list"), nil, 3)
            end
        end,
    })

    -- мультифлинг: список больше 1 игрока
    local flingListPara
    pcall(function()
        flingListPara = TabHvH:Paragraph({
            Title = L("Список мультифлинга", "Multi-fling list"),
            Content = L("(пусто)", "(empty)"),
        })
    end)
    local function updFlingList()
        local txt
        if #flingList == 0 then
            txt = L("(пусто)", "(empty)")
        else
            txt = table.concat(flingList, ", ")
        end
        pcall(function()
            if flingListPara then
                if flingListPara.SetDesc then flingListPara:SetDesc(txt) end
                if flingListPara.SetContent then flingListPara:SetContent(txt) end
                if flingListPara.Set then flingListPara:Set(txt) end
            end
        end)
    end
    btn(TabHvH, {
        Title = L("➕ Добавить в список", "➕ Add to list"),
        Desc = L("Добавить выбранного игрока в список мультифлинга", "Add the selected player to the multi-fling list"),
        Callback = function()
            if not flingTargetName or flingTargetName == L("(нет игроков)", "(no players)") then
                Notify("Fling", L("Сначала выбери игрока в списке выше", "Select a player in the list above first"), nil, 3)
                return
            end
            for _, nm in ipairs(flingList) do
                if nm == flingTargetName then
                    Notify("Fling", L("Уже в списке", "Already in the list"), nil, 2)
                    return
                end
            end
            table.insert(flingList, tostring(flingTargetName))
            updFlingList()
            Notify("Fling", L("В списке: ", "In list: ") .. #flingList, nil, 2)
        end,
    })
    btn(TabHvH, {
        Title = L("⚡ Флинг всех из списка", "⚡ Fling everyone in the list"),
        Desc = L("По очереди, с паузами — можно больше 1 игрока", "One by one, with pauses — more than 1 player is fine"),
        Callback = function()
            if #flingList == 0 then
                Notify("Fling", L("Список пуст", "The list is empty"), nil, 2)
                return
            end
            for _, nm in ipairs(flingList) do
                table.insert(flingQueue, nm)
            end
            Notify("Fling", L("В очереди: ", "Queued: ") .. #flingQueue, nil, 3)
        end,
    })
    btn(TabHvH, {
        Title = L("🧹 Очистить список", "🧹 Clear the list"),
        Desc = L("Убрать всех из списка мультифлинга", "Remove everyone from the multi-fling list"),
        Callback = function()
            for i = #flingList, 1, -1 do table.remove(flingList, i) end
            updFlingList()
            Notify("Fling", L("Список очищен", "List cleared"), nil, 2)
        end,
    })
    btn(TabHvH, {
        Title = L("💀 Флинг ВСЕХ игроков", "💀 Fling ALL players"),
        Desc = L("Очередь из всех игроков в сервере", "Queue of every player in the server"),
        Callback = function()
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl ~= LocalPlayer then
                    table.insert(flingQueue, pl.Name)
                end
            end
            Notify("Fling", L("В очереди: ", "Queued: ") .. #flingQueue, nil, 3)
        end,
    })
    btn(TabHvH, {
        Title = L("Обновить список игроков", "Refresh player list"),
        Desc = L("Подтянуть новых игроков в дропдауны (флинг и Spectate)", "Pull new players into the dropdowns (fling and Spectate)"),
        Callback = function()
            local names = playerNames()
            local done = false
            pcall(function()
                if flingDropdownRef and flingDropdownRef.Refresh then
                    flingDropdownRef:Refresh(names)
                    done = true
                end
            end)
            pcall(function()
                if specDropdownRef and specDropdownRef.Refresh then
                    specDropdownRef:Refresh(names)
                end
            end)
            if done then
                Notify("Fling", L("Список обновлён", "List refreshed"), nil, 2)
            else
                Notify("Fling", L("Refresh не поддержался — перезагрузи скрипт", "Refresh not supported — reload the script"), nil, 3)
            end
        end,
    })
    btn(TabHvH, {
        Title = L("Стоп флинг", "Stop fling"),
        Desc = L("Остановить активный флинг и вернуться", "Stop the active fling and return"),
        Callback = stopFling,
    })

    sect(TabHvH, L("Fling Tool (Шитаро)", "Fling Tool (Shitaro)"))
    tog(TabHvH, {
        Title = L("Fling Tool (клик по игроку)", "Fling Tool (click a player)"),
        Desc = L("Выдаёт Tool «fling»: клик по игроку = флинг. Если под мышью никого — ближайший к курсору в 110 px (как в Шитаро).", "Gives the «fling» Tool: click a player = fling. If nobody is under the mouse — the nearest within 110 px (like Shitaro)."),
        Value = CFG.flTool,
        Callback = function(v)
            CFG.flTool = v
            if v then
                pcall(makeFlingTool)
                Notify("Fling Tool", L("Tool «fling» выдан — экипируй и кликай в игрока", "«fling» Tool given — equip it and click a player"), nil, 4)
            else
                pcall(removeFlingTool)
            end
        end,
    })

    sect(TabHvH, L("Anti-Fling v6 (из Crows Lite)", "Anti-Fling v6 (from Crows Lite)"))
    tog(TabHvH, {
        Title = L("Anti-Fling (Защита)", "Anti-Fling (Protection)"),
        Desc = L("Порт из Crows Lite: снос BodyMovers + чужой collide off + сброс скорости. Пауза во время флинга и юлы.", "Crows Lite port: destroys BodyMovers + enemy collide off + velocity reset. Pauses during fling and spinner."),
        Value = CFG.afOn,
        Callback = function(v) CFG.afOn = v end,
    })
    tog(TabHvH, {
        Title = L("Сносить BodyMovers на себе", "Destroy BodyMovers on me"),
        Desc = L("Шаг 1: уничтожает чужие велды/силы на твоём персонаже", "Step 1: destroys foreign welds/forces on your character"),
        Value = CFG.afClearMovers,
        Callback = function(v) CFG.afClearMovers = v end,
    })
    tog(TabHvH, {
        Title = L("Чужим частям CanCollide off", "Enemy parts CanCollide off"),
        Desc = L("Шаг 2: части других игроков не толкают тебя", "Step 2: other players' parts don't push you"),
        Value = CFG.afEnemyCollide,
        Callback = function(v) CFG.afEnemyCollide = v end,
    })
    addNum(TabHvH, L("Порог скорости", "Velocity threshold"), L("Свыше этого = аномально, сброс", "Above this = abnormal, reset"), 100, 2000, 500,
        function(n) CFG.afMaxVel = n end)

    -- ═══ ВКЛАДКА АНТИ-АИМ ═══
    local TabAA = Window:Tab({ Title = L("Анти-аим", "Anti-Aim"), Icon = "shuffle", Desc = L("Spin / Jitter как у Пульса", "Spin / Jitter like Pulse") })
    sect(TabAA, "Anti-Aim")
    tog(TabAA, {
        Title = L("Spin (вращение)", "Spin (rotation)"),
        Desc = L("Плавно крутимся — для других сложно целиться", "We rotate smoothly — hard for others to aim at us"),
        Value = CFG.spin,
        Callback = function(v)
            CFG.spin = v
            if v then CFG.jit = false end -- спин и джиттер вместе не нужны
        end,
    })
    sld(TabAA, {
        Title = L("Скорость Spin (град/сек)", "Spin speed (deg/sec)"),
        Desc = L("Как быстро вращаемся", "How fast we rotate"),
        Min = 5, Max = 360, Def = 22, Step = 1,
        Callback = function(v) CFG.spinSpeed = v end,
    })
    tog(TabAA, {
        Title = L("Jitter (рывки в стороны)", "Jitter (side jerks)"),
        Desc = L("Резкие повороты влево-вправо — как режим Jitter у Пульса", "Sharp left-right turns — like Pulse's Jitter mode"),
        Value = CFG.jit,
        Callback = function(v)
            CFG.jit = v
            if v then CFG.spin = false end
        end,
    })
    sld(TabAA, {
        Title = L("Задержка Jitter (сек)", "Jitter delay (sec)"),
        Desc = L("Как часто дёргаемся", "How often we jerk"),
        Min = 0.02, Max = 0.5, Def = 0.08, Step = 0.01,
        Callback = function(v) CFG.jitDelay = v end,
    })
    addNum(TabAA, L("Угол Jitter", "Jitter angle"), L("Градусы поворота", "Turn degrees"), 45, 360, 180,
        function(n) CFG.jitAngle = n end)

    -- ═══ ВКЛАДКА ВИЗУАЛ ═══
    local TabVis = Window:Tab({ Title = L("Визуал", "Visuals"), Icon = "eye", Desc = L("ESP, Custom Cursor, Spectate", "ESP, Custom Cursor, Spectate") })
    sect(TabVis, "Custom Cursor")
    tog(TabVis, {
        Title = "Custom Cursor",
        Desc = L("Телефон: картинка на прицел игры (как в Overdrive), ПК: прицел за мышью", "Phone: image on the game crosshair (like Overdrive), PC: crosshair follows the mouse"),
        Value = CFG.ccOn,
        Callback = function(v)
            CFG.ccOn = v
            ccGui.Enabled = v
            if not v then
                pcall(ccRestoreCrosshair)
                pcall(function() LocalPlayer:GetMouse().Icon = "" end)
            else
                pcall(function()
                    local hide = CFG.ccDevice == "PC"
                        or (CFG.ccDevice == "Auto" and not UserInputService.TouchEnabled)
                    LocalPlayer:GetMouse().Icon = hide and "rbxasset://textures/blank.png" or ""
                end)
            end
        end,
    })
    drop(TabVis, {
        Title = "Device",
        Desc = L("Phone — картинка на прицел игры, PC — за мышью", "Phone — image on the game crosshair, PC — follows the mouse"),
        Values = { "Auto", "Phone", "PC" },
        Callback = function(v)
            CFG.ccDevice = v
            pcall(ccRestoreCrosshair)
            pcall(function()
                local hide = CFG.ccOn and (v == "PC"
                    or (v == "Auto" and not UserInputService.TouchEnabled))
                LocalPlayer:GetMouse().Icon = hide and "rbxasset://textures/blank.png" or ""
            end)
        end,
    })
    addNum(TabVis, "Size", L("Размер прицела", "Crosshair size"), 20, 120, 40, function(n)
        CFG.ccSize = n
        ccHolder.Size = UDim2.fromOffset(n, n)
    end)
    addNum(TabVis, L("Speed (град/сек)", "Speed (deg/sec)"), L("Скорость вращения", "Rotation speed"), 30, 720, 180, function(n) CFG.ccSpeed = n end)
    drop(TabVis, {
        Title = "Rotation",
        Desc = L("Направление вращения", "Rotation direction"),
        Values = { "Right", "Left", "Reverse" },
        Callback = function(v) CFG.ccMode = v end,
    })
    drop(TabVis, {
        Title = L("Курсор (шаблоны Overdrive)", "Cursor (Overdrive templates)"),
        Desc = L("Phone — прицел игры, PC — наш прицел. Default = ничего", "Phone — game crosshair, PC — our crosshair. Default = none"),
        Values = { "Default", "Classic", "Red Triangle Dot", "Heart", "Glowing Heart",
            "Pixel Heart", "Kitten", "Cyan Dynamic", "Circle Dot", "Pink Dynamic",
            "Glowing Dot", "Heart V2", "Star", "Glowing Crucifix", "Purple Dot", "Custom (ID)" },
        Callback = function(v)
            CFG.ccTemplate = v
            ccApplyImage(ccResolveImage() or "")
        end,
    })
    pcall(function()
        TabVis:Input({
            Title = L("Image ID (пусто = Default)", "Image ID (empty = Default)"),
            Placeholder = L("например 123456789", "e.g. 123456789"),
            Callback = function(v)
                local s = tostring(v or ""):gsub("%s+", "")
                if s == "" then
                    CFG.ccCustomId = ""
                    CFG.ccTemplate = "Default"
                    ccApplyImage("")
                else
                    CFG.ccCustomId = s
                    CFG.ccTemplate = "Custom (ID)"
                    ccApplyImage(ccResolveImage())
                end
            end,
        })
    end)

    sect(TabVis, L("ESP (Овердрайв + Шитаро)", "ESP (Overdrive + Shitaro)"))
    tog(TabVis, {
        Title = L("ESP (Чамсы игроков)", "ESP (Player chams)"),
        Desc = L("Подсветка игроков через стены (Highlight из Overdrive)", "Player glow through walls (Highlight from Overdrive)"),
        Value = CFG.esp,
        Callback = function(v) CFG.esp = v end,
    })
    sld(TabVis, {
        Title = L("Яркость чамса", "Chams brightness"),
        Desc = L("0 — почти прозрачный, 100 — плотная заливка", "0 — almost transparent, 100 — solid fill"),
        Min = 0, Max = 100, Def = CFG.espBright, Step = 1,
        Callback = function(v) CFG.espBright = v end,
    })
    drop(TabVis, {
        Title = L("Цвет чамса", "Chams color"),
        Desc = L("Цвет заливки и обводки", "Fill and outline color"),
        Values = { "Red", "Green", "Blue", "Yellow", "White", "Pink", "Purple", "Cyan" },
        Callback = function(v) CFG.espColor = tostring(v) end,
    })
    tog(TabVis, {
        Title = L("Box (Шитаро)", "Box (Shitaro)"),
        Desc = L("Рамка вокруг игрока (BoxHandleAdornment из Шитаро)", "Box around the player (BoxHandleAdornment from Shitaro)"),
        Value = CFG.espBox,
        Callback = function(v) CFG.espBox = v end,
    })
    tog(TabVis, {
        Title = L("Ник + дистанция", "Name + distance"),
        Desc = L("Табличка над головой (BillboardGui), шрифт Overdrive — Jura", "Nameplate above the head (BillboardGui), Overdrive font — Jura"),
        Value = CFG.espName,
        Callback = function(v) CFG.espName = v end,
    })

    sect(TabVis, L("Spectate (Vertex)", "Spectate (Vertex)"))
    specDropdownRef = drop(TabVis, {
        Title = L("Игрок для слежки", "Player to spectate"),
        Desc = L("Камера будет следовать за ним", "The camera will follow them"),
        Values = playerNames(),
        Callback = function(v)
            CFG.specName = tostring(v or "")
            if CFG.spec and CFG.specName ~= "" then
                Notify("Spectate", L("Смотрим за: ", "Watching: ") .. CFG.specName, nil, 2)
            end
        end,
    })
    tog(TabVis, {
        Title = "Spectate",
        Desc = L("Камера следует за выбранным игроком (как выбор игрока в Vertex)", "Camera follows the selected player (like the player picker in Vertex)"),
        Value = CFG.spec,
        Callback = function(v)
            CFG.spec = v
            if v then
                Notify("Spectate", L("Смотрим за: ", "Watching: ") .. tostring(CFG.specName), nil, 3)
            else
                specWas = false
                pcall(function()
                    local cam = workspace.CurrentCamera
                    local hum = getHum(getChar(LocalPlayer))
                    if cam and hum then cam.CameraSubject = hum end
                end)
            end
        end,
    })
    btn(TabVis, {
        Title = L("Стоп spectate", "Stop spectate"),
        Desc = L("Вернуть камеру себе", "Return the camera to yourself"),
        Callback = function()
            CFG.spec = false
            specWas = false
            pcall(function()
                local cam = workspace.CurrentCamera
                local hum = getHum(getChar(LocalPlayer))
                if cam and hum then cam.CameraSubject = hum end
            end)
        end,
    })

    -- ═══ ВКЛАДКА ОРУЖИЕ ═══
    local TabDual = Window:Tab({ Title = L("Оружие", "Weapons"), Icon = "sword", Desc = L("Dual Weapon (Overdrive)", "Dual Weapon (Overdrive)") })
    sect(TabDual, "Dual Weapon")
    tog(TabDual, {
        Title = "🗡 Dual Weapon",
        Desc = L("Второе оружие в левой руке. Универсально: клонирует ЛЮБОЙ Tool в руках — работает на MM2, аим-тренерах и др.", "Second weapon in the left hand. Universal: clones ANY held Tool — works on MM2, aim trainers, etc."),
        Value = CFG.dualOn,
        Callback = function(v)
            CFG.dualOn = v
            if v then
                pcall(addDual)
            else
                removeDual()
            end
        end,
    })
    para(TabDual, {
        Title = L("Как работает", "How it works"),
        Content = L("Клон RightGrip (его создаёт движок при экипировке) ставится в левую руку + анимация Overdrive 2464917949 держит руку поднятой. Оружие исчезает → клон убирается, взял снова → появляется.", "A clone of RightGrip (created by the engine on equip) is placed in the left hand + the Overdrive animation 2464917949 keeps the arm raised. Weapon disappears → clone removed; pick it up again → it reappears."),
    })

    -- ═══ ВКЛАДКА SETTINGS ═══
    local TabSet = Window:Tab({ Title = "Settings", Icon = "settings", Desc = L("Язык, кнопка, кейбинд, выгрузка", "Language, button, keybind, unload") })

    sect(TabSet, L("Language / Язык", "Language / Язык"))
    drop(TabSet, {
        Title = "Language",
        Desc = L("Весь интерфейс и уведомления переводятся. Название кнопки «CROWS HUB» не переводится. Переключение пересобирает меню.", "The whole UI and notifications are translated. The «CROWS HUB» button name is not translated. Switching rebuilds the menu."),
        Values = { "RU", "EN" },
        Value = (CFG.lang == "en") and "EN" or "RU",
        Callback = function(v)
            local newLang = (tostring(v) == "EN") and "en" or "ru"
            if newLang == CFG.lang then return end
            CFG.lang = newLang
            saveLang()
            Notify("Language", L("Переключаю язык — меню пересобирается...", "Switching language — rebuilding the menu..."), nil, 3)
            task.spawn(function()
                task.wait(0.3)
                pcall(rebuildUI)
            end)
        end,
    })

    sect(TabSet, L("Кнопка открытия", "Open button"))
    para(TabSet, {
        Title = L("Размер кнопки", "Button size"),
        Content = L("Меняет размер прямоугольной кнопки «CROWS HUB» (WindUI).", "Resizes the rectangular «CROWS HUB» button (WindUI)."),
    })

    -- резайз кнопки WindUI: ищем её инстанс по тексту «CROWS HUB»
    local function applyBtnSize()
        local found = 0
        pcall(function()
            local root = (type(gethui) == "function") and gethui() or CoreGui
            for _, obj in ipairs(root:GetDescendants()) do
                if (obj:IsA("TextButton") or obj:IsA("TextLabel")) and obj.Text == "CROWS HUB" then
                    local target = obj
                    if not obj:IsA("TextButton") and obj.Parent and obj.Parent:IsA("GuiObject") then
                        target = obj.Parent -- лейбл внутри ImageButton/кнопки
                    end
                    pcall(function()
                        target.Size = UDim2.fromOffset(CFG.btnW, CFG.btnH)
                    end)
                    found = found + 1
                end
            end
        end)
        return found > 0
    end

    addNum(TabSet, L("Ширина кнопки", "Button width"), "px", 80, 400, 150, function(n) CFG.btnW = n applyBtnSize() end)
    addNum(TabSet, L("Высота кнопки", "Button height"), "px", 24, 200, 42, function(n) CFG.btnH = n applyBtnSize() end)

    task.spawn(function()
        -- WindUI рисует кнопку чуть позже окна — пробуем несколько раз
        for _ = 1, 20 do
            if not getgenv().CU_RUN then break end
            if applyBtnSize() then break end
            task.wait(0.5)
        end
    end)

    sect(TabSet, L("Кейбинд открытия (логика Пульса)", "Open keybind (Pulse logic)"))
    para(TabSet, {
        Title = L("Кейбинд меню", "Menu keybind"),
        Content = L("Сейчас: ", "Currently: ") .. tostring(CFG.keyName) .. L(". Захватишь новую клавишу — она будет открывать и закрывать меню.", ". Capture a new key — it will open and close the menu."),
    })
    btn(TabSet, {
        Title = L("🎯 Захватить клавишу", "🎯 Capture a key"),
        Desc = L("Нажми кнопку, затем ЛЮБУЮ клавишу — она станет кейбиндом меню", "Press the button, then ANY key — it becomes the menu keybind"),
        Callback = function()
            Notify(L("Кейбинд", "Keybind"), L("Нажми ЛЮБУЮ клавишу — она откроет меню", "Press ANY key — it will open the menu"), nil, 4)
            local conn
            conn = UserInputService.InputBegan:Connect(function(input, gp)
                if gp then return end
                if input.UserInputType == Enum.UserInputType.Keyboard
                    and input.KeyCode ~= Enum.KeyCode.Unknown then
                    conn:Disconnect()
                    CFG.keyName = input.KeyCode.Name
                    pcall(function() Window:SetToggleKey(input.KeyCode) end)
                    Notify(L("Кейбинд", "Keybind"), L("Меню: ", "Menu: ") .. CFG.keyName, nil, 3)
                end
            end)
        end,
    })
    btn(TabSet, {
        Title = L("↺ Вернуть Right Shift", "↺ Restore Right Shift"),
        Desc = L("Кейбинд по умолчанию", "Default keybind"),
        Callback = function()
            CFG.keyName = "RightShift"
            pcall(function() Window:SetToggleKey(Enum.KeyCode.RightShift) end)
            Notify(L("Кейбинд", "Keybind"), "Right Shift", nil, 2)
        end,
    })

    sect(TabSet, L("Выгрузка", "Unload"))
    btn(TabSet, {
        Title = L("🧹 Unload (выгрузить всё)", "🧹 Unload (unload everything)"),
        Desc = L("Выключить фичи, убрать курсор и меню", "Turn off features, remove the cursor and the menu"),
        Callback = function()
            getgenv().CU_RUN = false
            CFG.ccOn = false
            CFG.fk, CFG.bp, CFG.hs, CFG.spin, CFG.jit = false, false, false, false, false
            CFG.sgP, CFG.sgO = false, false
            CFG.esp, CFG.spec, CFG.flTool = false, false, false
            pcall(invisOff)
            pcall(espWipeAll)
            pcall(removeFlingTool)
            for i = #flingQueue, 1, -1 do table.remove(flingQueue, i) end
            for i = #flingList, 1, -1 do table.remove(flingList, i) end
            pcall(function()
                RunService:UnbindFromRenderStep("CUInvisRestore")
                RunService:UnbindFromRenderStep("CUInvisGhost")
            end)
            pcall(ccRestoreCrosshair)
            pcall(function() LocalPlayer:GetMouse().Icon = "" end)
            pcall(function() ccGui:Destroy() end)
            pcall(function()
                if Window and Window.Destroy then Window:Destroy() end
            end)
            getgenv().CU_Window = nil
        end,
    })
end

rebuildUI = function()
    pcall(function()
        if Window and Window.Destroy then Window:Destroy() end
    end)
    Window = nil
    getgenv().CU_Window = nil
    task.wait(0.3)
    buildUI()
end

buildUI()

print("[CU] DONE — меню готово, фичи активны")
