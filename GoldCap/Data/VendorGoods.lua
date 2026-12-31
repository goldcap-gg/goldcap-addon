local _, GC = ...

-- Everyday crafting goods a vendor sells for gold, and what one costs in copper: the reagents of the
-- Midnight professions, each on a profession supplier's own list, at the price the client's item data
-- carries. The same list goldcap.gg's leveling plans mark as sold by a vendor. A price the player saw
-- at a merchant comes first (Core/VendorPrices.lua). Never add an item for its BuyPrice alone: the
-- client carries one for most items no vendor sells.
GC.VendorGoods = {
  units = {
    [251665] = 700, -- Silverleaf Thread
    [251691] = 700, -- Embroidery Floss
    [243060] = 3000, -- Luminant Flux
    [253302] = 2105, -- Malleable Wireframe
    [253303] = 2105, -- Pile of Junk
    [245881] = 2105, -- Lexicologist's Vellum
    [245882] = 3595, -- Thalassian Songwater
    [244174] = 100000, -- Refulgent Copper Rod
    [38682] = 1000, -- Enchanting Vellum
    [247811] = 125000, -- Oil of Heartwood
    [242647] = 1000, -- Tavern Fixings
    [242646] = 1075, -- Pouch of Spices
    [242643] = 860, -- A Big Ol' Stick of Butter
    [242644] = 770, -- Mana-Wyrm Essence
    [242641] = 1010, -- Cooking Spirits
    [242645] = 1125, -- Ripened Vegetable Assortment
    [242642] = 1225, -- Thalassian Herbs
  },
}
