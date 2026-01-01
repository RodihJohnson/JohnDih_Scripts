--[[ 
    SAB: V54 BLACKLIST EDITION
    - New Feature: Persistent Blacklist (Saves visited servers to file)
    - Fix: "Cache-Busting" (Random numbers in URL to force new server lists)
    - Logic: Active Monitoring (Resumes hopping if target leaves)
]]

if not game:IsLoaded() then game.Loaded:Wait() end
repeat task.wait() until game.Players.LocalPlayer
task.wait(2)

local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

-- 1. FILE SYSTEM (Target + Blacklist)
local saveFile = "SAB_Save.txt"
local blacklistFile = "SAB_Blacklist.json"

local function SaveValue(val) writefile(saveFile, tostring(val)) end
local function LoadValue()
    if isfile(saveFile) then return readfile(saveFile) end
    return "100m/s" 
end

-- Load the list of servers we have already visited
local function GetBlacklist()
    if isfile(blacklistFile) then
        local success, data = pcall(function() return HttpService:JSONDecode(readfile(blacklistFile)) end)
        if success then return data end
    end
    return {}
end

-- Add current server to the "Do Not Enter" list
local function AddToBlacklist(id)
    local list = GetBlacklist()
    table.insert(list, id)
    -- Keep list small (last 30 servers) to prevent lag
    if #list > 30 then table.remove(list, 1) end 
    writefile(blacklistFile, HttpService:JSONEncode(list))
end

_G.SAB_Target = LoadValue()
_G.SAB_AutoHop = true 
local soundDebounce = false

-- 2. UNIT DATABASE
local UnitNames = {"Noobini Pizzanini", "Lirili Larila", "Tim Cheese", "FluriFlura", "Talpa Di Fero", "Svinina Bombardino", "Raccooni Jandelini", "Pipi Kiwi", "Pipi Corni", "Trippi Troppi", "Tung Tung Tung Sahur", "Gangster Footera", "Bandito Bobritto", "Boneca Ambalabu", "Cacto Hipopotamo", "Ta Ta Ta Ta Sahur", "Tric Trac Baraboom", "Pipi Avocado", "Cappuccino Assassino", "Brr Brr Patapim", "Trulimero Trulicina", "Bambini Crostini", "Bananita Dolphinita", "Perochello Lemonchello", "Brri Brri Bicus Dicus Bombicus", "Avocadini Guffo", "Ti Ti Ti Sahur", "Salamino Penguino", "Penguino Cocosino", "Burbaloni Loliloli", "Chimpazini Bananini", "Ballerina Cappuccina", "Chef Crabracadabra", "Lionel Cactuseli", "Glorbo Fruttodrillo", "Blueberrini Octopusini", "Strawberelli Flamingelli", "Pandaccini Bananini", "Frigo Camelo", "Orangutini Ananassini", "Rhino Toasterino", "Bombardiro Crocodilo", "Bombombini Gusini", "Cavallo Virtuso", "Gorillo Watermelondrillo", "Spioniro Golubiro", "Zibra Zubra Zibralini", "Tigrilini Watermelini", "Coco Elefanto", "Girafa Celestre", "Gattatino Nyanino", "Matteo", "Tralalero Tralala", "Espresso Signora", "Odin Din Din Dun", "Statutino Libertino", "Trenostruzzo Turbo 3000", "Ballerino Lololo", "Trigoligre Frutonni", "Orcalero Orcala", "Los Crocodillitos", "Piccione Macchina", "La Vacca Staturno Saturnita", "Chimpanzini Spiderini", "Los Tralaleritos", "Las Tralaleritas", "Graipuss Medussi", "La Grande Combinasion", "Nuclearo Dinossauro", "Garama and Madundung", "Tortuginni Dragonfruitini", "Pot Hotspot", "Las Vaquitas Saturnitas", "Chicleteira Bicicleteira", "Karkerkar Kurkur", "Los Hotspotsitos", "Esok Sekolah", "Los Matteos", "Dul Dul Dul", "Blackhole Goat", "Nooo My Hotspot", "Sammyini Spyderini", "La Supreme Combinasion", "Ketupat Kepat", "Strawberry Elephant", "Meowl", "Skibidi Toilet"}

-- 3. MATH ENGINE
local function clean(t) return t:gsub("<[^>]+>", ""):gsub("%s+", " "):gsub("^%s+", "") end
local function formatVal(n)
    if n >= 10^9 then return string.format("%.1fb/s", n/10^9) end
    if n >= 10^6 then return string.format("%.1fm/s", n/10^6) end
    if n >= 10^3 then return string.format("%.1fk/s", n/10^3) end
    return tostring(n).."/s"
end
local function parse(t)
    local c = clean(t):lower():gsub(",", ""):gsub(" ", "")
    local n = tonumber(c:match("[%d%.]+"))
    if not n then return 0 end
    if c:find("b") then return n * 10^9 end
    if c:find("m") then return n * 10^6 end
    if c:find("k") then return n * 10^3 end
    return n
end

-- 4. UI SETUP
local ScreenGui = Instance.new("ScreenGui", game:GetService("CoreGui"))
local Main = Instance.new("Frame", ScreenGui)
Main.Size, Main.Position = UDim2.new(0, 240, 0, 310), UDim2.new(0.5, -120, 0.2, 0)
Main.BackgroundColor3, Main.Active, Main.Draggable = Color3.fromRGB(15, 15, 15), true, true
Instance.new("UICorner", Main)

local ToggleBtn = Instance.new("TextButton", Main)
ToggleBtn.Position, ToggleBtn.Size = UDim2.new(0, 5, 0, 5), UDim2.new(1, -10, 0, 40)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
ToggleBtn.Text = "AUTO-HOP: ON"
ToggleBtn.TextColor3, ToggleBtn.Font = Color3.new(1,1,1), Enum.Font.GothamBold
Instance.new("UICorner", ToggleBtn)

local Input = Instance.new("TextBox", Main)
Input.Position, Input.Size = UDim2.new(0, 5, 0, 50), UDim2.new(1, -10, 0, 30)
Input.BackgroundColor3, Input.Text = Color3.fromRGB(25, 25, 25), _G.SAB_Target
Input.TextColor3 = Color3.fromRGB(0, 255, 150)
Instance.new("UICorner", Input)

local ListBox = Instance.new("TextLabel", Main)
ListBox.Position, ListBox.Size = UDim2.new(0, 5, 0, 85), UDim2.new(1, -10, 0, 220)
ListBox.BackgroundColor3, ListBox.TextColor3 = Color3.fromRGB(5, 5, 5), Color3.new(1,1,1)
ListBox.Text, ListBox.TextSize, ListBox.TextYAlignment = "WAITING...", 12, Enum.TextYAlignment.Top
Instance.new("UICorner", ListBox)

-- 5. BUTTON & INPUT
ToggleBtn.MouseButton1Click:Connect(function()
    _G.SAB_AutoHop = not _G.SAB_AutoHop
    if _G.SAB_AutoHop then
        ToggleBtn.Text = "AUTO-HOP: ON"
        ToggleBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
    else
        ToggleBtn.Text = "AUTO-HOP: OFF"
        ToggleBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    end
end)

Input.FocusLost:Connect(function() 
    _G.SAB_Target = Input.Text 
    SaveValue(_G.SAB_Target)
end)

-- 6. STRICT BLACKLIST HOPPER
local function SmartServerHop()
    -- 1. Save THIS server to blacklist so we don't come back
    AddToBlacklist(game.JobId)
    local blacklist = GetBlacklist()

    ListBox.Text = ListBox.Text .. "\n\nSEARCHING FRESH SERVER..."
    
    local cursor = ""
    local attempts = 0
    
    while attempts < 15 do
        attempts = attempts + 1
        -- Add random number to URL to break Roblox Cache
        local url = "https://games.roproxy.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder=Desc&limit=100&excludeFullGames=true&qh="..math.random(1,9999)
        if cursor ~= "" then url = url .. "&cursor=" .. cursor end
        
        local success, result = pcall(function() return game:HttpGet(url) end)
        
        if success then
            local data = HttpService:JSONDecode(result)
            if data.data then
                for _, s in pairs(data.data) do
                    -- Check against Blacklist File
                    local isOld = false
                    for _, badId in pairs(blacklist) do
                        if s.id == badId then isOld = true break end
                    end
                    
                    if not isOld and s.id ~= game.JobId and s.playing < s.maxPlayers then
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, LP)
                        return -- Success!
                    end
                end
            end
            if data.nextPageCursor then cursor = data.nextPageCursor else break end
        end
        task.wait(0.2)
    end
    -- If all else fails, random jump
    TeleportService:Teleport(game.PlaceId) 
end

-- 7. SCANNER
local function UpdateList()
    local found = {}
    for _, v in pairs(workspace:GetDescendants()) do
        if v:IsA("TextLabel") and v.Visible and v.Text:find("/s") then
            local val = parse(v.Text)
            if val > 0 and val < 1000 * 10^9 then
                local bestName = "Unknown"
                if v.Parent:IsA("BillboardGui") then
                    for _, child in pairs(v.Parent:GetChildren()) do
                        if child:IsA("TextLabel") and child ~= v then
                            local cText = clean(child.Text)
                            for _, realName in pairs(UnitNames) do
                                if cText:find(realName) then bestName = realName break end
                            end
                        end
                    end
                end
                table.insert(found, {Name = bestName, Value = val})
            end
        end
    end
    table.sort(found, function(a, b) return a.Value > b.Value end)
    local d = "[TARGET: " .. _G.SAB_Target .. "]\n\n"
    for i = 1, 4 do if found[i] then d = d..i..". "..found[i].Name.."\n("..formatVal(found[i].Value)..")\n\n" end end
    ListBox.Text = d
    return found[1] and found[1].Value or 0
end

-- 8. ACTIVE MONITOR LOOP
task.spawn(function()
    while true do
        task.wait(2.5) -- Wait for load
        
        if _G.SAB_AutoHop then
            local currentMax = UpdateList()
            local targetNum = parse(_G.SAB_Target)
            
            if targetNum > 0 and currentMax >= targetNum then
                -- FOUND: Monitor Mode
                ListBox.TextColor3 = Color3.new(0, 1, 0)
                ToggleBtn.Text = "TARGET FOUND! (MONITORING)"
                ToggleBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
                
                if not soundDebounce then
                    for i = 1, 3 do
                        local s = Instance.new("Sound", workspace)
                        s.SoundId, s.Volume = "rbxassetid://138081509", 10
                        s:Play() task.wait(0.5)
                    end
                    soundDebounce = true
                end
            else
                -- NOT FOUND / LOST TARGET
                soundDebounce = false
                ListBox.TextColor3 = Color3.new(1, 1, 1)
                
                ListBox.Text = ListBox.Text .. "\n__________________\nLOW VALUE.\nHOPPING IN 3 SECONDS..."
                task.wait(1)
                ListBox.Text = ListBox.Text .. " 2..."
                task.wait(1)
                ListBox.Text = ListBox.Text .. " 1..."
                task.wait(1)
                
                SmartServerHop()
                task.wait(15) -- Pause while teleporting
            end
        else
            UpdateList()
            ListBox.Text = "[PAUSED]\n" .. ListBox.Text
            ListBox.TextColor3 = Color3.new(1, 0.5, 0.5)
        end
    end
end)
