if game.CoreGui:FindFirstChild("CrowsHub") then game.CoreGui.CrowsHub:Destroy() end

local P,U,R=game:GetService("Players").LocalPlayer,game:GetService("UserInputService"),game:GetService("RunService")
local WS,JP,FV=16,50,70
local ws,jp,inf,nc,flg,fk,bp,fb,nf,hs,antiAfk=false,false,false,false,false,false,false,false,false,false,false

-- БРОНЕБОЙНЫЙ ПОТОК ФИЗИКИ (БЕЗ КОНФЛИКТОВ)
R.Stepped:Connect(function()
    pcall(function()
        if P.Character and P.Character:FindFirstChildOfClass("Humanoid") then
            local h = P.Character:FindFirstChildOfClass("Humanoid")
            -- Напрямую форсим скорость и прыжок без лишних проверок
            if ws then h.WalkSpeed = WS else h.WalkSpeed = 16 end
            if jp then h.UseJumpPower = true h.JumpPower = JP end
            -- Стабильный Ноклип
            if nc then 
                for _,v in pairs(P.Character:GetChildren()) do if v:IsA("BasePart") then v.CanCollide = false end end 
            end
        end
        if flg and P.Character and P.Character:FindFirstChild("HumanoidRootPart") then P.Character.HumanoidRootPart.RotVelocity = Vector3.new(0,0,0) end
    </pcall>
end)

-- Поток анимаций и визуалов
R.RenderStepped:Connect(function()
    if fk and P.Character and P.Character:FindFirstChild("HumanoidRootPart") then P.Character.Humanoid.PlatformStand = true P.Character.HumanoidRootPart.RotVelocity = Vector3.new(0,500,0) end
    if bp then for _,v in pairs(workspace:GetDescendants()) do if v:IsA("BasePart") and not v.Anchored and P.Character and P.Character:FindFirstChild("HumanoidRootPart") then if (v.Position-P.Character.HumanoidRootPart.Position).Magnitude<50 then v.CFrame=P.Character.HumanoidRootPart.CFrame end end end end
    if fb then game:GetService("Lighting").Ambient = Color3.fromRGB(255,255,255) game:GetService("Lighting").Brightness = 2 else game:GetService("Lighting").Brightness = 1 end
    if nf then game:GetService("Lighting").FogEnd = 999999 for _,v in pairs(game:GetService("Lighting"):GetChildren()) do if v:IsA("Atmosphere") then v.Parent = game:GetService("TestService") end end else game:GetService("Lighting").FogEnd = 1000 for _,v in pairs(game:GetService("TestService"):GetChildren()) do if v:IsA("Atmosphere") then v.Parent = game:GetService("Lighting") end end end
    if hs and P.Character and P.Character:FindFirstChild("Head") then P.Character.Head.CFrame = P.Character.Head.CFrame * CFrame.Angles(0, math.rad(25), 0) end
end)

-- Бесконечный прыжок
U.JumpRequest:Connect(function() if inf and P.Character and P.Character:FindFirstChildOfClass("Humanoid") then P.Character:FindFirstChildOfClass("Humanoid"):ChangeState(Enum.HumanoidStateType.Jumping) end end)

-- БЕЗОПАСНЫЙ АНТИ-АФК ПОТОК (Кликает прыжок раз в минуту)
task.spawn(function()
    while task.wait(60) do
        if antiAfk and P.Character and P.Character:FindFirstChildOfClass("Humanoid") then
            pcall(function()
                P.Character:FindFirstChildOfClass("Humanoid"):ChangeState(Enum.HumanoidStateType.Jumping)
            end)
        end
    end
end)

local function setCustomSky(enable)
    local l = game:GetService("Lighting")
    if enable then
        if l:FindFirstChild("CWH_Sky") then l.CWH_Sky:Destroy() end
        local s = Instance.new("Sky") s.Name = "CWH_Sky"
        s.SkyboxBk = "rbxassetid://600830446" s.SkyboxDn = "rbxassetid://600830446" s.SkyboxFt = "rbxassetid://600830446" s.SkyboxLf = "rbxassetid://600830446" s.SkyboxRt = "rbxassetid://600830446" s.SkyboxUp = "rbxassetid://600830446" s.Parent = l
    else if l:FindFirstChild("CWH_Sky") then l.CWH_Sky:Destroy() end end
end

-- ИНТЕРФЕЙС ГУИ
local G=Instance.new("ScreenGui")G.Name="CrowsHub"G.Parent=game.CoreGui
local M=Instance.new("Frame")M.Size=UDim2.new(0,240,0,250)M.Position=UDim2.new(0.5,-120,0.5,-125)M.BackgroundColor3=Color3.fromRGB(20,20,20)M.Active=true M.Draggable=true M.Parent=G
local C=Instance.new("UICorner")C.CornerRadius=UDim.new(0,6)C.Parent=M
local T=Instance.new("TextLabel")T.Size=UDim2.new(1,0,0,30)T.BackgroundColor3=Color3.fromRGB(15,15,15)T.Text="  CROWS HUB ver 6.9.4" T.TextColor3=Color3.fromRGB(255,255,255)T.TextXAlignment=Enum.TextXAlignment.Left T.Font=Enum.Font.SourceSansBold T.TextSize=14 T.Parent=M
local TC=Instance.new("UICorner")TC.CornerRadius=UDim.new(0,6)TC.Parent=T

local SF=Instance.new("ScrollingFrame")SF.Size=UDim2.new(1,0,1,-35)SF.Position=UDim2.new(0,0,0,35)SF.BackgroundTransparency=1 SF.BorderSizePixel=0 SF.ScrollBarThickness=3 SF.ScrollBarImageColor3=Color3.fromRGB(0,120,255)SF.CanvasSize=UDim2.new(0,0,0,550)SF.Parent=M

local function head(txt,y) local l=Instance.new("TextLabel") l.Size=UDim2.new(0.92,0,0,18)l.Position=UDim2.new(0.04,0,0,y)l.BackgroundTransparency=1 l.Text="--- "..txt:upper().." ---" l.TextColor3=Color3.fromRGB(0,120,255)l.Font=Enum.Font.SourceSansBold l.TextSize=11 l.Parent=SF end
local function btn(txt,y,cb) local b=Instance.new("TextButton")b.Size=UDim2.new(0.92,0,0,24)b.Position=UDim2.new(0.04,0,0,y)b.BackgroundColor3=Color3.fromRGB(30,30,30)b.Text=txt b.TextColor3=Color3.fromRGB(200,200,200)b.Font=Enum.Font.SourceSans b.TextSize=14 b.Parent=SF local bc=Instance.new("UICorner")bc.CornerRadius=UDim.new(0,4)bc.Parent=b local act=false b.MouseButton1Click:Connect(function()act=not act b.BackgroundColor3=act and Color3.fromRGB(46,204,113)or Color3.fromRGB(30,30,30)cb(act)end)end
local function box(txt,y,cb) local f=Instance.new("Frame")f.Size=UDim2.new(0.92,0,0,24)f.Position=UDim2.new(0.04,0,0,y)f.BackgroundTransparency=1 f.Parent=SF local l=Instance.new("TextLabel")l.Size=UDim2.new(0.5,0,1,0)l.BackgroundTransparency=1 l.Text=txt l.TextColor3=Color3.fromRGB(200,200,200)l.TextXAlignment=Enum.TextXAlignment.Left l.Font=Enum.Font.SourceSans l.TextSize=14 l.Parent=f local b=Instance.new("TextBox")b.Size=UDim2.new(0,90,1,0)b.Position=UDim2.new(0.5,0,0,0)b.BackgroundColor3=Color3.fromRGB(30,30,30)b.Text="" b.TextColor3=Color3.fromRGB(255,255,255)b.Font=Enum.Font.SourceSans b.TextSize=14 b.Parent=f local bc=Instance.new("UICorner")bc.CornerRadius=UDim.new(0,4)bc.Parent=b b.FocusLost:Connect(function(e)if e and tonumber(b.Text)then cb(tonumber(b.Text))end end)end

-- НАПОЛНЕНИЕ
head("by CWH Developer", 5)

head("Main Modifications", 25)
btn("Toggle Speed", 45, function(v) wsOn = v end)
box("Speed Value:", 73, function(v) WS = v end)
btn("Toggle Jump", 101, function(v) jpOn = v end)
box("Jump Value:", 129, function(v) JP = v end)

head("Bypass & Visuals", 165)
btn("Inf Jump", 185, function(v) infJ = v end)
btn("Noclip (Сквозь стены)", 213, function(v) noclip = v end)
box("FOV Value:", 241, function(v) FV = v workspace.CurrentCamera.FieldOfView = FV end)
btn("Custom Cosmic Sky (Небо)", 269, function(v) setCustomSky(v) end)
btn("FullBright (Яркий свет)", 297, function(v) fb = v end)
btn("No Fog (Убрать туман)", 325, function(v) nf = v end)

head("HvH Troll & Safety", 361)
btn("Fling Kill (Юла)", 381, function(v) fk = v end)
btn("Bring Parts (Магнит)", 409, function(v) bp = v end)
btn("Anti-Fling (Защита)", 437, function(v) flg = v end)
btn("Head Spin (Крутилка головы)", 465, function(v) hs = v end)

head("Utilities", 501)
btn("Anti-AFK (Анти-кик)", 521, function(v) antiAfk = v end) -- НАШ КОРРЕКТНЫЙ АНТИ-АФК!
local rb = Instance.new("TextButton") rb.Size = UDim2.new(0.92, 0, 0, 24) rb.Position = UDim2.new(0.04, 0, 0, 549) rb.BackgroundColor3 = Color3.fromRGB(142, 68, 173) rb.Text = "Instant Reset (Суицид)" rb.TextColor3 = Color3.fromRGB(255,255,255) rb.Font = Enum.Font.SourceSansBold rb.TextSize = 14 rb.Parent = SF
rb.MouseButton1Click:Connect(function() if P.Character and P.Character:FindFirstChild("Humanoid") then P.Character.Humanoid.Health = 0 end end)
local rbc = Instance.new("UICorner") rbc.CornerRadius = UDim.new(0,4) rbc.Parent = rb

-- БОЛЬШАЯ КНОПКА CWH
local Btn = Instance.new("TextButton") Btn.Size = UDim2.new(0, 55, 0, 55) Btn.Position = UDim2.new(0, 15, 0, 60) Btn.BackgroundColor3 = Color3.fromRGB(15,15,15) Btn.Text = "CWH\nHUB" Btn.TextColor3 = Color3.fromRGB(255,255,255) Btn.Font = Enum.Font.SourceSansBold Btn.TextSize = 11 Btn.Active = true Btn.Draggable = true Btn.Parent = G
local RC = Instance.new("UICorner") RC.CornerRadius = UDim.new(1,0) RC.Parent = Btn
local RS = Instance.new("UIStroke") RS.Color = Color3.fromRGB(0,120,255) RS.Thickness = 1.5 RS.Parent = Btn
local vis = true Btn.MouseButton1Click:Connect(function() local s=Instance.new("Sound")s.SoundId="rbxassetid://12221967" s.Volume=1 pcall(function() s.Parent=game:GetService("SoundService")s:Play()end)vis=not vis M.Visible = vis end)
