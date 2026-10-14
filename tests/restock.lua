-- Run from the addon directory: lua tests/restock.lua
-- Model Retail 12.1.5: only the namespaced item API exists.
GetItemInfo = nil
local cached = true
C_Item = {}
function C_Item.GetItemInfo(id)
    assert(id == 255846)
    if cached then
        return "Harandar Celebration", "item:255846", 3, nil, nil, nil, nil, 1000
    end
end
local GBM = {
    MAX_TABS = 2,
    db = {options = {}, tabs = {
        {mode = "public", rules = {{itemID = 255846, name = "Saved name", link = "item:255846",
            stackSize = 50, slots = 7, reserveMultiplier = 0}}},
        {mode = "storage", rules = {}},
    }},
    bank = {tabs = {
        {mode = "public", slots = {{itemID = 255846, count = 300}}},
        {mode = "storage", slots = {}},
    }},
}
assert(loadfile("Auctionator.lua"))("GuildBankManager", GBM)
local entries = GBM:BuildRestockList()
assert(#entries == 1 and entries[1].missing == 50, "reported restock scenario")
assert(entries[1].name == "Harandar Celebration" and entries[1].link == "item:255846")
assert(entries[1].unitPrice == nil, "Auctionator is optional")
assert(GBM:GetCraftedQualityMarkup(255846) == nil, "ungraded item markup")
cached = false
entries = GBM:BuildRestockList()
assert(entries[1].name == "Saved name" and entries[1].missing == 50, "uncached item fallback")
assert(GBM:GetCraftedQualityMarkup(255846) == nil, "uncached item markup")
GBM.bank.tabs[2].slots = {{itemID = 255846, count = 50}}
assert(#GBM:BuildRestockList() == 0, "storage satisfies restock deficit")
print("Restock passed: missing global API, 50-unit deficit, uncached fallback, optional Auctionator, and storage stock.")
