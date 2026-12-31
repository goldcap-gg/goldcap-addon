local _, GC = ...

-- Reads every merchant the player opens and keeps what it asks (Core/VendorPrices.lua), in both
-- games. On MERCHANT_SHOW and MERCHANT_UPDATE, this file's own event frame, each registered under
-- pcall. MERCHANT_UPDATE comes again and again while the window is open (stock, item data arriving):
-- one read on the next frame for all of them.
GC.MerchantPrices = {}
local M = GC.MerchantPrices

--- The save the prices are kept in: GoldCapDB, as WoW: Forever's modules reach it there, else as
--- every other one does.
function M.Root()
  local F = GC.ForeverScan
  return F and F.Root and F.Root() or GC.db
end

--- Reads the merchant window the player has open. Answers how many items it kept. A price that is
--- news moves lines of the list on screen, so the vendor panel and the BUY tab, both drawn before it
--- was read, are drawn again.
function M.Read(now)
  local root = M.Root()
  local count = _G.GetMerchantNumItems
  if not root or type(count) ~= "function" then return 0 end
  local okN, n = pcall(count)
  if not okN or type(n) ~= "number" then return 0 end
  local rows = {}
  for index = 1, n do
    local row = GC.VendorBuys.MerchantRow(index)
    if row and type(row.itemID) == "number" then rows[#rows + 1] = row end
  end
  local kept, news = GC.VendorPrices.Record(root, GC.BuyVendor.Offers(rows), now or time())
  if news > 0 then
    if GC.BuyVendorPanel and GC.BuyVendorPanel.OnListChanged then GC.BuyVendorPanel.OnListChanged() end
    if GC.Buy and GC.Buy.RefreshIfShown then GC.Buy.RefreshIfShown() end
  end
  return kept
end

--- What a vendor asks for one of an item (GC.VendorPrices.BuyUnit), for the BUY tab.
function M.BuyUnit(itemID, listed)
  return GC.VendorPrices.BuyUnit(M.Root(), itemID, listed)
end

local pending = false
local function readSoon()
  if pending then return end
  pending = true
  local timer = _G.C_Timer
  local function read()
    pending = false
    pcall(M.Read)
  end
  if type(timer) == "table" and type(timer.After) == "function" then timer.After(0, read) else read() end
end

if type(CreateFrame) == "function" then
  local events = CreateFrame("Frame")
  for _, event in ipairs({ "MERCHANT_SHOW", "MERCHANT_UPDATE" }) do pcall(events.RegisterEvent, events, event) end
  events:SetScript("OnEvent", readSoon)
  M._events = events
end
