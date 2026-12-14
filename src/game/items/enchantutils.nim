import api

staticinit 1034:

  construct(EnchantUtils.mSharedRandom)

proc nextRandomFloat(): float32 =
  float32(float64(EnchantUtils.mSharedRandom.genrand_int32()) * 2.3283064365386963e-10)

proc isShelf(region: BlockSource, v: Vec3): bool =
  region.getBlockAndData(initBlockPos(v)).id.value == Block.mBookshelf.blockId.value

proc getBestEnchantLevel(T: typedesc[EnchantUtils], enchantType: int32, mob: Mob, filter: EquipmentFilter): int32 {.impl: "enchantutils_getBestEnchantLevel".} =
  let set = EnchantUtils.getEquipmentSet(mob, filter)
  for p in set:
    if p[].isEnchanted():
      let lvl = EnchantUtils.getEnchantLevel(enchantType, p[])
      if result <= lvl:
        result = lvl

proc getEquipmentSet(T: typedesc[EnchantUtils], mob: Mob, filter: EquipmentFilter): seq[ptr ItemInstance] {.impl: "enchantutils_getEquipmentSet".} =
  case int32(filter)
  of 2: mob.getAllHand()
  of 3: mob.getAllArmor()
  of 4: mob.getAllEquipment()
  else: @[]

proc getEnchantLevel(T: typedesc[EnchantUtils], enchantType: int32, inst: ItemInstance): int32 {.impl: "enchantutils_getEnchantLevel".} =
  if inst.isEnchanted():
    result = inst.getEnchantsFromUserData().hasEnchant(enchantType)

proc getRandomItemWith(T: typedesc[EnchantUtils], enchantType: int32, mob: Mob, filter: EquipmentFilter): ptr ItemInstance {.impl: "enchantutils_getRandomItemWith".} =
  let set = EnchantUtils.getEquipmentSet(mob, filter)
  for p in set:
    if p != nil:
      if p[].isEnchanted():
        if EnchantUtils.hasEnchant(enchantType, p[]):
          return p
  addr ItemInstance.EMPTY_ITEM

proc hasEnchant(T: typedesc[EnchantUtils], enchantType: int32, inst: ItemInstance): bool {.impl: "enchantutils_hasEnchant".} =
  if not inst.isEnchanted():
    return false
  inst.getEnchantsFromUserData().hasEnchant(enchantType) > 0

proc getRandomItemWithMending(T: typedesc[EnchantUtils], mob: Mob): ptr ItemInstance {.impl: "enchantutils_getRandomItemWithMending".} =
  var found: seq[ptr ItemInstance]
  for p in mob.getAllEquipment():
    if p != nil and not p[].isNull() and EnchantUtils.hasEnchant(0x1a, p[]):
      found.add(p)
  if found.len == 0:
    return nil
  var idx = 0'u32
  idx = EnchantUtils.mSharedRandom.genrand_int32() mod uint32(found.len)
  found[int(idx)]

proc randomlyEnchant(T: typedesc[EnchantUtils], inst: var ItemInstance) {.impl: "enchantutils_randomlyEnchant".} =
  if inst.valid and inst.item != nil:
    let legal = EnchantUtils.getLegalEnchants(inst.item)
    if legal.len != 0:
      let t = legal[int(EnchantUtils.mSharedRandom.genrand_int32() mod uint32(legal.len))]
      let e = Enchant.mEnchants[t]
      let lo = e.getMinLevel()
      let hi = e.getMaxLevel()
      var r = 0'u32
      let span = uint32((hi + 1) - lo)
      if span != 0:
        r = EnchantUtils.mSharedRandom.genrand_int32() mod span
      discard EnchantUtils.applyEnchant(inst, initEnchantmentInstance(t, int32(r) + lo))

proc getLegalEnchants(T: typedesc[EnchantUtils], item: Item): seq[int32] {.impl: "enchantutils_getLegalEnchants".} =
  if item != nil:
    let slot = item.getEnchantSlot()
    if slot != 0:
      if slot == 0x7fff:
        for i in 0'i32 ..< 0x1b:
          result.add(i)
      else:
        for i in 0 ..< 0x1b:
          if Enchant.mEnchants[i].canEnchant(slot):
            result.add(int32(i))

proc applyEnchant(T: typedesc[EnchantUtils], inst: var ItemInstance, enchantType: int32, level: int32): bool {.impl: "enchantutils_applyEnchant".} =
  EnchantUtils.applyEnchant(inst, initEnchantmentInstance(enchantType, level))

proc randomlyEnchant(T: typedesc[EnchantUtils], inst: var ItemInstance, cost: int32, valueBuff: int32, treasure: bool) {.impl: "enchantutils_randomlyEnchantV2".} =
  if inst.valid and inst.item != nil:
    var ench = EnchantUtils.selectEnchantments(inst.item, cost, valueBuff, treasure)
    let n = EnchantUtils.applyEnchant(inst, ench)
    if n > 0:
      EnchantUtils.convertBookCheck(inst)

proc applyEnchant(T: typedesc[EnchantUtils], inst: var ItemInstance, enchants: ItemEnchants): int32 {.impl: "enchantutils_applyEnchantV2".} =
  var cur = inst.getEnchantsFromUserData()
  result = cur.addEnchants(enchants)
  if result > 0:
    EnchantUtils.convertBookCheck(inst)
    inst.saveEnchantsToUserData(cur)

proc selectEnchantments(T: typedesc[EnchantUtils], item: Item, cost: int32, valueBuff: int32, treasure: bool): ItemEnchants {.impl: "enchantutils_selectEnchantments".} =
  var slot = 0'i32
  if item != nil:
    slot = item.getEnchantSlot()
  result = initItemEnchants(slot)
  if result.getSlot() == 0:
    return
  var buff = valueBuff
  if item != nil:
    buff = buff + item.getEnchantValue()
  if buff <= 0:
    return
  let m = uint32(ashr(buff + (buff shr 31), 2)) + 1
  var r2 = 0'u32
  var a = 1'i32
  if m != 0:
    let first = EnchantUtils.mSharedRandom.genrand_int32()
    let second = EnchantUtils.mSharedRandom.genrand_int32()
    r2 = second mod m
    a = int32(first mod m) + 1
  let scaled = (nextRandomFloat() * 0.3'f32 + 0.85'f32) * float32(a + cost + int32(r2)) + 0.5'f32
  let truncated = ftoi(scaled)
  var level = 1'i32
  if 0 < truncated:
    level = truncated
  var avail = EnchantUtils.getAvailableEnchantmentResults(item, level, treasure)
  let bytes = int32(avail.len) * 8
  if bytes <= 0:
    return
  var i = 1
  while i < avail.len:
    let n = uint32(i) + 1
    let r = int(EnchantUtils.mSharedRandom.genrand_int32() mod n)
    if i != r:
      swap(avail[i], avail[r])
    inc i
  discard result.addEnchant(avail[0])
  var roll = EnchantUtils.mSharedRandom.genrand_int32()
  if 8 < bytes and int32(roll mod 0x32) <= level:
    var k = 2'i32
    while true:
      discard result.addEnchant(avail[k - 1])
      roll = EnchantUtils.mSharedRandom.genrand_int32()
      if (bytes shr 3) <= k:
        break
      level = level div 2
      inc k
      if not (int32(roll mod 0x32) <= level):
        break

proc convertBookCheck(T: typedesc[EnchantUtils], inst: var ItemInstance) {.impl: "enchantutils_convertBookCheck".} =
  if inst.item != nil and inst.item.id == Item.mBook.id:
    discard inst.assign(initItemInstance(Item.mEnchanted_book, 1))

proc applyEnchant(T: typedesc[EnchantUtils], inst: var ItemInstance, ench: EnchantmentInstance): bool {.impl: "enchantutils_applyEnchantV3".} =
  var cur = inst.getEnchantsFromUserData()
  result = cur.addEnchant(ench)
  if result:
    EnchantUtils.convertBookCheck(inst)
    inst.saveEnchantsToUserData(cur)

proc removeEnchants(T: typedesc[EnchantUtils], inst: var ItemInstance) {.impl: "enchantutils_removeEnchants".} =
  inst.saveEnchantsToUserData(initItemEnchants(-1))

proc canEnchant(T: typedesc[EnchantUtils], inst: ItemInstance, ench: EnchantmentInstance): EnchantCheck {.impl: "enchantutils_canEnchant".} =
  inst.getEnchantsFromUserData().canEnchant(ench)

proc canEnchant(T: typedesc[EnchantUtils], inst: ItemInstance, enchantType: int32, level: int32): EnchantCheck {.impl: "enchantutils_canEnchantV2".} =
  EnchantUtils.canEnchant(inst, initEnchantmentInstance(enchantType, level))

proc getEnchantCosts(T: typedesc[EnchantUtils], inst: ItemInstance, bookcases: int32): seq[int32] {.impl: "enchantutils_getEnchantCosts".} =
  result = @[-1'i32, -1, -1]
  if inst.valid and inst.item != nil:
    if inst.getEnchantValue() > 0:
      var n = 0xf'i32
      if bookcases < 0x10:
        n = bookcases
      let r1 = EnchantUtils.mSharedRandom.genrand_int32()
      var r2 = 0'u32
      if uint32(n) + 1 != 0:
        r2 = EnchantUtils.mSharedRandom.genrand_int32() mod (uint32(n) + 1)
      let base = ashr(n, 1) + int32(r1 and 7)
      let total = int32(r2) + 1 + base
      var c0 = 1'i32
      if 0 < total div 3:
        c0 = total div 3
      result[0] = c0
      result[1] = ((base + int32(r2)) * 2 + 2) div 3 + 1
      var c2 = n * 2
      if n * 2 <= total:
        c2 = total
      result[2] = c2

proc getAvailableEnchantmentResults(T: typedesc[EnchantUtils], item: Item, cost: int32, treasure: bool): seq[EnchantmentInstance] {.impl: "enchantutils_getAvailableEnchantmentResults".} =
  let legal = EnchantUtils.getLegalEnchants(item)
  for t in legal:
    let e = Enchant.mEnchants[t]
    if not treasure:
      if e.isTreasureOnly():
        continue
    var lvl = e.getMinLevel()
    while lvl <= e.getMaxLevel():
      if e.getMinCost(lvl) <= cost and cost <= e.getMaxCost(lvl):
        var found = false
        for k in 0 ..< result.len:
          if result[k].getEnchantType() == t:
            found = true
            result[k].setEnchantLevel(lvl)
        if not found:
          result.add(initEnchantmentInstance(t, lvl))
      inc lvl

proc determineActivation(T: typedesc[EnchantUtils], enchantType: int32): int32 {.impl: "enchantutils_determineActivation".} =
  const activation = [0'i32, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 2, 1, 1, 2, 1, 1, 1, 2, 2, 1, 2, 1, 2, 0, 2]
  if cast[uint32](enchantType) < 0x1b:
    return activation[enchantType]
  4

proc determineCompatibility(T: typedesc[EnchantUtils], enchantType: int32): int32 {.impl: "enchantutils_determineCompatibility".} =
  const compatibility = [3'i32, 3, 0, 3, 3, 0, 0, 4, 0, 1, 1, 1, 0, 0, 0, 0, 2, 0, 2, 0, 0, 0, 5, 0, 0, 4, 5]
  if cast[uint32](enchantType) < 0x1b:
    return compatibility[enchantType]
  0

proc getDamageReduction(T: typedesc[EnchantUtils], source: EntityDamageSource, mob: Mob): float32 {.impl: "enchantutils_getDamageReduction".} =
  let armor = mob.getAllArmor()
  var total = 0'i32
  if armor.len != 0:
    var i = 0
    while true:
      if armor[i][].isEnchanted():
        let list = armor[i][].getEnchantsFromUserData().getEnchants(0)
        if total < 0x1a:
          for e in list:
            total += Enchant.mEnchants[e.getEnchantType()].getDamageProtection(e.getEnchantLevel(), source)
            if 0x19 < total:
              break
      inc i
      if not (total < 0x1a and i < armor.len):
        break
  let capped = if total < 0x1a: total else: 0x19'i32
  let f = float32(capped) * (nextRandomFloat() * 0.5'f32 + 0.5'f32)
  var c = ftoi(f)
  c = c + int32(zfNe(float32(c), f))
  let limited = if c < 0x15: c else: 0x14'i32
  float32(limited) * -0.04'f32 + 1.0'f32

proc getMeleeDamageBonus(T: typedesc[EnchantUtils], target: Mob, attacker: Mob): int32 {.impl: "enchantutils_getMeleeDamageBonus".} =
  let item = attacker.getCarriedItem()
  var bonus = 0.0'f32
  if item[].valid and item[].item != nil:
    if not item[].isNull() and item[].isEnchanted():
      if item[].getId() != int32(Item.mEnchanted_book.id):
        for e in item[].getEnchantsFromUserData().getEnchants(1):
          bonus = bonus + Enchant.mEnchants[e.getEnchantType()].getDamageBonus(e.getEnchantLevel(), target)

  let t = ftoi(bonus)
  t -% int32(bonus < float32(t))

proc getTotalProtectionLevels(T: typedesc[EnchantUtils], enchantType: int32, mob: Mob): int32 {.impl: "enchantutils_getTotalProtectionLevels".} =
  for p in mob.getAllArmor():
    result += EnchantUtils.getEnchantLevel(enchantType, p[])

proc doPostHurtEffects(T: typedesc[EnchantUtils], victim: Mob, attacker: Mob) {.impl: "enchantutils_doPostHurtEffects".} =
  for slot in 0 ..< 4:
    var copy = initItemInstance(victim.getArmor(ArmorSlot(slot))[])
    if copy.isEnchanted():
      for e in copy.getEnchantsFromUserData().getEnchants(0):
        Enchant.mEnchants[e.getEnchantType()].doPostHurt(copy, victim, attacker, e.getEnchantLevel())
      victim.setArmor(ArmorSlot(slot), copy)

proc doPostDamageEffects(T: typedesc[EnchantUtils], victim: Mob, attacker: Mob) {.impl: "enchantutils_doPostDamageEffects".} =
  let item = attacker.getCarriedItem()
  if item[].valid and item[].item != nil and not item[].isNull() and item[].isEnchanted() and
      item[].getId() != int32(Item.mEnchanted_book.id):
    for e in item[].getEnchantsFromUserData().getEnchants(1):
      Enchant.mEnchants[e.getEnchantType()].doPostAttack(attacker, victim, e.getEnchantLevel())

proc combineEnchantedItems(T: typedesc[EnchantUtils], first: ItemInstance, second: ItemInstance, output: var ItemInstance, bookEnchant: bool): int32 {.impl: "enchantutils_combineEnchantedItems".} =
  if second.isEnchanted():
    discard EnchantUtils.applyEnchant(output, second.getEnchantsFromUserData())
    let before = first.getEnchantsFromUserData().getTotalValue(bookEnchant)
    let after = output.getEnchantsFromUserData().getTotalValue(bookEnchant)
    result = after - before

proc isCompatibleWith(T: typedesc[EnchantUtils], enchantType: int32, otherType: int32): bool {.impl: "enchantutils_isCompatibleWith".} =
  Enchant.mEnchants[enchantType].isCompatibleWith(otherType)

proc generateRandomEnchantedItem(T: typedesc[EnchantUtils], item: Item, minCost: int32, maxCost: int32): ItemInstance {.impl: "enchantutils_generateRandomEnchantedItem".} =
  var cost = maxCost
  if maxCost - minCost != 0:
    cost = int32(EnchantUtils.mSharedRandom.genrand_int32() mod uint32(maxCost - minCost)) + minCost
  result = initItemInstance(item, 1)
  if 0 < cost:
    EnchantUtils.randomlyEnchant(result, cost, 0, false)

proc generateRandomEnchantedBook(T: typedesc[EnchantUtils], minCost: int32, maxCost: int32): ItemInstance {.impl: "enchantutils_generateRandomEnchantedBook".} =
  var cost = maxCost
  if maxCost - minCost != 0:
    cost = int32(EnchantUtils.mSharedRandom.genrand_int32() mod uint32(maxCost - minCost)) + minCost
  if cost == 0:
    result = initItemInstance(Item.mBook, 1)
  else:
    result = initItemInstance(Item.mEnchanted_book, 1)
    if 0 < cost:
      EnchantUtils.randomlyEnchant(result, cost, 0, true)

proc generateRandomEnchantedBook(T: typedesc[EnchantUtils]): ItemInstance {.impl: "enchantutils_generateRandomEnchantedBookV2".} =
  result = initItemInstance(Item.mEnchanted_book, 1)
  EnchantUtils.randomlyEnchant(result)

proc generateEnchantedBook(T: typedesc[EnchantUtils], ench: EnchantmentInstance): ItemInstance {.impl: "enchantutils_generateEnchantedBook".} =
  result = initItemInstance(Item.mBook, 1)
  discard EnchantUtils.applyEnchant(result, ench)

proc generateEnchantedBook(T: typedesc[EnchantUtils], enchants: ItemEnchants): ItemInstance {.impl: "enchantutils_generateEnchantedBookV2".} =
  result = initItemInstance(Item.mBook, 1)
  discard EnchantUtils.applyEnchant(result, enchants)

proc getBookcaseCount(T: typedesc[EnchantUtils], region: BlockSource, pos: Vec3): int32 {.impl: "enchantutils_getBookcaseCount".} =
  int32(EnchantUtils.getBookCasePositions(region, pos).len)

proc getBookCasePositions(T: typedesc[EnchantUtils], region: BlockSource, pos: Vec3): seq[Vec3] {.impl: "enchantutils_getBookCasePositions".} =
  for dz in -1'i32 .. 1:
    let fz = float32(dz)
    let fz2 = fz + fz
    for dx in -1'i32 .. 1:
      if dz != 0 or dx != 0:
        let fx = float32(dx)
        if region.allowsRunes(initBlockPos(Vec3(x: pos.x + fx, y: pos.y, z: pos.z + fz))):
          if region.allowsRunes(initBlockPos(Vec3(x: pos.x + fx, y: pos.y + 1.0'f32, z: pos.z + fz))):
            let fx2 = fx + fx
            var v = Vec3(x: pos.x + fx2, y: pos.y, z: pos.z + fz2)
            if isShelf(region, v):
              result.add(v)
            v = Vec3(x: pos.x + fx2, y: pos.y + 1.0'f32, z: pos.z + fz2)
            if isShelf(region, v):
              result.add(v)
            if dz != 0 and dx != 0:
              v = Vec3(x: pos.x + fx2, y: pos.y, z: pos.z + fz)
              if isShelf(region, v):
                result.add(v)
              v = Vec3(x: fx2 + pos.x, y: pos.y + 1.0'f32, z: pos.z + fz)
              if isShelf(region, v):
                result.add(v)
              v = Vec3(x: pos.x + fx, y: pos.y, z: pos.z + fz2)
              if isShelf(region, v):
                result.add(v)
              v = Vec3(x: fx + pos.x, y: pos.y + 1.0'f32, z: pos.z + fz2)
              if isShelf(region, v):
                result.add(v)

proc getRandomName(T: typedesc[EnchantUtils]): string {.impl: "enchantutils_getRandomName".} =
  let count = int32(EnchantUtils.mSharedRandom.genrand_int32() and 1) + 3
  let n = uint32(EnchantUtils.mEnchantmentNames.len)

  if n != 0:
    for i in 0 ..< count:
      result.add(EnchantUtils.mEnchantmentNames[int(EnchantUtils.mSharedRandom.genrand_int32() mod n)])

proc getEnchantNameAndLevel(T: typedesc[EnchantUtils], enchantType: int32, level: int32): string {.impl: "enchantutils_getEnchantNameAndLevel".} =
  if cast[uint32](enchantType) < 0x1b:
    result = Enchant.mEnchants[enchantType].getDescription()
    if cast[uint32](level - 1) < 10:
      result.add(" " & I18n.get("enchantment.level." & $level))
    else:
      result.add(" " & $level)

proc getEnchantmentId(T: typedesc[EnchantUtils], name: string): int32 {.impl: "enchantutils_getEnchantmentId".} =
  let lower = Util.toLower(name)
  result = -1
  for i in 0 ..< 0x1b:
    if Enchant.mEnchants[i].getStringId() == lower:
      return int32(i)
