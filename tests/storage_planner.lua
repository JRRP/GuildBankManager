-- Run from the addon directory with Lua 5.1+: lua tests/storage_planner.lua
local GBM={SLOTS_PER_TAB=98,MAX_TABS=2,bank={tabs={}}}
C_Item = {}
function C_Item.GetItemInfo(id)
    return ("Item %03d"):format(id),nil,nil,nil,nil,nil,nil,20,nil,nil,nil,1,1
end
assert(loadfile("StoragePlanner.lua"))("GuildBankManager",GBM)

local function bank(entries)
    local td={mode="storage",canDeposit=true,canWithdraw=true,slots={}}
    for i=1,98 do
        local item=entries[i]
        td.slots[i]={itemID=item and item[1],count=item and item[2] or 0}
    end
    return td
end
local function totals(td)
    local out={}
    for _,s in ipairs(td.slots) do
        if s.itemID then out[s.itemID]=(out[s.itemID] or 0)+s.count end
    end
    return out
end
local function apply(action)
    local src=GBM.bank.tabs[action.srcTab].slots[action.srcSlot]
    local dst=GBM.bank.tabs[action.dstTab].slots[action.dstSlot]
    assert(src.itemID and src.count>0,"empty source")
    assert(not dst.itemID or dst.itemID==src.itemID,"unsafe occupied destination")
    local amount=action.amount or src.count
    assert(amount>0 and amount<=src.count)
    assert(dst.count+amount<=20,"stack overflow")
    dst.itemID=src.itemID; dst.count=dst.count+amount
    src.count=src.count-amount
    if src.count==0 then src.itemID=nil end
end
local function run(entries,replan)
    GBM.bank.tabs={[1]=bank(entries)}
    local original=totals(GBM.bank.tabs[1])
    local count=0
    while true do
        local plan,err=GBM:BuildStoragePlan()
        assert(plan,err)
        if #plan==0 then break end
        for i=1,(replan and 1 or #plan) do apply(plan[i]); count=count+1 end
        assert(count<600,"sort failed to converge")
    end
    local actual=totals(GBM.bank.tabs[1])
    for id,n in pairs(original) do assert(actual[id]==n,"inventory changed") end
    for id,n in pairs(actual) do assert(original[id]==n,"inventory gained items") end
    local previous,empty
    for _,s in ipairs(GBM.bank.tabs[1].slots) do
        if s.itemID then
            assert(not empty,"gap before stock")
            if previous then
                assert(previous.itemID<s.itemID or (previous.itemID==s.itemID and previous.count>=s.count),"wrong order")
                if previous.itemID==s.itemID then assert(previous.count==20,"unmerged partial stacks") end
            end
            previous=s
        else empty=true end
    end
    return count
end

local runOfItems={}
for i=2,14 do runOfItems[i]={1,20} end
GBM.bank.tabs={[1]=bank(runOfItems)}
local plan=assert(GBM:BuildStoragePlan())
assert(#plan==1 and plan[1].srcSlot==14 and plan[1].dstSlot==1,"expected only slot 14 to slot 1")
assert(run(runOfItems,true)==1)
assert(run({[1]={1,20},[3]={1,20},[4]={1,20}},true)==1)
assert(run({[1]={1,20},[2]={1,20}},true)==0)
assert(run({[1]={2,20},[2]={1,20},[3]={1,20}},true)==3)
run({[2]={1,7},[3]={1,18},[4]={2,20},[8]={1,15}},true)

-- Exercise the same replan-after-each-transaction behavior as Executor.lua,
-- as well as execution of an entire preview plan.
math.randomseed(1729)
for trial=1,300 do
    local entries={}
    for slot=1,97 do
        if math.random()<0.7 then entries[slot]={math.random(1,8),math.random(1,20)} end
    end
    run(entries,true)
    run(entries,false)
end

GBM.bank.tabs={[1]=bank({[1]={1,20}}),[2]=bank({[2]={2,20}})}
GBM.bank.tabs[2].mode="ignore"
assert(#assert(GBM:BuildStoragePlan())==0,"ignored tab changed")
GBM.bank.tabs[1].slots[1].locked=true
assert(GBM:BuildStoragePlan()==nil,"locked slot accepted")
GBM.bank.tabs[1].slots[1].locked=nil
GBM.bank.tabs[1].canWithdraw=false
assert(GBM:BuildStoragePlan()==nil,"missing permission accepted")
local full={}
for i=1,98 do full[i]={i==1 and 2 or 1,20} end
GBM.bank.tabs={[1]=bank(full)}
assert(GBM:BuildStoragePlan()==nil,"missing buffer accepted")
print("Storage planner passed: 14-to-1 regression, gap/partial/mixed stacks, 600 randomized runs, and safety guards.")
