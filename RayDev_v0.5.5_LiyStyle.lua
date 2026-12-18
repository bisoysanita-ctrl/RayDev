-- RayDev v0.5.5 | Android layout + Normal targeting repair
-- Based on the user-supplied v0.4.3 and v0.4.6 scripts.
-- Auto Swing mode requires the game's Auto Swing to be enabled manually.
-- Pickup uses executor fireproximityprompt and remains experimental.
-- Base delivery and confirmed inventory detection are not implemented.

local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local old = pg:FindFirstChild("RayDev")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "RayDev"
gui.ResetOnSpawn = false
gui.Parent = pg

local C = {
    bg = Color3.fromRGB(13,18,27),
    side = Color3.fromRGB(20,28,40),
    card = Color3.fromRGB(29,39,54),
    purple = Color3.fromRGB(155,119,255),
    white = Color3.fromRGB(245,244,252)
}

local function create(kind, props, parent)
    local o = Instance.new(kind)
    for k,v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local function round(o)
    create("UICorner", {CornerRadius = UDim.new(0,9)}, o)
end

local main = create("Frame", {
    AnchorPoint = Vector2.new(.5,.5),
    Position = UDim2.fromScale(.5,.5),
    Size = UDim2.fromOffset(650,360),
    BackgroundColor3 = C.bg,
    Active = true
}, gui)
round(main)

local scale = create("UIScale", {Scale = 1}, main)
local camera = workspace.CurrentCamera
local function fit()
    local v = camera and camera.ViewportSize or Vector2.new(400,700)
    scale.Scale = math.max(.2, math.min(1, (v.X-16)/main.Size.X.Offset, (v.Y-24)/main.Size.Y.Offset))
end
fit()
if camera then
    camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

local header = create("Frame", {
    Size = UDim2.new(1,0,0,44),
    BackgroundColor3 = C.side
}, main)
round(header)

local function label(parent, text, pos, size, fontsize)
    return create("TextLabel", {
        Position = pos,
        Size = size,
        Text = text,
        TextWrapped = true,
        BackgroundTransparency = 1,
        TextColor3 = C.white,
        Font = Enum.Font.Gotham,
        TextSize = fontsize or 12
    }, parent)
end

label(header, "RD  /  RAYDEV  v0.5.5", UDim2.fromOffset(14,5), UDim2.fromOffset(260,32), 16)

local bubble = create("TextButton", {
    Position = UDim2.fromOffset(15,130),
    Size = UDim2.fromOffset(45,45),
    Text = "RD",
    BackgroundColor3 = C.purple,
    TextColor3 = C.white,
    Visible = false
}, gui)
round(bubble)

local function btn(parent, text, pos, size, fn, color)
    local b = create("TextButton", {
        Position = pos,
        Size = size,
        Text = text,
        TextColor3 = C.white,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        BackgroundColor3 = color or C.card
    }, parent)
    round(b)
    b.Activated:Connect(fn)
    return b
end

btn(header, "−", UDim2.new(1,-65,0,5), UDim2.fromOffset(26,27), function()
    main.Visible = false
    bubble.Visible = true
end)

btn(header, "×", UDim2.new(1,-34,0,5), UDim2.fromOffset(26,27), function()
    gui:Destroy()
end)

bubble.Activated:Connect(function()
    main.Visible = true
    bubble.Visible = false
end)

local sidebar = create("Frame", {
    Position = UDim2.fromOffset(0,46),
    Size = UDim2.new(0,148,1,-46),
    BackgroundColor3 = C.side
}, main)

local scroll = create("ScrollingFrame", {
    Position = UDim2.fromOffset(158,54),
    Size = UDim2.new(1,-168,1,-64),
    BackgroundTransparency = 1,
    Active = true,
    ScrollingEnabled = true,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = C.purple,
    CanvasSize = UDim2.fromOffset(0,0)
}, main)

local layout = create("UIListLayout", {
    Padding = UDim.new(0,7),
    SortOrder = Enum.SortOrder.LayoutOrder
}, scroll)

layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    scroll.CanvasSize = UDim2.fromOffset(0,layout.AbsoluteContentSize.Y+14)
end)

-- Touch-friendly resize grip (bottom-right). Drag the small RD handle.
local resizeGrip = create("TextButton", {
    AnchorPoint = Vector2.new(1,1),
    Position = UDim2.new(1,-5,1,-5),
    Size = UDim2.fromOffset(24,24),
    Text = "◢",
    TextSize = 16,
    Font = Enum.Font.GothamBold,
    TextColor3 = C.white,
    BackgroundColor3 = C.purple,
    AutoButtonColor = true,
    Active = true,
    ZIndex = 20
}, main)
round(resizeGrip)
local resizing, resizeStart, sizeStart, resizeInput = false, nil, nil, nil
resizeGrip.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        resizing = true
        resizeInput = input
        resizeStart = input.Position
        sizeStart = main.Size
    end
end)
UIS.InputChanged:Connect(function(input)
    if resizing and (input == resizeInput or (resizeInput and resizeInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)) then
        local delta = input.Position - resizeStart
        local v = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
            or Vector2.new(400,700)
        local newW = math.clamp(sizeStart.X.Offset + delta.X / scale.Scale, 420, 760)
        local newH = math.clamp(sizeStart.Y.Offset + delta.Y / scale.Scale, 280, 520)
        main.Size = UDim2.fromOffset(newW,newH)
        fit()
    end
end)
UIS.InputEnded:Connect(function(input)
    if input == resizeInput then
        resizing = false
        resizeInput = nil
    end
end)

local mutationNames = {
    "Normal","Shiny","Wet","Electric","Chocolate","Gold","Toxic",
    "Diamond","Rainbow","Volcanic","Dark Matter","Frozen","Void",
    "Astral","Divine"
}

-- All farming and pickup features start OFF. Select fruit mutations explicitly.
-- Filters remain permissive where a module is enabled.
local state = {
    chocolate = false,
    normal = false,
    mutation = false,
    giant = false,
    pickup = false,
    zones = {},
    mode = "Game Auto Swing",
    interval = .25,
    treeMutationFilter = "All",
    fruitMutationFilter = "All",
    fruitSizeFilter = "Any",
    fruitMutations = {}
}
for _,m in ipairs(mutationNames) do state.fruitMutations[m] = false end

for i=1,25 do state.zones[i] = (i == 1) end

local running = false
local startingPosition = nil
local returningToStart = false
local generation = 0
local status = "Stopped"
local lastError = "None"
local current = "Home"
local render

local function stop()
    running = false
    generation = generation + 1
    status = "Stopped"
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if hum and root then hum:MoveTo(root.Position) end
end

local function getRoot()
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return nil end
    return hum,root,char
end

local function getPos(model)
    local ok,p = pcall(function() return model:GetPivot().Position end)
    return ok and p or nil
end

local function normalizeMutation(value)
    if value == nil then return "Normal" end
    local result = tostring(value):match("^%s*(.-)%s*$")
    local lower = result:lower()
    if lower == "" or lower == "none" or lower == "nil"
        or lower == "normal" or lower == "no mutation"
        or lower == "nomutation" then
        return "Normal"
    end
    return result
end

-- Tree filters are independent from fruit pickup filters.
-- Chocolate and Giant features do not get blocked by mutation selectors.
local function mutationTreeMatches(mutation)
    mutation = normalizeMutation(mutation)
    if mutation == "Chocolate" then return false end
    if mutation == "Normal" then return false end
    if state.treeMutationFilter == "All" then return true end
    if state.treeMutationFilter == "None" then return false end
    return mutation:lower() == state.treeMutationFilter:lower()
end

local function findTree(root)
    local lobby = workspace:FindFirstChild("Lobby")
    local zones = lobby and lobby:FindFirstChild("TreeZones")
    if not zones then return nil end

    local best,bestPriority,bestDistance = nil,math.huge,math.huge
    for _,zone in ipairs(zones:GetChildren()) do
        local n = tonumber(zone.Name:match("^Zone(%d+)$"))
        if n and state.zones[n] then
            local trees = zone:FindFirstChild("Trees")
            if trees then
                for _,tree in ipairs(trees:GetChildren()) do
                    if tree:IsA("Model") and tree:GetAttribute("State") == "Standing" then
                        local mutation = normalizeMutation(tree:GetAttribute("Mutation"))
                        local hanging = tree:FindFirstChild("HangingFruit")
                        local giant = hanging and tonumber(hanging:GetAttribute("Giant")) or 0
                        local priority

                        if state.chocolate and mutation == "Chocolate" then
                            priority = 1
                        elseif state.mutation and mutationTreeMatches(mutation) then
                            priority = 2
                        elseif state.giant and giant and giant > 0 then
                            priority = 3
                        elseif state.normal and mutation == "Normal" then
                            priority = 4
                        end

                        local pos = getPos(tree)
                        local d = pos and (root.Position-pos).Magnitude or math.huge
                        if priority and (priority < bestPriority or
                            (priority == bestPriority and d < bestDistance)) then
                            best = tree
                            bestPriority = priority
                            bestDistance = d
                        end
                    end
                end
            end
        end
    end
    return best
end

local function matchesMutation(name,filter)
    name = normalizeMutation(name)
    if filter == "All" then return true end
    if filter == "None" then return name == "Normal" end
    return name:lower() == filter:lower()
end

local function matchesSize(value,filter)
    local giant = (tonumber(value) or 0) > 0
    if filter == "Any" then return true end
    if filter == "Giant" then return giant end
    if filter == "Normal" then return not giant end
    return true
end

local function inferFruitMutation(fruit)
    local attr = fruit:GetAttribute("Mutation")
    if attr ~= nil then return normalizeMutation(attr) end
    local lowerName = fruit.Name:lower()
    for _,m in ipairs(mutationNames) do
        if m ~= "Normal" and lowerName:find(m:lower(),1,true) then
            return m
        end
    end
    return "Normal"
end

local function inferFruitGiant(fruit)
    local attr = fruit:GetAttribute("Giant")
    if attr ~= nil then return tonumber(attr) or 0 end
    return fruit.Name:lower():find("giant",1,true) and 1 or 0
end

local function findFruit(root,attempted)
    local folder = workspace:FindFirstChild("GroundFruits")
    if not folder then return nil end
    local best,bestD = nil,math.huge

    for _,fruit in ipairs(folder:GetChildren()) do
        local part = fruit:FindFirstChild("Part")
        local center = part and part:FindFirstChild("Center")
        local prompt = center and center:FindFirstChild("BuyPrompt")
        local fruitMutation = inferFruitMutation(fruit)
        local fruitGiant = inferFruitGiant(fruit)

        if prompt and prompt:IsA("ProximityPrompt") and prompt.Enabled
            and prompt.ActionText == "Pick up" and not attempted[fruit]
            and ((state.giant and fruitGiant > 0)
                or state.fruitMutations[fruitMutation] == true)
            and (fruitGiant <= 0 or state.giant or state.fruitSizeFilter == "Any"
                or state.fruitSizeFilter == "Giant")
            and (fruitGiant > 0 or state.fruitSizeFilter ~= "Giant") then

            local pos = center:IsA("BasePart") and center.Position
                or center:IsA("Attachment") and center.WorldPosition
            local d = pos and (root.Position-pos).Magnitude or math.huge
            if d < bestD and d <= 75 then
                best = {fruit=fruit,prompt=prompt,pos=pos,distance=d}
                bestD = d
            end
        end
    end
    return best
end

local function start()
    if running then return end
    running = true
    generation = generation + 1
    local token = generation
    do local _,root = getRoot(); startingPosition = root and root.Position or nil end
    returningToStart = false

    task.spawn(function()
        local attempted = {}
        local currentTree = nil
        local lastSwing = 0

        while running and token == generation and gui.Parent do
            local ok,err = pcall(function()
                local hum,root,char = getRoot()
                if not hum then
                    status = "Waiting for character"
                    task.wait(1)
                    return
                end

                if returningToStart and startingPosition then
                    local distance = (root.Position-startingPosition).Magnitude
                    if distance > 7 then
                        status = "Returning to starting position"
                        hum:MoveTo(startingPosition)
                        task.wait(.4)
                        return
                    else
                        returningToStart = false
                        status = "Back at starting position"
                    end
                end

                -- Preserve v0.4.3 behavior: pickup is checked before chopping.
                local fruit = state.pickup and findFruit(root,attempted)
                if fruit then
                    if fruit.distance > math.max(2,fruit.prompt.MaxActivationDistance-2) then
                        status = "Walking to fruit: "..fruit.fruit.Name
                        hum:MoveTo(fruit.pos)
                        task.wait(.35)
                        return
                    end

                    hum:MoveTo(root.Position)
                    if type(fireproximityprompt) ~= "function" then
                        status = "Pickup unavailable: executor prompt API missing"
                        attempted[fruit.fruit] = true
                        task.wait(1)
                        return
                    end

                    status = "Collecting "..fruit.fruit.Name
                    fireproximityprompt(fruit.prompt)
                    task.wait(math.max(.7,fruit.prompt.HoldDuration+.3))

                    if fruit.fruit.Parent and fruit.prompt.Parent and fruit.prompt.Enabled then
                        attempted[fruit.fruit] = true
                        status = "Pickup unconfirmed: "..fruit.fruit.Name
                    else
                        status = "Pickup likely completed"
                        if state.giant and inferFruitGiant(fruit.fruit) > 0 then
                            returningToStart = true
                        end
                    end
                    return
                end

                -- Revalidate current target against enabled farming features.
                local stillValid = false
                if currentTree and currentTree:IsDescendantOf(workspace)
                    and currentTree:GetAttribute("State") == "Standing" then
                    local mutation = normalizeMutation(currentTree:GetAttribute("Mutation"))
                    local hanging = currentTree:FindFirstChild("HangingFruit")
                    local giant = hanging and tonumber(hanging:GetAttribute("Giant")) or 0
                    stillValid = (state.chocolate and mutation == "Chocolate")
                        or (state.mutation and mutationTreeMatches(mutation))
                        or (state.giant and giant and giant > 0)
                        or (state.normal and mutation == "Normal")
                end
                if not stillValid then currentTree = findTree(root) end

                if not currentTree then
                    status = "No eligible tree; rescan in 5s"
                    task.wait(5)
                    return
                end

                local axe = char:FindFirstChild("Axe")
                if not (axe and axe:IsA("Tool")) then
                    local bag = player:FindFirstChildOfClass("Backpack")
                    local candidate = bag and bag:FindFirstChild("Axe")
                    if candidate and candidate:IsA("Tool") then
                        hum:EquipTool(candidate)
                        axe = char:FindFirstChild("Axe")
                    end
                end

                if not (axe and axe:IsA("Tool") and axe.Enabled) then
                    status = "Waiting for Axe"
                    task.wait(2)
                    return
                end

                local pos = getPos(currentTree)
                if not pos then currentTree = nil; return end
                local d = (root.Position-pos).Magnitude

                if d > 10 then
                    status = "Walking: "..currentTree.Name.." ("..math.floor(d).." studs)"
                    hum:MoveTo(pos)
                    task.wait(.4)
                else
                    hum:MoveTo(root.Position)
                    status = "Chopping: "..currentTree.Name.." / "..state.mode
                    if state.mode == "Fast Script Swing"
                        and os.clock()-lastSwing >= state.interval then
                        axe:Activate()
                        lastSwing = os.clock()
                    end
                    task.wait(.12)
                end
            end)

            if not ok then
                lastError = tostring(err):sub(1,120)
                status = "Error: "..lastError
                task.wait(1)
            end
            task.wait(.08)
        end
    end)
end

-- LiyHub-style structure: narrow navigation rail, grouped two-column cards,
-- distinct state indicators and compact section labels. RayDev colors retained.
local activePair=nil
local pairCount=0
local navButtons={}
local function row(text,fn,color)
    if not activePair or pairCount>=2 then
        activePair=create("Frame",{Size=UDim2.new(1,-10,0,58),BackgroundTransparency=1},scroll)
        pairCount=0
    end
    local slot=pairCount
    pairCount=pairCount+1
    local isOn=text:find(": ON",1,true)~=nil or text:find("● ON",1,true)~=nil
    local isOff=text:find(": OFF",1,true)~=nil or text:find("○ OFF",1,true)~=nil
    local card=create("TextButton",{
        Position=UDim2.new(slot*.5,slot==0 and 0 or 5,0,0),
        Size=UDim2.new(.5,-5,1,0),BackgroundColor3=color or C.card,
        Text="",AutoButtonColor=true,BorderSizePixel=0
    },activePair)
    round(card)
    create("UIStroke",{Color=Color3.fromRGB(60,56,78),Thickness=1},card)
    local caption=create("TextLabel",{
        Position=UDim2.fromOffset(11,4),Size=UDim2.new(1,(isOn or isOff) and -65 or -20,1,-8),
        BackgroundTransparency=1,Text=text,TextColor3=C.white,TextWrapped=true,
        TextXAlignment=Enum.TextXAlignment.Left,Font=Enum.Font.GothamMedium,TextSize=12
    },card)
    if isOn or isOff then
        local pill=create("Frame",{
            AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-9,.5,0),
            Size=UDim2.fromOffset(42,22),BorderSizePixel=0,
            BackgroundColor3=isOn and C.purple or Color3.fromRGB(69,69,85)
        },card)
        create("UICorner",{CornerRadius=UDim.new(1,0)},pill)
        local dot=create("Frame",{
            Position=UDim2.fromOffset(isOn and 23 or 3,3),Size=UDim2.fromOffset(16,16),
            BackgroundColor3=C.white,BorderSizePixel=0
        },pill)
        create("UICorner",{CornerRadius=UDim.new(1,0)},dot)
    end
    card.Activated:Connect(fn)
end
local function info(text)
    activePair=nil;pairCount=0
    local item=label(scroll,text,UDim2.new(),UDim2.new(1,-10,0,42),12)
    item.TextXAlignment=Enum.TextXAlignment.Left
    item.BackgroundTransparency=0
    item.BackgroundColor3=C.card
    round(item)
end
local tabs={"Home","Farm","Fruit","Trees","Zones","Config"}
local icons={"⌂","⚒","◈","♧","▦","⚙"}
for i,name in ipairs(tabs) do
    local tabName=name
    local b=btn(sidebar,icons[i].."   "..name,UDim2.fromOffset(8,10+(i-1)*47),UDim2.new(1,-16,0,39),function()
        current=tabName;render()
    end,C.side)
    b.TextXAlignment=Enum.TextXAlignment.Left
    b.TextSize=13
    navButtons[name]=b
end

render = function()
    activePair=nil;pairCount=0
    for name,b in pairs(navButtons) do b.BackgroundColor3=name==current and C.purple or C.side end
    for _,obj in ipairs(scroll:GetChildren()) do
        if obj:IsA("GuiObject") then obj:Destroy() end
    end
    scroll.CanvasPosition = Vector2.zero

    if current == "Home" then
        info("RAYDEV CONTROL CENTER")
        info("STATUS   |   "..status)
        info("LATEST ERROR   |   "..lastError)
        row(running and "PAUSE / STOP FARM" or "START AUTO FARM",function()
            if running then stop() else start() end
            render()
        end, C.purple)
        row("STOP ALL",function() stop();render() end)
        info("ACTIVE MODULES")
        info("Chocolate: "..(state.chocolate and "ON" or "OFF").."   •   Mutation: "..(state.mutation and "ON" or "OFF"))
        info("Normal: "..(state.normal and "ON" or "OFF").."   •   Giant: "..(state.giant and "ON" or "OFF"))
        info("Fruit pickup: "..(state.pickup and "ON" or "OFF"))
        info("Tip: configure each module in FARM and fruit mutation switches in FRUIT.")
    elseif current == "Farm" then
        info("Game Auto Swing requires the game's Auto Swing to be enabled manually.")
        for _,item in ipairs({
            {"Chocolate Trees","chocolate"},
            {"Mutation Farming","mutation"},
            {"Normal Trees (no mutation)","normal"},
            {"Giant Fruit: chop + pick + return","giant"},
            {"Auto Fruit Pickup","pickup"}
        }) do
            local name,key = item[1],item[2]
            row(name.." : "..(state[key] and "ON" or "OFF"),function()
                state[key] = not state[key]
                render()
            end)
        end
        row("Swing mode: "..state.mode,function()
            state.mode = state.mode == "Game Auto Swing"
                and "Fast Script Swing" or "Game Auto Swing"
            render()
        end)
        row("Script interval: "..state.interval.."s",function()
            state.interval = state.interval == .25 and .15
                or state.interval == .15 and .4 or .25
            render()
        end)
        row(running and "STOP FARM" or "START FARM",function()
            if running then stop() else start() end
            render()
        end)
    elseif current == "Fruit" then
        info("FRUIT PICKUP — each mutation has its own ON/OFF switch.")
        row("SELECT ALL MUTATIONS",function()
            for _,m in ipairs(mutationNames) do state.fruitMutations[m] = true end
            render()
        end)
        row("DESELECT ALL MUTATIONS",function()
            for _,m in ipairs(mutationNames) do state.fruitMutations[m] = false end
            render()
        end)
        for _,mutation in ipairs(mutationNames) do
            local m = mutation
            row((state.fruitMutations[m] and "●  ON   " or "○  OFF  ")..m,function()
                state.fruitMutations[m] = not state.fruitMutations[m]
                render()
            end, state.fruitMutations[m] and C.purple or C.card)
        end
        info("Giant fruits are handled by the separate Giant Fruit farming switch.")
    elseif current == "Trees" then
        info("TREE MUTATION FILTER")
        row("TREE MUTATION: ALL",function()
            state.treeMutationFilter = "All";render()
        end)
        row("TREE MUTATION: NONE",function()
            state.treeMutationFilter = "None";render()
        end)
        for _,mutation in ipairs(mutationNames) do
            local m = mutation
            row((state.treeMutationFilter == m and "● " or "○ ").."TREE: "..m,function()
                state.treeMutationFilter = m
                render()
            end)
        end
    elseif current == "Zones" then
        row("SELECT ALL",function()
            for i=1,25 do state.zones[i] = true end
            render()
        end)
        row("DESELECT ALL",function()
            for i=1,25 do state.zones[i] = false end
            render()
        end)
        for i=1,25 do
            local n = i
            row("Zone "..n..": "..(state.zones[n] and "ON" or "OFF"),function()
                state.zones[n] = not state.zones[n]
                render()
            end)
        end
    elseif current == "Config" then
        info("One local profile. Farming switches default OFF.")
        row("SAVE SETTINGS",function()
            if type(writefile) == "function" then
                local ok = pcall(function()
                    writefile("RayDev_integrated_config.json",Http:JSONEncode(state))
                end)
                status = ok and "Settings saved" or "Settings save failed"
            else
                status = "Executor file writing unavailable"
            end
            render()
        end)
        row("LOAD SETTINGS",function()
            if type(readfile) == "function" and type(isfile) == "function"
                and isfile("RayDev_integrated_config.json") then
                local ok,data = pcall(function()
                    return Http:JSONDecode(readfile("RayDev_integrated_config.json"))
                end)
                if ok and type(data) == "table" then
                    for _,key in ipairs({"chocolate","normal","mutation","giant","pickup"}) do
                        if type(data[key]) == "boolean" then state[key] = data[key] end
                    end
                    if type(data.zones) == "table" then
                        for i=1,25 do
                            if type(data.zones[i]) == "boolean" then state.zones[i] = data.zones[i] end
                        end
                    end
                    if data.mode == "Game Auto Swing" or data.mode == "Fast Script Swing" then
                        state.mode = data.mode
                    end
                    if data.interval == .15 or data.interval == .25 or data.interval == .4 then
                        state.interval = data.interval
                    end
                    if data.treeMutationFilter == "All" or data.treeMutationFilter == "None" then
                        state.treeMutationFilter = data.treeMutationFilter
                    else
                        for _,m in ipairs(mutationNames) do
                            if data.treeMutationFilter == m then state.treeMutationFilter = m;break end
                        end
                    end
                    if data.fruitMutationFilter == "All" or data.fruitMutationFilter == "None" then
                        state.fruitMutationFilter = data.fruitMutationFilter
                    else
                        for _,m in ipairs(mutationNames) do
                            if data.fruitMutationFilter == m then state.fruitMutationFilter = m;break end
                        end
                    end
                    if data.fruitSizeFilter == "Any" or data.fruitSizeFilter == "Normal"
                        or data.fruitSizeFilter == "Giant" then
                        state.fruitSizeFilter = data.fruitSizeFilter
                    end
                    if type(data.fruitMutations) == "table" then
                        for _,m in ipairs(mutationNames) do
                            if type(data.fruitMutations[m]) == "boolean" then
                                state.fruitMutations[m] = data.fruitMutations[m]
                            end
                        end
                    end
                    status = "Settings loaded"
                else
                    status = "Config invalid or unreadable"
                end
            else
                status = "No saved config or file API unavailable"
            end
            render()
        end)
    end
end

-- Header dragging; scrolling remains native to the ScrollingFrame.
local dragInput,startPoint,startPosition
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragInput = input
        startPoint = input.Position
        startPosition = main.Position
    end
end)

local change = UIS.InputChanged:Connect(function(input)
    if dragInput and (input == dragInput or
        (dragInput.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement)) then
        local d = input.Position-startPoint
        main.Position = UDim2.new(
            startPosition.X.Scale,startPosition.X.Offset+d.X,
            startPosition.Y.Scale,startPosition.Y.Offset+d.Y
        )
    end
end)

local finish = UIS.InputEnded:Connect(function(input)
    if input == dragInput then dragInput = nil end
end)

gui.Destroying:Connect(function()
    stop()
    change:Disconnect()
    finish:Disconnect()
end)

render()
print("[RayDev] v0.5.5 LiyHub-inspired layout loaded; farming behavior remains experimental.")
