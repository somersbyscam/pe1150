import api, itemutil

proc construct(self: var ArmorItemArmorMaterial, durabilityMultiplier: int32, defense0: int32, defense1: int32, defense2: int32, defense3: int32, enchantValue: int32) {.impl: "armoritem_construct".} =
  self.durabilityMultiplier = durabilityMultiplier
  self.slotDefense = [defense0, defense1, defense2, defense3]
  self.enchantValue = enchantValue

proc getHealthForSlot(self: ArmorItemArmorMaterial, slot: ArmorSlot): int32 {.impl: "armoritem_getHealthForSlot".} =
  self.durabilityMultiplier * ArmorItem.mHealthPerSlot[int32(slot)]

proc getDefenseForSlot(self: ArmorItemArmorMaterial, slot: ArmorSlot): int32 {.impl: "armoritem_getDefenseForSlot".} =
  self.slotDefense[int32(slot)]

proc getTierItem(self: ArmorItem): ItemInstance {.impl: "armoritem_getTierItem".} =
  case self.modelIndex
  of 0, 5: initItemInstance(Item.mLeather)
  of 1, 2: initItemInstance(Item.mIronIngot)
  of 3: initItemInstance(Item.mDiamond)
  of 4: initItemInstance(Item.mGoldIngot)
  else: initItemInstance()

proc isValidRepairItem(self: ArmorItem, source: ItemInstance, repair: ItemInstance): bool {.impl: "armoritem_isValidRepairItem".} =
  if repair.item == nil:
    return false
  self.getTierItem().item == repair.item

proc getEnchantValue(self: ArmorItemArmorMaterial): int32 {.impl: "armoritem_getEnchantValue".} = self.enchantValue

proc hasCustomColor(self: ArmorItem, inst: ItemInstance): bool {.impl: "armoritem_hasCustomColor".} =
  if self.modelIndex != 0 or not inst.hasUserData():
    return false
  inst.getUserData().contains("customColor")

proc getColor(self: ArmorItem, inst: ItemInstance): Color {.impl: "armoritem_getColor".} =
  if self.modelIndex == 0:
    if inst.hasUserData():
      let data = inst.getUserData()
      if data.contains("customColor"):
        let c = cast[uint32](data.getInt("customColor"))
        return Color(r: float32((c shr 16) and 0xff) * 0.0039215689'f32, g: float32((c shr 8) and 0xff) * 0.0039215689'f32, b: float32(c and 0xff) * 0.0039215689'f32, a: 1.0'f32)
    return Color(r: 0.627451'f32, g: 0.39607847'f32, b: 0.2509804'f32, a: 1.0'f32)
  Color.WHITE

proc clearColor(self: ArmorItem, inst: var ItemInstance) {.impl: "armoritem_clearColor".} =
  if inst.hasUserData():
    inst.getUserData().remove("customColor")

proc setColor(self: ArmorItem, inst: var ItemInstance, color: Color) {.impl: "armoritem_setColor".} =
  if not inst.hasUserData():
    inst.setUserData(newCompoundTag())
  inst.getUserData().putInt("customColor", color.toARGB())

proc isTintable(self: ArmorItem): bool {.impl: "armoritem_isTintable".} = self.modelIndex == 0

proc construct(self: ArmorItem, name: string, id: int32, material: var ArmorItemArmorMaterial, modelIndex: int32, slot: ArmorSlot) {.impl: "armoritem_constructV2".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.slot = slot
  self.defense = material.slotDefense[int32(slot)]
  self.modelIndex = modelIndex
  self.material = addr material
  discard Item_setMaxDamage(self, material.durabilityMultiplier * ArmorItem.mHealthPerSlot[int32(slot)])
  self.maxStackSize = 1

proc isArmor(self: ArmorItem): bool {.impl: "armoritem_isArmor".} = true

proc getEnchantSlot(self: ArmorItem): int32 {.impl: "armoritem_getEnchantSlot".} =
  case int32(self.slot)
  of 0: 1'i32
  of 1:
    if Item(self) == Item.mElytra: 0x4000'i32
    else: 2'i32
  of 2: 8'i32
  of 3: 4'i32
  else: 0'i32

proc isElytra(self: ArmorItem): bool {.impl: "armoritem_isElytra".} =
  Item(self) == Item.mElytra

proc getEnchantValue(self: ArmorItem): int32 {.impl: "armoritem_getEnchantValueV2".} = self.material.enchantValue

proc getArmorForSlot(T: typedesc[ArmorItem], slot: ArmorSlot, tier: int32): Item {.impl: "armoritem_getArmorForSlot".} =
  case int32(slot)
  of 0:
    case tier
    of 0: Item.mHelmet_leather
    of 1: Item.mHelmet_gold
    of 2: Item.mHelmet_chain
    of 3: Item.mHelmet_iron
    of 4: Item.mHelmet_diamond
    else: nil
  of 1:
    case tier
    of 0: Item.mChestplate_leather
    of 1: Item.mChestplate_gold
    of 2: Item.mChestplate_chain
    of 3: Item.mChestplate_iron
    of 4: Item.mChestplate_diamond
    of 5: Item.mElytra
    else: nil
  of 2:
    case tier
    of 0: Item.mLeggings_leather
    of 1: Item.mLeggings_gold
    of 2: Item.mLeggings_chain
    of 3: Item.mLeggings_iron
    of 4: Item.mLeggings_diamond
    else: nil
  of 3:
    case tier
    of 0: Item.mBoots_leather
    of 1: Item.mBoots_gold
    of 2: Item.mBoots_chain
    of 3: Item.mBoots_iron
    of 4: Item.mBoots_diamond
    else: nil
  else: nil

proc dispense(self: ArmorItem, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "armoritem_dispense".} =
  let bp = initBlockPos(pos)
  let lo = initVec3(bp)
  let base = initVec3(bp)
  let hi = Vec3(x: Vec3.ONE.x + base.x, y: Vec3.ONE.y + base.y, z: Vec3.ONE.z + base.z)
  let box = initAABB(lo, hi)
  let found = region.getEntities(EntityType(0x100), box, nil)
  for e in found[]:
    let stack = container.getItem(slot)
    if (e.hasCategory(EntityCategory(0xc)) or e.hasCategory(EntityCategory(1))) and stack.item != nil and
        stack.item.isArmor():
      let armorSlot = ArmorItem(stack.item).slot
      let worn = Mob(e.get).getArmor(armorSlot)
      if not (worn.valid and worn.item != nil and not worn[].isNull()):
        e.setEquippedSlot(armorSlot, stack)
        Mob(e.get).sendInventory()
        region.getLevel2().broadcastLevelEvent(LevelEvent(1000), pos, 1000, nil)
        container.removeItem(slot, 1)
        return true
  false

proc getSlotForItem(T: typedesc[ArmorItem], inst: ItemInstance): ArmorSlot {.impl: "armoritem_getSlotForItem".} =
  if not inst.isArmorItem():
    return ArmorSlot(0)
  cast[ArmorItem](inst.item).slot

proc getDamageChance(self: ArmorItem, unbreaking: int32): int32 {.impl: "armoritem_getDamageChance".} =
  if Item(self) == Item.mElytra:
    return Item_getDamageChance(self, unbreaking)
  int32(40'i64 div int64(unbreaking +% 1)) + 60

proc appendFormattedHovertext(self: ArmorItem, inst: ItemInstance, level: Level, text: var string, showCategory: bool) {.impl: "armoritem_appendFormattedHovertext".} =
  Item_appendFormattedHovertext(self, inst, level, text, showCategory)
  if self.hasCustomColor(inst):
    text.add("\n\n" & I18n.get("item.dyed"))

proc mineBlock(self: ArmorItem, inst: var ItemInstance, blockId: BlockID, x: int32, y: int32, z: int32, owner: Entity): bool {.impl: "armoritem_mineBlock".} = true

proc hurtEnemy(self: ArmorItem, inst: var ItemInstance, target: Mob, attacker: Mob) {.impl: "armoritem_hurtEnemy".} = discard

proc getIcon(self: ArmorItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "armoritem_getIcon".} =
  if Item(self) == Item.mElytra:
    let broken = int32(cast[int16](uint16(self.getMaxDamage() and 0xffff))) - 1 <= aux
    return uvAt(self.icon, int(broken))
  Item_getIcon(self, aux, frame, inventory)

proc isElytraBroken(T: typedesc[ArmorItem], damage: int32): bool {.impl: "armoritem_isElytraBroken".} =
  int32(cast[int16](uint16(Item.mElytra.getMaxDamage() and 0xffff))) - 1 <= damage

proc use(self: ArmorItem, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "armoritem_use".} =
  var slot = ArmorSlot(0)
  if inst.isArmorItem():
    slot = ArmorItem(inst.item).slot
  let current = player.getArmor(slot)
  if not (current.valid and current.item != nil and not current[].isNull()):
    player.setArmor(slot, inst)
    if not player.isCreative():
      inst.setNull()
  addr inst

proc isElytra(T: typedesc[ArmorItem], inst: ItemInstance): bool {.impl: "armoritem_isElytraV2".} =
  inst.item == Item.mElytra

proc isFlyEnabled(T: typedesc[ArmorItem], inst: ItemInstance): bool {.impl: "armoritem_isFlyEnabled".} =
  if inst.item != Item.mElytra:
    return false
  int32(cast[int16](uint16(inst.getDamageValue() and 0xffff))) < int32(cast[int16](uint16(Item.mElytra.getMaxDamage() and 0xffff))) - 1

proc isDamageable(T: typedesc[ArmorItem], inst: ItemInstance): bool {.impl: "armoritem_isDamageable".} =
  inst.item != Item.mElytra

proc destruct(self: ArmorItem) {.impl: "armoritem_destruct".} = Item_destruct(self)
