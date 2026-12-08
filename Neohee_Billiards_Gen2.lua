-- 너희당구장 (4구) Rayfield Gen2 궤적 계산/입력 진단
-- 영상 기준: 4구 일반전, 2개의 빨간 목적구, 흰/노란 수구.
-- 이 파일은 샷 입력을 임의의 RemoteEvent에 보내지 않는다.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UIS = game:GetService("UserInputService")
local me = Players.LocalPlayer
local pg = me:WaitForChild("PlayerGui")

if type(_G.NeoheeBilliardsStop)=="function" then pcall(_G.NeoheeBilliardsStop) end
local previous=pg:FindFirstChild("NeoheeTrajectory")
if previous then previous:Destroy() end

local Rayfield=loadstring(game:HttpGet("https://sirius.menu/gen2"))()
local window=Rayfield:CreateWindow({name="너희당구장",subtitle="4구 에임 · Rayfield Gen2 · v21",sidebarLayout=false})
local aim=window:CreateTab({name="에임",icon=93364949241311})
local ai=window:CreateTab({name="AI 계산",icon=93364949241311})
local diag=window:CreateTab({name="진단",icon=93364949241311})

local config={cue="노란색",guide=true,precision=.5,rails=3,force=45,follow=true,
    rebound=.82,friction=3.5,postShot=true}
local lastPlan,lastScan,lastReport=nil,nil,"아직 조사하지 않음"
local manual={white=nil,yellow=nil,red1=nil,red2=nil}
local pendingPick=nil
local screen=Instance.new("ScreenGui")
screen.Name="NeoheeTrajectory"
screen.ResetOnSpawn=false
screen.IgnoreGuiInset=true
screen.DisplayOrder=3
screen.Parent=pg
local drawings={}
local function clear()
    for _,o in ipairs(drawings) do o:Destroy() end
    table.clear(drawings)
end
local function addLine(a,b,color,width)
    local camera=Workspace.CurrentCamera
    if not camera then return end
    local v1,on1=camera:WorldToViewportPoint(a)
    local v2,on2=camera:WorldToViewportPoint(b)
    if not on1 or not on2 then return end
    local p1,p2=Vector2.new(v1.X,v1.Y),Vector2.new(v2.X,v2.Y)
    local delta=p2-p1
    if delta.Magnitude<1 then return end
    local line=Instance.new("Frame")
    line.Name="TrajectoryLine"
    line.Active=false
    line.BorderSizePixel=0
    line.BackgroundColor3=color
    line.BackgroundTransparency=.08
    -- GuiObject.Rotation pivots around the visual center. Placing its left
    -- edge at p1 shifts long lines far away from both calculated endpoints.
    line.AnchorPoint=Vector2.new(.5,.5)
    local mid=(p1+p2)*.5
    line.Position=UDim2.fromOffset(mid.X,mid.Y)
    line.Size=UDim2.fromOffset(delta.Magnitude,width)
    line.Rotation=math.deg(math.atan2(delta.Y,delta.X))
    line.Parent=screen
    drawings[#drawings+1]=line
end
local function addDot(p,color,label)
    local camera=Workspace.CurrentCamera
    if not camera then return end
    local v,on=camera:WorldToViewportPoint(p)
    if not on then return end
    local dot=Instance.new("TextLabel")
    dot.Name="AimMarker"
    dot.BackgroundColor3=color
    dot.BorderSizePixel=0
    dot.Text=label
    dot.TextSize=13
    dot.TextColor3=Color3.new(1,1,1)
    dot.TextStrokeTransparency=0
    dot.Font=Enum.Font.GothamBold
    dot.AnchorPoint=Vector2.new(.5,.5)
    dot.Position=UDim2.fromOffset(v.X,v.Y)
    dot.Size=UDim2.fromOffset(24,24)
    dot.Active=false
    dot.Parent=screen
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(1,0)
    corner.Parent=dot
    drawings[#drawings+1]=dot
end

local function classify(part)
    local h,s,v=part.Color:ToHSV()
    if s<.24 and v>.67 then return "white" end
    if s>.42 and (h<.055 or h>.94) then return "red" end
    if s>.4 and h>.095 and h<.20 then return "yellow" end
end
local function playerPart(part)
    for _,p in ipairs(Players:GetPlayers()) do
        if p.Character and part:IsDescendantOf(p.Character) then return true end
    end
    return false
end
-- Imported table meshes may have their local Y or Z axis facing world up.
-- Use the world-up axis as height and the remaining axes as the playing plane.
local function tableFrame(part)
    local cf=part.CFrame
    local axes={cf.RightVector,cf.UpVector,cf.LookVector}
    local sizes={part.Size.X,part.Size.Y,part.Size.Z}
    local v=1
    for i=2,3 do if math.abs(axes[i].Y)>math.abs(axes[v].Y) then v=i end end
    local a,b=nil,nil
    for i=1,3 do if i~=v then if not a then a=i else b=i end end end
    local frame={part=part,a=a,b=b,v=v,size=Vector2.new(sizes[a],sizes[b]),verticalSize=sizes[v],axisNames={"X","Y","Z"}}
    function frame:fromWorld(world)
        local q=self.part.CFrame:PointToObjectSpace(world)
        local c={q.X,q.Y,q.Z}
        return Vector2.new(c[self.a],c[self.b]),c[self.v]
    end
    function frame:toWorld(p,height)
        local c={0,0,0}
        c[self.a],c[self.b],c[self.v]=p.X,p.Y,height
        return self.part.CFrame:PointToWorldSpace(Vector3.new(c[1],c[2],c[3]))
    end
    return frame
end
local function clothShape(part)
    local f=tableFrame(part)
    local small=math.min(f.size.X,f.size.Y)
    local ratio=math.max(f.size.X,f.size.Y)/small
    return small>3 and f.verticalSize<small*.4 and ratio>1.3 and ratio<3.1,f
end
local function candidateFrame(part)
    if not part:IsA("BasePart") then return false,nil end
    return clothShape(part)
end
local function clothPart()
    local best,bestScore=nil,-math.huge
    for _,part in ipairs(Workspace:GetDescendants()) do
        local shape,f=candidateFrame(part)
        if shape and math.max(f.size.X,f.size.Y)>10 then
            local h,s,v=part.Color:ToHSV()
            if h>.48 and h<.72 and s>.45 and v>.3 then
                local cp=Workspace.CurrentCamera
                if cp then
                    local point,on=cp:WorldToViewportPoint(part.Position)
                    if on then
                        local size=f.size.X*f.size.Y
                        local score=size-math.abs(point.X-cp.ViewportSize.X/2)*.01
                        if score>bestScore then best,bestScore=part,score end
                    end
                end
            end
        end
    end
    return best
end
local function clothForManual()
    local best,score=nil,math.huge
    for _,part in ipairs(Workspace:GetDescendants()) do
        local shape,f=candidateFrame(part)
        if shape and math.max(f.size.X,f.size.Y)>10 then
            local h,s,v=part.Color:ToHSV()
            if h>.48 and h<.72 and s>.4 and v>.3 then
                local total=0
                for _,ball in pairs(manual) do
                    local p,height=f:fromWorld(ball.Position)
                    total=total+math.abs(height)*4
                    if math.abs(p.X)>f.size.X*.55 or math.abs(p.Y)>f.size.Y*.55 then total=total+1000 end
                end
                if total<score then best,score=part,total end
            end
        end
    end
    return best
end
local function activeFourBallGroup()
    local camera=Workspace.CurrentCamera
    if not camera then return nil end
    local chosen,chosenParts,bestScore=nil,nil,-math.huge
    for _,group in ipairs(Workspace:GetChildren()) do
        if group.Name:sub(1,#"FourBallBalls")=="FourBallBalls" then
            local parts={}
            local minX,minY,maxX,maxY=math.huge,math.huge,-math.huge,-math.huge
            local valid=true
            for i=1,4 do
                local part=group:FindFirstChild("Ball"..i)
                if not part or not part:IsA("BasePart") then valid=false; break end
                local p,on=camera:WorldToViewportPoint(part.Position)
                if not on or p.Z<=0 then valid=false; break end
                parts[i]=part
                minX=math.min(minX,p.X); maxX=math.max(maxX,p.X)
                minY=math.min(minY,p.Y); maxY=math.max(maxY,p.Y)
            end
            if valid then
                local center=Vector2.new((minX+maxX)*.5,(minY+maxY)*.5)
                local viewport=camera.ViewportSize
                local spread=Vector2.new(maxX-minX,maxY-minY).Magnitude
                local middle=Vector2.new(viewport.X*.5,viewport.Y*.5)
                local score=spread-(center-middle).Magnitude*.45
                if spread>60 and score>bestScore then
                    chosen,chosenParts,bestScore=group,parts,score
                end
            end
        end
    end
    return chosen,chosenParts
end
local cachedGroup,cachedCloth=nil,nil
local function clothForGroup(group,parts)
    if group==cachedGroup and cachedCloth and cachedCloth.Parent then
        local f=tableFrame(cachedCloth)
        local valid=true
        for _,ball in ipairs(parts) do
            local p,height=f:fromWorld(ball.Position)
            if math.abs(p.X)>f.size.X*.51 or math.abs(p.Y)>f.size.Y*.51 or math.abs(height)>3 then
                valid=false; break
            end
        end
        if valid then return cachedCloth,{} end
    end
    local suffix=group.Name:sub(#"FourBallBalls"+1)
    local best,bestScore=nil,math.huge
    local candidates={}
    -- A live Room9 table need not be parented under Workspace.Tables.FourBall.
    -- Score world-space proximity to the four live balls across all room models.
    for _,part in ipairs(Workspace:GetDescendants()) do
        if part:IsA("BasePart") then
            local shape,f=clothShape(part)
            local h,s,v=part.Color:ToHSV()
            local named=part.Name=="Cloth"
            local blue=h>.48 and h<.72 and s>.4 and v>.3
            if shape and (named or blue) then
                local cost=0
                local inside=0
                local nearSurface=true
                for _,ball in ipairs(parts) do
                    local p,height=f:fromWorld(ball.Position)
                    cost=cost+math.abs(height)*5
                    if math.abs(height)>math.max(3,f.verticalSize*.5+2) then nearSurface=false end
                    if math.abs(p.X)<=f.size.X*.51 and math.abs(p.Y)<=f.size.Y*.51 then
                        inside=inside+1
                    else
                        local excessX=math.max(0,math.abs(p.X)-f.size.X*.51)
                        local excessY=math.max(0,math.abs(p.Y)-f.size.Y*.51)
                        cost=cost+150+50*(excessX+excessY)
                    end
                end
                if not named then cost=cost+20 end
                if part:GetFullName():find(suffix,1,true) then cost=cost-10 end
                candidates[#candidates+1]={part=part,cost=cost,inside=inside,
                    frame=f}
                if inside==4 and nearSurface and cost<bestScore then best,bestScore=part,cost end
            end
        end
    end
    table.sort(candidates,function(a,b) return a.cost<b.cost end)
    if best then cachedGroup,cachedCloth=group,best end
    return best,candidates
end
local function scan()
    -- The game keeps live balls in Workspace.FourBallBalls<room>, not inside the table model.
    local group,parts=activeFourBallGroup()
    if group then
        local cloth,candidates=clothForGroup(group,parts)
        if cloth then
            local frame=tableFrame(cloth)
            local function ball(part)
                local p,height=frame:fromWorld(part.Position)
                return {part=part,p=p,y=height,r=part.Size.X*.5,score=100}
            end
            return {cloth=cloth,frame=frame,white={ball(parts[1])},yellow={ball(parts[2])},
                red={ball(parts[3]),ball(parts[4])},raw=parts,counts={1,1,2},group=group,manual=false},nil
        end
        local lines={"4구 공 그룹 감지, 실제 공 4개를 포함하는 당구대 천 미발견"}
        for i=1,math.min(3,#candidates) do
            local c=candidates[i]
            lines[#lines+1]=string.format("%s inside=%d/4 size=%s pos=%s plane=%s/%s cost=%.1f",
                c.part:GetFullName(),c.inside,tostring(c.frame.size),tostring(c.part.Position),
                c.frame.axisNames[c.frame.a],c.frame.axisNames[c.frame.b],c.cost)
        end
        return nil,table.concat(lines," | ")
    end
    local complete=true
    for _,key in ipairs({"white","yellow","red1","red2"}) do
        if not manual[key] or not manual[key].Parent then complete=false; break end
    end
    if complete then
        local cloth=clothForManual()
        if cloth then
            local frame=tableFrame(cloth)
            local function record(part)
                local p,height=frame:fromWorld(part.Position)
                local s=part.Size
                return {part=part,p=p,y=height,r=math.min(s.X,s.Y,s.Z)*.5,score=100}
            end
            return {cloth=cloth,frame=frame,white={record(manual.white)},yellow={record(manual.yellow)},
                red={record(manual.red1),record(manual.red2)},raw={},counts={1,1,2},manual=true},nil
        end
    end
    local cloth=clothPart()
    if not cloth then return nil,"파란 당구대 천(Workspace BasePart)을 찾지 못함" end
    local frame=tableFrame(cloth)
    local camera=Workspace.CurrentCamera
    local groups={white={},yellow={},red={}}
    local raw={}
    for _,part in ipairs(Workspace:GetDescendants()) do
        if part:IsA("BasePart") then
            local size=part.Size
            local min=math.min(size.X,size.Y,size.Z)
            local max=math.max(size.X,size.Y,size.Z)
            if min>.15 and max<5 and max/min<1.3 then
                local role=classify(part)
                local localP,height=frame:fromWorld(part.Position)
                local p,on=camera:WorldToViewportPoint(part.Position)
                local within=math.abs(localP.X)<frame.size.X*.55 and math.abs(localP.Y)<frame.size.Y*.55
                if on and within and p.Z>0 and #raw<60 then raw[#raw+1]=part end
                if role and not playerPart(part) then
                    if on and within and p.Z>0 then
                        local n=part.Name:lower()
                        local bonus=(n:find("ball") or n:find("공") or n:find("cue")) and 100 or 0
                        local score=bonus-math.abs(height-frame.verticalSize*.5)*5
                        groups[role][#groups[role]+1]={part=part,p=localP,y=height,r=max*.5,score=score}
                    end
                end
            end
        end
    end
    local function choose(color,count)
        table.sort(groups[color],function(a,b) return a.score>b.score end)
        local out={}
        for i=1,math.min(count,#groups[color]) do out[i]=groups[color][i] end
        return out
    end
    local selected={cloth=cloth,frame=frame,white=choose("white",1),yellow=choose("yellow",1),red=choose("red",2),raw=raw,counts={#groups.white,#groups.yellow,#groups.red}}
    if #selected.red<2 or #selected.white<1 or #selected.yellow<1 then
        return selected,"공 식별 실패: 흰 "..#selected.white.." / 노랑 "..#selected.yellow.." / 빨강 "..#selected.red
    end
    return selected,nil
end
local function rayCircle(pos,dir,center,radius)
    local delta=pos-center
    local b=delta:Dot(dir)
    local c=delta:Dot(delta)-radius*radius
    if c< -0.0001 then return -1 end -- Already penetrating: reject this path.
    local q=b*b-c
    if q<=0 then return nil end
    local t=-b-math.sqrt(q)
    return t>.01 and t or nil
end
local function wallHit(pos,dir,minX,maxX,minZ,maxZ)
    local best,axis=math.huge,nil
    if math.abs(dir.X)>1e-5 then
        local t=((dir.X>0 and maxX or minX)-pos.X)/dir.X
        if t>.01 and t<best then best,axis=t,"X" end
    end
    if math.abs(dir.Y)>1e-5 then
        local t=((dir.Y>0 and maxZ or minZ)-pos.Y)/dir.Y
        if t>.01 and t<best then best,axis=t,"Z" end
    end
    return best,axis
end
local function simulate(data,origin,initialDir,maxRails)
    local size=data.frame.size
    local balls={data.red[1],data.red[2],data.white[1],data.yellow[1]}
    local cue=(config.cue=="노란색" and data.yellow[1] or data.white[1])
    local rival=(config.cue=="노란색" and data.white[1] or data.yellow[1])
    if not cue or not rival or not balls[1] or not balls[2] then return nil end
    local minX,maxX=-size.X/2+cue.r,size.X/2-cue.r
    local minZ,maxZ=-size.Y/2+cue.r,size.Y/2-cue.r
    if origin.X<minX or origin.X>maxX or origin.Y<minZ or origin.Y>maxZ then return nil end
    local pos,dir=origin,initialDir
    local hitRed,railCount={},0
    local path={pos}
    local events={}
    local margin=math.huge
    local travel=0
    local speedFactor=1
    local effort=0
    for _=1,11 do
        local wallT,axis=wallHit(pos,dir,minX,maxX,minZ,maxZ)
        local nearest,which=wallT,nil
        for i,b in ipairs(balls) do
            if b~=cue and b then
                local t=rayCircle(pos,dir,b.p,cue.r+b.r)
                if t and t<=0 then return nil end
                if t and t<nearest then nearest,which=t,i end
            end
        end
        if nearest==math.huge then break end
        local contact=pos+dir*nearest
        travel=travel+nearest
        effort=effort+nearest/math.max(.02,speedFactor*speedFactor)
        path[#path+1]=contact
        if which then
            if balls[which]==rival then return nil end
            if which<=2 then
                if hitRed[which] then return nil end
                local center=balls[which].p-pos
                local miss=math.abs(center.X*dir.Y-center.Y*dir.X)
                margin=math.min(margin,math.max(0,cue.r+balls[which].r-miss))
                hitRed[which]=true
                events[#events+1]={kind="red",index=which,pos=contact}
                if hitRed[1] and hitRed[2] then
                    return {path=path,events=events,margin=margin,travel=travel,
                        rails=railCount,direction=initialDir,effort=effort}
                end
            end
            local normal=(contact-balls[which].p).Unit
            local after=dir-normal*dir:Dot(normal)
            if after.Magnitude<.28 then break end
            speedFactor=speedFactor*after.Magnitude
            dir=after.Unit
            pos=contact+dir*.025
        else
            railCount=railCount+1
            if railCount>maxRails then break end
            events[#events+1]={kind="rail",index=railCount,pos=contact}
            speedFactor=speedFactor*config.rebound
            dir=axis=="X" and Vector2.new(-dir.X,dir.Y) or Vector2.new(dir.X,-dir.Y)
            pos=contact+dir*.025
        end
    end
end
local function solve(data)
    local cue=(config.cue=="노란색" and data.yellow[1] or data.white[1])
    if not cue or #data.red<2 then return nil end
    local best,score=nil,math.huge
    local function tryAngle(theta)
        local dir=Vector2.new(math.cos(theta),math.sin(theta))
        local candidate=simulate(data,cue.p,dir,config.rails)
        local maxEffort=math.max(data.frame.size.X,data.frame.size.Y)*((95-18)/config.force)^2
        if candidate and candidate.effort<=maxEffort then
            local rating=candidate.rails*1.5+candidate.effort*.065-candidate.margin*20
            if rating<score then best,score=candidate,rating end
        end
    end
    local steps=math.floor(360/config.precision)
    for i=0,steps-1 do tryAngle(i*2*math.pi/steps) end
    -- A nearly grazing first collision can have a valid angular window below 0.01°.
    -- Sample near the two exact tangent angles instead of relying on a uniform grid.
    local offsets={.00001,.00005,.0001,.00025,.0005,.001,.002,.004,.008,
        .016,.03,.05,.1,.2,.4,.8}
    for _,red in ipairs(data.red) do
        local delta=red.p-cue.p
        local distance=delta.Magnitude
        local radius=cue.r+red.r
        if distance>radius then
            local center=math.atan2(delta.Y,delta.X)
            local half=math.asin(math.clamp(radius/distance,-1,1))
            for side=-1,1,2 do
                for _,deg in ipairs(offsets) do
                    local inside=half-math.rad(deg)
                    if inside>0 then tryAngle(center+side*inside) end
                end
            end
            for i=-80,80 do tryAngle(center+half*i/81) end
        end
    end
    if not best then
        local first,dist=nil,math.huge
        for _,red in ipairs(data.red) do
            local d=(red.p-cue.p).Magnitude
            if d<dist then first,dist=red,d end
        end
        if first and dist>cue.r+first.r then
            local direction=(first.p-cue.p).Unit
            best={path={cue.p,first.p-direction*(cue.r+first.r)},
                travel=dist-cue.r-first.r,rails=0,direction=direction,partial=true}
        end
    end
    if best then
        best.cue=cue
        best.data=data
        best.angle=math.deg(math.atan2(best.direction.Y,best.direction.X))
        best.power=math.clamp(math.floor(18+math.sqrt(best.effort or best.travel)
            /math.sqrt(math.max(data.frame.size.X,data.frame.size.Y))*config.force),15,95)
    end
    return best
end
local function toWorld(data,p,ballY)
    local w=data.frame:toWorld(p,ballY)
    return w+Vector3.new(0,.2,0)
end
local function render(plan)
    clear()
    if not plan or not config.guide then return end
    for i=1,#plan.path-1 do
        local event=plan.events and plan.events[i]
        local color=event and event.kind=="red" and Color3.fromRGB(255,225,75)
            or event and event.kind=="rail" and Color3.fromRGB(90,170,255)
            or Color3.fromRGB(70,230,235)
        addLine(toWorld(plan.data,plan.path[i],plan.cue.y),toWorld(plan.data,plan.path[i+1],plan.cue.y),
            color,3)
    end
    if plan.partial then
        addDot(toWorld(plan.data,plan.path[2],plan.cue.y),Color3.fromRGB(240,95,95),"R1")
    else
        local redCount=0
        for _,event in ipairs(plan.events) do
            if event.kind=="red" then
                redCount=redCount+1
                addDot(toWorld(plan.data,event.pos,plan.cue.y),
                    redCount==1 and Color3.fromRGB(240,95,95) or Color3.fromRGB(80,220,120),
                    "R"..redCount)
            elseif event.kind=="rail" then
                addDot(toWorld(plan.data,event.pos,plan.cue.y),Color3.fromRGB(80,150,240),"C")
            end
        end
    end
end
local function movementSpeed(data)
    local highest=0
    for _,b in ipairs({data.white[1],data.yellow[1],data.red[1],data.red[2]}) do
        if b and b.part then
            local v=b.part.AssemblyLinearVelocity
            highest=math.max(highest,Vector2.new(v.X,v.Z).Magnitude)
        end
    end
    return highest
end
local function renderMotion(data,sampledVelocities)
    clear()
    if not config.guide or not config.postShot then return end
    local colors={Color3.fromRGB(240,240,240),Color3.fromRGB(255,220,55),
        Color3.fromRGB(255,95,95),Color3.fromRGB(130,240,140)}
    local source={data.white[1],data.yellow[1],data.red[1],data.red[2]}
    local states={}
    local f=data.frame
    local side=f.size*.5
    for i,b in ipairs(source) do
        local q=f.part.CFrame:VectorToObjectSpace(b.part.AssemblyLinearVelocity)
        local c={q.X,q.Y,q.Z}
        local measured=Vector2.new(c[f.a],c[f.b])
        local sampled=sampledVelocities and sampledVelocities[i]
        if sampled and sampled.Magnitude>.08 then measured=sampled end
        states[i]={p=b.p,v=measured,r=b.r,
            y=b.y,points={b.p}}
    end
    local dt=.04
    for tick=1,75 do
        for _,s in ipairs(states) do
            s.p=s.p+s.v*dt
            local speed=s.v.Magnitude
            s.v=speed>config.friction*dt and s.v*(1-config.friction*dt/speed) or Vector2.zero
            local limX,limY=side.X-s.r,side.Y-s.r
            if s.p.X>limX or s.p.X< -limX then
                s.p=Vector2.new(math.clamp(s.p.X,-limX,limX),s.p.Y)
                s.v=Vector2.new(-s.v.X*config.rebound,s.v.Y)
            end
            if s.p.Y>limY or s.p.Y< -limY then
                s.p=Vector2.new(s.p.X,math.clamp(s.p.Y,-limY,limY))
                s.v=Vector2.new(s.v.X,-s.v.Y*config.rebound)
            end
        end
        for i=1,3 do for j=i+1,4 do
            local a,b=states[i],states[j]
            local d=b.p-a.p
            local distance=d.Magnitude
            if distance>1e-5 and distance<a.r+b.r then
                local normal=d/distance
                local closing=(a.v-b.v):Dot(normal)
                if closing>0 then
                    local impulse=(1+.9)*closing*.5
                    a.v=a.v-normal*impulse
                    b.v=b.v+normal*impulse
                end
                local overlap=(a.r+b.r-distance)*.5
                a.p=a.p-normal*overlap
                b.p=b.p+normal*overlap
            end
        end end
        if tick%5==0 then
            for _,s in ipairs(states) do s.points[#s.points+1]=s.p end
        end
    end
    for i,s in ipairs(states) do
        if (#s.points>1) and (s.points[2]-s.points[1]).Magnitude>.02 then
            for n=1,#s.points-1 do
                addLine(toWorld(data,s.points[n],s.y),toWorld(data,s.points[n+1],s.y),colors[i],2)
            end
            addDot(toWorld(data,s.points[#s.points],s.y),colors[i],({"W","Y","3","4"})[i])
        end
    end
end
local function planText(plan)
    if plan.partial then
        return string.format("두 공 경로 미발견 · 첫 빨간 공 조준 %.3f° (첫 공 힌트만)",plan.angle)
    end
    local order={}
    for _,event in ipairs(plan.events) do
        if event.kind=="red" then order[#order+1]="Ball"..(event.index+2) end
    end
    return string.format("%s → %s | 각도 %.3f° | 파워 추정 %d%% | 쿠션 %d회 | 여유 %.3f | 감쇠 거리 %.1f",
        order[1] or "?",order[2] or "?",plan.angle,plan.power,plan.rails,plan.margin,plan.effort)
end

aim:CreateSection({name="수동 공 에임"})
aim:CreateToggle({name="경로 힌트 표시",value=true,callback=function(v)
    config.guide=v
    if v then render(lastPlan) else clear() end
end})
aim:CreateToggle({name="내 수구: 노란색",value=true,callback=function(v)
    config.cue=v and "노란색" or "흰색"
end})
local result=aim:CreateText({name="추천 경로",text="공을 탐색하고 있습니다."})
local turnStatus=aim:CreateText({name="내 차례 감지",text="경기 상태 확인 중"})
aim:CreateToggle({name="내 차례 자동 계산",value=true,callback=function(v)
    config.follow=v
    if not v then turnStatus:Set("자동 계산 꺼짐") end
end})
aim:CreateButton({name="공 재탐색 및 경로 표시",callback=function()
    local found,err=scan()
    lastScan=found
    if err then result:Set(err); clear(); return end
    lastPlan=solve(found)
    if lastPlan then
        render(lastPlan)
        result:Set(planText(lastPlan))
    else result:Set("현재 근사 모델에서 2개 빨간 공을 맞히는 경로를 찾지 못함"); clear() end
end})

ai:CreateSection({name="자동 궤적 탐색"})
ai:CreateSlider({name="각도 탐색 간격",range={.25,3},increment=.25,value=1,suffix="°",
    callback=function(v) config.precision=v end})
ai:CreateSlider({name="최대 쿠션",range={0,5},increment=1,value=3,
    callback=function(v) config.rails=v end})
ai:CreateSlider({name="파워 추정 계수",range={15,90},increment=1,value=45,
    callback=function(v) config.force=v end})
ai:CreateToggle({name="샷 후 공 이동 예측",value=true,callback=function(v)
    config.postShot=v
end})
ai:CreateSlider({name="쿠션 반발률",range={.5,1},increment=.05,value=.8,
    callback=function(v) config.rebound=v end})
ai:CreateSlider({name="구름 감속",range={1,8},increment=.5,value=3.5,
    callback=function(v) config.friction=v end})
local shotState=ai:CreateText({name="샷 입력 분석 v21",text="게임의 ShotGuide 조준선 방향 분석"})
local cueStatus=ai:CreateText({name="현재 큐 방향",text="큐 모델 탐색 중"})
local autoPowerPercent=55
ai:CreateSlider({name="터치 파워",range={15,95},increment=5,value=55,suffix="%",
    callback=function(v) autoPowerPercent=v end})
local function touchAt(x,y,state)
    local ok,err=pcall(function()
        game:GetService("VirtualInputManager"):SendTouchEvent(math.floor(x),math.floor(y),state,false)
    end)
    if ok then return true end
    return false,tostring(err)
end
local powerBusy=false
ai:CreateButton({name="현재 조준으로 자동 파워 1회",callback=function()
    if powerBusy then return end
    local billiards=pg:FindFirstChild("BilliardsUI")
    local power=billiards and billiards:FindFirstChild("Power")
    if not power or not power.Visible then
        shotState:Set("파워 바가 보일 때만 실행 가능")
        return
    end
    local found,err=scan()
    if not found then shotState:Set(err or "공 탐색 실패"); return end
    lastPlan=solve(found)
    if lastPlan then render(lastPlan); result:Set(planText(lastPlan)) end
    local bar=power.AbsolutePosition
    local size=power.AbsoluteSize
    local x=bar.X+size.X*.5
    local y0=bar.Y+math.clamp(size.Y*.20,12,size.Y*.35)
    local y1=bar.Y+math.clamp(size.Y*(.32+.62*autoPowerPercent/100),size.Y*.43,size.Y*.94)
    powerBusy=true
    window:Hide()
    task.spawn(function()
        -- 0/1/2 are touch begin/change/end in the executor's virtual input API.
        -- The button never synthesizes a mouse click, which breaks mobile movement.
        local ok,why=touchAt(x,y0,0)
        if ok then
            for step=1,8 do
                task.wait(.025)
                ok,why=touchAt(x,y0+(y1-y0)*step/8,1)
                if not ok then break end
            end
            touchAt(x,y1,2)
        end
        task.wait(.4)
        if not ok then
            shotState:Set("터치 입력 실패: "..tostring(why):sub(1,100))
        elseif power.Visible then
            shotState:Set("파워 바가 유지됨 · 이 실행기의 터치 입력이 게임에 전달되지 않음")
        else
            shotState:Set("파워 바 입력 완료 · 공 이동을 확인하세요")
        end
        powerBusy=false
    end)
end})
ai:CreateButton({name="최적 경로 다시 계산",callback=function()
    local found,err=scan()
    if err then result:Set(err); return end
    lastPlan=solve(found)
    if lastPlan then
        render(lastPlan)
        result:Set(planText(lastPlan))
    else result:Set("조건에 맞는 경로 없음"); clear() end
end})

local touchHistory={}
local connections={}
local manualPickLog={}
local function isShown(gui)
    if not gui or not gui:IsA("GuiObject") or not gui.Visible then return false end
    if gui.AbsoluteSize.X<2 or gui.AbsoluteSize.Y<2 then return false end
    local parent=gui.Parent
    while parent and parent~=pg do
        if parent:IsA("GuiObject") and not parent.Visible then return false end
        if parent:IsA("LayerCollector") and not parent.Enabled then return false end
        parent=parent.Parent
    end
    return true
end
local function ownTurn()
    local billiards=pg:FindFirstChild("BilliardsUI")
    local power=billiards and billiards:FindFirstChild("Power")
    local hit=power and power:FindFirstChild("Hit")
    if power and power:IsA("GuiObject") and power.Visible and isShown(hit) then return true end
    return false
end
local function angleDifference(a,b)
    return (a-b+180)%360-180
end
local lastVerifiedGuide=nil
local function findShotGuideAngle(data)
    local ui=pg:FindFirstChild("BilliardsUI")
    local guide=ui and ui:FindFirstChild("ShotGuide")
    local strokes=guide and guide:FindFirstChild("StrokeFills")
    local approach=strokes and strokes:FindFirstChild("Approach")
    if not guide or not guide.Visible or not approach or not approach.Visible
        or approach.AbsoluteSize.X<30 then return nil,"ShotGuide 숨김" end
    local cue=config.cue=="노란색" and data.yellow[1] or data.white[1]
    local camera=Workspace.CurrentCamera
    if not cue or not camera then return nil,"수구 또는 카메라 미확인" end
    local ballPoint,on=camera:WorldToViewportPoint(cue.part.Position)
    if not on then return nil,"수구 화면 밖" end
    local center=Vector2.new(ballPoint.X,ballPoint.Y)
    local position=approach.AbsolutePosition
    local size=approach.AbsoluteSize
    local middle=Vector2.new(position.X+size.X*.5,position.Y+size.Y*.5)
    local theta=math.rad(approach.Rotation)
    local axis=Vector2.new(math.cos(theta),math.sin(theta))
    local ends={middle-axis*size.X*.5,middle+axis*size.X*.5}
    local bestDistance,bestOffset,bestIndex=math.huge,0,nil
    local inset=game:GetService("GuiService"):GetGuiInset()
    for _,offset in ipairs({0,inset.Y,-inset.Y}) do
        for index,point in ipairs(ends) do
            local distance=(center-(point+Vector2.new(0,offset))).Magnitude
            if distance<bestDistance then bestDistance,bestOffset,bestIndex=distance,offset,index end
        end
    end
    if bestDistance>35 then
        return nil,string.format("조준선 끝과 수구가 %.1fpx 떨어짐",bestDistance)
    end
    local outgoing=(ends[3-bestIndex]-ends[bestIndex]).Unit
    local bx=camera:WorldToViewportPoint(data.frame:toWorld(cue.p+Vector2.new(1,0),cue.y))
    local by=camera:WorldToViewportPoint(data.frame:toWorld(cue.p+Vector2.new(0,1),cue.y))
    local ux,uy=Vector2.new(bx.X,bx.Y)-center,Vector2.new(by.X,by.Y)-center
    local determinant=ux.X*uy.Y-ux.Y*uy.X
    if math.abs(determinant)<1 then return nil,"테이블 투영 실패" end
    local localDir=Vector2.new((outgoing.X*uy.Y-outgoing.Y*uy.X)/determinant,
        (ux.X*outgoing.Y-ux.Y*outgoing.X)/determinant)
    if localDir.Magnitude<.001 then return nil,"가이드 방향 계산 실패" end
    local measured={angle=math.deg(math.atan2(localDir.Y,localDir.X)),part=approach,
        source="ShotGuide",screenDistance=bestDistance,screenOffset=bestOffset,
        screenDirection=outgoing,time=os.clock(),group=data.group}
    lastVerifiedGuide=measured
    return measured,nil
end
local function findCueVisual(data)
    if not data then return nil,"공 배치 미확인" end
    local guide,guideReason=findShotGuideAngle(data)
    if guide then return guide,nil,{guide} end
    if lastVerifiedGuide and lastVerifiedGuide.group==data.group
        and os.clock()-lastVerifiedGuide.time<1 then
        return lastVerifiedGuide,nil,{lastVerifiedGuide}
    end
    local ball=config.cue=="노란색" and data.yellow[1] or data.white[1]
    local camera=Workspace.CurrentCamera
    if not camera or not ball then return nil,"카메라 또는 수구 미확인" end
    local ballPoint,on=camera:WorldToViewportPoint(ball.part.Position)
    if not on then return nil,"수구가 화면 밖" end
    local center=Vector2.new(ballPoint.X,ballPoint.Y)
    local basisX=camera:WorldToViewportPoint(data.frame:toWorld(ball.p+Vector2.new(1,0),ball.y))
    local basisY=camera:WorldToViewportPoint(data.frame:toWorld(ball.p+Vector2.new(0,1),ball.y))
    local ux,uy=Vector2.new(basisX.X,basisX.Y)-center,Vector2.new(basisY.X,basisY.Y)-center
    local det=ux.X*uy.Y-ux.Y*uy.X
    if math.abs(det)<1 then return nil,"테이블 화면 투영 실패" end
    local candidates={}
    for _,part in ipairs(Workspace:GetDescendants()) do
        if part:IsA("BasePart") and not part:IsDescendantOf(data.group or data.cloth) then
            local size=part.Size
            local sizes={size.X,size.Y,size.Z}
            local longest,shortest,axis=0,math.huge,1
            for i,n in ipairs(sizes) do
                if n>longest then longest,axis=n,i end
                shortest=math.min(shortest,n)
            end
            local name=part:GetFullName():lower()
            local named=(name:find("cue",1,true) or name:find("stick",1,true)
                or name:find("당구큐",1,true))
                and not name:find("cuecase",1,true)
            local scenery=name:find("tablevisual",1,true) or name:find("playarea",1,true)
                or name:find("cushion",1,true) or name:find("hallbenches",1,true)
                or name:find("map.",1,true) or name:find("tables.",1,true)
            if not scenery and longest>1 and shortest>.005 and longest/shortest>4
                and (named or longest/shortest>13) then
                local localAxis=axis==1 and Vector3.xAxis or axis==2 and Vector3.yAxis or Vector3.zAxis
                local half=part.CFrame:VectorToWorldSpace(localAxis)*(longest*.5)
                local p1,v1=camera:WorldToViewportPoint(part.Position-half)
                local p2,v2=camera:WorldToViewportPoint(part.Position+half)
                if v1 and v2 and p1.Z>0 and p2.Z>0 then
                    local a,b=Vector2.new(p1.X,p1.Y),Vector2.new(p2.X,p2.Y)
                    local line=b-a
                    if line.Magnitude>30 then
                        local t=math.clamp((center-a):Dot(line)/line:Dot(line),0,1)
                        local near=a+line*t
                        local distance=(center-near).Magnitude
                        local middle=(a+b)*.5
                        local gap=(center-middle).Magnitude
                        local along=(center-middle):Dot(line.Unit)
                        if distance<30 and gap>15 and gap<350 and math.abs(along)>8 then
                            local toward=(center-middle).Unit
                            local localX=(toward.X*uy.Y-toward.Y*uy.X)/det
                            local localY=(ux.X*toward.Y-ux.Y*toward.X)/det
                            local direction=Vector2.new(localX,localY)
                            if direction.Magnitude>.001 then
                                local score=distance*2+math.abs(gap-95)*.08-(named and 35 or 0)
                                candidates[#candidates+1]={part=part,angle=math.deg(math.atan2(direction.Y,direction.X)),
                                    score=score,screenDistance=distance,screenGap=gap,named=not not named}
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(candidates,function(a,b) return a.score<b.score end)
    if #candidates==0 then return nil,guideReason or "큐 형태의 화면 객체 없음",candidates end
    local best=candidates[1]
    if not best.named then return nil,"플레이 큐 후보 없음 (장식 부품 제외)",candidates end
    if #candidates>1 and math.abs(candidates[2].score-best.score)<3 then
        return nil,"큐 후보가 여러 개여서 확정 불가",candidates
    end
    return best,nil,candidates
end
local lastGuidePoll=0
connections[#connections+1]=game:GetService("RunService").Heartbeat:Connect(function()
    if os.clock()-lastGuidePoll<.06 or not lastScan or not lastScan.group then return end
    lastGuidePoll=os.clock()
    findShotGuideAngle(lastScan)
end)
local lastTurn,lastSignature,lastCamera=nil,nil,nil
local wasMoving,settleSince=false,nil
local captureRequested,captureStarted=true,false
local captureLog={}
local lastShotReport=nil
local captureAimSamples=0
local previousBallPositions=nil
local previousSampleAt=nil
local previousPowerVisible=nil
local captureStartTime=nil
local captureReference=nil
local lastPowerTouchStart=nil
local firstMotionReport=nil
local motionProbe=nil
local aimTouchStart=nil
local lastAimSwipe=nil
local function startMotionProbe(data)
    if motionProbe or not data then return end
    local cue=config.cue=="노란색" and data.yellow[1] or data.white[1]
    if not cue or not cue.part then return end
    motionProbe={cue=cue.part,red1=data.red[1] and data.red[1].part,
        red2=data.red[2] and data.red[2].part,frame=data.frame,
        start=cue.part.Position,redStart1=data.red[1] and data.red[1].part.Position,
        redStart2=data.red[2] and data.red[2].part.Position,
        started=os.clock(),swipe=lastAimSwipe}
    local visual,reason,candidates=findCueVisual(data)
    motionProbe.visualAngle=visual and visual.angle
    motionProbe.visualPath=visual and visual.part:GetFullName()
    motionProbe.visualReason=reason
    motionProbe.visualCandidates=candidates and #candidates or 0
    firstMotionReport="first-motion=pending"
end
connections[#connections+1]=game:GetService("RunService").Heartbeat:Connect(function()
    local probe=motionProbe
    if not probe then return end
    if os.clock()-probe.started>3 then
        if firstMotionReport=="first-motion=pending" then firstMotionReport="first-motion=not observed within 3s" end
        motionProbe=nil
        return
    end
    if not probe.cue.Parent then motionProbe=nil; return end
    local delta=probe.cue.Position-probe.start
    if Vector2.new(delta.X,delta.Z).Magnitude<.006 then return end
    local redMoved=(probe.red1 and probe.redStart1
        and (probe.red1.Position-probe.redStart1).Magnitude>.006)
        or (probe.red2 and probe.redStart2
        and (probe.red2.Position-probe.redStart2).Magnitude>.006)
    local q=probe.frame.part.CFrame:VectorToObjectSpace(delta)
    local components={q.X,q.Y,q.Z}
    local localMove=Vector2.new(components[probe.frame.a],components[probe.frame.b])
    local firstAngle=math.deg(math.atan2(localMove.Y,localMove.X))
    local camera=Workspace.CurrentCamera
    local before=camera and camera:WorldToViewportPoint(probe.start)
    local after=camera and camera:WorldToViewportPoint(probe.cue.Position)
    local screenDelta=before and after and Vector2.new(after.X-before.X,after.Y-before.Y)
    firstMotionReport=string.format("first-motion dt=%.3fs deltaWorld=(%.5f,%.5f) deltaLocal=(%.5f,%.5f) angle=%.3f deg redAlreadyMoved=%s",
        os.clock()-probe.started,delta.X,delta.Z,localMove.X,localMove.Y,firstAngle,tostring(redMoved))
    if screenDelta then
        firstMotionReport=firstMotionReport..string.format(" screenDelta=(%.2f,%.2f)",screenDelta.X,screenDelta.Y)
    end
    if probe.swipe then
        firstMotionReport=firstMotionReport..string.format(" aimSwipe=(%.0f,%.0f) delta=(%.0f,%.0f)",
            probe.swipe.start.X,probe.swipe.start.Y,probe.swipe.delta.X,probe.swipe.delta.Y)
        if screenDelta and screenDelta.Magnitude>.01 and probe.swipe.delta.Magnitude>1 then
            local cross=probe.swipe.delta.X*screenDelta.Y-probe.swipe.delta.Y*screenDelta.X
            local dot=probe.swipe.delta:Dot(screenDelta)
            firstMotionReport=firstMotionReport..string.format(" swipeVsMotion=%.2f deg",math.deg(math.atan2(cross,dot)))
        end
    end
    if redMoved then firstMotionReport=firstMotionReport.." (collision may precede sample)" end
    if probe.visualAngle then
        firstMotionReport=firstMotionReport..string.format(" cueVisual=%.3f deg cueError=%+.3f deg cuePart=%s",
            probe.visualAngle,angleDifference(firstAngle,probe.visualAngle),probe.visualPath)
    else
        firstMotionReport=firstMotionReport.." cueVisual=unconfirmed reason="
            ..tostring(probe.visualReason).." candidates="..tostring(probe.visualCandidates)
    end
    motionProbe=nil
end)
local function captureSnapshot(tag,data)
    if data then captureReference=data end
    captureLog[#captureLog+1]=tag.." t="..string.format("%.3f",os.clock())
    local camera=Workspace.CurrentCamera
    if camera then captureLog[#captureLog+1]="camera="..tostring(camera.CFrame) end
    local billiards=pg:FindFirstChild("BilliardsUI")
    local power=billiards and billiards:FindFirstChild("Power")
    if power then
        captureLog[#captureLog+1]=string.format("power=%s visible=%s pos=%s size=%s",
            power:GetFullName(),tostring(power.Visible),tostring(power.AbsolutePosition),tostring(power.AbsoluteSize))
        local hit=power:FindFirstChild("Hit")
        if hit then
            captureLog[#captureLog+1]=string.format("hit visible=%s pos=%s size=%s active=%s",
                tostring(hit.Visible),tostring(hit.AbsolutePosition),tostring(hit.AbsoluteSize),tostring(hit.Active))
        end
    end
    if data then
        for _,b in ipairs({data.white[1],data.yellow[1],data.red[1],data.red[2]}) do
            captureLog[#captureLog+1]=b.part:GetFullName().." p="..tostring(b.part.Position)
                .." v="..tostring(b.part.AssemblyLinearVelocity)
        end
    end
    local visuals=Workspace:FindFirstChild("BilliardsVisuals")
    if visuals then
        local count=0
        for _,v in ipairs(visuals:GetDescendants()) do
            if v:IsA("BasePart") and (v.Name:find("Trail") or v.Name:find("Guide") or v.Name:find("Aim")) then
                captureLog[#captureLog+1]=v:GetFullName().." p="..tostring(v.Position)
                count=count+1
                if count>=12 then break end
            end
        end
    end
end
local function finishCapture(data,tag)
    captureSnapshot(tag or "settled",data or captureReference)
    lastShotReport="[NEOHEE shot input capture v21]\n"..table.concat(captureLog,"\n")
        .."\n"..tostring(firstMotionReport or "first-motion=probe not started")
    lastReport=lastShotReport
    warn(lastShotReport)
    if type(setclipboard)=="function" then pcall(setclipboard,lastShotReport) end
    shotState:Set("샷 캡처 완료 · 파워 입력 확인, 조준 매핑은 추가 검증 필요")
    captureRequested,captureStarted=false,false
end
local nextUpdate=0
local lastInteractionAt=0
local observedPower=pg:FindFirstChild("BilliardsUI")
observedPower=observedPower and observedPower:FindFirstChild("Power")
if observedPower then
    connections[#connections+1]=observedPower:GetPropertyChangedSignal("Visible"):Connect(function()
        if captureRequested and not captureStarted and not observedPower.Visible
            and os.clock()-lastInteractionAt<3 then
            startMotionProbe(captureReference)
            local found=scan()
            if found then
                captureStarted=true
                captureStartTime=os.clock()
                startMotionProbe(found)
                captureSnapshot("power-hidden-event",found)
            end
        end
    end)
end
local function ballSignature(data)
    local points={data.white[1],data.yellow[1],data.red[1],data.red[2]}
    local out={config.cue,tostring(config.rails),tostring(config.precision),tostring(config.force)}
    for _,ball in ipairs(points) do
        if not ball then return nil end
        out[#out+1]=string.format("%.3f,%.3f",ball.p.X,ball.p.Y)
    end
    return table.concat(out,"|")
end
connections[#connections+1]=game:GetService("RunService").Heartbeat:Connect(function()
    if not config.follow and not config.postShot then return end
    if os.clock()<nextUpdate then return end
    nextUpdate=os.clock()+.4
    local turn=ownTurn()
    local found,err=scan()
    if err then
        clear()
        lastSignature=nil
        turnStatus:Set(err)
        return
    end
    if turn then
        local visual,reason=findCueVisual(found)
        if visual then
            local planned=lastPlan and not lastPlan.partial and lastPlan.angle
            cueStatus:Set(string.format("%s %.2f° | 추천 %s | 오차 %s | %s",
                visual.time and os.clock()-visual.time>.15 and "직전" or "현재",
                visual.angle,planned and string.format("%.2f°",planned) or "없음",
                planned and string.format("%+.2f°",angleDifference(planned,visual.angle)) or "계산 중",
                visual.part.Name))
        elseif lastVerifiedGuide and lastVerifiedGuide.group==found.group then
            cueStatus:Set(string.format("직전 %.2f° (%.1fs 전) · 현재 가이드 숨김",
                lastVerifiedGuide.angle,os.clock()-lastVerifiedGuide.time))
        else cueStatus:Set(reason or "큐 방향 미확인") end
    end
    local speed=movementSpeed(found)
    local points={found.white[1],found.yellow[1],found.red[1],found.red[2]}
    local moved=false
    local currentPositions={}
    local sampledVelocities={}
    local now=os.clock()
    local elapsed=previousSampleAt and now-previousSampleAt or 0
    for i,b in ipairs(points) do
        currentPositions[i]=b.part.Position
        if previousBallPositions and elapsed>.01 then
            local delta=currentPositions[i]-previousBallPositions[i]
            if delta.Magnitude>.015 then moved=true end
            local localDelta=found.frame.part.CFrame:VectorToObjectSpace(delta)
            local components={localDelta.X,localDelta.Y,localDelta.Z}
            local v=Vector2.new(components[found.frame.a],components[found.frame.b])/elapsed
            -- Replicated ball movement is sometimes delivered as a position jump.
            -- Clamp this average so a delayed packet cannot draw a runaway path.
            if v.Magnitude>18 then v=v.Unit*18 end
            sampledVelocities[i]=v
            speed=math.max(speed,v.Magnitude)
        end
    end
    previousBallPositions=currentPositions
    previousSampleAt=now
    local bUI=pg:FindFirstChild("BilliardsUI")
    local power=bUI and bUI:FindFirstChild("Power")
    local powerVisible=power and power.Visible or false
    if captureRequested and not captureStarted and previousPowerVisible==true and not powerVisible then
        captureStarted=true
        captureStartTime=os.clock()
        startMotionProbe(found)
        captureSnapshot("power-hidden-after-touch",found)
    end
    previousPowerVisible=powerVisible
    if captureRequested and not captureStarted and speed<=.16 and #captureLog==0 then
        captureSnapshot("before-shot",found)
    end
    if (speed>.16 or moved) and config.postShot then
        if captureRequested and not captureStarted then
            captureStarted=true
            captureStartTime=os.clock()
            captureSnapshot("shot-start",found)
        end
        wasMoving=true
        settleSince=nil
        lastSignature=nil
        renderMotion(found,sampledVelocities)
        turnStatus:Set(string.format("샷 진행 중 · 위치 변화 추정 %.1f studs/s",speed))
        return
    end
    if captureRequested and captureStarted and not wasMoving and captureStartTime
        and os.clock()-captureStartTime>1 then
        finishCapture(found)
    end
    if wasMoving then
        settleSince=settleSince or os.clock()
        if os.clock()-settleSince<.55 then return end
        wasMoving=false
        if captureRequested and captureStarted then finishCapture(found) end
        lastPlan=solve(found)
        lastScan=found
        lastSignature=ballSignature(found)
        lastTurn=turn
        lastCamera=Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame
        render(lastPlan)
        result:Set(lastPlan and "샷 후 다음 배치 · "..planText(lastPlan) or "샷 후 정지 · 두 공 경로 미발견")
        turnStatus:Set("샷 종료 · 공이 멈춘 위치로 다시 계산")
        return
    end
    if not turn then
        local signature=ballSignature(found)
        if config.follow and signature and signature~=lastSignature then
            lastPlan=solve(found)
            lastScan=found
            lastSignature=signature
            render(lastPlan)
            result:Set(lastPlan and "차례 미확인 · "..planText(lastPlan) or "차례 미확인 · 경로 없음")
        end
        lastTurn=false
        turnStatus:Set("내 차례 확인 실패 · 경로 계산만 표시")
        return
    end
    if not config.follow then return end
    local signature=ballSignature(found)
    if not signature then return end
    local camera=Workspace.CurrentCamera
    local cameraFrame=camera and camera.CFrame
    if turn~=lastTurn or signature~=lastSignature then
        lastPlan=solve(found)
        lastScan=found
        lastSignature=signature
        lastTurn=true
        lastCamera=cameraFrame
        render(lastPlan)
        result:Set(lastPlan and planText(lastPlan) or "이 위치에서 두 빨간 공을 잇는 근사 경로 없음")
        turnStatus:Set("내 차례 · 자동 계산 갱신")
    elseif cameraFrame and lastCamera and (
        (cameraFrame.Position-lastCamera.Position).Magnitude>.03 or
        (cameraFrame.LookVector-lastCamera.LookVector).Magnitude>.003) then
        lastCamera=cameraFrame
        render(lastPlan)
    end
end)
local function pickFromScreen(position)
    local camera=Workspace.CurrentCamera
    if not camera then return nil end
    local best,bestScore=nil,math.huge
    local guiInset=game:GetService("GuiService"):GetGuiInset()
    for _,part in ipairs(Workspace:GetDescendants()) do
        if part:IsA("BasePart") and not playerPart(part) then
            local s=part.Size
            local min,max=math.min(s.X,s.Y,s.Z),math.max(s.X,s.Y,s.Z)
            if min>.05 and max<5 then
                local p,on=camera:WorldToViewportPoint(part.Position)
                if on and p.Z>0 then
                    local d=math.huge
                    for _,offset in ipairs({0,guiInset.Y,-guiInset.Y}) do
                        d=math.min(d,(Vector2.new(p.X,p.Y)-Vector2.new(position.X,position.Y+offset)).Magnitude)
                    end
                    local n=part.Name:lower()
                    local match=n:find("ball") or n:find("공") or n:find("cue")
                    local score=d-(match and 6 or 0)+(max/min>1.7 and 18 or 0)
                    if d<35 and score<bestScore then best,bestScore=part,score end
                end
            end
        end
    end
    return best
end
local function record(kind,input,processed)
    lastInteractionAt=os.clock()
    touchHistory[#touchHistory+1]=string.format("%s x=%d y=%d processed=%s",kind,input.Position.X,input.Position.Y,tostring(processed))
    if captureRequested then
        captureLog[#captureLog+1]=string.format("touch %s x=%d y=%d processed=%s t=%.3f",
            kind,input.Position.X,input.Position.Y,tostring(processed),os.clock())
        if #captureLog>160 then table.remove(captureLog,15) end
    end
    if #touchHistory>12 then table.remove(touchHistory,1) end
end
connections[#connections+1]=UIS.TouchStarted:Connect(function(i,g)
    record("start",i,g)
    if captureRequested and not g and i.Position.X>=90 then
        aimTouchStart={position=i.Position,time=os.clock()}
    end
    if captureRequested and i.Position.X>=0 and i.Position.X<90
        and i.Position.Y>=0 and i.Position.Y<270 then
        lastPowerTouchStart={position=i.Position,time=os.clock()}
    end
end)
connections[#connections+1]=UIS.TouchEnded:Connect(function(i,g)
    record("end",i,g)
    if captureRequested and aimTouchStart and i.Position.X>=90
        and os.clock()-aimTouchStart.time<12 then
        local swipe=Vector2.new(i.Position.X-aimTouchStart.position.X,
            i.Position.Y-aimTouchStart.position.Y)
        if swipe.Magnitude>10 then
            lastAimSwipe={start=aimTouchStart.position,delta=swipe}
        end
        aimTouchStart=nil
    end
    local powerStart=lastPowerTouchStart
    if powerStart and os.clock()-powerStart.time<3 then lastPowerTouchStart=nil end
    if captureRequested and powerStart and os.clock()-powerStart.time<3
        and i.Position.Y-powerStart.position.Y>60 then
        captureStarted=true
        captureStartTime=os.clock()
        startMotionProbe(captureReference)
        local found=scan()
        startMotionProbe(found or captureReference)
        captureSnapshot("power-drag-released",found or captureReference)
        task.delay(1.5,function()
            if captureRequested then
                local settled=scan()
                finishCapture(settled or captureReference,"after-power-drag")
            end
        end)
    end
    if captureRequested and not captureStarted and captureAimSamples<3 then
        captureAimSamples=captureAimSamples+1
        local found=scan()
        if found then captureSnapshot("after-touch-"..captureAimSamples,found) end
    end
    if pendingPick then
        local slot=pendingPick
        pendingPick=nil
        local picked=pickFromScreen(i.Position)
        if picked then
            manual[slot]=picked
            manualPickLog[#manualPickLog+1]=slot.."="..picked:GetFullName().." touch="..tostring(i.Position)
            window:Notify({title="공 지정",content=slot..": "..picked.Name})
        else
            manualPickLog[#manualPickLog+1]=slot.."=NOT_FOUND touch="..tostring(i.Position)
            window:Notify({title="공 지정 실패",content="공 중심을 다시 누르세요."})
        end
        window:Show()
    end
end)
local lastMove=0
connections[#connections+1]=UIS.TouchMoved:Connect(function(i,g)
    if os.clock()-lastMove>.18 then lastMove=os.clock(); record("move",i,g) end
end)

diag:CreateSection({name="실제 샷 입력 조사"})
diag:CreateButton({name="다음 수동샷 입력 캡처",callback=function()
    captureRequested,captureStarted=true,false
    captureStartTime=nil
    captureAimSamples=0
    firstMotionReport=nil
    motionProbe=nil
    aimTouchStart=nil
    lastAimSwipe=nil
    table.clear(captureLog)
    local found=scan()
    if found then captureSnapshot("before-shot",found) end
    shotState:Set("캡처 중 · 평소처럼 조준하고 한 번 쳐 주세요")
    window:Hide()
end})
diag:CreateButton({name="샷 기록 복사 v21",callback=function()
    if captureRequested and #captureLog>0 then
        local found=scan()
        finishCapture(found or captureReference,"manual-copy")
    end
    local report=lastShotReport
    if not report and #captureLog>0 then
        report="[NEOHEE shot input capture - in progress]\n"..table.concat(captureLog,"\n")
    end
    if not report then
        window:Notify({title="기록 없음",content="먼저 한 번 조준하고 쳐 주세요."})
        return
    end
    local copy=type(setclipboard)=="function" and setclipboard
        or type(toclipboard)=="function" and toclipboard
    if copy then
        local ok=pcall(copy,report)
        if ok then
            window:Notify({title="복사 완료",content="채팅 입력창을 길게 눌러 붙여넣으세요."})
            return
        end
    end
    warn(report)
    window:Notify({title="복사 실패",content="실행기 콘솔에 기록을 출력했습니다."})
end})
diag:CreateText({name="촬영한 화면",text="영상에서 4구·흰/노란 수구·빨간 공 2개와 왼쪽 파워 바를 확인했습니다."})
diag:CreateText({name="공 탐색",text="FourBallBalls 그룹의 Ball1~Ball4를 우선 자동 인식합니다. 자동 탐색에 실패할 때만 아래 공 지정을 사용하세요."})
diag:CreateButton({name="현재 큐 방향 후보 복사",callback=function()
    local found,err=scan()
    local best,reason,candidates
    if found then best,reason,candidates=findCueVisual(found) end
    local lines={"[NEOHEE cue visual v21]", "cue="..config.cue,
        "result="..(best and best.part:GetFullName() or tostring(reason or err))}
    if lastVerifiedGuide then
        lines[#lines+1]=string.format("lastShotGuide angle=%.3f age=%.3fs endpointDistance=%.2f offset=%.1f group=%s",
            lastVerifiedGuide.angle,os.clock()-lastVerifiedGuide.time,
            lastVerifiedGuide.screenDistance,lastVerifiedGuide.screenOffset,
            lastVerifiedGuide.group and lastVerifiedGuide.group:GetFullName() or "none")
    end
    for i,c in ipairs(candidates or {}) do
        if i>12 then break end
        lines[#lines+1]=string.format("candidate %d angle=%.3f score=%s distance=%.1f gap=%s named=%s source=%s path=%s",
            i,c.angle,tostring(c.score),c.screenDistance,tostring(c.screenGap),tostring(c.named),
            tostring(c.source),c.part:GetFullName())
    end
    local named={}
    local camera=Workspace.CurrentCamera
    local ball=found and (config.cue=="노란색" and found.yellow[1] or found.white[1])
    local cuePoint=ball and camera and camera:WorldToViewportPoint(ball.part.Position)
    for _,part in ipairs(Workspace:GetDescendants()) do
        if part:IsA("BasePart") then
            local name=part:GetFullName():lower()
            if camera and (name:find("cue",1,true) or name:find("stick",1,true)
                or name:find("당구큐",1,true)) then
                local point,on=camera:WorldToViewportPoint(part.Position)
                local distance=cuePoint and Vector2.new(point.X-cuePoint.X,point.Y-cuePoint.Y).Magnitude or 9999
                named[#named+1]={part=part,distance=distance,visible=on,point=point}
            end
        end
    end
    table.sort(named,function(a,b) return a.distance<b.distance end)
    lines[#lines+1]="namedCueParts="..#named
    for i,item in ipairs(named) do
        if i>18 then break end
        lines[#lines+1]=string.format("raw %d path=%s size=%s screen=(%.1f,%.1f) distance=%.1f visible=%s",
            i,item.part:GetFullName(),tostring(item.part.Size),item.point.X,item.point.Y,
            item.distance,tostring(item.visible))
    end
    local nearby={}
    if camera and cuePoint then
        for _,part in ipairs(Workspace:GetDescendants()) do
            if part:IsA("BasePart") then
                local name=part:GetFullName():lower()
                if not name:find("map.",1,true) and not name:find("tablevisual",1,true)
                    and not name:find("playarea",1,true) and not name:find("cushion",1,true)
                    and not name:find("fourballballs",1,true) then
                    local s=part.Size
                    local length=math.max(s.X,s.Y,s.Z)
                    local thin=math.min(s.X,s.Y,s.Z)
                    if length>1 and length<15 and thin>.001 and length/thin>6 then
                        local point,on=camera:WorldToViewportPoint(part.Position)
                        if on then
                            local distance=Vector2.new(point.X-cuePoint.X,point.Y-cuePoint.Y).Magnitude
                            if distance<350 then
                                nearby[#nearby+1]={part=part,distance=distance,ratio=length/thin}
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(nearby,function(a,b) return a.distance<b.distance end)
    lines[#lines+1]="nearbyThinParts="..#nearby
    for i,item in ipairs(nearby) do
        if i>20 then break end
        lines[#lines+1]=string.format("thin %d distance=%.1f ratio=%.1f size=%s path=%s",
            i,item.distance,item.ratio,tostring(item.part.Size),item.part:GetFullName())
    end
    local view=Workspace:FindFirstChild("BilliardsView")
    if view then
        local visibleObjects={}
        for _,item in ipairs(view:GetDescendants()) do
            local n=item.Name:lower()
            if (item:IsA("Beam") or item:IsA("Trail") or item:IsA("BasePart"))
                and not n:find("table",1,true) and not n:find("cloth",1,true) then
                visibleObjects[#visibleObjects+1]=item
            end
        end
        lines[#lines+1]="viewVisualObjects="..#visibleObjects
        for i,item in ipairs(visibleObjects) do
            if i>30 then break end
            lines[#lines+1]="view "..i.." "..item.ClassName.." "..item:GetFullName()
        end
    end
    local guiCues={}
    for _,item in ipairs(pg:GetDescendants()) do
        if item:IsA("GuiObject") then
            local n=item.Name:lower()
            if n:find("cue",1,true) or n:find("aim",1,true)
                or n:find("guide",1,true) then guiCues[#guiCues+1]=item end
        end
    end
    lines[#lines+1]="cueGuiObjects="..#guiCues
    for i,item in ipairs(guiCues) do
        if i>20 then break end
        lines[#lines+1]=string.format("gui %d %s visible=%s pos=%s size=%s",
            i,item:GetFullName(),tostring(item.Visible),tostring(item.AbsolutePosition),tostring(item.AbsoluteSize))
    end
    local ui=pg:FindFirstChild("BilliardsUI")
    for _,guideName in ipairs({"ShotGuide","HintGuide"}) do
        local guide=ui and ui:FindFirstChild(guideName)
        if guide then
            lines[#lines+1]=guideName.." visible="..tostring(guide.Visible)
            local count=0
            for _,item in ipairs(guide:GetDescendants()) do
                if item:IsA("GuiObject") then
                    count=count+1
                    if count<=65 then
                        lines[#lines+1]=string.format("guide %s %s visible=%s pos=%s size=%s rotation=%.2f anchor=%s",
                            guideName,item:GetFullName(),tostring(item.Visible),
                            tostring(item.AbsolutePosition),tostring(item.AbsoluteSize),
                            item.Rotation,tostring(item.AnchorPoint))
                    end
                end
            end
            lines[#lines+1]=guideName.." guiCount="..count
        end
    end
    local report=table.concat(lines,"\n")
    warn(report)
    if type(setclipboard)=="function" then pcall(setclipboard,report) end
    window:Notify({title="큐 방향 조사",content=best and "후보 복사 완료" or "후보 미확정 · 결과 복사 완료"})
end})
diag:CreateButton({name="수동 공 지정 초기화",callback=function()
    for _,key in ipairs({"white","yellow","red1","red2"}) do manual[key]=nil end
    table.clear(manualPickLog)
    window:Notify({title="초기화 완료",content="공을 다시 자동 탐색합니다."})
end})
for _,item in ipairs({{"흰 공","white"},{"노란 공","yellow"},{"빨간 공 1","red1"},{"빨간 공 2","red2"}}) do
    diag:CreateButton({name=item[1].." 지정",callback=function()
        pendingPick=item[2]
        window:Hide()
    end})
end
diag:CreateButton({name="공 및 조작 경로 조사",callback=function()
    local found,err=scan()
    local lines={"[NEOHEE 4-ball diagnostic]", "placeId="..game.PlaceId, "universeId="..game.GameId,
        "cloth="..(found and found.cloth:GetFullName() or tostring(err))}
    if found then
        lines[#lines+1]=string.format("candidates white=%d yellow=%d red=%d",unpack(found.counts))
        lines[#lines+1]="activeGroup="..(found.group and found.group:GetFullName() or "none")
        lines[#lines+1]="clothSize="..tostring(found.cloth.Size)
        lines[#lines+1]=string.format("tablePlane=%s/%s up=%s planeSize=%s",found.frame.axisNames[found.frame.a],
            found.frame.axisNames[found.frame.b],found.frame.axisNames[found.frame.v],tostring(found.frame.size))
        for _,color in ipairs({"white","yellow","red"}) do
            for _,b in ipairs(found[color]) do
                lines[#lines+1]=color.."="..b.part:GetFullName().." pos="..tostring(b.part.Position)
                    .." local="..tostring(b.p).." radius="..string.format("%.4f",b.r)
            end
        end
        lines[#lines+1]="manualMode="..tostring(found.manual==true)
    end
    if lastPlan then
        lines[#lines+1]="lastPlan="..(lastPlan.partial and "first-red-only" or "two-red")
            .." angle="..string.format("%.4f",lastPlan.angle)
    end
    lines[#lines+1]="ownTurnPowerUI="..tostring(ownTurn())
    local bUI=pg:FindFirstChild("BilliardsUI")
    local power=bUI and bUI:FindFirstChild("Power")
    if power then
        local hit=power:FindFirstChild("Hit")
        for _,item in ipairs({power,hit}) do
            if item and item:IsA("GuiObject") then
                lines[#lines+1]=string.format("turnUI %s visible=%s size=%s pos=%s active=%s",
                    item:GetFullName(),tostring(item.Visible),tostring(item.AbsoluteSize),
                    tostring(item.AbsolutePosition),tostring(item.Active))
            end
        end
        local p=power.Parent
        while p and p~=pg do
            if p:IsA("GuiObject") then
                lines[#lines+1]="turnAncestor "..p:GetFullName().." visible="..tostring(p.Visible)
            elseif p:IsA("LayerCollector") then
                lines[#lines+1]="turnAncestor "..p:GetFullName().." enabled="..tostring(p.Enabled)
            end
            p=p.Parent
        end
    end
    if lastShotReport then lines[#lines+1]=lastShotReport end
    for _,entry in ipairs(manualPickLog) do lines[#lines+1]="manualPick="..entry end
    for _,g in ipairs(pg:GetDescendants()) do
        if g:IsA("GuiButton") and g.Visible and g:FindFirstAncestor("BilliardsUI") then
            local name=(g.Name.." "..(g:IsA("TextButton") and g.Text or "")):lower()
            local nearPowerBar=g.AbsolutePosition.X<Workspace.CurrentCamera.ViewportSize.X*.16
            if nearPowerBar or name:find("shoot") or name:find("power") or name:find("cue") or name:find("치기") or name:find("파워") then
                lines[#lines+1]="button="..g:GetFullName().." pos="..tostring(g.AbsolutePosition)
            end
        end
    end
    for _,v in ipairs(touchHistory) do lines[#lines+1]="touch="..v end
    lastReport=table.concat(lines,"\n")
    warn(lastReport)
    if type(setclipboard)=="function" then pcall(setclipboard,lastReport) end
    window:Notify({title="진단 완료",content="클립보드 또는 실행기 콘솔에서 결과를 확인하세요."})
end})
diag:CreateButton({name="기능 정지",callback=function()
    task.defer(function() if _G.NeoheeBilliardsStop then _G.NeoheeBilliardsStop() end end)
end})

_G.NeoheeBilliardsStop=function()
    for _,connection in ipairs(connections) do connection:Disconnect() end
    clear()
    screen:Destroy()
    pcall(function() window:Unload() end)
end
