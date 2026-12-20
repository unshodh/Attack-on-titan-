-- Studio-only R15 trial. Install in StarterPlayer > StarterCharacterScripts
-- as a LocalScript in an empty Baseplate. Play with a keyboard and mouse.
-- Tune distances in studs and accelerations in studs/s^2. No external assets.
local Run = game:GetService("RunService")
if not Run:IsStudio() then return end
local Input = game:GetService("UserInputService")
local player = game.Players.LocalPlayer
local character = script.Parent
local human = character:WaitForChild("Humanoid")
local root = character:WaitForChild("HumanoidRootPart")
if human.RigType ~= Enum.HumanoidRigType.R15 then
    warn("Sky Run needs R15")
    return
end
local RANGE, REEL, BOOST, SPEED = 225, 85, 245, 165
local origin = Vector3.new(root.Position.X, 0, root.Position.Z)
local function faceCourse()
    local camera = workspace.CurrentCamera
    if camera then
        camera.CFrame = CFrame.lookAt(root.Position+Vector3.new(0,4,12),root.Position+Vector3.new(0,17,-80))
    end
end
faceCourse()
local course = Instance.new("Folder")
course.Name = "SkyRunPractice"
course.Parent = workspace
local function block(name, pos, size, color, neon)
    local p = Instance.new("Part")
    p.Name, p.Anchored, p.Size = name, true, size
    p.Color, p.Position = color, origin + pos
    if neon then
        p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
        p.Material = Enum.Material.Neon
    end
    p.Parent = course
    return p
end
local cyan = Color3.fromRGB(55,235,255)
local gold = Color3.fromRGB(255,186,70)
local stone = Color3.fromRGB(65,78,97)
for i=1,6 do
    for _,side in ipairs({-1,1}) do
        local h = 75 + (i*side % 3)*12
        local x,z = 52*side,-80*i
        local tower = block("Tower",Vector3.new(x,h/2,z),Vector3.new(28,h,32),stone)
        tower.Material = Enum.Material.Concrete
        local function trim(name,px,py,pz,w,height,d,color,material)
            local part = block(name,Vector3.new(x+px,py,z+pz),Vector3.new(w,height,d),color,true)
            part.Material,part.CastShadow = material,false
        end
        local dark = Color3.fromRGB(34,43,52)
        trim("Plinth",0,5,0,28.6,10,32.6,dark,Enum.Material.Slate)
        trim("Cornice",0,h-1,0,29,2,33,dark,Enum.Material.Metal)
        trim("Marker",0,h-3,0,28.3,0.45,32.3,side==-1 and cyan or gold,Enum.Material.Neon)
        for y=18,h-9,14 do
            trim("Lintel",0,y-5,0,28.4,0.6,32.4,dark,Enum.Material.Metal)
            for column=-1,1 do
                local tint = (i+column+y)%5==0 and Color3.fromRGB(197,162,103) or dark
                trim("Inset",-14.05*side,y,column*9,0.15,7,3,tint,Enum.Material.SmoothPlastic)
                trim("Inset",column*8,y,16.05,3,7,0.15,tint,Enum.Material.SmoothPlastic)
            end
        end
    end
end
-- Long outside lane on the right for sustained wall runs.
block("Tower",Vector3.new(94,44,-192),Vector3.new(8,88,288),stone)
block("Band",Vector3.new(94,36,-192),Vector3.new(8.2,1,288.2),gold,true)
local gates = {}
for i=1,5 do
    local pos = Vector3.new((-1)^i*11, 23+i*4,-80*i-20)
    local bars = {}
    for _,s in ipairs({-1,1}) do
        table.insert(bars, block("Gate",pos+Vector3.new(s*17,0,0),Vector3.new(1,30,1),stone,true))
        table.insert(bars, block("Gate",pos+Vector3.new(0,s*15,0),Vector3.new(35,1,1),stone,true))
    end
    gates[i] = {center=origin+pos,bars=bars}
end
local gui = Instance.new("ScreenGui")
gui.Name = "SkyRun"
gui.Parent = player:WaitForChild("PlayerGui")
local ink = Color3.fromRGB(14,22,31)
local white = Color3.fromRGB(238,242,241)
local function panel(name,anchor,x,y,width,height)
    local box = Instance.new("Frame")
    box.Name = name
    box.AnchorPoint = anchor
    box.Position = UDim2.new(anchor.X,x,anchor.Y,y)
    box.Size = UDim2.fromOffset(width,height)
    box.BackgroundColor3,box.BackgroundTransparency = ink,0.09
    box.BorderSizePixel = 0
    Instance.new("UICorner",box).CornerRadius = UDim.new(0,7)
    box.Parent = gui
    return box
end
local function line(parent,y,height,text,color)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(12,y)
    label.Size = UDim2.new(1,-24,0,height)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Font,label.TextColor3 = Enum.Font.GothamBold,color
    label.TextScaled,label.Text = true,text
    Instance.new("UITextSizeConstraint",label).MaxTextSize = 16
    label.Parent = parent
    return label
end
local race = panel("Course",Vector2.new(0.5,0),0,8,272,64)
local split = line(race,8,21,"",gold)
local motion = line(race,33,21,"",white)
local gear = panel("Loadout",Vector2.new(0,1),12,-12,236,89)
local fuel = line(gear,7,19,"",white)
local track = Instance.new("Frame")
track.Position,track.Size = UDim2.fromOffset(12,31),UDim2.new(1,-24,0,5)
track.BackgroundColor3,track.BorderSizePixel,track.Parent = stone,0,gear
local fill = Instance.new("Frame")
fill.BorderSizePixel,fill.Parent = 0,track
local stock = line(gear,41,18,"",white)
local feedback = line(gear,63,18,"",gold)
local help = panel("Controls",Vector2.new(1,1),-12,-12,238,176)
for i,t in ipairs({"H   Hide controls","Q / E   Hold hooks    F   Reel","WASD   Steer    Shift   Boost",
    "T   Wall run / release to kick","X   Dodge    C   Flip","Click   Cut    Z   Spin","B   Replace blades","V   Lens    R   Restart"}) do
    line(help,6+(i-1)*20,18,t,i==1 and cyan or white)
end
local manualHelp = false
help.Visible = false
local function hudLayout(width,height)
    local narrow = width<520
    local scale = math.min(1,width/300,height/(narrow and 368 or 264))
    return scale,narrow and -108 or -12
end
local scales = {}
for _,box in ipairs({race,gear,help}) do
    table.insert(scales,Instance.new("UIScale",box))
end
local function layout()
    local size = gui.AbsoluteSize
    if size.X<=0 or size.Y<=0 then return end
    local scale,offset = hudLayout(size.X,size.Y)
    for _,item in ipairs(scales) do item.Scale=scale end
    help.Position = UDim2.new(1,-12,1,offset*scale)
    help.Visible = manualHelp
end
layout()

local mount = Instance.new("Attachment")
mount.Parent = root
local thrust = Instance.new("VectorForce")
thrust.Attachment0 = mount
thrust.RelativeTo = Enum.ActuatorRelativeTo.World
thrust.ApplyAtCenterOfMass = true
thrust.Force = Vector3.zero
thrust.Parent = root
local K = Enum.KeyCode
local hooks, held, connections = {}, {}, {}
local gas, gate, elapsed, started = 100, 1, 0, false
local previous = root.Position
local params = RaycastParams.new()
params.FilterDescendantsInstances = {character}
params.FilterType = Enum.RaycastFilterType.Exclude
local function detach(key)
    local h = hooks[key]
    if h then
        h.socket:Destroy()
        h.rope:Destroy()
        h.pin:Destroy()
        hooks[key] = nil
    end
end
local function canSpend(air,linked,cooldown,fuel,cost)
    return air and not linked and cooldown<=0 and fuel>=cost
end
local function flipPose(t)
    local p = math.max(0,math.min(1,t/0.56))
    return -360*p*p*(3-2*p),math.sin(math.pi*p)
end
local function wallEligible(speed,normalSpeed,ny)
    return speed>=22 and math.abs(ny)<0.15 and math.abs(normalSpeed)<=speed*0.55
end
local function dashAmount(along)
    return math.max(0,math.min(55,165-along))
end
local wall,wallTime,wallLock = nil,0,0
local dashLock,flipTime,flipLock = 0,nil,0
local function endWall()
    if wall then wallLock = 0.45 end
    wall,wallTime = nil,0
end
local function stopTricks()
    endWall()
    flipTime = nil
end
local function impulse(change)
    root:ApplyImpulse(change*root.AssemblyMass)
end
local function trick(key)
    if not started or flipTime then return end
    local air = human.FloorMaterial==Enum.Material.Air
    local linked = hooks[K.Q] or hooks[K.E]
    if key==K.X and canSpend(air,linked,dashLock,gas,18) then
        local dir = human.MoveDirection
        if dir.Magnitude<0.1 then dir = root.CFrame.LookVector end
        dir = Vector3.new(dir.X,0,dir.Z)
        if dir.Magnitude<0.01 then return end
        local amount = dashAmount(root.AssemblyLinearVelocity:Dot(dir.Unit))
        if amount<=0 then return end
        endWall()
        dashLock,gas = 0.65,gas-18
        impulse(dir.Unit*amount)
    elseif key==K.C and canSpend(air,linked,flipLock,gas,12) then
        endWall()
        flipTime,flipLock,gas = 0,0.95,gas-12
        impulse(Vector3.yAxis*29)
    end
end
local function updateWall(dt,v,air,linked)
    dashLock = math.max(0,dashLock-dt)
    flipLock = math.max(0,flipLock-dt)
    wallLock = math.max(0,wallLock-dt)
    if flipTime then
        flipTime = flipTime+dt
        if not air or linked or flipTime>=0.56 then flipTime=nil end
    end
    local flat = Vector3.new(v.X,0,v.Z)
    if not started or not held[K.T] or not air or linked or flipTime or wallLock>0
        or gas<=0 or wallTime>=1.1 or flat.Magnitude<22 then
        endWall()
        return
    end
    local side = flat.Unit:Cross(Vector3.yAxis)
    for _,sign in ipairs({-1,1}) do
        local hit = workspace:Raycast(root.Position,side*(sign*4.5),params)
        if hit and hit.Instance.Parent==course and hit.Instance.Name=="Tower"
            and wallEligible(flat.Magnitude,flat:Dot(hit.Normal),hit.Normal.Y) then
            wall = hit.Normal
            wallTime = wallTime+dt
            gas = math.max(0,gas-14*dt)
            return
        end
    end
    endWall()
end
local function clear()
    stopTricks()
    detach(K.Q)
    detach(K.E)
    held = {}
    thrust.Force = Vector3.zero
end
local function fire(key)
    local mouse = Input:GetMouseLocation()
    local ray = workspace.CurrentCamera:ViewportPointToRay(mouse.X, mouse.Y)
    local hit = workspace:Raycast(ray.Origin,ray.Direction*500,params)
    if not hit or hit.Instance.Parent ~= course or hit.Instance.Name ~= "Tower" then return end
    local delta = hit.Position-root.Position
    if delta.Magnitude > RANGE or delta.Magnitude < 5 then return end
    local check = workspace:Raycast(root.Position,delta.Unit*(delta.Magnitude+0.3),params)
    if not check or check.Instance ~= hit.Instance or (check.Position-hit.Position).Magnitude > 1 then return end
    detach(key)
    local pin = Instance.new("Attachment")
    pin.Position = hit.Instance.CFrame:PointToObjectSpace(hit.Position)
    pin.Parent = hit.Instance
    local rope = Instance.new("RopeConstraint")
    rope.Attachment0, rope.Attachment1 = mount, pin
    rope.Length = delta.Magnitude
    rope.Visible = false
    rope.Parent = mount
    -- Visual sockets follow the R15 waist. The constraint stays centered.
    local waist = character:FindFirstChild("LowerTorso") or root
    local socket = Instance.new("Attachment")
    socket.Position = Vector3.new((key==K.Q and -1 or 1)*waist.Size.X*0.52,0,0)
    socket.Parent = waist
    local cable = Instance.new("Beam")
    cable.Attachment0,cable.Attachment1 = socket,pin
    cable.Width0,cable.Width1 = 0.095,0.065
    cable.FaceCamera,cable.Segments = true,1
    cable.Color = ColorSequence.new(key==K.Q and cyan or gold,white)
    cable.Transparency = NumberSequence.new(0)
    cable.Parent = socket
    hooks[key] = {rope=rope,pin=pin,socket=socket}
    stopTricks()
    started = true
end
local function listen(signal,fn)
    table.insert(connections,signal:Connect(fn))
end
-- Drive a local pose layer from real changes in velocity. Units are degrees.
local function smooth(value,target,rate,dt)
    local result = target+(value-target)*math.exp(-rate*dt)
    if math.abs(result-target)<0.0001 then return target end
    return result
end
local function bankTarget(vx,vz,x,z,dt)
    local speed = math.sqrt(vx*vx+vz*vz)
    local now = math.sqrt(x*x+z*z)
    if speed<12 or now<12 or dt<=0 then return 0 end
    local turn = (vx*z-vz*x)/(speed*now*dt)
    return math.max(-1,math.min(1,turn/2.4))
end
local function lensTarget(speed,boosting,enabled)
    if not enabled then return 0 end
    return 5*math.max(0,math.min(1,(speed-35)/130))+(boosting and 3 or 0)
end
local joints, originals = {}, {}
-- Segment test in the moving target's frame. Clip to the rear half-space
-- and to the active part of the cut before testing closest approach.
local function cutResult(a,b,lo,hi,radius)
    if lo>hi then return nil end
    local d = b-a
    local function near(l,h)
        if l>h then return false end
        local t = math.clamp(-a:Dot(d)/math.max(1e-9,d:Dot(d)),l,h)
        return (a+d*t).Magnitude<=radius
    end
    if not near(lo,hi) then return "OUT OF REACH" end
    if d.Z>0 then lo=math.max(lo,-a.Z/d.Z)
    elseif d.Z<0 then hi=math.min(hi,-a.Z/d.Z)
    elseif a.Z<0 then return "WRONG SIDE" end
    return near(lo,hi) and "NAPE HIT" or "WRONG SIDE"
end
local blades = {}
for _,side in ipairs({"Left","Right"}) do
    local hand = character:WaitForChild(side.."Hand")
    local blade = block(side.."Blade",Vector3.zero,Vector3.new(0.12,0.28,4.6),cyan,true)
    blade.Material,blade.Color = Enum.Material.Metal,Color3.fromRGB(201,213,219)
    blade.Anchored,blade.Massless = false,true
    blade.CFrame = hand.CFrame*CFrame.new(0,0,-2.3)
    local weld = Instance.new("WeldConstraint")
    weld.Part0,weld.Part1,weld.Parent = hand,blade,blade
    table.insert(blades,blade)
end
local dummy = {}
local function piece(name,x,y,z,w,h,d,color)
    local part = block(name,Vector3.zero,Vector3.new(w,h,d),color,true)
    part.Material = Enum.Material.SmoothPlastic
    dummy[part] = Vector3.new(x,y,z)
    return part
end
piece("Body",0,21,-4,12,26,7,stone)
piece("Neck",0,35,-4,5,4,5,stone)
piece("Harness",0,30,-4,12.3,2,7.4,ink)
piece("Belt",0,14,-4,12.4,2,7.5,ink)
piece("Head",0,40,-4,7,8,7,stone)
for _,i in ipairs({-1,1}) do
    piece("Leg",i*3,5,-4,5,10,6,stone)
    piece("Arm",i*7.75,26,-4,3.5,15,4,stone)
    piece("Cuff",i*7.75,21,-4,3.7,2,4.2,ink)
end
local nape = piece("Nape",0,35,0,6,3,2,gold)
nape.Material = Enum.Material.Neon
local center = origin+Vector3.new(0,0,-300)
local target = center+dummy[nape]
local attack,uses,hits,lock,reload,flash,clock
local result
local function resetFight()
    attack,uses,hits,lock,reload,flash,clock = nil,6,0,0,0,0,0
    result = "GOLD NAPE"
    target = center+dummy[nape]
    for _,blade in ipairs(blades) do blade.Transparency=0 end
end
resetFight()
local function fightInput(spin)
    if attack or lock>0 or reload>0 or flipTime then return end
    if uses==0 then result="PRESS B" return end
    if spin and human.FloorMaterial~=Enum.Material.Air then result="GET AIRBORNE" return end
    if spin and gas<10 then result="LOW GAS" return end
    if spin then gas=gas-10 end
    uses=uses-1
    attack={spin=spin,time=0,duration=spin and 0.55 or 0.34,
        last=root.Position-target,miss="OUT OF REACH"}
    result=spin and "SPIN" or "CUT"
end
local function updateFight(dt,pos)
    clock=clock+dt
    lock,flash=math.max(0,lock-dt),math.max(0,flash-dt)
    if reload>0 then
        reload=math.max(0,reload-dt)
        if reload==0 then uses,result=6,"READY" end
    end
    local base=center+Vector3.new(13*math.sin(clock*1.2),0,0)
    for part,offset in pairs(dummy) do part.Position=base+offset end
    target=base+dummy[nape]
    local a=attack
    if a and dt>0 then
        local rel=pos-target
        local lo=math.max(0,(0.15*a.duration-a.time)/dt)
        local hi=math.min(1,(0.82*a.duration-a.time)/dt)
        local outcome=cutResult(a.last,rel,lo,hi,a.spin and 9 or 7)
        if not a.hit and outcome=="NAPE HIT" then
            a.hit,hits,flash,result=true,hits+1,0.45,outcome
        elseif outcome=="WRONG SIDE" then a.miss=outcome end
        a.last,a.time=rel,a.time+dt
        if a.time>=a.duration then
            if not a.hit then result=a.miss end
            attack,lock=nil,0.16
        end
    end
    nape.Color=flash>0 and cyan or gold
    for _,blade in ipairs(blades) do
        blade.Transparency=((uses==0 and not attack) or reload>0) and 1 or 0
    end
end
local function register(j)
    if j:IsA("Motor6D") or j:IsA("AnimationConstraint") then
        joints[j.Name] = j
    end
end
for _,j in ipairs(character:GetDescendants()) do register(j) end
listen(character.DescendantAdded,register)
local function restorePose()
    for j,base in pairs(originals) do
        if j.Parent then j.Transform = base end
    end
    table.clear(originals)
end
-- Remove last frame's override before Roblox evaluates the default tracks.
listen(Run.PreAnimation,restorePose)
local function pose(name,x,y,z,weight)
    local j = joints[name]
    if not j or not j.Parent or weight<=0 then return end
    originals[j] = j.Transform
    local target = CFrame.Angles(math.rad(x),math.rad(y),math.rad(z))
    j.Transform = j.Transform:Lerp(target,weight)
end
local arms = {[-1]=0,[1]=0}
local flight,bank,drive,landing,coast = 0,0,0,0,0
local lastVelocity = root.AssemblyLinearVelocity
local camera,baseFov,extra = nil,nil,0
local dynamicFov = true
local function resetLens()
    if camera and camera.Parent then camera.FieldOfView = baseFov end
    camera,baseFov,extra = nil,nil,0
end
local function resetMotion()
    restorePose()
    resetLens()
    arms[-1],arms[1] = 0,0
    flight,bank,drive,landing,coast = 0,0,0,0,0
    lastVelocity = root.AssemblyLinearVelocity
end
listen(Run.PreSimulation,function(dt)
    local v = root.AssemblyLinearVelocity
    local air = human.FloorMaterial == Enum.Material.Air
    local linked = hooks[K.Q] or hooks[K.E]
    local boost = linked and held[K.LeftShift] and gas>0 and v.Magnitude<SPEED
    updateWall(dt,v,air,linked)
    if flipTime then
        local angle = flipPose(flipTime)
        pose("Root",angle,0,0,1)
    end
    if (linked or wall or flipTime or dashLock>0.45) and air then
        coast = 0.55
    elseif not air then
        if coast>0 and lastVelocity.Y < -12 then
            landing = math.min(1,-lastVelocity.Y/65)
        end
        coast = 0
    else
        coast = math.max(0,coast-dt)
    end
    local flying = coast>0
    local lean = bankTarget(lastVelocity.X,lastVelocity.Z,v.X,v.Z,dt)
    lastVelocity = v
    flight = smooth(flight,flying and 1 or 0,13,dt)
    bank = smooth(bank,flying and lean or 0,8,dt)
    drive = smooth(drive,boost and 1 or 0,10,dt)
    landing = smooth(landing,0,9,dt)
    local _,curl = flipPose(flipTime or 0)
    local stride = wall and math.sin(wallTime*17) or 0
    local tilt = wall and wall:Dot(root.CFrame.RightVector)*24 or 0
    local phase = attack and attack.time/attack.duration or 0
    local slash = math.sin(phase*math.pi)
    if attack and attack.spin then pose("Root",0,360*phase,0,1) end
    local w = math.max(flight,landing,curl,slash)
    if w>0 then
        local dive = math.clamp(-v.Y/100,-0.4,1)
        local pitch = -17-19*drive-15*dive-12*landing
        pose("Waist",pitch,-9*bank,-25*bank+tilt,w)
        pose("Neck",-pitch*0.55,5*bank,15*bank,w)
        for side=-1,1,2 do
            local prefix = side==-1 and "Left" or "Right"
            local attached = hooks[side==-1 and K.Q or K.E]
            local tuck = side*(bank*16+stride*36)+curl*66
            arms[side] = smooth(arms[side],attached and (held[K.F] and 0.68 or 1) or 0,22,dt)
            local reach = -24+80*arms[side]
            pose(prefix.."Shoulder",reach-22*drive+slash*80,side*slash*(phase-0.5)*180,side*(21+8*landing+slash*55),w)
            pose(prefix.."Elbow",22+26*arms[side],0,0,w)
            pose(prefix.."Hip",8+side*12+tuck-23*drive+38*landing,0,side*7,w)
            pose(prefix.."Knee",-44-tuck+17*drive-34*landing,0,0,w)
            pose(prefix.."Ankle",-14,0,0,w)
        end
    end
    if w==0 then arms[-1],arms[1] = 0,0 end
    local current = workspace.CurrentCamera
    if current ~= camera then resetLens() end
    local target = lensTarget(v.Magnitude,boost,dynamicFov and flying)
    if current and (target>0 or camera) then
        if not camera then camera,baseFov = current,current.FieldOfView end
        extra = smooth(extra,target,9,dt)
        if extra<0.01 and target==0 then
            resetLens()
        else
            camera.FieldOfView = math.min(120,baseFov+extra)
        end
    end
end)

local function highlight()
    for i,g in ipairs(gates) do
        for _,bar in ipairs(g.bars) do
            bar.Transparency = i==gate and 0 or (i<gate and 0.8 or 0.55)
            bar.Color = i==gate and gold or (i<gate and cyan or stone)
        end
    end
end
highlight()
listen(gui:GetPropertyChangedSignal("AbsoluteSize"),layout)
listen(Input.InputBegan,function(input,processed)
    if processed then return end
    local key = input.KeyCode
    if input.UserInputType==Enum.UserInputType.MouseButton1 then fightInput(false) end
    if key==K.H then
        manualHelp = not manualHelp
        layout()
    end
    if key==K.Z then fightInput(true) end
    if key==K.B and not attack and reload==0 and uses<6 then
        reload,result=0.85,"REPLACING"
    end
    if key==K.C and attack then return end
    held[key] = true
    if key==K.X or key==K.C then trick(key) end
    if key==K.Q or key==K.E then fire(key) end
    if key==K.V then
        dynamicFov = not dynamicFov
        resetLens()
    end
    if key==K.R then
        resetFight()
        resetMotion()
        dashLock,flipLock,wallLock = 0,0,0
        clear()
        root.CFrame = CFrame.new(origin+Vector3.new(0,6,0))
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        faceCourse()
        previous = root.Position
        gas,gate,elapsed,started = 100,1,0,false
        highlight()
    end
end)
listen(Input.InputEnded,function(input)
    if input.KeyCode==K.T and wall then
        if human.FloorMaterial==Enum.Material.Air then
            impulse(wall*42+Vector3.yAxis*40)
        end
        endWall()
    end
    held[input.KeyCode] = nil
    detach(input.KeyCode)
end)
listen(Input.WindowFocusReleased,clear)
listen(Input.TextBoxFocused,clear)

local function crossed(a,b,c)
    if a.Z <= c.Z or b.Z > c.Z then return false end
    local p = a:Lerp(b,(a.Z-c.Z)/(a.Z-b.Z))-c
    return math.abs(p.X)<=17 and math.abs(p.Y)<=15
end
local function reelLength(length,other,span,step)
    return math.min(length, math.max(7,span-other+1,length-step))
end
listen(Run.PreSimulation,function(dt)
    local left,right = hooks[K.Q],hooks[K.E]
    local active = left or right
    local cam = workspace.CurrentCamera
    if wall and not active then
        local v = root.AssemblyLinearVelocity
        local lift = workspace.Gravity+math.clamp((2-v.Y)*14,-350,700)
        local press = math.clamp(-18-v:Dot(wall)*12,-260,260)
        thrust.Force = (Vector3.yAxis*lift+wall*press)*root.AssemblyMass
        return
    end
    if not active or not cam then
        thrust.Force = Vector3.zero
        if human.FloorMaterial ~= Enum.Material.Air then gas = math.min(100,gas+30*dt) end
        return
    end
    local target = active.pin.WorldPosition
    local span = 0
    if left and right then
        span = (target-right.pin.WorldPosition).Magnitude
        target = target:Lerp(right.pin.WorldPosition,0.5)
    end
    local delta = target-root.Position
    local axis = delta.Magnitude > 0.01 and delta.Unit or Vector3.zero
    local velocity = root.AssemblyLinearVelocity
    local steer = human.MoveDirection
    local accel = (steer-axis*steer:Dot(axis))*115
    if held[K.F] then
        local step = REEL*math.min(dt,0.05)
        for key,h in pairs(hooks) do
            local other = key==K.Q and hooks[K.E] or nil
            if key==K.E then other=left end
            h.rope.Length = reelLength(h.rope.Length,other and other.rope.Length or 0,span,step)
        end
    end
    if held[K.LeftShift] and gas>0 then
        local look = cam.CFrame.LookVector
        local tangent = look-axis*look:Dot(axis)
        local direction = tangent.Magnitude>0.15 and tangent.Unit or Vector3.yAxis
        local burn = math.min(gas,32*dt)
        gas = gas-burn
        accel = accel + (direction*BOOST+Vector3.yAxis*125)*(burn/math.max(32*dt,0.001))
    end
    local fade = math.clamp((SPEED-velocity.Magnitude)/35,0,1)
    thrust.Force = accel*root.AssemblyMass*fade
end)
listen(Run.Heartbeat,function(dt)
    local pos = root.Position
    updateFight(dt,pos)
    if started and gates[gate] then
        elapsed = elapsed+dt
        if crossed(previous,pos,gates[gate].center) then
            gate = gate+1
            highlight()
        end
    end
    previous = pos
    local status = gates[gate] and ("GATE "..gate.."/5") or "FINISHED"
    local move = wall and "WALL RUN" or flipTime and "FLIP" or dashLock>0.45 and "DODGE" or ""
    split.Text = string.format("%s     %06.2f s",status,elapsed)
    local state = not started and "Aim high • Hold Q or E" or move~="" and move
        or hooks[K.Q] and hooks[K.E] and "DUAL"
        or hooks[K.Q] and "LEFT" or hooks[K.E] and "RIGHT" or "FREE"
    motion.Text = string.format("%s    %d studs/s",state,math.floor(root.AssemblyLinearVelocity.Magnitude))
    fuel.Text = string.format("GAS   %d%%       H   Controls",math.floor(gas))
    fill.Size = UDim2.fromScale(gas/100,1)
    fill.BackgroundColor3 = gas<20 and gold or cyan
    stock.Text = string.format("BLADES   %d/6      HITS   %d",uses,hits)
    feedback.Text = result
    feedback.TextColor3 = result=="NAPE HIT" and cyan or gold
end)
local function cleanup()
    for _,connection in ipairs(connections) do connection:Disconnect() end
    clear()
    resetMotion()
    thrust:Destroy()
    mount:Destroy()
    gui:Destroy()
    course:Destroy()
end
listen(human.Died,cleanup)
listen(player.CharacterRemoving,function(c) if c==character then cleanup() end end)
listen(script.Destroying,cleanup)
