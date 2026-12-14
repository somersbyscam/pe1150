import api

proc frequencyWeight(freq: int32): int32 =
  const weights = [0'i32, 8, 4, 0, 0, 2, 0, 0, 0, 0, 1]
  if uint32(freq - 1) < 10'u32:
    return weights[freq]
  0

proc construct(self: var ItemEnchants, slot: int32) {.impl: "itemenchants_construct".} =
  self.slot = slot
  self.enchants = [newSeq[EnchantmentInstance](), newSeq[EnchantmentInstance](), newSeq[EnchantmentInstance]()]

proc construct(self: var ItemEnchants, slot: int32, list: ListTag) {.impl: "itemenchants_constructV2".} =
  self.slot = slot
  self.enchants = [newSeq[EnchantmentInstance](), newSeq[EnchantmentInstance](), newSeq[EnchantmentInstance]()]
  self.fromList(list)

proc fromList(self: var ItemEnchants, list: ListTag) {.impl: "itemenchants_fromList".} =
  for i in 0 ..< 3:
    self.enchants[i].setLen(0)
  let n = uint32(list.size())
  var i = 0'u32
  while i < n:
    let tag = list.getCompound(i)
    let t = int32(tag.getShort("id"))
    let l = int32(tag.getShort("lvl"))
    let act = EnchantUtils.determineActivation(t)
    if act != 4:
      self.enchants[act].add(initEnchantmentInstance(t, l))
    inc i

proc construct(self: var ItemEnchants, other: var ItemEnchants) {.impl: "itemenchants_constructV3".} =
  self.slot = other.slot
  for i in 0 ..< 3:
    self.enchants[i] = move(other.enchants[i])
    other.enchants[i] = @[]

proc canEnchant(self: ItemEnchants, inst: EnchantmentInstance): EnchantCheck {.impl: "itemenchants_canEnchant".} =
  let t = inst.getEnchantType()
  let act = EnchantUtils.determineActivation(t)
  if not (uint32(act) < 3'u32 and Enchant.mEnchants[t].canEnchant(self.slot)):
    return EnchantCheck(kind: 0)
  let list = self.enchants[act]
  var i = 0
  while i < list.len:
    let e = list[i]
    if e.getEnchantType() == t:
      if e.getEnchantLevel() < Enchant.mEnchants[t].getMaxLevel():
        var lvl = e.getEnchantLevel()
        if e.getEnchantLevel() == inst.getEnchantLevel():
          lvl = lvl + 1
        elif lvl < inst.getEnchantLevel():
          lvl = inst.getEnchantLevel()
        return EnchantCheck(kind: 2, index: int32(i), level: lvl)
      return EnchantCheck(kind: 1)
    if not Enchant.mEnchants[t].isCompatibleWith(e.getEnchantType()):
      return EnchantCheck(kind: 1)
    inc i
  EnchantCheck(kind: 3)

proc addEnchant(self: var ItemEnchants, inst: EnchantmentInstance): bool {.impl: "itemenchants_addEnchant".} =
  let res = self.canEnchant(inst)
  let act = EnchantUtils.determineActivation(inst.getEnchantType())
  if res.kind == 3:
    self.enchants[act].add(inst)
  elif res.kind == 2:
    self.enchants[act][res.index].setEnchantLevel(res.level)
  else:
    return false
  true

proc addEnchants(self: var ItemEnchants, other: ItemEnchants): int32 {.impl: "itemenchants_addEnchants".} =
  for e in other.getAllEnchants():
    result += int32(self.addEnchant(e))

proc getAllEnchants(self: ItemEnchants): seq[EnchantmentInstance] {.impl: "itemenchants_getAllEnchants".} =
  for i in 0 ..< 3:
    for e in self.enchants[i]:
      result.add(e)

proc getEnchants(self: ItemEnchants, activation: int32): seq[EnchantmentInstance] {.impl: "itemenchants_getEnchants".} = self.enchants[activation]

proc getEnchantNames(self: ItemEnchants): seq[string] {.impl: "itemenchants_getEnchantNames".} =
  for e in self.getAllEnchants():
    result.add(EnchantUtils.getEnchantNameAndLevel(e.getEnchantType(), e.getEnchantLevel()))

proc count(self: ItemEnchants): int32 {.impl: "itemenchants_count".} =
  int32(self.enchants[2].len + self.enchants[1].len + self.enchants[0].len)

proc isEmpty(self: ItemEnchants): bool {.impl: "itemenchants_isEmpty".} =
  self.enchants[0].len == 0 and self.enchants[1].len == 0 and self.enchants[2].len == 0

proc getTotalValue(self: ItemEnchants, isBook: bool): int32 {.impl: "itemenchants_getTotalValue".} =
  for i in 0 ..< 3:
    for e in self.enchants[i]:
      var w = frequencyWeight(Enchant.mEnchants[e.getEnchantType()].getFrequency())
      if isBook:
        w = int32(uint32(w) shr 1)
        if w == 0:
          w = 1
      result += e.getEnchantLevel() * w

proc hasEnchant(self: ItemEnchants, enchantType: int32): int32 {.impl: "itemenchants_hasEnchant".} =
  let act = EnchantUtils.determineActivation(enchantType)
  if act != 4:
    for e in self.enchants[act]:
      if e.getEnchantType() == enchantType:
        return e.getEnchantLevel()
  0

proc getSlot(self: ItemEnchants): int32 {.impl: "itemenchants_getSlot".} = self.slot

proc toList(self: ItemEnchants): ListTag {.impl: "itemenchants_toList".} =
  result = newListTag(ItemInstance.TAG_ENCHANTS)
  for i in 0 ..< 3:
    for e in self.enchants[i]:
      let tag = newCompoundTag()
      tag.putShort("id", cast[int16](e.getEnchantType()))
      tag.putShort("lvl", cast[int16](e.getEnchantLevel()))
      result.add(tag)
