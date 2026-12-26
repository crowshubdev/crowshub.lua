-- ═══════════════════════════════════════════════════════════════
--  CROWS HUB | UNIVERSAL v8.0
--  Меню: Wind UI (как в Crows Lite / Demonology) + прямоугольная
--  кнопка открытия (размер меняется в Settings) + кейбинд с
--  захватом клавиши (логика Пульса: SetToggleKey).
--  Фичи: Speed / Jump / Inf Jump / Noclip / FOV / Anti-AFK (из v7.0),
--  Anti-Fling v6 (порт из Crows Lite MM2), Anti-Aim Spin/Jitter
--  (как у Пульса), SkidFling (Vision Hub) + список игроков,
--  Dual Weapon v3 (Overdrive, универсальный — любой Tool),
--  Custom Cursor v2 (шаблоны Overdrive: телефон — картинка на прицел).
-- ═══════════════════════════════════════════════════════════════
print("[CU] START — Crows Hub Universal v8.0")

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
    flinging = false,           -- идёт SkidFling (анти-флинг его не трогает)
    spin = false, jit = false,  -- анти-аим
    spinSpeed = 22, jitDelay = 0.08, jitAngle = 180,
    dualOn = false,             -- dual weapon
    ccOn = false, ccSize = 40, ccSpeed = 180,
    ccMode = "Right", ccDevice = "Auto",
    ccTemplate = "Default", ccCustomId = "",
    btnW = 150, btnH = 42,      -- размер кнопки открытия
    keyName = "RightShift",
    run = true,
}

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

RunService.RenderStepped:Connect(function()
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
        workspace.FallenPartsDestroyHeight = 0/0

        local BV = Instance.new("BodyVelocity")
        BV.Name = "CWH_EpixVel"
        BV.Parent = RootPart
        BV.Velocity = Vector3.new(9e8, 9e8, 9e8)
        BV.MaxForce = Vector3.new(1/0, 1/0, 1/0)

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

local function doFling(plr)
    if CFG.flinging then Notify("Fling", "Уже идёт флинг — жми Stop", nil, 2) return end
    if not plr or plr == LocalPlayer then return end
    CFG.flinging = true
    getgenv().CU_FlingStop = false
    Notify("Fling", "Флинг: " .. plr.Name, nil, 3)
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
    Notify("Fling", "Стоп", nil, 2)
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
        Notify("Dual", "Анимация руки не загрузилась (клип недоступен)", nil, 3)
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
if WindUI then
    local okWin = pcall(function()
        Window = WindUI:CreateWindow({
            Title = "Crows Hub",
            Author = "Universal v8.0",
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
                Author = "Universal v8.0",
                Folder = "CrowsUniversal",
                Size = UDim2.fromOffset(560, 380),
                ToggleKey = Enum.KeyCode.RightShift,
                SideBarWidth = 155,
            })
        end)
    end
end

if not Window then
    warn("[CU] Меню недоступно (Wind UI не загрузился) — фичи работают без UI")
    Notify("Crows Hub", "Wind UI не загрузился — фичи работают, меню недоступно", nil, 6)
    print("[CU] DONE (без UI)")
    return
end

getgenv().CU_Window = Window

-- прямоугольная кнопка открытия «CROWS HUB» (как в Demonology)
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
            Title = title .. " (вписать)",
            Placeholder = "число " .. min .. "-" .. max,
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

-- ═══ ВКЛАДКА ИГРОК ═══
local TabMain = Window:Tab({ Title = "Игрок", Icon = "user-round", Desc = "Скорость, прыжок, noclip, FOV" })
sect(TabMain, "Движение")
tog(TabMain, {
    Title = "Toggle Speed",
    Desc = "Своя скорость ходьбы",
    Value = CFG.ws,
    Callback = function(v) CFG.ws = v end,
})
addNum(TabMain, "Speed Value", "Студов/сек", 16, 100, 16, function(n) CFG.WS = n end)
tog(TabMain, {
    Title = "Toggle Jump",
    Desc = "Своя сила прыжка",
    Value = CFG.jp,
    Callback = function(v) CFG.jp = v end,
})
addNum(TabMain, "Jump Value", "Сила прыжка", 20, 300, 50, function(n) CFG.JP = n end)
tog(TabMain, {
    Title = "Inf Jump",
    Desc = "Бесконечный прыжок",
    Value = CFG.inf,
    Callback = function(v) CFG.inf = v end,
})
tog(TabMain, {
    Title = "Noclip (Сквозь стены)",
    Desc = "Проходишь через любые стены",
    Value = CFG.nc,
    Callback = function(v) CFG.nc = v end,
})
sect(TabMain, "Камера и прочее")
tog(TabMain, {
    Title = "Держать FOV",
    Desc = "Постоянно поддерживать значение FOV",
    Value = CFG.fovOn,
    Callback = function(v) CFG.fovOn = v end,
})
addNum(TabMain, "FOV Value", "30-120", 30, 120, 70, function(n) CFG.FV = n end)
tog(TabMain, {
    Title = "Anti-AFK (Анти-кик)",
    Desc = "Прыжок раз в 60 секунд",
    Value = CFG.anti,
    Callback = function(v) CFG.anti = v end,
})

-- ═══ ВКЛАДКА HVH ═══
local TabHvH = Window:Tab({ Title = "HvH", Icon = "swords", Desc = "Юла, магнит, SkidFling" })
sect(TabHvH, "Троллинг")
tog(TabHvH, {
    Title = "Fling Kill (Юла)",
    Desc = "Крутит тебя (PlatformStand + вращение)",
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
    Title = "Bring Parts (Магнит)",
    Desc = "Притягивает незакреплённые части в радиусе 50",
    Value = CFG.bp,
    Callback = function(v) CFG.bp = v end,
})
tog(TabHvH, {
    Title = "Head Spin (Крутилка головы)",
    Desc = "Вращает голову",
    Value = CFG.hs,
    Callback = function(v) CFG.hs = v end,
})
btn(TabHvH, {
    Title = "💀 Instant Reset (Суицид)",
    Desc = "Мгновенно убить персонажа",
    Callback = function()
        pcall(function()
            local hum = getHum(getChar(LocalPlayer))
            if hum then hum.Health = 0 end
        end)
    end,
})

sect(TabHvH, "SkidFling (Vision Hub)")
local flingTargetName = nil
local function playerNames()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then list[#list + 1] = p.Name end
    end
    if #list == 0 then list[1] = "(нет игроков)" end
    return list
end
local flingNames0 = playerNames()
local flingDropdownRef = drop(TabHvH, {
    Title = "Игрок",
    Desc = "Кого выбросить с карты",
    Values = flingNames0,
    Callback = function(v) flingTargetName = v end,
})
btn(TabHvH, {
    Title = "Флинг выбранного",
    Desc = "SkidFling: выбрасывает игрока с карты",
    Callback = function()
        local p = flingTargetName and Players:FindFirstChild(tostring(flingTargetName))
        if p then
            doFling(p)
        else
            Notify("Fling", "Игрок не найден — обнови список", nil, 3)
        end
    end,
})
btn(TabHvH, {
    Title = "Обновить список игроков",
    Desc = "Подтянуть новых игроков в дропдаун",
    Callback = function()
        local names = playerNames()
        local done = false
        pcall(function()
            if flingDropdownRef and flingDropdownRef.Refresh then
                flingDropdownRef:Refresh(names)
                done = true
            end
        end)
        if done then
            Notify("Fling", "Список обновлён", nil, 2)
        else
            Notify("Fling", "Refresh не поддержался — перезагрузи скрипт", nil, 3)
        end
    end,
})
btn(TabHvH, {
    Title = "Стоп флинг",
    Desc = "Остановить активный флинг и вернуться",
    Callback = stopFling,
})

sect(TabHvH, "Anti-Fling v6 (из Crows Lite)")
tog(TabHvH, {
    Title = "Anti-Fling (Защита)",
    Desc = "Порт из Crows Lite: снос BodyMovers + чужой collide off + сброс скорости. Пауза во время флинга и юлы.",
    Value = CFG.afOn,
    Callback = function(v) CFG.afOn = v end,
})
tog(TabHvH, {
    Title = "Сносить BodyMovers на себе",
    Desc = "Шаг 1: уничтожает чужие велды/силы на твоём персонаже",
    Value = CFG.afClearMovers,
    Callback = function(v) CFG.afClearMovers = v end,
})
tog(TabHvH, {
    Title = "Чужим частям CanCollide off",
    Desc = "Шаг 2: части других игроков не толкают тебя",
    Value = CFG.afEnemyCollide,
    Callback = function(v) CFG.afEnemyCollide = v end,
})
addNum(TabHvH, "Порог скорости", "Свыше этого = аномально, сброс", 100, 2000, 500,
    function(n) CFG.afMaxVel = n end)

-- ═══ ВКЛАДКА АНТИ-АИМ ═══
local TabAA = Window:Tab({ Title = "Анти-аим", Icon = "shuffle", Desc = "Spin / Jitter как у Пульса" })
sect(TabAA, "Anti-Aim")
tog(TabAA, {
    Title = "Spin (вращение)",
    Desc = "Плавно крутимся — для других сложно целиться",
    Value = CFG.spin,
    Callback = function(v)
        CFG.spin = v
        if v then CFG.jit = false end -- спин и джиттер вместе не нужны
    end,
})
sld(TabAA, {
    Title = "Скорость Spin (град/сек)",
    Desc = "Как быстро вращаемся",
    Min = 5, Max = 360, Def = 22, Step = 1,
    Callback = function(v) CFG.spinSpeed = v end,
})
tog(TabAA, {
    Title = "Jitter (рывки в стороны)",
    Desc = "Резкие повороты влево-вправо — как режим Jitter у Пульса",
    Value = CFG.jit,
    Callback = function(v)
        CFG.jit = v
        if v then CFG.spin = false end
    end,
})
sld(TabAA, {
    Title = "Задержка Jitter (сек)",
    Desc = "Как часто дёргаемся",
    Min = 0.02, Max = 0.5, Def = 0.08, Step = 0.01,
    Callback = function(v) CFG.jitDelay = v end,
})
addNum(TabAA, "Угол Jitter", "Градусы поворота", 45, 360, 180,
    function(n) CFG.jitAngle = n end)

-- ═══ ВКЛАДКА ВИЗУАЛ ═══
local TabVis = Window:Tab({ Title = "Визуал", Icon = "eye", Desc = "Custom Cursor (Overdrive)" })
sect(TabVis, "Custom Cursor")
tog(TabVis, {
    Title = "Custom Cursor",
    Desc = "Телефон: картинка на прицел игры (как в Overdrive), ПК: прицел за мышью",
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
    Desc = "Phone — картинка на прицел игры, PC — за мышью",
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
addNum(TabVis, "Size", "Размер прицела", 20, 120, 40, function(n)
    CFG.ccSize = n
    ccHolder.Size = UDim2.fromOffset(n, n)
end)
addNum(TabVis, "Speed (град/сек)", "Скорость вращения", 30, 720, 180, function(n) CFG.ccSpeed = n end)
drop(TabVis, {
    Title = "Rotation",
    Desc = "Направление вращения",
    Values = { "Right", "Left", "Reverse" },
    Callback = function(v) CFG.ccMode = v end,
})
drop(TabVis, {
    Title = "Курсор (шаблоны Overdrive)",
    Desc = "Phone — прицел игры, PC — наш прицел. Default = ничего",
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
        Title = "Image ID (пусто = Default)",
        Placeholder = "например 123456789",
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

-- ═══ ВКЛАДКА ОРУЖИЕ ═══
local TabDual = Window:Tab({ Title = "Оружие", Icon = "sword", Desc = "Dual Weapon (Overdrive)" })
sect(TabDual, "Dual Weapon")
tog(TabDual, {
    Title = "🗡 Dual Weapon",
    Desc = "Второе оружие в левой руке. Универсально: клонирует ЛЮБОЙ Tool в руках — работает на MM2, аим-тренерах и др.",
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
    Title = "Как работает",
    Content = "Клон RightGrip (его создаёт движок при экипировке) ставится в левую руку + анимация Overdrive 2464917949 держит руку поднятой. Оружие исчезает → клон убирается, взял снова → появляется.",
})

-- ═══ ВКЛАДКА SETTINGS ═══
local TabSet = Window:Tab({ Title = "Settings", Icon = "settings", Desc = "Кнопка, кейбинд, выгрузка" })

sect(TabSet, "Кнопка открытия")
para(TabSet, { Title = "Размер кнопки", Content = "Меняет размер прямоугольной кнопки «CROWS HUB» (WindUI)." })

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

addNum(TabSet, "Ширина кнопки", "px", 80, 400, 150, function(n) CFG.btnW = n applyBtnSize() end)
addNum(TabSet, "Высота кнопки", "px", 24, 200, 42, function(n) CFG.btnH = n applyBtnSize() end)

task.spawn(function()
    -- WindUI рисует кнопку чуть позже окна — пробуем несколько раз
    for _ = 1, 20 do
        if not getgenv().CU_RUN then break end
        if applyBtnSize() then break end
        task.wait(0.5)
    end
end)

sect(TabSet, "Кейбинд открытия (логика Пульса)")
para(TabSet, { Title = "Кейбинд меню", Content = "Сейчас: RightShift. Захватишь новую клавишу — она будет открывать и закрывать меню." })
btn(TabSet, {
    Title = "🎯 Захватить клавишу",
    Desc = "Нажми кнопку, затем ЛЮБУЮ клавишу — она станет кейбиндом меню",
    Callback = function()
        Notify("Кейбинд", "Нажми ЛЮБУЮ клавишу — она откроет меню", nil, 4)
        local conn
        conn = UserInputService.InputBegan:Connect(function(input, gp)
            if gp then return end
            if input.UserInputType == Enum.UserInputType.Keyboard
                and input.KeyCode ~= Enum.KeyCode.Unknown then
                conn:Disconnect()
                CFG.keyName = input.KeyCode.Name
                pcall(function() Window:SetToggleKey(input.KeyCode) end)
                Notify("Кейбинд", "Меню: " .. CFG.keyName, nil, 3)
            end
        end)
    end,
})
btn(TabSet, {
    Title = "↺ Вернуть Right Shift",
    Desc = "Кейбинд по умолчанию",
    Callback = function()
        CFG.keyName = "RightShift"
        pcall(function() Window:SetToggleKey(Enum.KeyCode.RightShift) end)
        Notify("Кейбинд", "Right Shift", nil, 2)
    end,
})

sect(TabSet, "Выгрузка")
btn(TabSet, {
    Title = "🧹 Unload (выгрузить всё)",
    Desc = "Выключить фичи, убрать курсор и меню",
    Callback = function()
        getgenv().CU_RUN = false
        CFG.ccOn = false
        CFG.fk, CFG.bp, CFG.hs, CFG.spin, CFG.jit = false, false, false, false, false
        pcall(ccRestoreCrosshair)
        pcall(function() LocalPlayer:GetMouse().Icon = "" end)
        pcall(function() ccGui:Destroy() end)
        pcall(function()
            if Window and Window.Destroy then Window:Destroy() end
        end)
        getgenv().CU_Window = nil
    end,
})

print("[CU] DONE — меню готово, фичи активны")
