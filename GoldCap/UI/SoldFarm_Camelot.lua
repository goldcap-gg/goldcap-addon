local _, GC = ...

-- WoW: Forever only (GoldCap_Camelot.toc): the farm session's card on the Sold tab, beside Road to
-- 40 (UI/SoldFrame.lua looks for GC.Sold.Farm and skips it when nil, which it is on retail). The
-- card: FARMING NOW or LAST FARM, gold an hour (the session's total until five minutes are farmed),
-- its most valuable item with the game's icon, and the total and the time. On hover: the time, the
-- coin, the items at a vendor and on the AH after its cut, gold an hour and what it counts, the
-- zones and the best items, each with its icon. The figures are Core/ForeverFarm.lua's.
local Sold = GC.Sold
local B = GC.Kit.Tokens.blizzard
local Farm = GC.ForeverFarm

Sold.Farm = {}

function Sold.Farm.Model(now)
  return GC.FarmClient and GC.FarmClient.Totals(now) or nil
end

local function icon(id)
  local item = _G.C_Item
  local ok, file = pcall(function() return item.GetItemIconByID(id) end)
  return ok and file or nil
end

local function nameOf(id)
  return GC.Util.ItemName(id) or GC.L["Item %d"]:format(id)
end

-- Paints `t` (Farm.Totals) on `card` with the Sold tab's own helpers (`kit`).
function Sold.Farm.Paint(card, t, kit)
  local Theme = GC.Theme
  card.farm = t
  kit.put(card.label, t.open and GC.L["FARMING NOW"] or GC.L["LAST FARM"])
  if t.perHour then
    kit.putValue(card, GC.L["%s an hour"]:format(kit.coins(t.perHour)), Theme.color.fg)
  else
    kit.putValue(card, kit.coins(t.total), Theme.color.fg)
  end
  local top = t.items[1]
  if top and top.best > 0 then
    card.icon:SetTexture(icon(top.id) or 134400)
    local q = Theme.QualityColor(top.q or 1, true)
    local edge = q and { q.r, q.g, q.b, 0.6 } or GC.Kit.Tokens.ink(0.16)
    card.iconEdge:SetColorTexture(edge[1], edge[2], edge[3], edge[4])
    card.icon:Show(); card.iconEdge:Show()
    card.hasIcon = true
    kit.put(card.name, top.n > 1 and GC.L["%s x%d"]:format(nameOf(top.id), top.n) or nameOf(top.id))
    kit.setColor(card.name, q and { q.r, q.g, q.b } or Theme.color.fg)
  end
  if t.perHour then
    kit.put(card.sub, GC.L["%s in %s"]:format(kit.coins(t.total), Farm.Duration(t.seconds)))
  else
    kit.put(card.sub, GC.L["%s so far: gold an hour after 5 minutes"]:format(Farm.Duration(t.seconds)))
  end
end

function Sold.Farm.Hover(owner, t)
  if not GameTooltip then return end
  local tip = GC.Util.ClientText
  local coin = GC.Util.CoinText
  local dim, white = B.text3, B.tipWhite
  local function pair(left, right)
    GameTooltip:AddDoubleLine(tip(left), tip(right), dim[1], dim[2], dim[3], white[1], white[2], white[3])
  end
  GameTooltip:SetOwner(owner, GC.Theme.TooltipAnchor and GC.Theme.TooltipAnchor(owner) or "ANCHOR_RIGHT")
  GameTooltip:SetText(tip(t.open and GC.L["FARMING NOW"] or GC.L["LAST FARM"]), B.tipTitle[1], B.tipTitle[2], B.tipTitle[3])
  pair(GC.L["Time farmed"], Farm.Duration(t.seconds))
  pair(GC.L["Coin"], coin(t.coin))
  pair(GC.L["Items at a vendor"], coin(t.vendor))
  pair(GC.L["Items on the AH after its cut"], coin(t.ah))
  if t.perHour then pair(GC.L["Gold an hour"], coin(t.perHour)) end
  -- Broken into lines here, and not again by the client: its wrap flag broke each of ours a second
  -- time at the tooltip's narrower width, leaving "at the better of" alone on a line.
  GameTooltip:AddLine(GC.Util.WrapText(tip(Farm.BasisLine(t.basis))), B.tipBody[1], B.tipBody[2], B.tipBody[3], false)
  if t.unpriced > 0 then
    GameTooltip:AddLine(GC.Util.WrapText(tip(GC.L["%d items have no AH price yet: scan the auction house."]:format(
      t.unpriced))), B.tipHint[1], B.tipHint[2], B.tipHint[3], false)
  end
  local zones = 0
  for _, z in ipairs(t.zones) do
    local name = GC.FarmClient.NAMES.zone(z.map)
    if name and zones < Farm.C.TOP_ZONES then
      if zones == 0 then GameTooltip:AddLine(" ") end
      zones = zones + 1
      pair(name, Farm.Duration(z.seconds))
    end
  end
  for i, it in ipairs(t.items) do
    if i > 5 or it.best <= 0 then break end
    if i == 1 then GameTooltip:AddLine(" ") end
    local file = icon(it.id)
    local label = (file and ("|T" .. file .. ":14:14|t ") or "") .. GC.L["%s x%d"]:format(nameOf(it.id), it.n)
    pair(label, coin(it.best))
  end
  if t.open then
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(tip(GC.L["Type /gc farm reset to start a new session."]), B.tipHint[1], B.tipHint[2], B.tipHint[3])
  end
  GameTooltip:Show()
end
