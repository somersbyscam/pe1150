import api

proc newSignItem*(name: string, id: int32): SignItem =
  new(result)
  construct(Item(result), name, int16(id))

proc newRedStoneDustItem*(name: string, id: int32): RedStoneDustItem =
  new(result)
  construct(Item(result), name, int16(id))

proc newSnowballItem*(name: string, id: int32): SnowballItem =
  new(result)
  construct(Item(result), name, int16(id))

proc newEggItem*(name: string, id: int32): EggItem =
  new(result)
  construct(Item(result), name, int16(id))

proc newShearsItem*(name: string, id: int32): ShearsItem =
  new(result)
  construct(Item(result), name, int16(id))
  result.maxDamage = 0xee

proc newBedItem*(name: string, id: int32): BedItem =
  new(result)
  construct(Item(result), name, int16(id))
  result.uvItem = TextureAtlasItem()
  result.stackedByData = true

proc newWeaponItem*(name: string, id: int32, tier: var ItemTier): WeaponItem =
  new(result)
  construct(Item(result), name, int16(id))
  result.tier = addr tier
  result.maxStackSize = 1
  result.maxDamage = int16(tier.uses)
  result.maxUseDuration = 0x11940
  result.damage = tier.damage + 4

proc newClothBlockItem*(name: string, id: int32, parentBlock: Block): ClothBlockItem =
  new(result)
  construct(BlockItem(result), name, id)
  result.maxDamage = 0
  result.stackedByData = true

proc newStoneSlabBlockItem*(name: string, id: int32): StoneSlabBlockItem =
  new(result)
  construct(BlockItem(result), name, id)
  result.maxDamage = 0
  result.stackedByData = true

proc newSaplingBlockItem*(name: string, id: int32): SaplingBlockItem =
  new(result)
  construct(BlockItem(result), name, id)
  result.maxDamage = 0
  result.stackedByData = true

proc newLeafBlockItem*(name: string, id: int32, parentBlock: Block): LeafBlockItem =
  new(result)
  construct(BlockItem(result), name, id)
  result.parentBlock = parentBlock
  result.maxDamage = 0
  result.stackedByData = true

proc newWaterLilyBlockItem*(name: string, id: int32): WaterLilyBlockItem =
  new(result)
  construct(BlockItem(result), name, id)

proc newTopSnowBlockItem*(name: string, id: int32): TopSnowBlockItem =
  new(result)
  construct(BlockItem(result), name, id)
  result.maxDamage = 0
  result.stackedByData = true
