local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Window = Rayfield:CreateWindow({
    Name = "Christmas Forever Pack Analyzer",
    LoadingTitle = "Loading Analyzer...",
    LoadingSubtitle = "by Sirius",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "ForeverPackAnalyzer",
        FileName = "Config"
    },
    Discord = {
        Enabled = false,
        Invite = "noinvitelink",
        RememberJoins = true
    },
    KeySystem = false,
    KeySettings = {
        Title = "Untitled",
        Subtitle = "Key System",
        Note = "No method of obtaining the key is provided",
        FileName = "Key",
        SaveKey = true,
        GrabKeyFromSite = false,
        Key = {"Hello"}
    }
})

-- Global variables
_G.AnalyzeTierCount = 1000
_G.ShowAllRewards = false

-- Main analysis function
local function analyzeForeverPack()
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    
    -- Attempt to load required modules
    local success, Knit = pcall(function()
        return require(ReplicatedStorage.Packages.Knit)
    end)
    
    if not success then
        return nil, "Failed to load Knit. Make sure the game is fully loaded."
    end
    
    local DataController = Knit.GetController("DataController")
    local ChristmasForeverPack = require(ReplicatedStorage.Shared.List.Christmas.ChristmasForeverPack)
    local Functions = require(ReplicatedStorage.Shared.Functions)
    
    -- Get player data
    local playerData = DataController:getData()
    local currentTier = playerData.christmasForeverPackTier
    local resets = playerData.christmasForeverPackResets
    
    -- Check for reset (24+ hours since last claim)
    if os.time() - playerData.christmasForeverPackLast > 86400 then
        currentTier = 0
        resets = resets + 1
    end
    
    -- Statistics tracking
    local stats = {
        totalFree = 0,
        totalRobux = 0,
        totalRobuxCost = 0,
        itemCounts = {},
        classCounts = {},
        tierLevelCounts = {}
    }
    
    local results = {
        basicInfo = {},
        rewards = {},
        statistics = {},
        topItems = {},
        classDistribution = {}
    }
    
    -- Basic information
    results.basicInfo.currentTier = currentTier
    results.basicInfo.resets = resets
    results.basicInfo.lastClaimed = os.date("%Y-%m-%d %H:%M:%S", playerData.christmasForeverPackLast)
    results.basicInfo.isReset = (os.time() - playerData.christmasForeverPackLast > 86400)
    
    local tierCount = _G.AnalyzeTierCount or 1000
    
    -- Analyze upcoming tiers
    for i = 1, tierCount do
        local nextTierNum = currentTier + i
        local distance = i
        
        -- Calculate tier level (determines reward pool)
        local tierLevel
        if nextTierNum == 1 then
            tierLevel = 1
        else
            tierLevel = math.floor(nextTierNum / 8) + 2
        end
        tierLevel = math.clamp(tierLevel, 1, #ChristmasForeverPack)
        
        -- Get the reward
        local rewardPool = ChristmasForeverPack[tierLevel].rewards
        local randomIndex = Functions.getRandom(rewardPool, playerData.randomSeed * (3 + resets) + nextTierNum)
        local rewardData = rewardPool[randomIndex]
        
        local item = rewardData.item
        local itemName = item:getName()
        local itemClass = item:getClass()
        local price = ChristmasForeverPack[tierLevel].price
        
        -- Determine if it's free or robux
        local costType
        local costDisplay
        if nextTierNum % 4 == 2 then
            costType = "ROBUX"
            costDisplay = price .. " R$"
            stats.totalRobux = stats.totalRobux + 1
            stats.totalRobuxCost = stats.totalRobuxCost + price
        else
            costType = "FREE"
            costDisplay = "FREE"
            stats.totalFree = stats.totalFree + 1
        end
        
        -- Track statistics
        stats.itemCounts[itemName] = (stats.itemCounts[itemName] or 0) + 1
        stats.classCounts[itemClass] = (stats.classCounts[itemClass] or 0) + 1
        stats.tierLevelCounts[tierLevel] = (stats.tierLevelCounts[tierLevel] or 0) + 1
        
        -- Store reward info (limited to first 50 for performance)
        if i <= 50 then
            table.insert(results.rewards, {
                tier = nextTierNum,
                cost = costDisplay,
                name = itemName,
                class = itemClass,
                level = tierLevel,
                isNext = (i == 1),
                distance = distance
            })
        end
    end
    
    -- Store statistics
    results.statistics.totalFree = stats.totalFree
    results.statistics.totalRobux = stats.totalRobux
    results.statistics.totalRobuxCost = stats.totalRobuxCost
    results.statistics.tierCount = tierCount
    
    -- Sort items by frequency
    local sortedItems = {}
    for itemName, count in pairs(stats.itemCounts) do
        table.insert(sortedItems, {name = itemName, count = count})
    end
    table.sort(sortedItems, function(a, b) return a.count > b.count end)
    
    -- Store top 20 items
    for i = 1, math.min(20, #sortedItems) do
        table.insert(results.topItems, {
            rank = i,
            name = sortedItems[i].name,
            count = sortedItems[i].count,
            percentage = (sortedItems[i].count / tierCount) * 100
        })
    end
    
    -- Store class distribution
    local sortedClasses = {}
    for class, count in pairs(stats.classCounts) do
        table.insert(sortedClasses, {class = class, count = count})
    end
    table.sort(sortedClasses, function(a, b) return a.count > b.count end)
    
    for _, data in ipairs(sortedClasses) do
        table.insert(results.classDistribution, {
            class = data.class,
            count = data.count,
            percentage = (data.count / tierCount) * 100
        })
    end
    
    -- Store tier level distribution
    results.tierLevelDistribution = {}
    for i = 1, #ChristmasForeverPack do
        local count = stats.tierLevelCounts[i] or 0
        table.insert(results.tierLevelDistribution, {
            level = i,
            price = ChristmasForeverPack[i].price,
            count = count,
            percentage = (count / tierCount) * 100
        })
    end
    
    return results, nil
end

-- Create tabs
local MainTab = Window:CreateTab("Analysis", 4483362458)

-- Analysis button
local AnalyzeButton = MainTab:CreateButton({
    Name = "Run Analysis",
    Callback = function()
        local results, error = analyzeForeverPack()
        
        if error then
            local ErrorTab = Window:CreateTab("Error", 4483362458)
            ErrorTab:CreateSection("Analysis Failed")
            ErrorTab:CreateLabel("Error: " .. error)
            ErrorTab:CreateParagraph({
                Title = "Troubleshooting",
                Content = "1. Make sure the game is fully loaded\n2. Ensure you have access to the Christmas Forever Pack\n3. Wait for all game modules to load"
            })
            return
        end
        
        -- Create Results tab
        local ResultsTab = Window:CreateTab("Results", 4483362458)
        
        -- Basic Information Section
        ResultsTab:CreateSection("Basic Information")
        ResultsTab:CreateLabel("Current Tier: " .. results.basicInfo.currentTier)
        ResultsTab:CreateLabel("Resets: " .. results.basicInfo.resets)
        ResultsTab:CreateLabel("Last Claimed: " .. results.basicInfo.lastClaimed)
        if results.basicInfo.isReset then
            ResultsTab:CreateLabel("Status: READY TO CLAIM (Reset available)")
        else
            ResultsTab:CreateLabel("Status: Active")
        end
        
        -- Next Rewards Section
        ResultsTab:CreateSection("Upcoming Rewards (First 50)")
        for _, reward in ipairs(results.rewards) do
            local prefix = reward.isNext and "→ NEXT: " or ("+" .. (reward.distance - 1) .. ": ")
            local text = string.format("%sTier %d - %s (%s) - %s", 
                prefix, reward.tier, reward.name, reward.class, reward.cost)
            ResultsTab:CreateLabel(text)
        end
        
        -- Statistics Section
        ResultsTab:CreateSection("Statistics (Next " .. results.statistics.tierCount .. " Tiers)")
        ResultsTab:CreateLabel(string.format("Free Rewards: %d (%.1f%%)", 
            results.statistics.totalFree, 
            (results.statistics.totalFree / results.statistics.tierCount) * 100))
        ResultsTab:CreateLabel(string.format("Robux Rewards: %d (%.1f%%)", 
            results.statistics.totalRobux, 
            (results.statistics.totalRobux / results.statistics.tierCount) * 100))
        ResultsTab:CreateLabel("Total Robux Cost: " .. results.statistics.totalRobuxCost .. " R$")
        
        -- Class Distribution Section
        ResultsTab:CreateSection("Rewards by Class")
        for _, classData in ipairs(results.classDistribution) do
            ResultsTab:CreateLabel(string.format("%s: %d (%.1f%%)", 
                classData.class, classData.count, classData.percentage))
        end
        
        -- Tier Level Distribution
        ResultsTab:CreateSection("Rewards by Tier Level")
        for _, tierData in ipairs(results.tierLevelDistribution) do
            if tierData.count > 0 then
                ResultsTab:CreateLabel(string.format("Level %d (%d R$): %d (%.1f%%)", 
                    tierData.level, tierData.price, tierData.count, tierData.percentage))
            end
        end
        
        -- Top Items Section
        ResultsTab:CreateSection("Top 20 Most Common Items")
        for _, itemData in ipairs(results.topItems) do
            ResultsTab:CreateLabel(string.format("%d. %s: %d times (%.1f%%)", 
                itemData.rank, itemData.name, itemData.count, itemData.percentage))
        end
        
        -- Pattern Info Section
        ResultsTab:CreateSection("Reward Pattern")
        ResultsTab:CreateParagraph({
            Title = "Every 4 tiers pattern:",
            Content = "Tier X+1: FREE\nTier X+2: ROBUX (paid)\nTier X+3: FREE\nTier X+4: FREE"
        })
        
        -- Price Tiers Info
        ResultsTab:CreateSection("Price Tiers (every 8 levels)")
        for i = 1, #results.tierLevelDistribution do
            local tierRange
            if i == 1 then
                tierRange = "1"
            else
                tierRange = string.format("%d-%d", (i-1)*8 + 1, i*8)
            end
            ResultsTab:CreateLabel("Tiers " .. tierRange .. ": " .. results.tierLevelDistribution[i].price .. " R$")
        end
    end,
})

-- Export Tab
local ExportTab = Window:CreateTab("Export", 4483362458)
ExportTab:CreateSection("Export Data")

-- Copy to clipboard button
ExportTab:CreateButton({
    Name = "Copy Full Analysis to Clipboard",
    Callback = function()
        local results, error = analyzeForeverPack()
        
        if error then
            return
        end
        
        local output = {}
        
        table.insert(output, "=== CHRISTMAS FOREVER PACK - FULL ANALYSIS ===")
        table.insert(output, "Current Tier: " .. results.basicInfo.currentTier)
        table.insert(output, "Resets: " .. results.basicInfo.resets)
        table.insert(output, "Last Claimed: " .. results.basicInfo.lastClaimed)
        table.insert(output, "")
        
        table.insert(output, "=== STATISTICS (Next " .. results.statistics.tierCount .. " Tiers) ===")
        table.insert(output, string.format("Total Free Rewards: %d (%.1f%%)", 
            results.statistics.totalFree, 
            (results.statistics.totalFree / results.statistics.tierCount) * 100))
        table.insert(output, string.format("Total Robux Rewards: %d (%.1f%%)", 
            results.statistics.totalRobux, 
            (results.statistics.totalRobux / results.statistics.tierCount) * 100))
        table.insert(output, "Total Robux Cost: " .. results.statistics.totalRobuxCost .. " R$")
        table.insert(output, "")
        
        table.insert(output, "=== REWARDS BY ITEM TYPE ===")
        for _, classData in ipairs(results.classDistribution) do
            table.insert(output, string.format("  %s: %d (%.1f%%)", 
                classData.class, classData.count, classData.percentage))
        end
        table.insert(output, "")
        
        table.insert(output, "=== TOP 20 MOST COMMON ITEMS ===")
        for _, itemData in ipairs(results.topItems) do
            table.insert(output, string.format("  %d. %s: %d times (%.1f%%)", 
                itemData.rank, itemData.name, itemData.count, itemData.percentage))
        end
        
        local text = table.concat(output, "\n")
        
        if setclipboard then
            setclipboard(text)
        end
    end,
})

-- Save detailed report to file
ExportTab:CreateButton({
    Name = "Generate Detailed Report",
    Callback = function()
        local results, error = analyzeForeverPack()
        
        if error then
            return
        end
        
        local output = {}
        
        table.insert(output, string.rep("=", 60))
        table.insert(output, "CHRISTMAS FOREVER PACK - DETAILED ANALYSIS REPORT")
        table.insert(output, string.rep("=", 60))
        table.insert(output, "")
        
        table.insert(output, "PLAYER INFORMATION:")
        table.insert(output, string.rep("-", 30))
        table.insert(output, "Current Tier: " .. results.basicInfo.currentTier)
        table.insert(output, "Total Resets: " .. results.basicInfo.resets)
        table.insert(output, "Last Claim: " .. results.basicInfo.lastClaimed)
        table.insert(output, "")
        
        table.insert(output, "NEXT 50 REWARDS:")
        table.insert(output, string.rep("-", 30))
        table.insert(output, string.format("%-6s %-8s %-12s %-35s %-15s", 
            "Status", "Tier", "Cost", "Item Name", "Class"))
        
        for _, reward in ipairs(results.rewards) do
            local status = reward.isNext and "NEXT" or ("+" .. (reward.distance - 1))
            table.insert(output, string.format("%-6s %-8d %-12s %-35s %-15s", 
                status, reward.tier, reward.cost, reward.name:sub(1, 35), reward.class))
        end
        table.insert(output, "")
        
        table.insert(output, "STATISTICAL SUMMARY:")
        table.insert(output, string.rep("-", 30))
        table.insert(output, "Analysis Range: Next " .. results.statistics.tierCount .. " tiers")
        table.insert(output, string.format("Free Rewards: %d (%.2f%%)", 
            results.statistics.totalFree, 
            (results.statistics.totalFree / results.statistics.tierCount) * 100))
        table.insert(output, string.format("Robux Rewards: %d (%.2f%%)", 
            results.statistics.totalRobux, 
            (results.statistics.totalRobux / results.statistics.tierCount) * 100))
        table.insert(output, "Total Robux Required: " .. results.statistics.totalRobuxCost .. " R$")
        table.insert(output, "")
        
        table.insert(output, "DISTRIBUTION BY CLASS:")
        table.insert(output, string.rep("-", 30))
        for _, classData in ipairs(results.classDistribution) do
            table.insert(output, string.format("%-20s: %4d items (%.2f%%)", 
                classData.class, classData.count, classData.percentage))
        end
        table.insert(output, "")
        
        table.insert(output, "ITEM FREQUENCY RANKING:")
        table.insert(output, string.rep("-", 30))
        for _, itemData in ipairs(results.topItems) do
            table.insert(output, string.format("%2d. %-35s: %3d times (%.2f%%)", 
                itemData.rank, itemData.name, itemData.count, itemData.percentage))
        end
        
        local text = table.concat(output, "\n")
        
        if writefile then
            local fileName = "ForeverPack_Report_" .. os.time() .. ".txt"
            writefile(fileName, text)
        elseif setclipboard then
            setclipboard(text)
        end
    end,
})

-- Settings Tab
local SettingsTab = Window:CreateTab("Settings", 4483362458)
SettingsTab:CreateSection("Analysis Parameters")

SettingsTab:CreateSlider({
    Name = "Number of Tiers to Analyze",
    Range = {50, 2000},
    Increment = 50,
    Suffix = "tiers",
    CurrentValue = 1000,
    Flag = "TierCount",
    Callback = function(Value)
        _G.AnalyzeTierCount = Value
    end,
})

SettingsTab:CreateToggle({
    Name = "Show Advanced Statistics",
    CurrentValue = false,
    Flag = "ShowAdvancedStats",
    Callback = function(Value)
        _G.ShowAdvancedStats = Value
    end,
})

SettingsTab:CreateToggle({
    Name = "Auto-Refresh on Game Load",
    CurrentValue = false,
    Flag = "AutoRefresh",
    Callback = function(Value)
        _G.AutoRefresh = Value
    end,
})

-- Info Tab
local InfoTab = Window:CreateTab("Information", 4483362458)
InfoTab:CreateSection("About Forever Pack System")

InfoTab:CreateParagraph({
    Title = "How the System Works",
    Content = "The Christmas Forever Pack is a reward system with a 4-tier pattern:\n• Tier X+1: Free\n• Tier X+2: Robux (paid)\n• Tier X+3: Free\n• Tier X+4: Free\n\nThe Robux price increases every 8 tiers."
})

InfoTab:CreateParagraph({
    Title = "Reset Mechanism",
    Content = "The pack resets to tier 0 if 24 hours have passed since the last claim. Each reset increases the random seed multiplier."
})

InfoTab:CreateParagraph({
    Title = "Tier Levels",
    Content = "Higher tier levels unlock better reward pools. The tier level is calculated as: floor(currentTier / 8) + 2"
})

InfoTab:CreateParagraph({
    Title = "Usage",
    Content = "1. Click 'Run Analysis' in the Analysis tab\n2. View results in the Results tab\n3. Export data using the Export tab\n4. Adjust settings as needed"
})

-- Load configuration
Rayfield:LoadConfiguration()