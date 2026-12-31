local _, GC = ...

-- WoW: Forever: everyday trade goods a vendor sells for gold, and what one costs in copper, at the
-- price the game's own item data carries (its BuyPrice over the size of the stack it buys). The same
-- list goldcap.gg's profession routes mark as sold by a vendor. A price the player saw at a merchant
-- comes first (Core/VendorPrices.lua). Never add an item for its BuyPrice alone: the client carries
-- one for most items no vendor sells.
GC.VendorGoods = {
  units = {
    [159] = 5, -- Refreshing Spring Water
    [1179] = 25, -- Ice Cold Milk
    [2320] = 10, -- Coarse Thread
    [2321] = 100, -- Fine Thread
    [2324] = 25, -- Bleach
    [2325] = 1000, -- Black Dye
    [2596] = 120, -- Skin of Dwarven Stout
    [2604] = 50, -- Red Dye
    [2605] = 100, -- Green Dye
    [2678] = 2, -- Mild Spices
    [2692] = 40, -- Hot Spices
    [2880] = 100, -- Weak Flux
    [3371] = 4, -- Empty Vial
    [3372] = 40, -- Leaded Vial
    [3466] = 2000, -- Strong Flux
    [3713] = 160, -- Soothing Spices
    [3857] = 500, -- Coal
    [4289] = 50, -- Salt
    [4291] = 500, -- Silken Thread
    [4340] = 350, -- Gray Dye
    [4342] = 2500, -- Purple Dye
    [4399] = 200, -- Wooden Stock
    [4400] = 2000, -- Heavy Stock
    [4470] = 38, -- Simple Wood
    [6217] = 124, -- Copper Rod
    [6260] = 50, -- Blue Dye
    [6261] = 1000, -- Orange Dye
    [8343] = 2000, -- Heavy Silken Thread
    [8925] = 500, -- Crystal Vial
    [10290] = 2500, -- Pink Dye
    [10647] = 2000, -- Engineer's Ink
    [11291] = 4500, -- Star Wood
    [14341] = 5000, -- Rune Thread
    [18256] = 6000, -- Imbued Vial
    [18567] = 150000, -- Elemental Flux
    [247786] = 10, -- Mote of Magic
  },
}
