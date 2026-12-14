import api
import game/blockentity/blockentitycontainer

proc initAllItems(self: DispenserBlockEntity) =
  for i in 0 ..< 9:
    self.items[i] = initItemInstance()
  self.random = initRandom()
  var i = 0'i32
  while i < self.getContainerSize():
    self.items[i].setNull()
    inc i

proc construct(self: DispenserBlockEntity, pos: BlockPos) {.impl: "dispenserblockentity_construct".} =
  construct(BlockEntity(self), betDispenser, pos, "Dispenser")
  let owned = BlockEntityContainer(owner: self)
  construct(Container(owned), ctDispenser)
  self.container = owned
  self.unkac = ""
  self.initAllItems()

proc initItems(self: DispenserBlockEntity) {.impl: "dispenserblockentity_initItems".} =
  var i = 0'i32
  while i < self.getContainerSize():
    self.items[i].setNull()
    inc i

proc construct(self: DispenserBlockEntity, pos: BlockPos, `type`: BlockEntityType) {.impl: "dispenserblockentity_constructV2".} =
  construct(BlockEntity(self), `type`, pos, "Dispenser")
  let owned = BlockEntityContainer(owner: self)
  construct(Container(owned), if `type` != betDispenser: ctDropper else: ctDispenser)
  self.container = owned
  self.unkac = ""
  self.initAllItems()

proc getContainerSize(self: DispenserBlockEntity): int32 {.impl: "dispenserblockentity_getContainerSize".} =
  9

proc getItem(self: DispenserBlockEntity, slot: int32): var ItemInstance {.impl: "dispenserblockentity_getItem".} =
  self.items[slot]

proc setItem(self: DispenserBlockEntity, slot: int32, item: ItemInstance) {.impl: "dispenserblockentity_setItem".} =
  discard self.items[slot].assign(item)
  if self.getMaxStackSize() < int32(self.items[slot].count):
    let limit = uint8(self.getMaxStackSize())
    self.items[slot].count = min(limit, self.items[slot].getMaxStackSize())
  self.setChanged()
  self.container.setContainerChanged(slot)

proc removeItem(self: DispenserBlockEntity, slot: int32, count: int32) {.impl: "dispenserblockentity_removeItem".} =
  if not self.items[slot].isNull():
    if count < int32(self.items[slot].getMaxStackSize()):
      self.items[slot].remove(count)
    else:
      self.items[slot].setNull()
    self.setChanged()
    self.container.setContainerChanged(slot)

proc getMaxStackSize(self: DispenserBlockEntity): int32 {.impl: "dispenserblockentity_getMaxStackSize".} =
  64

proc isSlotEmpty(self: DispenserBlockEntity, slot: int32): bool {.impl: "dispenserblockentity_isSlotEmpty".} =
  self.items[slot].isNull()

proc getName(self: DispenserBlockEntity): string {.impl: "dispenserblockentity_getName".} =
  self.unkac

proc getRandomSlot(self: DispenserBlockEntity): int32 {.impl: "dispenserblockentity_getRandomSlot".} =
  result = -1
  var seen = 1'u32
  var i = 0'i32
  while i < self.getContainerSize():
    if not self.items[i].isNull():
      var pick = 0'u32
      if seen != 0:
        pick = self.random.genrand_int32() mod seen
      inc seen
      if pick == 0:
        result = i
    inc i

proc startOpen(self: DispenserBlockEntity, player: Player) {.impl: "dispenserblockentity_startOpen".} =
  discard

proc stopOpen(self: DispenserBlockEntity, player: Player) {.impl: "dispenserblockentity_stopOpen".} =
  discard

proc isDispenser(self: DispenserBlockEntity): bool {.impl: "dispenserblockentity_isDispenser".} =
  self.`type` == betDispenser

proc load(self: DispenserBlockEntity, tag: CompoundTag) {.impl: "dispenserblockentity_load".} =
  BlockEntity_load(self, tag)
  self.items[0].setNull()
  self.items[1].setNull()
  self.items[2].setNull()
  let list = tag.getList("Items")
  if list != nil:
    var i = 0'i32
    while i < list.size():
      let entry = list.get(i)
      if entry.getId() == tagCompound:
        let slot = CompoundTag(entry).getByte("Slot")
        if slot < 9:
          self.items[slot] = ItemInstance.fromTag(CompoundTag(entry))
      inc i
  if tag.contains("CustomName"):
    self.unkac = tag.getString("CustomName")

proc save(self: DispenserBlockEntity, tag: CompoundTag): bool {.impl: "dispenserblockentity_save".} =
  if not BlockEntity_save(self, tag):
    return false
  let list = newListTag()
  for i in 0 ..< 9:
    if not self.items[i].isNull():
      let entry = self.items[i].save()
      entry.putByte("Slot", uint8(i))
      list.add(entry)
  tag.put("Items", list)
  if self.unkac.len != 0:
    tag.putString("CustomName", self.unkac)
  true

proc onMove(self: DispenserBlockEntity) {.impl: "dispenserblockentity_onMove".} =
  self.container.setContainerMoved()

proc destruct(self: DispenserBlockEntity) {.impl: "dispenserblockentity_destruct".} =
  Container_destruct(self.container)
  BlockEntity_destruct(self)
