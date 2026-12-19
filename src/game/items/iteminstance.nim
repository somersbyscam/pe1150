import std/[algorithm, strutils]
import api, itemutil
import game/components/componentstypes

proc clearFields(self: var ItemInstance) =
  self.count = 0
  self.aux = 0
  self.valid = true
  self.userData = nil
  self.item = nil
  self.blockObj = nil
  self.canPlaceOnBlocks = @[]
  self.canDestroyBlocks = @[]

proc resolveItem(self: var ItemInstance, id: int32) =
  if uint32(id) < 0x200'u32:
    self.item = Item.mItems[id]
    if self.item == nil:
      self.valid = id == 0
      if id == 0:
        self.blockObj = nil
        return
    else:
      let b = self.item.blockId.value
      self.valid = true
      self.blockObj = if b != 0: Block.mBlocks[b] else: nil
      return
  else:
    self.valid = false
  self.item = nil
  self.blockObj = nil
  self.count = 0
  self.aux = 0

proc saveBlockList(blocks: seq[Unowned[Block]]): ListTag =
  result = newListTag()
  for b in blocks:
    result.add(newStringTag("", b.name))

proc loadBlockList(list: ListTag, blocks: var seq[Unowned[Block]]) =
  if list == nil:
    return
  var i = 0'i32
  while i < list.size():
    let b = Block.lookupByName(list.getString(i), true)
    if b != nil:
      blocks.add(unowned(b))
    inc i

  for a in 1 ..< blocks.len:
    var j = a
    while j > 0 and cast[uint](blocks[j]) < cast[uint](blocks[j - 1]):
      swap(blocks[j], blocks[j - 1])
      dec j

proc destruct(self: var ItemInstance) {.impl: "iteminstance_destruct".} =
  self.canDestroyBlocks = @[]
  self.canPlaceOnBlocks = @[]
  self.userData = nil

proc construct(self: var ItemInstance) {.impl: "iteminstance_construct".} =
  self.valid = true
  self.count = 0
  self.aux = 0
  self.userData = nil
  self.blockObj = nil
  self.canPlaceOnBlocks = @[]
  self.canDestroyBlocks = @[]
  self.item = Item.mItems[0]
  if self.item != nil:
    let b = self.item.blockId.value
    if b != 0:
      self.blockObj = Block.mBlocks[b]

proc init(self: var ItemInstance, id: int32, count: int32, aux: int32) {.impl: "iteminstance_init".} =
  self.count = if count > -1: uint8(count and 0xff) else: 0
  let a = cast[int16](uint16(aux and 0xffff))
  self.aux = if a > -1: a else: 0
  self.resolveItem(id)

proc construct(self: var ItemInstance, blk: Block) {.impl: "iteminstance_constructV2".} =
  self.clearFields()
  self.count = 1
  self.aux = 0
  self.resolveItem(int32(blk.blockId.value))

proc construct(self: var ItemInstance, blk: Block, count: int32) {.impl: "iteminstance_constructV3".} =
  self.clearFields()
  self.count = if count > -1: uint8(count and 0xff) else: 0
  self.aux = 0
  self.resolveItem(int32(blk.blockId.value))

proc construct(self: var ItemInstance, blk: Block, count: int32, aux: int32) {.impl: "iteminstance_constructV4".} =
  self.clearFields()
  self.init(int32(blk.blockId.value), count, aux)

proc construct(self: var ItemInstance, item: Item) {.impl: "iteminstance_constructV5".} =
  self.clearFields()
  self.count = 1
  self.aux = 0
  self.resolveItem(int32(item.id))

proc construct(self: var ItemInstance, item: Item, count: int32) {.impl: "iteminstance_constructV6".} =
  self.clearFields()
  self.count = if count > -1: uint8(count and 0xff) else: 0
  self.aux = 0
  self.resolveItem(int32(item.id))

proc construct(self: var ItemInstance, item: Item, count: int32, aux: int32) {.impl: "iteminstance_constructV7".} =
  self.clearFields()
  self.init(int32(item.id), count, aux)

proc construct(self: var ItemInstance, item: Item, count: int32, aux: int32, userData: CompoundTag) {.impl: "iteminstance_constructV8".} =
  self.clearFields()
  self.init(int32(item.id), count, aux)
  self.userData = if userData == nil: nil else: userData.clone()

proc construct(self: var ItemInstance, id: int32, count: int32, aux: int32) {.impl: "iteminstance_constructV9".} =
  self.clearFields()
  self.init(id, count, aux)

proc construct(self: var ItemInstance, id: int32, count: int32, aux: int32, userData: CompoundTag) {.impl: "iteminstance_constructV10".} =
  self.clearFields()
  self.init(id, count, aux)
  self.userData = if userData == nil: nil else: userData.clone()

proc construct(self: var ItemInstance, other: ItemInstance) {.impl: "iteminstance_constructV11".} =
  self.clearFields()
  self.init(other.getId(), int32(other.count), int32(other.aux))
  self.userData = if other.userData == nil: nil else: other.userData.clone()
  self.canPlaceOnBlocks = other.canPlaceOnBlocks
  self.canDestroyBlocks = other.canDestroyBlocks

proc getId(self: ItemInstance): int32 {.impl: "iteminstance_getId".} =
  if not self.valid:
    return -1
  if self.item != nil:
    return int32(self.item.id)
  if self.blockObj != nil:
    return int32(self.blockObj.blockId.value)
  0

proc cloneComponents(self: var ItemInstance, other: ItemInstance) {.impl: "iteminstance_cloneComponents".} =
  self.canPlaceOnBlocks = other.canPlaceOnBlocks
  self.canDestroyBlocks = other.canDestroyBlocks

proc getStrippedNetworkItem(self: ItemInstance): ItemInstance {.impl: "iteminstance_getStrippedNetworkItem".} =
  if self.item == nil:
    return initItemInstance()
  initItemInstance(self.item, int32(self.count), int32(self.aux), self.getNetworkUserData())

proc getNetworkUserData(self: ItemInstance): CompoundTag {.impl: "iteminstance_getNetworkUserData".} =
  if self.userData == nil:
    return nil
  result = newCompoundTag()
  for key, tag in self.userData.rawView().pairs:
    if key == ItemInstance.TAG_REPAIR_COST:
      continue
    if key == ItemInstance.TAG_ENCHANTS:
      result.put(key, newListTag())
    else:
      result.put(key, tag.copy())

proc setItem(self: var ItemInstance, id: int32): bool {.impl: "iteminstance_setItem".} =
  var b = id
  var found = false
  if uint32(id) < 0x200'u32:
    self.item = Item.mItems[id]
    if self.item != nil:
      b = int32(self.item.blockId.value)
      found = true
  else:
    self.item = nil
  self.valid = b == 0 or found
  if not self.valid:
    self.item = nil
    self.blockObj = nil
    self.count = 0
    self.aux = 0
  else:
    self.blockObj = if uint32(b - 1) < 0xff'u32: Block.mBlocks[b] else: nil
  self.valid

proc setAuxValue(self: var ItemInstance, aux: int16) {.impl: "iteminstance_setAuxValue".} =
  self.aux = if aux > -1: aux else: 0

proc isNull(self: ItemInstance): bool {.impl: "iteminstance_isNull".} =
  if not self.valid:
    return true
  if self.count != 0 or self.aux != 0:
    return false
  if self.item != nil or self.blockObj != nil or self.userData != nil:
    return false
  if self.canPlaceOnBlocks.len != 0:
    return false
  self.canDestroyBlocks.len == 0

proc hasComponents(self: ItemInstance): bool {.impl: "iteminstance_hasComponents".} =
  self.canPlaceOnBlocks.len != 0 or self.canDestroyBlocks.len != 0

proc setNull(self: var ItemInstance) {.impl: "iteminstance_setNull".} =
  self.count = 0
  self.aux = 0
  self.item = nil
  self.blockObj = nil
  self.userData = nil
  self.canPlaceOnBlocks.setLen(0)
  self.canDestroyBlocks.setLen(0)

proc initComponents(self: var ItemInstance) {.impl: "iteminstance_initComponents".} =
  self.canPlaceOnBlocks.setLen(0)
  self.canDestroyBlocks.setLen(0)

proc add(self: var ItemInstance, n: int32) {.impl: "iteminstance_add".} =
  var maxStack = 0xff'u8
  if self.item != nil:
    maxStack = self.item.getMaxStackSize(self)
  let total = uint8((int32(self.count) +% n) and 0xff)
  self.count = if total <= maxStack: total else: maxStack
  if self.count == 0:
    self.setNull()

proc set(self: var ItemInstance, n: int32) {.impl: "iteminstance_set".} =
  var maxStack = 0xff'u8
  if self.item != nil:
    maxStack = self.item.getMaxStackSize(self)
  let wanted = uint8(n and 0xff)
  self.count = if wanted <= maxStack: wanted else: maxStack
  if self.count == 0:
    self.setNull()

proc remove(self: var ItemInstance, n: int32) {.impl: "iteminstance_remove".} =
  var maxStack = 0xff'u8
  if self.item != nil:
    maxStack = self.item.getMaxStackSize(self)
  let total = uint8((int32(self.count) -% n) and 0xff)
  self.count = if total <= maxStack: total else: maxStack
  if self.count == 0:
    self.setNull()

proc getMaxStackSize(self: ItemInstance): uint8 {.impl: "iteminstance_getMaxStackSize".} =
  if self.item == nil:
    return 0xff
  self.item.getMaxStackSize(self)

proc onCraftedBy(self: var ItemInstance, level: Level, player: Player) {.impl: "iteminstance_onCraftedBy".} =
  if self.item != nil:
    self.item.onCraftedBy(self, level, player)

proc hasUserData(self: ItemInstance): bool {.impl: "iteminstance_hasUserData".} =
  self.userData != nil

proc hasSameUserData(self: ItemInstance, other: ItemInstance): bool {.impl: "iteminstance_hasSameUserData".} =
  if self.isNull():
    return other.isNull()
  if other.isNull():
    return false
  if self.userData == nil:
    return other.userData == nil
  if other.userData == nil:
    return false
  self.userData.equals(other.userData)

proc getUserData(self: ItemInstance): CompoundTag {.impl: "iteminstance_getUserData".} =
  self.userData

proc setUserData(self: var ItemInstance, tag: CompoundTag) {.impl: "iteminstance_setUserData".} =
  self.userData = tag

proc addCustomUserData(self: var ItemInstance, blockEntity: BlockEntity, region: BlockSource) {.impl: "iteminstance_addCustomUserData".} =
  if blockEntity == nil or self.isNull():
    return
  let tag = newCompoundTag()
  discard blockEntity.saveItemInstanceData(tag)
  blockEntity.saveBlockData(tag, region)
  self.userData = tag
  let display = newCompoundTag()
  let lore = newListTag()
  lore.add(newStringTag("Header", "(+DATA)"))
  display.put(ItemInstance.TAG_LORE, lore)
  self.userData.put(ItemInstance.TAG_DISPLAY, display)

proc useOn(self: var ItemInstance, entity: Entity, x: int32, y: int32, z: int32, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "iteminstance_useOn".} =
  if self.item == nil:
    return false
  let rules = addr entity.getLevel().getGameRules()
  if rules[].hasRule(GameRules.ALLOW_DESTRUCTIVE_OBJECTS) and not rules[].getBool(GameRules.ALLOW_DESTRUCTIVE_OBJECTS) and
      self.item.isDestructive(int32(self.aux)):
    return false
  self.item.useOn(self, entity, x, y, z, face, clickX, clickY, clickZ)

proc isGlint(self: ItemInstance): bool {.impl: "iteminstance_isGlint".} =
  if self.item == nil:
    return false
  self.item.isGlint(self)

proc setJustBrewed(self: var ItemInstance, v: bool) {.impl: "iteminstance_setJustBrewed".} =
  if v:
    if self.userData == nil:
      self.userData = newCompoundTag()
    self.userData.putBoolean("wasJustBrewed", true)
  else:
    if self.userData == nil:
      return
    self.userData.remove("wasJustBrewed")

proc wasJustBrewed(self: ItemInstance): bool {.impl: "iteminstance_wasJustBrewed".} =
  if self.userData == nil:
    return false
  self.userData.getBoolean("wasJustBrewed")

proc startCoolDown(self: ItemInstance, player: Player) {.impl: "iteminstance_startCoolDown".} =
  if player != nil and self.item != nil:
    player.startCooldown(self.item)

proc isEquivalentArmor(self: ItemInstance, other: ItemInstance): bool {.impl: "iteminstance_isEquivalentArmor".} =
  if other.getId() != self.getId():
    return false
  if other.userData != self.userData:
    return false
  if (other.item == nil or cast[int16](uint16(other.item.getMaxDamage() and 0xffff)) < 1) and
      (self.item == nil or cast[int16](uint16(self.item.getMaxDamage() and 0xffff)) < 1) and
      other.aux != self.aux:
    return false
  true

proc isDamageableItem(self: ItemInstance): bool {.impl: "iteminstance_isDamageableItem".} =
  if self.item == nil:
    return false
  cast[int16](uint16(self.item.getMaxDamage() and 0xffff)) > 0

proc getAuxValue(self: ItemInstance): int32 {.impl: "iteminstance_getAuxValue".} =
  int32(self.aux)

proc retrieveIDFromIDAux(T: typedesc[ItemInstance], idAux: int32): int16 {.impl: "iteminstance_retrieveIDFromIDAux".} =
  cast[int16](uint16((idAux shr 16) and 0xffff))

proc retrieveEnchantFromIDAux(T: typedesc[ItemInstance], idAux: int32): bool {.impl: "iteminstance_retrieveEnchantFromIDAux".} =
  (idAux and 0x8000) != 0

proc retrieveAuxValFromIDAux(T: typedesc[ItemInstance], idAux: int32): int32 {.impl: "iteminstance_retrieveAuxValFromIDAux".} =
  idAux and 0x7fff

proc isThrowable(self: ItemInstance): bool {.impl: "iteminstance_isThrowable".} =
  if self.item == nil:
    return false
  self.item.isThrowable()

proc getDestroySpeed(self: ItemInstance, blk: Block): float32 {.impl: "iteminstance_getDestroySpeed".} =
  if self.item == nil:
    return 1.0
  self.item.getDestroySpeed(self, blk)

proc use(self: var ItemInstance, player: Player): ptr ItemInstance {.impl: "iteminstance_use".} =
  if self.item != nil:
    if not player.isItemInCooldown(CooldownType(self.item.getCooldownType())):
      return self.item.use(self, player)
  addr self

proc inventoryTick(self: var ItemInstance, level: Level, owner: Entity, slot: int32, selected: bool) {.impl: "iteminstance_inventoryTick".} =
  if self.item != nil:
    self.item.inventoryTick(self, level, owner, slot, selected)

proc useAsFuel(self: var ItemInstance) {.impl: "iteminstance_useAsFuel".} =
  if self.count != 1 or self.item != Item.mBucket or int32(self.aux) != int32(Block.mFlowingLava.blockId.value):
    var maxStack = 0xff'u8
    if self.item != nil:
      maxStack = self.item.getMaxStackSize(self)
    let n = self.count - 1
    self.count = if n <= maxStack: n else: maxStack
    if self.count != 0:
      return
    self.count = 0
    self.aux = 0
    self.item = nil
    self.blockObj = nil
    self.userData = nil
    self.canPlaceOnBlocks.setLen(0)
    self.canDestroyBlocks.setLen(0)
    return
  let id = int32(self.item.id)
  var item: Item = nil
  var blk: Block = nil
  var valid = false
  var count = 1'u8
  if uint32(id) < 0x200'u32:
    item = Item.mItems[id]
    if item != nil:
      valid = true
      let b = item.blockId.value
      if b != 0:
        blk = Block.mBlocks[b]
    else:
      valid = id == 0
  if not valid:
    count = 0
    item = nil
    blk = nil
  self.count = count
  self.aux = 0
  self.item = item
  self.blockObj = blk
  self.valid = valid
  self.userData = nil
  self.canPlaceOnBlocks = @[]
  self.canDestroyBlocks = @[]

proc assign(self: var ItemInstance, other: ItemInstance): ptr ItemInstance {.impl: "iteminstance_assign".} =
  self.count = other.count
  self.aux = other.aux
  self.item = other.item
  self.blockObj = other.blockObj
  self.valid = other.valid
  self.userData = if other.userData == nil: nil else: other.userData.clone()
  self.canPlaceOnBlocks = other.canPlaceOnBlocks
  self.canDestroyBlocks = other.canDestroyBlocks
  addr self

proc isEnchanted(self: ItemInstance): bool {.impl: "iteminstance_isEnchanted".} =
  if self.userData == nil:
    return false
  self.userData.contains(ItemInstance.TAG_ENCHANTS, tagList)

proc getEnchantsFromUserData(self: ItemInstance): ItemEnchants {.impl: "iteminstance_getEnchantsFromUserData".} =
  var has = false
  if self.userData != nil:
    has = self.userData.contains(ItemInstance.TAG_ENCHANTS, tagList)
  var slot = 0'i32
  if self.item != nil:
    slot = self.item.getEnchantSlot()
  if not has:
    construct(result, slot)
  else:
    construct(result, slot, self.userData.getList(ItemInstance.TAG_ENCHANTS))

proc getEnchantSlot(self: ItemInstance): int32 {.impl: "iteminstance_getEnchantSlot".} =
  if self.item == nil:
    return 0
  self.item.getEnchantSlot()

proc saveEnchantsToUserData(self: var ItemInstance, enchants: ItemEnchants) {.impl: "iteminstance_saveEnchantsToUserData".} =
  if self.item == nil or enchants.isEmpty():
    if self.userData != nil:
      self.userData.remove(ItemInstance.TAG_ENCHANTS)
  else:
    if self.userData == nil:
      self.userData = newCompoundTag()
    self.userData.put(ItemInstance.TAG_ENCHANTS, enchants.toList())

proc getEnchantValue(self: ItemInstance): int32 {.impl: "iteminstance_getEnchantValue".} =
  if self.item == nil:
    return 0
  self.item.getEnchantValue()

proc isEnchantingBook(self: ItemInstance): bool {.impl: "iteminstance_isEnchantingBook".} =
  if not self.valid or self.item == nil:
    return false
  if self.item.id != Item.mEnchanted_book.id:
    return false
  if self.userData == nil:
    return false
  self.userData.contains(ItemInstance.TAG_ENCHANTS, tagList)

proc isFullStack(self: ItemInstance): bool {.impl: "iteminstance_isFullStack".} =
  var maxStack = 0xff'u8
  if self.item != nil:
    maxStack = self.item.getMaxStackSize(self)
  maxStack <= self.count

proc isStackable(self: ItemInstance): bool {.impl: "iteminstance_isStackable".} =
  if self.item == nil:
    return true
  if self.item.getMaxStackSize(self) < 2:
    return false
  if cast[int16](uint16(self.item.getMaxDamage() and 0xffff)) < 1:
    return true
  self.aux < 1

proc isDamaged(self: ItemInstance): bool {.impl: "iteminstance_isDamaged".} =
  if self.item == nil:
    return false
  if cast[int16](uint16(self.item.getMaxDamage() and 0xffff)) < 1:
    return false
  self.aux > 0

proc isStackable(self: ItemInstance, other: ItemInstance): bool {.impl: "iteminstance_isStackableV2".} =
  if self.item != other.item:
    return false
  if self.item != nil:
    if self.item.getMaxStackSize(other) < 2:
      return false
    if cast[int16](uint16(other.item.getMaxDamage() and 0xffff)) > 0 and other.aux > 0:
      return false
  if other.item != nil and other.item.isStackedByData() and self.aux != other.aux:
    return false
  if not self.hasSameUserData(other):
    return false
  self.canPlaceOnBlocks == other.canPlaceOnBlocks and self.canDestroyBlocks == other.canDestroyBlocks

proc isStackedByData(self: ItemInstance): bool {.impl: "iteminstance_isStackedByData".} =
  if self.item == nil:
    return false
  self.item.isStackedByData()

proc componentsMatch(self: ItemInstance, other: ItemInstance): bool {.impl: "iteminstance_componentsMatch".} =
  self.canPlaceOnBlocks == other.canPlaceOnBlocks and self.canDestroyBlocks == other.canDestroyBlocks

proc getDamageValue(self: ItemInstance): int32 {.impl: "iteminstance_getDamageValue".} =
  int32(self.aux)

proc getMaxDamage(self: ItemInstance): int32 {.impl: "iteminstance_getMaxDamage".} =
  if self.item == nil:
    return 0
  int32(cast[int16](uint16(self.item.getMaxDamage() and 0xffff)))

proc hurtAndBreak(self: var ItemInstance, amount: int32, owner: Entity) {.impl: "iteminstance_hurtAndBreak".} =
  var instabuild = false
  if not owner.isNil and owner.hasCategory(EntityCategory(1)):
    instabuild = Player(owner).abilities.getBool(Abilities.INSTABUILD)
  if self.item == nil:
    return
  if cast[int16](uint16(self.item.getMaxDamage() and 0xffff)) < 1 or instabuild:
    return
  if self.userData != nil and self.userData.getBoolean("Unbreakable"):
    return
  let lvl = EnchantUtils.getEnchantLevel(0x11, self)
  let chance = self.item.getDamageChance(lvl)
  if lvl > 0 and chance <= int32(EnchantUtils.mSharedRandom.genrand_int32() mod 100):
    return
  var d = cast[int16](uint16((int32(self.aux) +% amount) and 0xffff))
  if d < 0:
    d = 0
  self.aux = d
  var maxDamage = 0'i16
  if self.item != nil:
    maxDamage = cast[int16](uint16(self.item.getMaxDamage() and 0xffff))
  if maxDamage < d:
    let n = self.count - 1
    var maxStack = 0xff'u8
    if self.item != nil:
      maxStack = self.item.getMaxStackSize(self)
    self.count = if n <= maxStack: n else: maxStack
    if self.count == 0:
      self.aux = 0
      self.item = nil
      self.blockObj = nil
      self.userData = nil
      self.canPlaceOnBlocks.setLen(0)
      self.canDestroyBlocks.setLen(0)
    if not owner.isNil:
      owner.getLevel().playSound(LevelSoundEvent(4), owner.pos, -1, EntityType(1), false, false)

proc hurtEnemy(self: var ItemInstance, target: Mob, attacker: Mob) {.impl: "iteminstance_hurtEnemy".} =
  if self.item != nil:
    if attacker.getHealth() > 0:
      self.item.hurtEnemy(self, target, attacker)

proc mineBlock(self: var ItemInstance, blockId: BlockID, x: int32, y: int32, z: int32, owner: Mob) {.impl: "iteminstance_mineBlock".} =
  if self.item != nil:
    discard self.item.mineBlock(self, blockId, x, y, z, owner)

proc getAttackDamage(self: ItemInstance): int32 {.impl: "iteminstance_getAttackDamage".} =
  if self.item == nil:
    return 0
  self.item.getAttackDamage()

proc canDestroySpecial(self: ItemInstance, blk: Block): bool {.impl: "iteminstance_canDestroySpecial".} =
  if self.item == nil:
    return false
  self.item.canDestroySpecial(blk)

proc snap(self: var ItemInstance, player: Player) {.impl: "iteminstance_snap".} =
  discard

proc interactEnemy(self: var ItemInstance, target: Mob, player: Player): bool {.impl: "iteminstance_interactEnemy".} =
  self.item.interactEnemy(self, target, player)

proc sameItemAndAux(self: ItemInstance, other: ItemInstance): bool {.impl: "iteminstance_sameItemAndAux".} =
  if self.item == nil or other.item != self.item:
    return false
  let a = MapItem.getMapId(self)
  let b = MapItem.getMapId(other)
  if a.id == b.id:
    return self.aux == other.aux
  false

proc setDescriptionId(self: var ItemInstance, id: string): ptr ItemInstance {.impl: "iteminstance_setDescriptionId".} =
  addr self

proc getName(self: ItemInstance): string {.impl: "iteminstance_getName".} =
  if self.userData == nil or not self.userData.contains(ItemInstance.TAG_DISPLAY):
    return if self.item == nil: "" else: self.item.buildDescriptionName(self)
  let display = self.userData.getCompound(ItemInstance.TAG_DISPLAY)
  if display == nil or not display.contains(ItemInstance.TAG_DISPLAY_NAME):
    return if self.item == nil: "" else: self.item.buildDescriptionName(self)
  self.getCustomName()

proc hasCustomHoverName(self: ItemInstance): bool {.impl: "iteminstance_hasCustomHoverName".} =
  if self.userData == nil:
    return false
  if not self.userData.contains(ItemInstance.TAG_DISPLAY):
    return false
  let display = self.userData.getCompound(ItemInstance.TAG_DISPLAY)
  if display == nil:
    return false
  display.contains(ItemInstance.TAG_DISPLAY_NAME)

proc getCustomName(self: ItemInstance): string {.impl: "iteminstance_getCustomName".} =
  result = ""
  if self.userData != nil:
    if self.userData.contains(ItemInstance.TAG_DISPLAY, tagCompound):
      let display = self.userData.getCompound(ItemInstance.TAG_DISPLAY)
      if display.contains(ItemInstance.TAG_DISPLAY_NAME):
        result = display.getString(ItemInstance.TAG_DISPLAY_NAME)

proc getRawNameId(self: ItemInstance): string {.impl: "iteminstance_getRawNameId".} =
  result = ""
  if self.blockObj != nil:
    result = self.blockObj.name
  elif self.item != nil:
    result = self.item.name

proc getEffectName(self: ItemInstance): string {.impl: "iteminstance_getEffectName".} =
  if self.item == nil:
    return ""
  self.item.buildEffectDescriptionName(self)

proc getFormattedHovertext(self: ItemInstance, level: Level, showCategory: bool): string {.impl: "iteminstance_getFormattedHovertext".} =
  result = ""
  if self.item != nil and self.valid:
    self.item.appendFormattedHovertext(self, level, result, showCategory)
  if self.userData != nil:
    let display = self.userData.getCompound(ItemInstance.TAG_DISPLAY)
    if display != nil:
      let lore = display.getList(ItemInstance.TAG_LORE)
      if lore != nil:
        var i = 0'i32
        while i < lore.size():
          result.add(Util.NEW_LINE & formatDarkPurple & formatItalic & lore.getString(i))
          i = i + 1
  if self.canDestroyBlocks.len != 0:
    result.add(Util.NEW_LINE)
    result.add(Util.NEW_LINE & formatGray & I18n.get("item.canBreak"))
    for blk in self.canDestroyBlocks:
      result.add(Util.NEW_LINE & formatDarkGray & blk.name)
  result.add(formatReset)
  if self.canPlaceOnBlocks.len != 0:
    result.add(Util.NEW_LINE)
    result.add(Util.NEW_LINE & formatGray & I18n.get("item.canPlace"))
    for blk in self.canPlaceOnBlocks:
      result.add(Util.NEW_LINE & formatDarkGray & blk.name)
  result.add(formatReset)

proc hasComponent(self: ItemInstance, name: string): bool {.impl: "iteminstance_hasComponent".} =
  name == ItemInstance.TAG_CAN_PLACE_ON or name == ItemInstance.TAG_CAN_DESTROY

proc getIdAux(self: ItemInstance): int32 {.impl: "iteminstance_getIdAux".} =
  if self.item == nil:
    return 0
  int32(self.aux) or (int32(cast[uint16](self.item.id)) shl 16)

proc getIdAuxEnchanted(self: ItemInstance): int32 {.impl: "iteminstance_getIdAuxEnchanted".} =
  if self.item != nil:
    result = int32(self.aux) or (int32(cast[uint16](self.item.id)) shl 16)
  if self.userData != nil:
    result = result or (int32(self.userData.contains(ItemInstance.TAG_ENCHANTS, tagList)) shl 15)

proc toString(self: ItemInstance): string {.impl: "iteminstance_toString".} =
  result = ""
  result.add(char(self.count))
  result.add(" x ")
  result.add(self.getName())
  result.add("(")
  var id = -1'i32
  if self.valid:
    if self.item == nil:
      id = 0
      if self.blockObj != nil:
        id = int32(self.blockObj.blockId.value)
    else:
      id = int32(self.item.id)
  result.add($id)
  result.add(")")
  result.add("@")
  result.add($self.aux)

proc clone(self: ItemInstance): ItemInstance {.impl: "iteminstance_clone".} =
  construct(result, self)

proc matchesItem(self: ItemInstance, other: ItemInstance): bool {.impl: "iteminstance_matchesItem".} =
  if self.item != other.item or self.aux != other.aux:
    return false
  if not self.hasSameUserData(other):
    return false
  self.canPlaceOnBlocks == other.canPlaceOnBlocks and self.canDestroyBlocks == other.canDestroyBlocks

proc matches(self: ItemInstance, other: ItemInstance): bool {.impl: "iteminstance_matches".} =
  if self.item != other.item or self.aux != other.aux:
    return false
  if not self.hasSameUserData(other):
    return false
  if self.canPlaceOnBlocks != other.canPlaceOnBlocks or self.canDestroyBlocks != other.canDestroyBlocks:
    return false
  self.count == other.count

proc getColor(self: ItemInstance): Color {.impl: "iteminstance_getColor".} =
  if self.item == nil:
    return Color.BLACK
  self.item.getColor(self)

proc save(self: ItemInstance): CompoundTag {.impl: "iteminstance_save".} =
  result = newCompoundTag()
  result.putShort("id", cast[int16](uint16(self.getId() and 0xffff)))
  result.putByte("Count", self.count)
  result.putShort("Damage", self.aux)
  if self.userData != nil:
    result.putCompound("tag", self.userData.clone())
  self.saveComponents(result)

proc saveComponents(self: ItemInstance, tag: CompoundTag) {.impl: "iteminstance_saveComponents".} =
  if self.canPlaceOnBlocks.len != 0:
    tag.put(ItemInstance.TAG_STORE_CAN_PLACE_ON, saveBlockList(self.canPlaceOnBlocks))
  if self.canDestroyBlocks.len != 0:
    tag.put(ItemInstance.TAG_STORE_CAN_DESTROY, saveBlockList(self.canDestroyBlocks))

proc load(self: var ItemInstance, tag: CompoundTag) {.impl: "iteminstance_load".} =
  var id = tag.getShort("id")
  var damage = tag.getShort("Damage")
  const remap = [(349'i16, 1'i16, 460'i16, 0'i16), (349, 2, 461, 0), (349, 3, 462, 0),
                 (350, 1, 463, 0), (322, 1, 466, 0)]
  for (fromId, fromAux, toId, toAux) in remap:
    if id == fromId and damage == fromAux:
      id = toId
      damage = toAux
      break
  let uid = int32(cast[uint16](id))
  block resolve:
    if uid < 0x200:
      self.item = Item.mItems[uid]
      var b = uid
      if self.item == nil:
        self.valid = id == 0
      else:
        b = int32(self.item.blockId.value)
        self.valid = true
      if self.valid:
        self.blockObj = if uint32(b - 1) < 0xff'u32: Block.mBlocks[b] else: nil
        break resolve
    else:
      self.valid = false
    self.item = nil
    self.blockObj = nil
    self.count = 0
    self.aux = 0
  self.aux = if damage > -1: damage else: 0
  self.count = tag.getByte("Count")
  if tag.contains("tag", tagCompound):
    self.userData = tag.getCompound("tag").clone()
  else:
    self.userData = nil
  self.loadComponents(tag)

proc loadComponents(self: var ItemInstance, tag: CompoundTag) {.impl: "iteminstance_loadComponents".} =
  if tag.contains(ItemInstance.TAG_STORE_CAN_PLACE_ON, tagList):
    loadBlockList(tag.getList(ItemInstance.TAG_STORE_CAN_PLACE_ON), self.canPlaceOnBlocks)
  if tag.contains(ItemInstance.TAG_STORE_CAN_DESTROY, tagList):
    loadBlockList(tag.getList(ItemInstance.TAG_STORE_CAN_DESTROY), self.canDestroyBlocks)

proc `!=`(self: ItemInstance, other: ItemInstance): bool {.impl: "iteminstance_operator".} =
  not self.matches(other)

proc `==`(self: ItemInstance, other: ItemInstance): bool {.impl: "iteminstance_operatorV2".} =
  self.matches(other)

proc fromTag(T: typedesc[ItemInstance], tag: CompoundTag): ItemInstance {.impl: "iteminstance_fromTag".} =
  var tmp = initItemInstance()
  tmp.count = 0
  tmp.load(tag)
  if tmp.item == nil:
    return initItemInstance()
  initItemInstance(tmp)

proc getIcon(self: ItemInstance, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "iteminstance_getIcon".} =
  if self.item == nil:
    return nil
  self.item.getIcon(int32(self.aux), frame, inventory)

proc releaseUsing(self: var ItemInstance, player: Player, durationLeft: int32) {.impl: "iteminstance_releaseUsing".} =
  if self.item != nil:
    self.item.releaseUsing(self, player, durationLeft)

proc getMaxUseDuration(self: ItemInstance): int32 {.impl: "iteminstance_getMaxUseDuration".} =
  if self.item == nil:
    return 0
  self.item.maxUseDuration

proc getUseAnimation(self: ItemInstance): UseAnimation {.impl: "iteminstance_getUseAnimation".} =
  if self.item == nil:
    return UseAnimation(0)
  self.item.useAnimation

proc useTimeDepleted(self: var ItemInstance, level: Level, player: Player) {.impl: "iteminstance_useTimeDepleted".} =
  if self.item != nil:
    self.item.useTimeDepleted(self, level, player)

proc isArmorItem(self: ItemInstance): bool {.impl: "iteminstance_isArmorItem".} =
  if self.item == nil:
    return false
  self.item.isArmor()

proc isHorseArmorItem(self: ItemInstance): bool {.impl: "iteminstance_isHorseArmorItem".} =
  if self.item == nil:
    return false
  self.item == Item.mLeatherHorseArmor or self.item == Item.mIronHorseArmor or
    self.item == Item.mGoldHorseArmor or self.item == Item.mDiamondHorseArmor

proc isWearableItem(self: ItemInstance): bool {.impl: "iteminstance_isWearableItem".} =
  if self.item != nil and self.item.isArmor():
    return true
  if self.blockObj == Block.mPumpkin:
    return true
  self.item == Item.mSkull

proc isOffhandItem(self: ItemInstance): bool {.impl: "iteminstance_isOffhandItem".} =
  if self.item == nil:
    return false
  self.item.allowOffhand()

proc isPotionItem(self: ItemInstance): bool {.impl: "iteminstance_isPotionItem".} =
  if self.item == Item.mPotion or self.item == Item.mSplash_potion or self.item == Item.mLingering_potion:
    return self.item.isValidAuxValue(int32(self.aux))
  false

proc isLiquidClipItem(self: ItemInstance): bool {.impl: "iteminstance_isLiquidClipItem".} =
  if self.item == nil:
    return false
  self.item.isLiquidClipItem(int32(self.aux))

proc getHoverFormattingPrefix(self: ItemInstance): string {.impl: "iteminstance_getHoverFormattingPrefix".} =
  result = ""
  if self.userData != nil and self.userData.contains(ItemInstance.TAG_DISPLAY):
    let display = self.userData.getCompound(ItemInstance.TAG_DISPLAY)
    if display != nil and display.contains(ItemInstance.TAG_DISPLAY_NAME):
      result = "\xc2\xa7o"
  if self.valid and self.item != nil and self.item.id == Item.mEnchanted_book.id:
    if self.userData == nil:
      return
    if self.userData.contains(ItemInstance.TAG_ENCHANTS, tagList):
      result.add("\xc2\xa7e")
      return
  if self.userData != nil and self.userData.contains(ItemInstance.TAG_ENCHANTS, tagList):
    result.add("\xc2\xa7b")

proc getHoverName(self: ItemInstance): string {.impl: "iteminstance_getHoverName".} =
  self.getHoverFormattingPrefix() & self.getName() & "\xc2\xa7r"

proc setCustomName(self: var ItemInstance, name: string): ptr ItemInstance {.impl: "iteminstance_setCustomName".} =
  if self.item != nil:
    if self.userData == nil:
      self.userData = newCompoundTag("tag")
    if not self.userData.contains(ItemInstance.TAG_DISPLAY, tagCompound):
      self.userData.putCompound(ItemInstance.TAG_DISPLAY, newCompoundTag())
    let display = self.userData.getCompound(ItemInstance.TAG_DISPLAY).clone()
    display.putString(ItemInstance.TAG_DISPLAY_NAME, name)
    self.userData.putCompound(ItemInstance.TAG_DISPLAY, display)
  addr self

proc resetHoverName(self: var ItemInstance) {.impl: "iteminstance_resetHoverName".} =
  if self.item != nil and self.userData != nil:
    if self.userData.contains(ItemInstance.TAG_DISPLAY):
      if self.userData.contains(ItemInstance.TAG_DISPLAY, tagCompound):
        let display = self.userData.getCompound(ItemInstance.TAG_DISPLAY).clone()
        display.remove(ItemInstance.TAG_DISPLAY_NAME)
        if not display.isEmpty():
          self.userData.putCompound(ItemInstance.TAG_DISPLAY, display)
        else:
          self.userData.remove(ItemInstance.TAG_DISPLAY)

proc getBaseRepairCost(self: ItemInstance): int32 {.impl: "iteminstance_getBaseRepairCost".} =
  if self.userData == nil or not self.userData.contains(ItemInstance.TAG_REPAIR_COST):
    return 0
  self.userData.getInt(ItemInstance.TAG_REPAIR_COST)

proc setRepairCost(self: var ItemInstance, cost: int32) {.impl: "iteminstance_setRepairCost".} =
  if self.userData == nil:
    self.userData = newCompoundTag("tag")
  self.userData.putInt(ItemInstance.TAG_REPAIR_COST, cost)

proc canPlaceOn(self: ItemInstance, blk: Block): bool {.impl: "iteminstance_canPlaceOn".} =
  for b in self.canPlaceOnBlocks:
    if b == blk:
      return true
  false

proc canDestroy(self: ItemInstance, blk: Block): bool {.impl: "iteminstance_canDestroy".} =
  for b in self.canDestroyBlocks:
    if b == blk:
      return true
  false

proc addComponents(self: var ItemInstance, data: JsonValue, error: var string): bool {.impl: "iteminstance_addComponents".} =
  error = ""
  if not data.isObject() or data.isNull() or data.size == 0:
    error = "No data was provided."
    return false
  for key, value in data.pairs:
    let full = if key.find(':') == -1: "minecraft:" & key else: key
    if not value.isObject() or value.isNull():
      error = "Component '" & key & "' was not an object."
      return false
    if full != ItemInstance.TAG_CAN_PLACE_ON and full != ItemInstance.TAG_CAN_DESTROY:
      error = "Component '" & key & "' is not a supported component."
      return false

    if not self.updateComponent(full, value):
      error = "Component '" & key & "' could not be updated."
      return false
  true

proc isValidComponent(T: typedesc[ItemInstance], name: string): bool {.impl: "iteminstance_isValidComponent".} =
  name == ItemInstance.TAG_CAN_PLACE_ON or name == ItemInstance.TAG_CAN_DESTROY

proc updateComponent(self: var ItemInstance, name: string, data: JsonValue): bool {.impl: "iteminstance_updateComponent".} =
  var place = false
  if name == ItemInstance.TAG_CAN_PLACE_ON:
    place = true
  elif name != ItemInstance.TAG_CAN_DESTROY:
    return false
  if place:
    self.canPlaceOnBlocks.setLen(0)
  else:
    self.canDestroyBlocks.setLen(0)
  let blocks = data["blocks"]
  if not blocks.isArray():
    return false
  if blocks.size == 0:
    return false
  var found: seq[Unowned[Block]] = @[]
  for i in 0 ..< int(blocks.size):
    let blk = Block.lookupByName(blocks[i].asString(""), true)
    if blk == nil:
      return false
    found.add(unowned(blk))

  found.sort(proc (a, b: Unowned[Block]): int = cmp(cast[uint](cast[pointer](a.get)), cast[uint](cast[pointer](b.get))))
  if place:
    self.canPlaceOnBlocks = found
  else:
    self.canDestroyBlocks = found
  true

proc serializeComponents(self: ItemInstance, output: IDataOutput) {.impl: "iteminstance_serializeComponents".} =
  output.writeInt(int32(self.canPlaceOnBlocks.len))
  for b in self.canPlaceOnBlocks:
    output.writeString(b.name)
  output.writeInt(int32(self.canDestroyBlocks.len))
  for b in self.canDestroyBlocks:
    output.writeString(b.name)

proc deserializeComponents(self: var ItemInstance, input: IDataInput) {.impl: "iteminstance_deserializeComponents".} =
  var n = input.readInt()
  # every name takes at least one byte
  if n > input.numBytesLeft(): n = 0
  self.canPlaceOnBlocks.setLen(0)
  for i in 0 ..< n:
    let b = Block.lookupByName(input.readString(), true)
    if b != nil:
      self.canPlaceOnBlocks.add(unowned(b))
  n = input.readInt()
  if n > input.numBytesLeft(): n = 0
  self.canDestroyBlocks.setLen(0)
  for i in 0 ..< n:
    let b = Block.lookupByName(input.readString(), true)
    if b != nil:
      self.canDestroyBlocks.add(unowned(b))
