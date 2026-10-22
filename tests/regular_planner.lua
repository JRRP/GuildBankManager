-- Run from the addon directory: lua tests/regular_planner.lua
local GBM={SLOTS_PER_TAB=98,MAX_TABS=3,bank={tabs={}},db={tabs={}}}
C_Item = {}
function C_Item.GetItemInfo(id) return "Item "..id,nil,nil,nil,nil,nil,nil,20 end
assert(loadfile("Planner.lua"))("GuildBankManager",GBM)

local function tab(mode,entries)
    local td={mode=mode,canDeposit=true,canWithdraw=true,slots={}}
    for i=1,98 do
        local item=entries[i]
        td.slots[i]={itemID=item and item[1],count=item and item[2] or 0}
    end
    return td
end
local function totals()
    local out={}
    for _,td in pairs(GBM.bank.tabs) do
        for _,s in ipairs(td.slots) do
            if s.itemID then out[s.itemID]=(out[s.itemID] or 0)+s.count end
        end
    end
    return out
end
local function apply(a)
    assert(a.srcTab~=3 and a.dstTab~=3,"ignored tab touched")
    local src=GBM.bank.tabs[a.srcTab].slots[a.srcSlot]
    local dst=GBM.bank.tabs[a.dstTab].slots[a.dstSlot]
    assert(src.itemID and src.count>0,"empty source")
    assert(not dst.itemID or src.itemID==dst.itemID,"occupied destination")
    local n=a.amount or src.count
    assert(n>0 and n<=src.count and dst.count+n<=20,"invalid quantity")
    dst.itemID=src.itemID; dst.count=dst.count+n
    src.count=src.count-n
    if src.count==0 then src.itemID=nil end
end
local function run(rules,public,storage,replan,expectedCounts)
    GBM.db.tabs={[1]={mode="public",rules=rules},[2]={mode="storage",rules={}},[3]={mode="ignore",rules={}}}
    GBM.bank.tabs={[1]=tab("public",public),[2]=tab("storage",storage),[3]=tab("ignore",{[1]={99,7}})}
    local before=totals()
    local count=0
    while true do
        local plan,err=GBM:BuildPlan()
        assert(plan,err)
        -- The executor compares freshly built first actions before each move.
        local again=assert(GBM:BuildPlan())
        assert(#plan==#again,"unstable plan length")
        if #plan==0 then break end
        for _,key in ipairs({"kind","srcTab","srcSlot","dstTab","dstSlot","amount"}) do
            assert(plan[1][key]==again[1][key],"unstable first action")
        end
        for i=1,(replan and 1 or #plan) do apply(plan[i]); count=count+1 end
        assert(count<600,"sort did not converge")
    end
    local after=totals()
    for id,n in pairs(before) do assert(after[id]==n,"lost items") end
    for id,n in pairs(after) do assert(before[id]==n,"gained items") end
    local slot=1
    local configured={}
    for _,r in ipairs(rules) do
        configured[r.itemID]=true
        for _=1,r.slots do
            local s=GBM.bank.tabs[1].slots[slot]
            local expected=expectedCounts and expectedCounts[slot] or math.min(20,r.stackSize)
            assert(s.count==expected and (expected==0 and not s.itemID or s.itemID==r.itemID),"wrong target")
            slot=slot+1
        end
    end
    for i=slot,98 do
        local s=GBM.bank.tabs[1].slots[i]
        assert(not s.itemID or not configured[s.itemID],"configured surplus left in tail")
        if public[i] and not configured[public[i][1]] then
            assert(s.itemID==public[i][1] and s.count==public[i][2],"unrelated tail changed")
        end
    end
    return count
end

local rules={{itemID=1,stackSize=10,slots=2}}
for _,replan in ipairs({false,true}) do
    assert(run(rules,{},{{1,19}},replan,{10,9})==2,"one-item shortage should preserve partial fills")
    assert(run(rules,{{1,6}},{{1,2}},replan,{8,0})==1,"top up with remaining stock")
    assert(run(rules,{}, {},replan,{0,0})==0,"empty stock should be a no-op")
    assert(run(rules,{[5]={1,7}},{{1,2}},replan,{9,0})==2,"consume local and Storage stock")
    assert(run({{itemID=1,stackSize=10,slots=1},{itemID=2,stackSize=10,slots=1}},
        {},{{2,10}},replan,{0,10})==1,"missing item must not block later rules")
    assert(run(rules,{{1,14},{1,6}},{},replan)==1,"local excess should top up directly")
    assert(run(rules,{{1,6},{1,14}},{},replan)==1,"backward top-up")
    assert(run(rules,{{1,10},{1,10}},{},replan)==0,"correct stacks moved")
    assert(run({{itemID=1,stackSize=10,slots=1}},{{2,20}},{{2,19},{1,10}},replan)==2,"whole return fragmented")
    assert(run({{itemID=1,stackSize=10,slots=1},{itemID=2,stackSize=10,slots=1}},
        {[2]={1,10}},{{2,10}},replan)==2,"misplaced item took Storage detour")
    assert(run({{itemID=1,stackSize=10,slots=1},{itemID=2,stackSize=10,slots=1}},
        {{2,10},{1,10}},{},replan)==3,"swap needs only one buffer trip")
    assert(run({{itemID=1,stackSize=50,slots=1}},{{1,20}},{},replan)==0,"max-stack clamping")
end

math.randomseed(8124)
for trial=1,200 do
    local rs={}
    for id=1,3 do rs[id]={itemID=id,stackSize=math.random(1,20),slots=math.random(1,3)} end
    local public,storage={},{}
    for i=1,12 do if math.random()<0.8 then public[i]={math.random(1,4),math.random(1,20)} end end
    public[98]={99,7}
    for i=1,30 do storage[i]={math.floor((i-1)/10)+1,20} end
    run(rs,public,storage,false)
    run(rs,public,storage,true)
end
print("Regular planner passed: direct moves/top-ups, whole returns, swaps, clamping, stable plans, and 400 randomized runs.")
