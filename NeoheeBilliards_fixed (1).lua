--[[
    너희당구장 (NEOHEE BILLIARDS) - Rayfield Gen2
    공 힌트 / 공 에임봇(수동) / AI 자동샷

    출처: 게임 페이지 설명(4구, 3구 모드 / 3쿠션 태그)만 근거. 인스턴스 이름, 리모트, 물리 규칙은 확인된 값이 없음.
    값 분류
      CONFIRMED  - 런타임에서 직접 측정 (공 위치, 공 반지름 = Part 크기/2, 공 정지 여부)
      INFERRED   - 관례/이웃 값 기반, UI 설정 또는 Config 로 변경 가능 (이름 패턴, 색 기준, 테이블 비율 범위)
      OPEN       - 이 자료로는 확정 불가, 런타임 도구로 채움
                   * 샷 리모트 경로와 인자 구조        ("리모트 학습" 후 직접 샷 1회)
                   * 테이블 쿠션 경계                  ("모서리 지정" 또는 자동 추정 후 경계선 확인)
                   * 서버가 클라이언트 샷 인자를 신뢰하는지

    솔버 모델: 마찰/회전(스핀)/쿠션 감속 없는 이상 탄성 반사 + 동질량 탄성 충돌.
    맞은 적구는 이후 경로에서 사라진 것으로 취급. 게임 물리가 다르면 오차가 생김 (허용각 표시는 이 모델 기준).
    대상: 캐롬 계열(4구/3구/3쿠션). 포켓 게임(8볼 등)은 지원하지 않음.

    미검증: 인게임 실행 전. 문법/솔버는 이 환경에서 Python 포팅으로만 검증됨.

    진단 반영 (NEOHEE 4-ball diagnostic, placeId=87954951095483, universeId=10768615081)
      CONFIRMED (진단 로그 직접 확인, 이 플레이스 한정)
        * 공 이름 패턴 Workspace.FourBallBallsFourBallRoomN.BallK  (N은 런타임 값, 하드코딩 금지)
        * 천 Part 경로 Workspace.BilliardsView.ViewTable.PlayArea  (size 10.604 x 5.16, 두께 0.1724)
        * 공 반지름 0.1483 (Part Size.X/2)
        * Power UI 경로 Players.<이름>.PlayerGui.BilliardsUI.Power : 내 차례 Visible=true, 파워 드래그 후 false
        * 공 Velocity(v)는 샷 전후 전부 0 로그. 사용 불가, 위치 변화만 사용
      INFERRED
        * 수구 후보 색(흰/노랑). 진단 기준 white=1, yellow=1 → 자동 확정 안 함, '내 공' 직접 선택 필요
        * 4구 적구 = 빨강 색 판정 (진단 red=2)
      OPEN
        * 샷 리모트 경로와 인자 구조 (진단 로그에 리모트 캡처 없음, '리모트 학습' 필요)
        * 파워 드래그 거리 ↔ 힘 매핑 (미보정)
        * 빌드 해시 (미제공). 빌드가 바뀌면 경로/색/반지름 전부 재검증
        * 서버가 클라이언트 샷 인자를 신뢰하는지

    샷 판정: 리모트 호출 성공 != 샷 성공. 호출 후 공 위치가 MoveThreshold 이상 움직이면 '확인됨',
             VerifyTimeout 내 움직임이 없으면 '미확인'으로 기록하고 카운트하지 않음.
    차례 판정: Power UI Visible을 차례 신호로 사용 (관찰 기반, 추가 검증 필요). 자동샷은 차례일 때만 발사.
]]

local genv = (getgenv and getgenv()) or _G
if genv.__NeoheeBilliardsUnload then
    pcall(genv.__NeoheeBilliardsUnload)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

---------------------------------------------------------------------------
-- 환경
---------------------------------------------------------------------------
local Env = {
    hook = (hookmetamethod ~= nil) and (getnamecallmethod ~= nil) and (checkcaller ~= nil),
    newcclosure = newcclosure or function(f) return f end,
}

---------------------------------------------------------------------------
-- Config (INFERRED)
---------------------------------------------------------------------------
local Config = {
    CuePatterns = { "cue", "white", "수구", "흰" },
    MinBalls = 3,
    MaxBalls = 16,
    BallSizeMin = 0.3,
    BallSizeMax = 12,
    AspectMin = 1.5,   -- 실제 캐롬 테이블 비율(약 2:1)에서 가져온 범위. 게임이 다르면 모서리 지정 사용
    AspectMax = 2.6,
    LengthMinR = 40,   -- 테이블 길이(공 반지름 단위) 하한/상한. 실제 캐롬 테이블 약 90R
    LengthMaxR = 160,
    CushionPenalty = 0.25, -- INFERRED 선호도: 점수 = 허용각 / (1 + 0.25 x 쿠션 수)
    MoveThreshold = 0.05,  -- studs. 진단: 첫 움직임 약 0.27 (0.186s), 정지 노이즈 < 0.02
    VerifyTimeout = 3,     -- 샷 리모트 호출 후 움직임 확인 대기 (s)
    PlaceId = 87954951095483,   -- CONFIRMED (진단)
    ClothPath = "Workspace.BilliardsView.ViewTable.PlayArea", -- CONFIRMED (진단)
}

---------------------------------------------------------------------------
-- 상태
---------------------------------------------------------------------------
local State = {
    Alive = true,
    Hint = false,
    Aimbot = false,
    AutoShot = false,

    MinCushions = 0,
    AngleStep = 0.25,
    AngleOffset = 0,
    MinMargin = 0.05,
    MaxEvents = 16,
    TravelFactor = 6,
    CushionInset = 0,
    AutoBoundsMargin = 0,
    TableYaw = 0,
    ShowBounds = true,

    HintThickness = 12,      -- 공 반지름 대비 %
    HintTransparency = 30,
    HintColor = "초록",
    ShowContacts = true,

    AimSmooth = 12,
    CamDistance = 14,
    CamHeight = 8,

    Power = 50,
    ShotCooldown = 4,
    SettleSeconds = 0.6,

    DirIdx = 0,
    DirKind = "단위 방향 (Vector3)",
    PowerIdx = 0,
    PowerScale = 1,
    TargetDistance = 50,
    YawOffsetDeg = 0,
}

local Runtime = {
    Status = "대기",
    HookInstalled = false,
    ShotRemote = nil,
    ShotArgs = nil,
    OwnCall = false,
    Shots = 0,
    NextShot = 0,
    StillSince = nil,
    Dispatched = 0,        -- 리모트 호출 수 (성공 보장 아님)
    Pending = nil,         -- 호출 후 움직임 검증 대기 { t=, before= }
    CueConfirmed = false,  -- 수구가 사용자 확정 또는 후보 1개로 확정됐는지
    GroupInst = nil,       -- 스캔한 공 그룹 컨테이너 인스턴스
    GroupRescanAt = 0,
    Actions = {},          -- 게임이 보낸 최근 호출 인자 (첫 인자 문자열 = 액션명, 예: "shoot")
}
Runtime.PlaceOK = (game.PlaceId == Config.PlaceId)

local Learn = { active = false, counts = {}, byLabel = {} }
local Table = { origin = nil, c = 1, s = 0, umin = 0, umax = 0, vmin = 0, vmax = 0, source = "없음", y = 0 }
local Corner1, Corner2 = nil, nil
local Groups = {}
local Balls = {}             -- { {part=, label=, r=, color=} ... }
local CueIndex = nil
local ObjSet = {}            -- [index] = true
local Solution = nil
local Dirty = true
local LastPositions = {}
local Connections = {}
local Window, StatusText, CueDropdown, ObjDropdown, GroupDropdown, CandidateDropdown
local DirIdxInput, PowerIdxInput, DirKindDropdown
local OverlayFolder

---------------------------------------------------------------------------
-- 로그 (속도 제한, 분류)
---------------------------------------------------------------------------
local lastLog = {}
local function log(category, key, ...)
    local now = os.clock()
    if lastLog[key] and now - lastLog[key] < 5 then return end
    lastLog[key] = now
    print("[Billiards][" .. category .. "]", ...)
end

local function pathOf(inst)
    local parts = {}
    local cur = inst
    while cur and cur ~= game do
        table.insert(parts, 1, cur.Name)
        cur = cur.Parent
    end
    return table.concat(parts, ".")
end

local function ownTurnVisible()
    local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
    local ui = pg and pg:FindFirstChild("BilliardsUI")
    local pw = ui and ui:FindFirstChild("Power")
    return pw ~= nil and pw.Visible == true
end

local function snapshotPositions()
    local out = {}
    for i, b in ipairs(Balls) do
        if b.part.Parent then out[i] = b.part.Position end
    end
    return out
end

local function movedSince(before, thr)
    for i, b in ipairs(Balls) do
        local p0 = before[i]
        if p0 and b.part.Parent and (b.part.Position - p0).Magnitude > thr then return true end
    end
    return false
end

local function resolvePath(path)
    if type(path) ~= "string" or path == "" then return nil end
    local cur = game
    for seg in string.gmatch(path, "[^%.]+") do
        local nxt = cur:FindFirstChild(seg)
        if not nxt and cur == game then
            local ok, svc = pcall(game.GetService, game, seg)
            if ok then nxt = svc end
        end
        if not nxt then return nil end
        cur = nxt
    end
    return cur
end

local function describeArgs(args)
    local out = {}
    for i = 1, args.n do
        local a = args[i]
        local t = typeof(a)
        if t == "Instance" then
            out[#out + 1] = i .. ":Instance(" .. pathOf(a) .. ")"
        else
            local s = tostring(a)
            if #s > 40 then s = string.sub(s, 1, 40) .. "..." end
            out[#out + 1] = i .. ":" .. t .. "(" .. s .. ")"
        end
    end
    return table.concat(out, ", ")
end

---------------------------------------------------------------------------
-- 순수 수학: 캐롬 솔버 (테이블 좌표계, Vector2)
---------------------------------------------------------------------------
local EPS = 1e-9

-- others: { {id=, p=Vector2, r=} }, objSet: [id]=true, b: {umin,umax,vmin,vmax} (공 중심 가능 영역)
local function simulateShot(p, d, others, objSet, required, b, cueR, minCush, maxEvents, maxTravel)
    local active = {}
    for i = 1, #others do active[i] = true end
    local path = { p }
    local events = {}
    local cush, hits, travel, cushAtLast = 0, 0, 0, 0
    local contacts = {}

    local function result(ok, reason)
        return { ok = ok, reason = reason, path = path, events = events, cushions = cush, contacts = contacts, cushAtLast = cushAtLast }
    end

    if p.X < b.umin or p.X > b.umax or p.Y < b.vmin or p.Y > b.vmax then
        return result(false, "수구가 경계 밖")
    end

    for _ = 1, maxEvents do
        local tx, ty = math.huge, math.huge
        if d.X > EPS then tx = (b.umax - p.X) / d.X elseif d.X < -EPS then tx = (b.umin - p.X) / d.X end
        if d.Y > EPS then ty = (b.vmax - p.Y) / d.Y elseif d.Y < -EPS then ty = (b.vmin - p.Y) / d.Y end
        if tx < 0 then tx = 0 end
        if ty < 0 then ty = 0 end
        local tWall = math.min(tx, ty)

        local tBall, bi = math.huge, nil
        for i = 1, #others do
            if active[i] then
                local o = others[i]
                local rel = p - o.p
                local bb = d:Dot(rel)
                if bb < -1e-9 then
                    local D = cueR + o.r
                    local disc = bb * bb - (rel:Dot(rel) - D * D)
                    if disc >= 0 then
                        local t = -bb - math.sqrt(disc)
                        if t > 1e-7 and t < tBall then tBall, bi = t, i end
                    end
                end
            end
        end

        local t = math.min(tWall, tBall)
        if t == math.huge then return result(false, "정지") end
        if travel + t > maxTravel then
            path[#path + 1] = p + d * (maxTravel - travel)
            return result(false, "이동 한계")
        end

        p = p + d * t
        travel = travel + t
        path[#path + 1] = p

        if bi and tBall <= tWall then
            local o = others[bi]
            if not objSet[o.id] then return result(false, "비대상 공 접촉") end
            hits = hits + 1
            cushAtLast = cush
            active[bi] = false
            contacts[#contacts + 1] = o.id
            events[#events + 1] = { kind = "ball", p = p, id = o.id }
            if hits >= required then
                if cushAtLast >= minCush then return result(true, "성공") end
                return result(false, "쿠션 부족")
            end
            local n = (o.p - p).Unit
            local vt = d - n * d:Dot(n)
            if vt.Magnitude < 1e-3 then return result(false, "수구 정지") end
            d = vt.Unit
        else
            cush = cush + 1
            events[#events + 1] = { kind = "wall", p = p }
            if tx <= tWall + 1e-9 then d = Vector2.new(-d.X, d.Y) end
            if ty <= tWall + 1e-9 then d = Vector2.new(d.X, -d.Y) end
        end
    end
    return result(false, "이벤트 한도")
end

-- 각도를 0.step 간격으로 훑어 연속 성공 구간 중 가장 넓은 구간의 중앙을 반환
local function solveShot(cuePos, others, objSet, required, b, cueR, minCush, maxEvents, maxTravel, stepDeg)
    local n = math.floor(360 / stepDeg + 0.5)
    local ok = {}
    local any = false
    for k = 0, n - 1 do
        local a = math.rad(k * stepDeg)
        local r = simulateShot(cuePos, Vector2.new(math.cos(a), math.sin(a)), others, objSet, required, b, cueR, minCush, maxEvents, maxTravel)
        ok[k] = r.ok
        if r.ok then any = true end
    end
    if not any then return nil end

    local start
    for k = 0, n - 1 do
        if not ok[k] then start = k break end
    end
    if not start then return nil end

    local runs = {}
    local cur = nil
    for i = 1, n do
        local k = (start + i) % n
        if ok[k] then
            if not cur then
                cur = { start = k, len = 0 }
                runs[#runs + 1] = cur
            end
            cur.len = cur.len + 1
        else
            cur = nil
        end
    end
    if #runs == 0 then return nil end

    -- 허용각이 넓을수록, 쿠션이 적을수록 선호 (CushionPenalty는 INFERRED 선호도, 정확도 주장 아님)
    local best, bestScore, bestR, bestAngle, bestLen
    for _, run in ipairs(runs) do
        local centerIdx = run.start + (run.len - 1) / 2
        local a = math.rad((centerIdx % n) * stepDeg)
        local r = simulateShot(cuePos, Vector2.new(math.cos(a), math.sin(a)), others, objSet, required, b, cueR, minCush, maxEvents, maxTravel)
        if r.ok then
            local score = (run.len * stepDeg / 2) / (1 + Config.CushionPenalty * r.cushions)
            if not bestScore or score > bestScore then best, bestScore, bestR, bestAngle, bestLen = run, score, r, a, run.len end
        end
    end
    if not best then return nil end
    local angle, r = bestAngle, bestR
    return {
        angle = angle,
        marginDeg = bestLen * stepDeg / 2,
        cushions = r.cushions,
        path = r.path,
        events = r.events,
        contacts = r.contacts,
    }
end

---------------------------------------------------------------------------
-- 테이블 좌표계
---------------------------------------------------------------------------
local function toTable(w)
    local dx, dz = w.X - Table.origin.X, w.Z - Table.origin.Z
    return Vector2.new(dx * Table.c + dz * Table.s, -dx * Table.s + dz * Table.c)
end

local function toWorld(u, v, y)
    return Vector3.new(Table.origin.X + u * Table.c - v * Table.s, y, Table.origin.Z + u * Table.s + v * Table.c)
end

local function dirToWorld(du, dv)
    return Vector3.new(du * Table.c - dv * Table.s, 0, du * Table.s + dv * Table.c)
end

---------------------------------------------------------------------------
-- 공 스캔
---------------------------------------------------------------------------
local function insideCharacter(inst)
    local cur = inst
    while cur and cur ~= workspace do
        if cur:IsA("Model") and Players:GetPlayerFromCharacter(cur) then return true end
        cur = cur.Parent
    end
    return false
end

local function isBallPart(p)
    if not p:IsA("BasePart") then return false end
    local s = p.Size
    if s.X < Config.BallSizeMin or s.X > Config.BallSizeMax then return false end
    if math.abs(s.X - s.Y) > 0.02 * s.X or math.abs(s.Y - s.Z) > 0.02 * s.X then return false end
    if p:IsA("Part") then return p.Shape == Enum.PartType.Ball end
    return p:IsA("MeshPart")
end

local function scanGroups()
    local cand = {}
    local n = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        n = n + 1
        if n % 3000 == 0 then task.wait() end
        if isBallPart(d) and not (OverlayFolder and d:IsDescendantOf(OverlayFolder)) and not insideCharacter(d) then
            cand[#cand + 1] = d
        end
    end

    local function groupBy(keyOf)
        local g = {}
        for _, p in ipairs(cand) do
            local k = keyOf(p)
            if k then
                local t = g[k]
                if not t then t = {} g[k] = t end
                t[#t + 1] = p
            end
        end
        local out = {}
        for k, list in pairs(g) do
            local freq, bestKey, bestCount = {}, nil, 0
            for _, p in ipairs(list) do
                local key = math.floor(p.Size.X * 100 + 0.5)
                freq[key] = (freq[key] or 0) + 1
                if freq[key] > bestCount then bestKey, bestCount = key, freq[key] end
            end
            local same = {}
            for _, p in ipairs(list) do
                if math.floor(p.Size.X * 100 + 0.5) == bestKey then same[#same + 1] = p end
            end
            if #same >= Config.MinBalls and #same <= Config.MaxBalls then
                out[#out + 1] = { key = k, balls = same }
            end
        end
        return out
    end

    local groups = groupBy(function(p) return p.Parent end)
    if #groups == 0 then groups = groupBy(function(p) return p.Parent and p.Parent.Parent end) end
    return groups
end

local function centroid(list)
    local sum = Vector3.zero
    for _, p in ipairs(list) do sum = sum + p.Position end
    return sum / #list
end

local function colorString(c)
    return string.format("%d,%d,%d", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function isWhiteish(c) return c.R > 0.85 and c.G > 0.85 and c.B > 0.7 end
local function isReddish(c) return c.R > 0.6 and c.G < 0.45 and c.B < 0.45 end
local function isYellowish(c) return c.R > 0.75 and c.G > 0.65 and c.B < 0.45 end

local function nameIsCue(name)
    local l = string.lower(name)
    for _, p in ipairs(Config.CuePatterns) do
        if string.find(l, p, 1, true) then return true end
    end
    return false
end

local function labelFor(i)
    local b = Balls[i]
    return i .. ". " .. b.part.Name .. " (" .. colorString(b.color) .. ")"
end

local function applyBallSelection(groupEntry)
    Runtime.GroupInst = groupEntry.key
    Balls = {}
    table.sort(groupEntry.balls, function(a, b)
        if a.Name ~= b.Name then return a.Name < b.Name end
        return pathOf(a) < pathOf(b)
    end)
    for i, p in ipairs(groupEntry.balls) do
        Balls[i] = { part = p, r = p.Size.X / 2, color = p.Color }
    end
    CueIndex = nil
    local whites, yellows = {}, {}
    for i, b in ipairs(Balls) do
        if nameIsCue(b.part.Name) then CueIndex = CueIndex or i end
        if isWhiteish(b.color) then whites[#whites + 1] = i end
        if isYellowish(b.color) then yellows[#yellows + 1] = i end
    end
    if CueIndex then
        Runtime.CueConfirmed = true     -- 이름 패턴 일치 (INFERRED)
    else
        local cands = {}
        for _, i in ipairs(whites) do cands[#cands + 1] = i end
        for _, i in ipairs(yellows) do cands[#cands + 1] = i end
        CueIndex = cands[1] or 1
        -- 흰/노랑 후보가 2개 이상이면 자동 확정하지 않음 (진단: white=1, yellow=1)
        Runtime.CueConfirmed = (#cands == 1)
    end

    ObjSet = {}
    local reds = {}
    for i, b in ipairs(Balls) do
        if i ~= CueIndex and isReddish(b.color) then reds[#reds + 1] = i end
    end
    if #reds >= 2 then
        for _, i in ipairs(reds) do ObjSet[i] = true end
    else
        for i = 1, #Balls do
            if i ~= CueIndex then ObjSet[i] = true end
        end
    end
    Dirty = true
end

local function refreshBallDropdowns()
    local options, objLabels = {}, {}
    for i = 1, #Balls do
        options[#options + 1] = labelFor(i)
        if ObjSet[i] then objLabels[#objLabels + 1] = labelFor(i) end
    end
    if CueDropdown and CueIndex then
        CueDropdown:Refresh(options)
        CueDropdown:Set(labelFor(CueIndex), true)
    end
    if ObjDropdown then
        ObjDropdown:Refresh(options)
        ObjDropdown:Set(objLabels, true)
    end
end

local function pickCueByColor(mode)
    if mode == "자동" or #Balls == 0 then return end
    local want = (mode == "흰색") and isWhiteish or isYellowish
    local idx
    for i, b in ipairs(Balls) do
        if not idx and want(b.color) then idx = i end
    end
    if not idx then
        Runtime.Status = "수구 색 '" .. mode .. "' 공을 찾지 못함 (색 판정 실패)"
        return
    end
    CueIndex = idx
    Runtime.CueConfirmed = true
    ObjSet = {}
    local reds = {}
    for i, b in ipairs(Balls) do
        if i ~= CueIndex and isReddish(b.color) then reds[#reds + 1] = i end
    end
    if #reds >= 2 then
        for _, i in ipairs(reds) do ObjSet[i] = true end
    else
        for i = 1, #Balls do
            if i ~= CueIndex then ObjSet[i] = true end
        end
    end
    Dirty = true
    refreshBallDropdowns()
end

local function chooseGroup(notify)
    Groups = scanGroups()
    if #Groups == 0 then
        Balls = {}
        CueIndex = nil
        Runtime.Status = "공 그룹을 찾지 못함 (캐롬 공 3~16개, 같은 크기 구체)"
        if notify then notify("스캔", "공 그룹 없음. 게임 방에 입장했는지, 공이 구체 Part/MeshPart인지 확인") end
        return
    end
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local from = root and root.Position or (workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position) or Vector3.zero
    local best, bestD
    for _, g in ipairs(Groups) do
        local d = (centroid(g.balls) - from).Magnitude
        if not bestD or d < bestD then best, bestD = g, d end
    end
    applyBallSelection(best)
    refreshBallDropdowns()
    local labels, bestLabel = {}, nil
    for _, g in ipairs(Groups) do
        local lb = pathOf(g.key) .. " [" .. #g.balls .. "]"
        labels[#labels + 1] = lb
        if g == best then bestLabel = lb end
    end
    if GroupDropdown then
        GroupDropdown:Refresh(labels)
        if bestLabel then GroupDropdown:Set(bestLabel, true) end
    end
    if notify then notify("스캔", #Groups .. "개 그룹, 가장 가까운 그룹 선택 (공 " .. #Balls .. "개). 수구/적구 선택을 확인") end
end

---------------------------------------------------------------------------
-- 경계 (공 중심이 갈 수 있는 영역)
---------------------------------------------------------------------------
local function rayFromScreenCenter()
    local cam = workspace.CurrentCamera
    local vp = cam.ViewportSize
    return cam:ViewportPointToRay(vp.X / 2, vp.Y / 2)
end

local function exclusionList()
    local list = {}
    for _, b in ipairs(Balls) do list[#list + 1] = b.part end
    if OverlayFolder then list[#list + 1] = OverlayFolder end
    if LocalPlayer.Character then list[#list + 1] = LocalPlayer.Character end
    return list
end

local function aimPoint()
    local ray = rayFromScreenCenter()
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = exclusionList()
    local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
    return hit and hit.Position or nil
end

local function plausibleBounds(lenU, lenV, r)
    local long, short = math.max(lenU, lenV), math.min(lenU, lenV)
    if short <= 0 then return false end
    local aspect = long / short
    return aspect >= Config.AspectMin and aspect <= Config.AspectMax
        and long >= Config.LengthMinR * r and long <= Config.LengthMaxR * r
end

local function computeBounds()
    local cue = CueIndex and Balls[CueIndex]
    if not cue then return false end
    local r = cue.r

    if Corner1 and Corner2 then
        local yaw = math.rad(State.TableYaw)
        Table.origin, Table.c, Table.s = Corner1, math.cos(yaw), math.sin(yaw)
        local p2 = toTable(Corner2)
        Table.umin, Table.umax = math.min(0, p2.X), math.max(0, p2.X)
        Table.vmin, Table.vmax = math.min(0, p2.Y), math.max(0, p2.Y)
        Table.y = cue.part.Position.Y
        Table.source = "모서리 지정"
        if not plausibleBounds(Table.umax - Table.umin, Table.vmax - Table.vmin, r) then
            log("config", "cornerplaus", "지정한 모서리 크기/비율이 캐롬 테이블 범위를 벗어남 (그대로 사용)")
        end
        return true
    end

    local part = resolvePath(Config.ClothPath)
    local fromPath = part ~= nil
    if not (part and part:IsA("BasePart")) then
        part = nil
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = exclusionList()
        local pos = cue.part.Position
        local hit = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -40, 0), params)
        if hit and hit.Instance and hit.Instance:IsA("BasePart") then part = hit.Instance end
    end
    if not part then
        Table.source = "자동 실패: 천 Part 없음 (경로 없음, 수구 아래 레이 실패)"
        return false
    end
    local cf, size = part.CFrame, part.Size
    if math.abs(cf.UpVector.Y) < 0.99 then
        Table.source = "자동 실패: 아래 Part가 수평이 아님 (" .. part.Name .. ")"
        return false
    end
    local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
    if right.Magnitude < 1e-3 then return false end
    right = right.Unit
    local m = State.AutoBoundsMargin
    local lu, lv = size.X - 2 * m, size.Z - 2 * m
    if not plausibleBounds(lu, lv, r) then
        Table.source = "자동 거부: " .. part.Name .. " 크기/비율이 테이블답지 않음 (모서리 지정 필요)"
        return false
    end
    Table.origin = cf.Position
    Table.c, Table.s = right.X, right.Z
    Table.umin, Table.umax = -lu / 2, lu / 2
    Table.vmin, Table.vmax = -lv / 2, lv / 2
    Table.y = cue.part.Position.Y
    Table.source = (fromPath and "진단 경로: " or "자동 추정: ") .. part.Name
    return true
end

---------------------------------------------------------------------------
-- 풀 해결 + 정지 판정
---------------------------------------------------------------------------
local function positionsChanged()
    local moved = false
    for i, b in ipairs(Balls) do
        local p = b.part.Position
        local last = LastPositions[i]
        if not last or (p - last).Magnitude > 0.02 then moved = true end
        LastPositions[i] = p
    end
    return moved
end

local function groupStillValid()
    local g = Runtime.GroupInst
    if #Balls == 0 or not g or not g.Parent then return false end
    for _, b in ipairs(Balls) do
        if not b.part:IsDescendantOf(g) then return false end
    end
    return true
end

local function solveNow()
    local cue = CueIndex and Balls[CueIndex]
    if not cue or not cue.part.Parent then Solution = nil return end
    if not computeBounds() then Solution = nil return end

    local r = cue.r
    local inset = r + State.CushionInset
    local b = {
        umin = Table.umin + inset, umax = Table.umax - inset,
        vmin = Table.vmin + inset, vmax = Table.vmax - inset,
    }
    if b.umax <= b.umin or b.vmax <= b.vmin then
        Table.source = Table.source .. " / 경계가 공 크기보다 작음"
        Solution = nil
        return
    end

    local others, required = {}, 0
    for i, ball in ipairs(Balls) do
        if i ~= CueIndex and ball.part.Parent then
            local w = ball.part.Position
            others[#others + 1] = { id = i, p = toTable(w), r = ball.r }
            if ObjSet[i] then required = required + 1 end
        end
    end
    if required == 0 then Solution = nil Runtime.Status = "적구가 선택되지 않음" return end

    local diag = math.sqrt((b.umax - b.umin) ^ 2 + (b.vmax - b.vmin) ^ 2)
    local sol = solveShot(toTable(cue.part.Position), others, ObjSet, required, b, r,
        State.MinCushions, State.MaxEvents, diag * State.TravelFactor, State.AngleStep)
    if not sol then Solution = nil return end
    sol.cueY = cue.part.Position.Y
    sol.stamp = os.clock()
    Solution = sol
end

local function finalDirection()
    if not Solution then return nil end
    local a = Solution.angle + math.rad(State.AngleOffset)
    return dirToWorld(math.cos(a), math.sin(a))
end

---------------------------------------------------------------------------
-- 오버레이 (힌트)
---------------------------------------------------------------------------
local COLORS = {
    ["초록"] = Color3.fromRGB(80, 255, 120),
    ["빨강"] = Color3.fromRGB(255, 80, 80),
    ["하양"] = Color3.fromRGB(255, 255, 255),
    ["하늘"] = Color3.fromRGB(90, 200, 255),
}

local Pools = { line = {}, sphere = {}, bound = {} }

local function getPart(kind, i)
    local part = Pools[kind][i]
    if part and part.Parent then return part end
    part = Instance.new("Part")
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = false
    part.Material = Enum.Material.Neon
    if kind == "sphere" then part.Shape = Enum.PartType.Ball end
    part.Parent = OverlayFolder
    Pools[kind][i] = part
    return part
end

local function hideFrom(kind, from)
    local pool = Pools[kind]
    for i = from, #pool do
        if pool[i] then pool[i].Transparency = 1 end
    end
end

local function drawSegment(kind, i, a, b, thickness, color, transparency)
    local len = (b - a).Magnitude
    if len < 1e-3 then return false end
    local part = getPart(kind, i)
    part.Size = Vector3.new(thickness, thickness, len)
    part.CFrame = CFrame.lookAt((a + b) / 2, b)
    part.Color = color
    part.Transparency = transparency
    return true
end

local function renderOverlay()
    local cue = CueIndex and Balls[CueIndex]
    if not (State.Hint and Solution and cue and Runtime.StillSince) then
        hideFrom("line", 1) hideFrom("sphere", 1) hideFrom("bound", 1)
        return
    end
    local y = Solution.cueY
    local thickness = math.max(cue.r * State.HintThickness / 100, 0.02)
    local color = COLORS[State.HintColor] or COLORS["초록"]
    local transp = State.HintTransparency / 100

    -- 첫 구간은 미세 조정 각도를 반영한 방향으로 그린다
    local path = Solution.path
    local dirW = finalDirection()
    local n = 0
    local start = toWorld(path[1].X, path[1].Y, y)
    local firstEnd = toWorld(path[2].X, path[2].Y, y)
    local firstLen = (firstEnd - start).Magnitude
    n = n + 1
    drawSegment("line", n, start, start + dirW * firstLen, thickness, color, transp)
    for k = 2, #path - 1 do
        local a = toWorld(path[k].X, path[k].Y, y)
        local b = toWorld(path[k + 1].X, path[k + 1].Y, y)
        n = n + 1
        if not drawSegment("line", n, a, b, thickness, color, transp) then n = n - 1 end
    end
    hideFrom("line", n + 1)

    local s = 0
    if State.ShowContacts then
        for _, ev in ipairs(Solution.events) do
            if ev.kind == "ball" then
                s = s + 1
                local part = getPart("sphere", s)
                part.Size = Vector3.new(cue.r * 2, cue.r * 2, cue.r * 2)
                part.CFrame = CFrame.new(toWorld(ev.p.X, ev.p.Y, y))
                part.Color = color
                part.Transparency = math.min(transp + 0.5, 0.95)
            end
        end
    end
    hideFrom("sphere", s + 1)

    if State.ShowBounds and Table.origin then
        local inset = cue.r + State.CushionInset
        local u0, u1 = Table.umin + inset, Table.umax - inset
        local v0, v1 = Table.vmin + inset, Table.vmax - inset
        local corners = { toWorld(u0, v0, y), toWorld(u1, v0, y), toWorld(u1, v1, y), toWorld(u0, v1, y) }
        for i = 1, 4 do
            drawSegment("bound", i, corners[i], corners[i % 4 + 1], thickness * 0.5, Color3.fromRGB(255, 200, 60), 0.5)
        end
    else
        hideFrom("bound", 1)
    end
end

---------------------------------------------------------------------------
-- 에임봇 (수동): 카메라를 솔버 방향으로 정렬
---------------------------------------------------------------------------
local Cam = { saved = nil, active = false }

local function releaseCamera()
    if Cam.active then
        local cam = workspace.CurrentCamera
        if cam then cam.CameraType = Cam.saved or Enum.CameraType.Custom end
        Cam.active = false
        Cam.saved = nil
    end
end

local function aimCamera(dt)
    local cue = CueIndex and Balls[CueIndex]
    local dirW = finalDirection()
    if not (cue and dirW) then return end
    local cam = workspace.CurrentCamera
    if not Cam.active then
        Cam.saved = cam.CameraType
        cam.CameraType = Enum.CameraType.Scriptable
        Cam.active = true
    end
    local cuePos = cue.part.Position
    local eye = cuePos - dirW * State.CamDistance + Vector3.new(0, State.CamHeight, 0)
    local target = CFrame.lookAt(eye, cuePos + dirW * 20)
    local alpha = State.AimSmooth <= 0 and 1 or (1 - math.exp(-State.AimSmooth * dt))
    cam.CFrame = cam.CFrame:Lerp(target, alpha)
end

---------------------------------------------------------------------------
-- 샷 리모트 (OPEN: 학습 + 매핑)
---------------------------------------------------------------------------
local function installHook()
    if not Env.hook then return false end
    local old
    old = hookmetamethod(game, "__namecall", Env.newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if (method == "FireServer" or method == "InvokeServer")
            and not Runtime.OwnCall and typeof(self) == "Instance"
            and (self.ClassName == "RemoteEvent" or self.ClassName == "RemoteFunction")
            and not checkcaller() then

            if Learn.active then
                local rec = Learn.counts[self]
                if not rec then rec = { n = 0 } Learn.counts[self] = rec end
                rec.n = rec.n + 1
                local a = table.pack(...)
                rec.args = a
                rec.byAction = rec.byAction or {}
                if type(a[1]) == "string" then rec.byAction[a[1]] = a end
            end
            if self == Runtime.ShotRemote then
                local a = table.pack(...)
                if type(a[1]) == "string" then Runtime.Actions[a[1]] = a end
                if type(a[1]) ~= "string" or a[1] == "shoot" then Runtime.ShotArgs = a end
            end
        end
        return old(self, ...)
    end))
    return true
end

local function directionArgument(kind, dirW, cuePos)
    if kind == "단위 방향 (Vector3)" then
        return dirW
    elseif kind == "목표 지점 (Vector3)" then
        return cuePos + dirW * State.TargetDistance
    elseif kind == "CFrame lookAt" then
        return CFrame.lookAt(cuePos, cuePos + dirW)
    elseif kind == "Yaw 각도 (deg)" then
        return math.deg(math.atan2(dirW.X, dirW.Z)) + State.YawOffsetDeg
    elseif kind == "Yaw 라디안" then
        return math.atan2(dirW.X, dirW.Z) + math.rad(State.YawOffsetDeg)
    end
    return nil
end

local function isTableTemplate(a)
    return a ~= nil and type(a[1]) == "string" and type(a[2]) == "table"
end

local function fireShot()
    if not Runtime.ShotRemote then return false, "샷 리모트 미설정" end
    if not Runtime.ShotArgs then return false, "샷 인자 템플릿 없음: 리모트 설정 후 직접 샷 1회 필요" end
    if Runtime.Pending then return false, "이전 샷 검증 대기 중" end
    if not Runtime.CueConfirmed then return false, "수구 미확정: '내 공 (수구)'에서 직접 선택" end
    local cue = CueIndex and Balls[CueIndex]
    local dirW = finalDirection()
    if not (cue and dirW) then return false, "해 없음" end
    if not groupStillValid() then return false, "공 그룹 변경/제거: 재스캔 필요" end

    local tpl = Runtime.ShotArgs
    local out = table.pack(table.unpack(tpl, 1, tpl.n))
    local val = directionArgument(State.DirKind, dirW, cue.part.Position)
    if val == nil then return false, "알 수 없는 방향 종류" end
    if isTableTemplate(tpl) then
        if type(val) ~= "number" then return false, "테이블 angle에는 'Yaw 각도 (deg)' 또는 'Yaw 라디안' 종류 필요" end
        local tbl = {}
        for k, v in pairs(tpl[2]) do tbl[k] = v end
        if tbl.angle == nil or tbl.power == nil or tbl.turnId == nil then
            return false, "테이블 인자 키 부족 (angle/power/turnId 필요)"
        end
        local latest = Runtime.Actions["shoot"]
        if latest and type(latest[2]) == "table" and latest[2].turnId ~= nil then
            tbl.turnId = latest[2].turnId
        end
        tbl.angle = val
        tbl.power = State.Power * State.PowerScale
        out[2] = tbl
    else
        if State.DirIdx < 1 or State.DirIdx > tpl.n then return false, "방향 인자 번호가 템플릿 범위 밖" end
        out[State.DirIdx] = val
        if State.PowerIdx >= 1 and State.PowerIdx <= out.n then
            if type(out[State.PowerIdx]) ~= "number" then return false, "파워 인자가 숫자가 아님" end
            out[State.PowerIdx] = State.Power * State.PowerScale
        end
    end

    local before = snapshotPositions()
    Runtime.OwnCall = true
    local ok, err = pcall(function()
        if Runtime.ShotRemote.ClassName == "RemoteFunction" then
            Runtime.ShotRemote:InvokeServer(table.unpack(out, 1, out.n))
        else
            Runtime.ShotRemote:FireServer(table.unpack(out, 1, out.n))
        end
    end)
    Runtime.OwnCall = false
    if not ok then return false, "리모트 호출 실패: " .. tostring(err) end
    Runtime.Dispatched = Runtime.Dispatched + 1
    Runtime.Pending = { t = os.clock(), before = before }
    return true
end

local function verifyPending()
    local pend = Runtime.Pending
    if not pend then return end
    if movedSince(pend.before, Config.MoveThreshold) then
        Runtime.Pending = nil
        Runtime.Shots = Runtime.Shots + 1
        Runtime.StillSince = nil
        Dirty = true
        Runtime.Status = "샷 확인됨: 공 움직임 감지"
    elseif os.clock() - pend.t >= Config.VerifyTimeout then
        Runtime.Pending = nil
        Runtime.Status = string.format("샷 미확인: 호출 후 %ds 동안 공 움직임 없음 (리모트/인자/차례 확인. 테이블 템플릿이면 게임 샷 1회로 turnId 갱신)", Config.VerifyTimeout)
        log("runtime", "verify", "샷 미확인: 리모트 호출은 됐지만 공 움직임 없음")
    end
end

local function suggestMapping(args)
    local dirIdx, dirKind, powerIdx
    for i = 1, args.n do
        local a = args[i]
        if typeof(a) == "Vector3" and not dirIdx then
            if math.abs(a.Magnitude - 1) < 0.05 then dirIdx, dirKind = i, "단위 방향 (Vector3)"
            else dirIdx, dirKind = i, "목표 지점 (Vector3)" end
        elseif typeof(a) == "CFrame" and not dirIdx then
            dirIdx, dirKind = i, "CFrame lookAt"
        end
    end
    for i = 1, args.n do
        if type(args[i]) == "number" and i ~= dirIdx and not powerIdx then powerIdx = i end
    end
    return dirIdx, dirKind, powerIdx
end

local function serializeValue(v)
    local t = typeof(v)
    if t == "nil" then return "nil" end
    if t == "number" then return string.format("%.17g", v) end
    if t == "string" then
        if #v > 200 then return '"' .. string.sub(v, 1, 200) .. '..."(len=' .. #v .. ')' end
        return '"' .. v .. '"(len=' .. #v .. ')'
    end
    if t == "boolean" then return tostring(v) end
    if t == "Vector3" then return string.format("Vector3(%.9g, %.9g, %.9g) mag=%.9g", v.X, v.Y, v.Z, v.Magnitude) end
    if t == "Vector2" then return string.format("Vector2(%.9g, %.9g) mag=%.9g", v.X, v.Y, v.Magnitude) end
    if t == "CFrame" then
        local p, l, u = v.Position, v.LookVector, v.UpVector
        return string.format("CFrame(pos=%.9g,%.9g,%.9g look=%.9g,%.9g,%.9g up=%.9g,%.9g,%.9g)",
            p.X, p.Y, p.Z, l.X, l.Y, l.Z, u.X, u.Y, u.Z)
    end
    if t == "Color3" then return string.format("Color3(%.6g, %.6g, %.6g)", v.R, v.G, v.B) end
    if t == "Instance" then return "Instance(" .. pathOf(v) .. ") class=" .. v.ClassName end
    if t == "table" then
        local parts, n = {}, 0
        for k, x in pairs(v) do
            n = n + 1
            if n <= 8 then parts[#parts + 1] = tostring(k) .. "=" .. typeof(x) end
        end
        return "table(count=" .. n .. "){" .. table.concat(parts, ", ") .. "}"
    end
    return t .. "(" .. tostring(v) .. ")"
end

local function buildLearnReport(list, secs)
    local lines = {}
    local function add(s) lines[#lines + 1] = s end
    add("[NEOHEE remote-learn]")
    add("placeId=" .. tostring(game.PlaceId) .. " universeId=" .. tostring(game.GameId)
        .. " placeMatch=" .. tostring(game.PlaceId == Config.PlaceId))
    add("learnSeconds=" .. tostring(secs) .. " hookInstalled=" .. tostring(Runtime.HookInstalled))
    add("capturedRemotes=" .. #list)
    add("class: 호출 캡처=CONFIRMED(이 세션 실제 호출). 매핑 제안=INFERRED(Vector3/숫자 인자 기준). 서버 수용 여부=OPEN.")
    add("currentShotRemote=" .. (Runtime.ShotRemote and pathOf(Runtime.ShotRemote) or "none"))
    if #list == 0 then
        add("result=no_calls")
        return table.concat(lines, "\n")
    end
    for idx, item in ipairs(list) do
        if idx > 8 then break end
        local r, rec = item.r, item.rec
        add(string.format("[remote %d] path=%s class=%s calls=%d", idx, pathOf(r), r.ClassName, rec.n))
        for i = 1, rec.args.n do
            add(string.format("  arg%d: %s", i, serializeValue(rec.args[i])))
        end
        local di, dk, pi = suggestMapping(rec.args)
        add(string.format("  suggest(INFERRED): dirIdx=%s dirKind=%s powerIdx=%s",
            tostring(di), tostring(dk), tostring(pi)))
    end
    return table.concat(lines, "\n")
end

local function copyToClipboard(text)
    local fn = setclipboard or toclipboard
    if type(fn) ~= "function" then return false end
    return (pcall(fn, text))
end

local function learnRemotes(seconds, notify)
    if not Runtime.HookInstalled then
        notify("후킹 불가", "hookmetamethod/getnamecallmethod/checkcaller 없음: 리모트 학습과 자동샷 불가")
        return
    end
    Learn.counts = {}
    Learn.report = nil
    Learn.active = true
    notify("학습 중", seconds .. "초 동안 샷을 정확히 1번만 직접 치세요")
    task.delay(seconds, function()
        Learn.active = false
        local list = {}
        for r, rec in pairs(Learn.counts) do list[#list + 1] = { r = r, rec = rec } end
        table.sort(list, function(a, b) return a.rec.n < b.rec.n end)
        Learn.report = buildLearnReport(list, seconds)
        print(Learn.report)
        Learn.byLabel = {}
        local options = {}
        for i = 1, math.min(#list, 8) do
            local item = list[i]
            local label = pathOf(item.r) .. "  x" .. item.rec.n
            Learn.byLabel[label] = item
            options[#options + 1] = label
            print("[Billiards][learn]", label, "| 마지막 인자:", describeArgs(item.rec.args))
        end
        if #options == 0 then notify("학습 종료", "캡처된 리모트 호출 없음") return end
        if CandidateDropdown then CandidateDropdown:Refresh(options) end
        notify("학습 종료", #options .. "개 후보 (호출 횟수 적은 순). 샷 1회에 1번 불리는 것이 샷 리모트일 가능성이 높음 (추정). 콘솔에 인자 출력됨")
    end)
end

---------------------------------------------------------------------------
-- 메인 루프
---------------------------------------------------------------------------
local lastTick = 0
Connections.render = RunService.RenderStepped:Connect(function(dt)
    if not State.Alive then return end
    local active = State.Hint or State.Aimbot or State.AutoShot
    if not active then
        if Cam.active then releaseCamera() end
        renderOverlay()
        return
    end

    local now = os.clock()
    if now - lastTick >= 0.066 then
        lastTick = now
        local ok, err = pcall(function()
            if #Balls > 0 and not groupStillValid() then
                Balls, CueIndex, Solution, Dirty = {}, nil, nil, false
                Runtime.StillSince = nil
                Runtime.Pending = nil
                Runtime.Status = "공 그룹 변경/제거 감지: 재스캔"
                if os.clock() >= Runtime.GroupRescanAt then
                    Runtime.GroupRescanAt = os.clock() + 3
                    task.spawn(chooseGroup)
                end
                return
            end
            local moved = positionsChanged()
            if moved then
                Runtime.StillSince = nil
            elseif not Runtime.StillSince then
                Runtime.StillSince = now
            end
            local settled = Runtime.StillSince and (now - Runtime.StillSince) >= 0.25
            if Dirty or (settled and (not Solution or Solution.stamp < Runtime.StillSince)) then
                Dirty = false
                if #Balls > 0 then solveNow() end
                if Solution then
                    Runtime.Status = string.format("해 있음: 허용각 ±%.2f°, 쿠션 %d, 경계=%s", Solution.marginDeg, Solution.cushions, Table.source)
                else
                    Runtime.Status = "해 없음 (" .. Table.source .. ")"
                end
            end
        end)
        if not ok then log("runtime", "tick", err) end
    end

    local ok2, err2 = pcall(function()
        renderOverlay()
        if State.Aimbot and Solution then aimCamera(dt) elseif Cam.active then releaseCamera() end
    end)
    if not ok2 then log("runtime", "render", err2) end
end)

task.spawn(function()
    while State.Alive do
        task.wait(0.2)
        verifyPending()
        if State.AutoShot and Solution and not Runtime.Pending then
            local now = os.clock()
            local still = Runtime.StillSince and (now - Runtime.StillSince) >= State.SettleSeconds
            if not Runtime.PlaceOK then
                Runtime.Status = "자동샷 차단: 플레이스 ID 불일치 (진단 " .. Config.PlaceId .. ")"
            elseif not Runtime.CueConfirmed then
                Runtime.Status = "자동샷 대기: 수구 미확정 ('내 공' 선택 필요)"
            elseif not ownTurnVisible() then
                Runtime.Status = "자동샷 대기: 내 차례 아님 (Power UI 숨김)"
            elseif still and now >= Runtime.NextShot and Solution.marginDeg >= State.MinMargin then
                local ok, res, err = pcall(fireShot)
                if ok and res then
                    Runtime.NextShot = now + State.ShotCooldown
                    Runtime.StillSince = nil
                    Solution = nil
                else
                    Runtime.NextShot = now + 2
                    local why = ok and tostring(err) or tostring(res)
                    log("config", "autoshot", "자동샷 실패:", why)
                    Runtime.Status = "자동샷: " .. why
                end
            end
        end
    end
end)

---------------------------------------------------------------------------
-- UI (Rayfield Gen2)
---------------------------------------------------------------------------
OverlayFolder = Instance.new("Folder")
OverlayFolder.Name = "NeoheeOverlay"
OverlayFolder.Parent = workspace

local okLib, Rayfield = pcall(function()
    return loadstring(game:HttpGet("https://sirius.menu/gen2"))()
end)
if not okLib or not Rayfield then
    warn("[Billiards][data] Rayfield Gen2 로드 실패:", tostring(Rayfield))
    State.Alive = false
    for _, c in pairs(Connections) do c:Disconnect() end
    OverlayFolder:Destroy()
    return
end

Window = Rayfield:CreateWindow({
    name = "너희당구장",
    subtitle = "Aim Assist",
    sidebarLayout = true,
    configuration = { autoSave = true, autoLoad = true, fileName = "NeoheeBilliards" },
})

local function notify(title, content)
    Window:Notify({ title = title, content = content, duration = 6 })
end

local AimTab = Window:CreateTab({ name = "에임" })
local TableTab = Window:CreateTab({ name = "테이블" })
local ShotTab = Window:CreateTab({ name = "자동샷" })

local function toList(sel)
    if type(sel) == "string" then return { sel } end
    if type(sel) == "table" then return sel end
    return {}
end

local function indexFromLabel(label)
    return tonumber(string.match(label or "", "^(%d+)%."))
end

-- 에임 ---------------------------------------------------------------
AimTab:CreateSection({ name = "기능" })
AimTab:CreateToggle({
    name = "공 힌트", description = "맞출 경로(반사/접촉 지점)를 월드에 선으로 표시. 이 기능만으로는 샷을 치지 않음.",
    value = false, flag = "nb_hint", forgetState = true,
    callback = function(v) State.Hint = v Dirty = true if v and #Balls == 0 then task.spawn(chooseGroup, notify) end end,
})
AimTab:CreateToggle({
    name = "공 에임봇 (수동)", description = "카메라를 해 방향 수구 뒤로 정렬. 샷은 직접 침. 게임의 조준이 카메라 방향이 아니면 효과 없음 (힌트는 그대로 유효).",
    value = false, flag = "nb_aimbot", forgetState = true,
    callback = function(v) State.Aimbot = v Dirty = true if v and #Balls == 0 then task.spawn(chooseGroup, notify) end end,
})
AimTab:CreateToggle({
    name = "AI 자동샷", description = "공이 멈추면 계산된 해로 샷 리모트 호출. 먼저 '자동샷' 탭에서 리모트 설정 필요.",
    value = false, flag = "nb_autoshot", forgetState = true,
    callback = function(v) State.AutoShot = v Dirty = true if v and #Balls == 0 then task.spawn(chooseGroup, notify) end end,
})

AimTab:CreateSection({ name = "규칙 / 계산" })
AimTab:CreateSlider({
    name = "필요 쿠션 수", range = { 0, 6 }, increment = 1, value = 0, flag = "nb_mincush",
    description = "마지막 적구 접촉 전 최소 쿠션. 3쿠션 = 3, 4구/3구 일반 = 0.",
    callback = function(v) State.MinCushions = v Dirty = true end,
})
AimTab:CreateSlider({
    name = "각도 탐색 간격", range = { 10, 100 }, increment = 5, value = 25, suffix = "/100°", flag = "nb_step",
    description = "작을수록 정밀하지만 느림.",
    callback = function(v) State.AngleStep = v / 100 Dirty = true end,
})
AimTab:CreateSlider({
    name = "미세 조정 각도", range = { -300, 300 }, increment = 1, value = 0, suffix = "/100°", flag = "nb_offset",
    callback = function(v) State.AngleOffset = v / 100 end,
})
AimTab:CreateSlider({
    name = "최대 반사/충돌 수", range = { 4, 24 }, increment = 1, value = 16, flag = "nb_events",
    callback = function(v) State.MaxEvents = v Dirty = true end,
})
AimTab:CreateSlider({
    name = "최대 이동 거리 (대각선 배수)", range = { 1, 12 }, increment = 1, value = 6, flag = "nb_travel",
    description = "수구가 멈추는 거리 가정. 실제 마찰을 모르므로 설정값 그대로 사용.",
    callback = function(v) State.TravelFactor = v Dirty = true end,
})

AimTab:CreateSection({ name = "힌트 표시" })
AimTab:CreateDropdown({
    name = "힌트 색", options = { "초록", "빨강", "하양", "하늘" }, value = "초록", flag = "nb_color",
    callback = function(v) State.HintColor = v end,
})
AimTab:CreateSlider({
    name = "선 굵기", range = { 2, 60 }, increment = 1, value = 12, suffix = "% 공반경", flag = "nb_thick",
    callback = function(v) State.HintThickness = v end,
})
AimTab:CreateSlider({
    name = "선 투명도", range = { 0, 90 }, increment = 5, value = 30, suffix = "%", flag = "nb_transp",
    callback = function(v) State.HintTransparency = v end,
})
AimTab:CreateToggle({
    name = "접촉 지점 표시", value = true, flag = "nb_contacts",
    callback = function(v) State.ShowContacts = v end,
})
AimTab:CreateToggle({
    name = "경계선 표시 (쿠션 확인용)", value = true, flag = "nb_bounds",
    description = "노란 사각형 = 공 중심이 갈 수 있는 영역. 실제 쿠션 안쪽과 맞는지 눈으로 확인.",
    callback = function(v) State.ShowBounds = v end,
})

AimTab:CreateSection({ name = "에임봇 카메라" })
AimTab:CreateSlider({
    name = "카메라 부드러움", range = { 0, 30 }, increment = 1, value = 12, flag = "nb_smooth",
    description = "0 = 즉시. 값이 클수록 빠르게 따라감 (시간 기반).",
    callback = function(v) State.AimSmooth = v end,
})
AimTab:CreateSlider({
    name = "카메라 거리", range = { 4, 40 }, increment = 1, value = 14, suffix = "studs", flag = "nb_camdist",
    callback = function(v) State.CamDistance = v end,
})
AimTab:CreateSlider({
    name = "카메라 높이", range = { 1, 30 }, increment = 1, value = 8, suffix = "studs", flag = "nb_camheight",
    callback = function(v) State.CamHeight = v end,
})
StatusText = AimTab:CreateText({ name = "상태", text = "대기" })

-- 테이블 -------------------------------------------------------------
TableTab:CreateButton({
    name = "공 스캔", description = "같은 크기의 구체 3~16개 그룹을 찾고 가장 가까운 그룹을 선택.",
    callback = function() task.spawn(chooseGroup, notify) end,
})
GroupDropdown = TableTab:CreateDropdown({
    name = "공 그룹", options = { "(스캔 필요)" }, value = "(스캔 필요)",
    callback = function(label)
        for _, g in ipairs(Groups) do
            if pathOf(g.key) .. " [" .. #g.balls .. "]" == label then
                applyBallSelection(g)
                refreshBallDropdowns()
                return
            end
        end
    end,
})
CueDropdown = TableTab:CreateDropdown({
    name = "내 공 (수구)", options = { "(스캔 필요)" }, value = "(스캔 필요)",
    description = "4구에서는 흰 공/노란 공 중 내 공을 직접 선택. 이름/색 기반 기본값은 추정.",
    callback = function(label)
        local i = indexFromLabel(label)
        if i and Balls[i] then CueIndex = i ObjSet[i] = nil Runtime.CueConfirmed = true Dirty = true end
    end,
})
TableTab:CreateDropdown({
    name = "수구 색 (강제)", options = { "자동", "흰색", "노랑" }, value = "자동",
    description = "힌트가 안 나올 때 수구 색을 직접 지정. 자동 = 이름/색 규칙 결과 사용.",
    callback = function(v) pickCueByColor(v) end,
})
ObjDropdown = TableTab:CreateDropdown({
    name = "맞출 공 (적구)", options = { "(스캔 필요)" }, value = {}, multiSelect = true,
    description = "여기에 없는 공(상대 수구 등)은 장애물이며, 맞으면 해로 인정하지 않음.",
    callback = function(sel)
        ObjSet = {}
        for _, label in ipairs(toList(sel)) do
            local i = indexFromLabel(label)
            if i and i ~= CueIndex then ObjSet[i] = true end
        end
        Dirty = true
    end,
})
TableTab:CreateSection({ name = "쿠션 경계" })
TableTab:CreateText({
    name = "모서리 지정",
    text = "카메라 중앙 십자선을 테이블 한쪽 안쪽 쿠션 모서리(천이 끝나는 곳)에 맞추고 1번, 반대쪽 대각 모서리에 맞추고 2번. 미지정 시 수구 아래 Part로 자동 추정(크기/비율 검사 통과 시).",
})
TableTab:CreateButton({
    name = "모서리 1 지정", callback = function()
        local p = aimPoint()
        if p then Corner1 = p Dirty = true notify("모서리 1", string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z)) else notify("모서리 1", "레이가 아무것도 맞추지 못함") end
    end,
})
TableTab:CreateButton({
    name = "모서리 2 지정", callback = function()
        local p = aimPoint()
        if p then Corner2 = p Dirty = true notify("모서리 2", string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z)) else notify("모서리 2", "레이가 아무것도 맞추지 못함") end
    end,
})
TableTab:CreateButton({
    name = "모서리 초기화", callback = function() Corner1, Corner2 = nil, nil Dirty = true end,
})
TableTab:CreateSlider({
    name = "테이블 회전 (모서리 지정 시)", range = { -90, 90 }, increment = 1, value = 0, suffix = "°", flag = "nb_yaw",
    description = "테이블이 월드 축과 정렬돼 있지 않을 때. 경계선 표시로 확인.",
    callback = function(v) State.TableYaw = v Dirty = true end,
})
TableTab:CreateSlider({
    name = "쿠션 안쪽 보정", range = { -20, 40 }, increment = 1, value = 0, suffix = "/10 studs", flag = "nb_inset",
    description = "양수 = 공 중심 영역을 더 줄임. 반사 지점이 실제와 어긋날 때 조정.",
    callback = function(v) State.CushionInset = v / 10 Dirty = true end,
})
TableTab:CreateSlider({
    name = "자동 경계 여유", range = { 0, 100 }, increment = 1, value = 0, suffix = "/10 studs", flag = "nb_automargin",
    callback = function(v) State.AutoBoundsMargin = v / 10 Dirty = true end,
})

-- 자동샷 -------------------------------------------------------------
ShotTab:CreateText({
    name = "설정 순서",
    text = "1) 리모트 학습 → 샷 1회 직접 → 후보 선택. 2) 인자 매핑 확인(콘솔에 인자 출력). 3) 힌트를 켠 상태에서 '테스트 샷'으로 공이 힌트 선을 따라가는지 확인. 서버가 인자를 그대로 받는지는 이 시점까지 미확인.",
})
ShotTab:CreateSlider({
    name = "학습 시간", range = { 4, 30 }, increment = 1, value = 8, suffix = "s", flag = "nb_learnsecs",
    callback = function() end,
})
ShotTab:CreateButton({
    name = "리모트 학습", callback = function()
        local secs = Window:Get("nb_learnsecs")
        learnRemotes(type(secs) == "number" and secs or 8, notify)
    end,
})
ShotTab:CreateButton({
    name = "리모트 학습 결과 복사", callback = function()
        if not Learn.report then notify("학습 결과", "먼저 '리모트 학습'을 하세요") return end
        if copyToClipboard(Learn.report) then
            notify("학습 결과", "클립보드에 복사됨 (" .. #Learn.report .. "자)")
        else
            print(Learn.report)
            notify("학습 결과", "클립보드 함수(setclipboard) 없음. 콘솔에 전체 출력함")
        end
    end,
})
CandidateDropdown = ShotTab:CreateDropdown({
    name = "후보 리모트", options = { "(리모트 학습 필요)" }, value = "(리모트 학습 필요)",
    callback = function(label)
        local item = Learn.byLabel[label]
        if not item then return end
        Runtime.ShotRemote = item.r
        Runtime.ShotArgs = (item.rec.byAction and item.rec.byAction["shoot"]) or item.rec.args
        Runtime.Actions = item.rec.byAction or {}
        local di, dk, pi = suggestMapping(item.rec.args)
        if di then
            State.DirIdx, State.DirKind = di, dk
            if DirIdxInput then DirIdxInput:Set(tostring(di), true) end
            if DirKindDropdown then DirKindDropdown:Set(dk, true) end
        end
        if pi then
            State.PowerIdx = pi
            if PowerIdxInput then PowerIdxInput:Set(tostring(pi), true) end
        end
        notify("샷 리모트", pathOf(item.r) .. " 선택. 매핑 제안은 추정(Vector3/숫자 인자 기준)이므로 확인 필요")
    end,
})
ShotTab:CreateInput({
    name = "샷 리모트 경로", value = "", placeholder = "ReplicatedStorage.Remotes.Shoot", flag = "nb_shotpath",
    description = "'.'가 이름에 있으면 지정 불가. 설정 후 직접 샷 1회 하면 인자 템플릿이 캡처됨.",
    callback = function(text)
        local r = resolvePath(text)
        if r and (r.ClassName == "RemoteEvent" or r.ClassName == "RemoteFunction") then
            Runtime.ShotRemote = r
            notify("샷 리모트", pathOf(r) .. " 설정. 직접 샷 1회로 인자 캡처")
        elseif text ~= "" then
            log("config", "shotpath", "리모트가 아님:", text)
            notify("샷 리모트", "경로가 RemoteEvent/RemoteFunction이 아님")
        end
    end,
})
DirIdxInput = ShotTab:CreateInput({
    name = "방향 인자 번호", value = "0", numeric = true, flag = "nb_diridx",
    callback = function(t) State.DirIdx = math.floor(tonumber(t) or 0) end,
})
DirKindDropdown = ShotTab:CreateDropdown({
    name = "방향 인자 종류",
    options = { "단위 방향 (Vector3)", "목표 지점 (Vector3)", "CFrame lookAt", "Yaw 각도 (deg)", "Yaw 라디안" },
    value = "단위 방향 (Vector3)", flag = "nb_dirkind",
    callback = function(v) State.DirKind = v end,
})
ShotTab:CreateSlider({
    name = "Yaw 기준 보정", range = { -180, 180 }, increment = 1, value = 0, suffix = "°", flag = "nb_yawoff",
    description = "Yaw 종류에서 0° 기준축이 atan2(x, z)와 다를 때만 사용.",
    callback = function(v) State.YawOffsetDeg = v end,
})
ShotTab:CreateSlider({
    name = "목표 지점 거리", range = { 5, 300 }, increment = 5, value = 50, suffix = "studs", flag = "nb_targetdist",
    callback = function(v) State.TargetDistance = v end,
})
PowerIdxInput = ShotTab:CreateInput({
    name = "파워 인자 번호", value = "0", numeric = true, flag = "nb_poweridx",
    description = "0 = 파워 인자 덮어쓰지 않음(캡처값 유지).",
    callback = function(t) State.PowerIdx = math.floor(tonumber(t) or 0) end,
})
ShotTab:CreateInput({
    name = "파워 배율", value = "1", numeric = true, flag = "nb_powerscale",
    description = "전송값 = 파워(%) x 배율. 0~1 범위 인자면 0.01.",
    callback = function(t) State.PowerScale = tonumber(t) or State.PowerScale end,
})
ShotTab:CreateSlider({
    name = "파워 (미보정)", range = { 1, 100 }, increment = 1, value = 50, suffix = "%", flag = "nb_power",
    description = "파워-이동거리 관계를 모르므로 계산에 반영되지 않음. 값 그대로 전송.",
    callback = function(v) State.Power = v end,
})
ShotTab:CreateSlider({
    name = "샷 간 최소 대기", range = { 1, 20 }, increment = 1, value = 4, suffix = "s", flag = "nb_cooldown",
    callback = function(v) State.ShotCooldown = v end,
})
ShotTab:CreateSlider({
    name = "정지 판정 시간", range = { 2, 30 }, increment = 1, value = 6, suffix = "/10 s", flag = "nb_settle",
    callback = function(v) State.SettleSeconds = v / 10 end,
})
ShotTab:CreateSlider({
    name = "최소 허용각", range = { 0, 100 }, increment = 1, value = 5, suffix = "/100°", flag = "nb_minmargin",
    description = "허용각(이 해로 성공하는 각도 폭의 절반)이 이보다 작으면 자동샷 안 함.",
    callback = function(v) State.MinMargin = v / 100 end,
})
ShotTab:CreateButton({
    name = "테스트 샷 (1회)", callback = function()
        if not Solution then notify("테스트 샷", "해 없음") return end
        local ok, err = fireShot()
        notify("테스트 샷", ok and "리모트 호출함(확인 전). 상태 줄의 '샷 확인됨/미확인' 결과를 보세요" or tostring(err))
    end,
})
ShotTab:CreateButton({
    name = "스크립트 종료", callback = function()
        if genv.__NeoheeBilliardsUnload then genv.__NeoheeBilliardsUnload() end
    end,
})

---------------------------------------------------------------------------
-- 부팅 / 종료
---------------------------------------------------------------------------
do
    local okHook, hooked = pcall(installHook)
    Runtime.HookInstalled = (okHook and hooked == true)
    if not okHook then log("runtime", "hook", "후킹 설치 실패:", tostring(hooked)) end
end

task.spawn(function()
    while State.Alive do
        pcall(function()
            StatusText:Set(table.concat({
                Runtime.Status,
                "샷확인=" .. Runtime.Shots .. "/호출=" .. Runtime.Dispatched,
                "차례=" .. (ownTurnVisible() and "내 차례" or "아님"),
                "hook=" .. (Runtime.HookInstalled and "ok" or "없음"),
                "리모트=" .. (Runtime.ShotRemote and pathOf(Runtime.ShotRemote) or "미설정"),
            }, " | "))
        end)
        task.wait(0.5)
    end
end)

genv.__NeoheeBilliardsUnload = function()
    State.Alive = false
    State.Hint, State.Aimbot, State.AutoShot = false, false, false
    Learn.active = false
    releaseCamera()
    for _, c in pairs(Connections) do c:Disconnect() end
    if OverlayFolder then OverlayFolder:Destroy() end
    -- __namecall 후킹은 정지 상태를 증명할 수 없어 유지하되 모든 분기가 State/Runtime을 읽으므로 비활성
    pcall(function() Window:Unload() end)
    genv.__NeoheeBilliardsUnload = nil
end

notify("로드됨", "모든 기능 OFF. 1) 테이블 탭 공 스캔 2) '내 공' 확정(후보 2개면 직접 선택) 3) 경계선 확인. hook=" .. tostring(Runtime.HookInstalled) .. " place=" .. (Runtime.PlaceOK and "진단 일치" or "불일치: 좌표/경로 재확인 필요"))
