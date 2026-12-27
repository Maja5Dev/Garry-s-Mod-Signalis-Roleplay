
--local ragSuffix = "_rag"
local ragSuffix = ""

local moneyAmounts = {
    -- coins, no 0.25 and 0.5 ones because dropped money can only hold whole marks
    {value = 1,     amount = 1,     mdl = "models/eternalis/currency/coin_1.mdl"},

    -- banknotes
    {value = 1,     amount = 1,     mdl = "models/eternalis/currency/banknote_1"..ragSuffix..".mdl"},
    {value = 2,     amount = 1,     mdl = "models/eternalis/currency/banknote_2"..ragSuffix..".mdl"},
    {value = 5,     amount = 1,     mdl = "models/eternalis/currency/banknote_5"..ragSuffix..".mdl"},
    {value = 10,    amount = 1,     mdl = "models/eternalis/currency/banknote_10"..ragSuffix..".mdl"},
    {value = 20,    amount = 1,     mdl = "models/eternalis/currency/banknote_20"..ragSuffix..".mdl"},
    {value = 50,    amount = 1,     mdl = "models/eternalis/currency/banknote_50"..ragSuffix..".mdl"},
    {value = 100,   amount = 1,     mdl = "models/eternalis/currency/banknote_100"..ragSuffix..".mdl"},
    
    -- clusters
    {value = 1,     amount = 10,    mdl = "models/eternalis/currency/banknote_1_cluster_10.mdl"},
    {value = 2,     amount = 10,    mdl = "models/eternalis/currency/banknote_2_cluster_10.mdl"},
    {value = 5,     amount = 10,    mdl = "models/eternalis/currency/banknote_5_cluster_10.mdl"},
    {value = 10,    amount = 10,    mdl = "models/eternalis/currency/banknote_10_cluster_10.mdl"},
    {value = 20,    amount = 10,    mdl = "models/eternalis/currency/banknote_20_cluster_10.mdl"},
    {value = 50,    amount = 10,    mdl = "models/eternalis/currency/banknote_50_cluster_10.mdl"},
    {value = 100,   amount = 10,    mdl = "models/eternalis/currency/banknote_100_cluster_10.mdl"},
}

-- Sort the moneyAmounts table by value in descending order
table.sort(moneyAmounts, function(a, b) return (a.value * a.amount) > (b.value * b.amount) end)

-- more than this gets put together in the last one, every one of them is an entity
local MAX_PILES = 20

function MoneySort(amount)
    local sortedMoney = {}
    amount = math.floor(amount)

    while amount > 0 do
        if #sortedMoney == MAX_PILES - 1 then
            -- looks like the biggest one it's worth
            for _, money in ipairs(moneyAmounts) do
                if amount >= money.value * money.amount then
                    table.insert(sortedMoney, {value = amount, amount = 1, mdl = money.mdl})
                    break
                end
            end

            break
        end

        local added = false
        for _, money in ipairs(moneyAmounts) do
            local unitValue = money.value * money.amount

            if amount >= unitValue then
                -- Randomly decide whether to use this denomination or continue looking
                if math.random() > 0.5 then
                    table.insert(sortedMoney, money)
                    amount = amount - unitValue
                    added = true
                    break
                end
            end
        end
        -- If no suitable denomination was randomly chosen, force the highest possible
        if not added then
            for _, money in ipairs(moneyAmounts) do
                local unitValue = money.value * money.amount
                if amount >= unitValue then
                    table.insert(sortedMoney, money)
                    amount = amount - unitValue
                    break
                end
            end
        end
    end

    --PrintTable(sortedMoney)

    return sortedMoney
end
