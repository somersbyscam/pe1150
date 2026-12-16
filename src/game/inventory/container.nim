import std/hashes
import gamemath
import api

template storeCount(it: var ItemInstance, n: int32) =
  it.count = min(uint8(n and 0xff), it.getMaxStackSize())

template present(it: ItemInstance): bool =
  it.valid and it.item != nil and not it.isNull()

proc nextFloat(r: var Random): float32 {.inline.} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc nextGaussian(r: var Random): float32 =
  if r.haveNextNextGaussian:
    r.haveNextNextGaussian = false
    return r.nextNextGaussian
  var v1, v2, s: float32
  while true:
    let a = r.nextFloat()
    v1 = a + -1.0'f32 + a
    let b = r.nextFloat()
    v2 = b + -1.0'f32 + b
    s = v2 * v2 + v1 * v1
    if not (s >= 1.0'f32) and zfNe(s, 0.0'f32):
      break
  let mul = sqrt((ln(s) * -2.0'f32) / s)
  r.nextNextGaussian = v2 * mul
  r.haveNextNextGaussian = true
  v1 * mul

proc construct(self: Container, containerType: ContainerType) {.impl: "container_construct".} =
  self.containerType = containerType
  self.name = ""
  self.customName = false

proc construct(self: Container, containerType: ContainerType, name: string, customName: bool) {.impl: "container_constructV2".} =
  self.containerType = containerType
  self.name = name
  self.customName = customName

proc destruct(self: Container) {.impl: "container_destruct".} =
  self.sizeChangeListeners.clear()
  self.contentChangeListeners.clear()

proc addSizeChangeListener(self: Container, listener: ptr ContainerSizeChangeListener) {.impl: "container_addSizeChangeListener".} =
  self.sizeChangeListeners.incl listener

proc removeSizeChangeListener(self: Container, listener: ptr ContainerSizeChangeListener) {.impl: "container_removeSizeChangeListener".} =
  self.sizeChangeListeners.excl listener

proc addContentChangeListener(self: Container, listener: ptr ContainerContentChangeListener) {.impl: "container_addContentChangeListener".} =
  self.contentChangeListeners.incl listener

proc removeContentChangeListener(self: Container, listener: ptr ContainerContentChangeListener) {.impl: "container_removeContentChangeListener".} =
  self.contentChangeListeners.excl listener

proc addItem(self: Container, item: var ItemInstance) {.impl: "container_addItem".} =
  let size = self.getContainerSize()
  if size == 0:
    return
  var i = 0'i32
  while present(item):
    var slotItem = initItemInstance(self.getItem(i))
    var done = false
    if not present(slotItem):
      self.setItem(i, item)
      item.storeCount(0)
      done = true
    elif slotItem.isStackable(item) and slotItem.count < slotItem.getMaxStackSize():
      let total = uint32(item.count) + uint32(slotItem.count)
      if uint32(slotItem.getMaxStackSize()) < total:
        item.storeCount(int32((total - uint32(slotItem.getMaxStackSize())) and 0xff))
        slotItem.storeCount(int32(slotItem.getMaxStackSize()))
      else:
        item.storeCount(0)
        slotItem.storeCount(int32(total and 0xff))
      self.setItem(i, slotItem)
    if done:
      return
    if size - 1 == i:
      return
    inc i

proc addItemToFirstEmptySlot(self: Container, item: var ItemInstance): bool {.impl: "container_addItemToFirstEmptySlot".} =
  let size = self.getContainerSize()
  var i = 0'i32
  if size != 0:
    while true:
      let slotItem = self.getItem(i)
      if not present(slotItem):
        self.setItem(i, item)
        return true
      inc i
      if size == i:
        break
  false

proc tryDropContents*(self: Container, region: BlockSource, pos: Vec3, randomizeDrop: bool): bool =
  let random = addr region.getLevel2().getRandom()
  if self.getContainerSize() <= 0:
    return true
  var i = 0'i32
  while true:
    var item = initItemInstance(self.getItem(i))
    if present(item):
      let originalCount = item.count
      let rx = random[].nextFloat()
      let ry = random[].nextFloat()
      let rz = random[].nextFloat()
      let fx = rx * 0.8'f32 + 0.1'f32
      let fy = ry * 0.8'f32 + 0.1'f32
      let fz = rz * 0.8'f32 + 0.1'f32
      while item.count != 0:
        var n: uint32
        if randomizeDrop:
          n = random[].genrand_int32() mod 21 + 10
          if uint32(item.count) < n:
            n = uint32(item.count)
        else:
          n = uint32(item.count)
        var drop = initItemInstance(item)
        drop.storeCount(int32(n and 0xff))
        let at = Vec3(x: pos.x + fx, y: pos.y + fy, z: pos.z + fz)
        let ent = region.getLevel2().getSpawner()[].spawnItem(region, drop, nil, at, 10)
        if ent == nil:
          if item.count != originalCount: self.setContainerChanged(i)
          return false
        item.remove(int32(n))
        self.setItem(i, item)
        let gx = random[].nextGaussian()
        let gy = random[].nextGaussian()
        let gz = random[].nextGaussian()
        ent.velocity.x = gx * 0.05'f32
        ent.velocity.y = gy * 0.05'f32 + 0.2'f32
        ent.velocity.z = gz * 0.05'f32
      self.setContainerChanged(i)
    inc i
    if i >= self.getContainerSize():
      break
  result = true

proc dropContents(self: Container, region: BlockSource, pos: Vec3, randomizeDrop: bool) {.impl: "container_dropContents".} =
  discard self.tryDropContents(region, pos, randomizeDrop)

proc getSlotCopies(self: Container): seq[ItemInstance] {.impl: "container_getSlotCopies".} =
  var i = 0'i32
  while i < self.getContainerSize():
    result.add initItemInstance(self.getItem(i))
    inc i

proc getSlots(self: Container): seq[ptr ItemInstance] {.impl: "container_getSlots".} =
  var i = 0'i32
  while i < self.getContainerSize():
    result.add addr self.getItem(i)
    inc i

proc getItemCount(self: Container, id: int32, aux: int32): int32 {.impl: "container_getItemCount".} =
  if self.getContainerSize() > 0:
    var i = 0'i32
    while true:
      let it = self.getItem(i)
      if present(it) and it.getId() == id and (aux == 0x7fff or int16(it.getAuxValue()) == aux):
        result += int32(it.count)
      inc i
      if i >= self.getContainerSize():
        break

proc getItemCount(self: Container, item: ItemInstance): int32 {.impl: "container_getItemCountV2".} =
  if self.getContainerSize() > 0:
    var i = 0'i32
    while true:
      let it = self.getItem(i)
      if present(it) and it.matchesItem(item):
        result += int32(it.count)
      inc i
      if i >= self.getContainerSize():
        break

proc canPushInItem(self: Container, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool {.impl: "container_canPushInItem".} =
  true

proc canPullOutItem(self: Container, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool {.impl: "container_canPullOutItem".} =
  true

proc getContainerType(self: Container): ContainerType {.impl: "container_getContainerType".} =
  self.containerType

proc getRedstoneSignalFromContainer(self: Container): int32 {.impl: "container_getRedstoneSignalFromContainer".} =
  var sum = 0.0'f32
  var filled = 0'i32
  if self.getContainerSize() > 0:
    var i = 0'i32
    while true:
      let it = self.getItem(i)
      if present(it):
        let count = it.count
        var lim = self.getMaxStackSize()
        let itemMax = int32(it.getMaxStackSize())
        if lim >= itemMax:
          lim = itemMax
        sum = sum + float32(count) / float32(lim)
        inc filled
      inc i
      if i >= self.getContainerSize():
        break
  let f = float32(Redstone.SIGNAL_MAX - 1) * (sum / float32(self.getContainerSize()))
  let t = ftoi(f)
  int32(filled > 0) + t + (if f < float32(t): -1'i32 else: 0'i32)

proc setSizeChanged(self: Container, size: int32) {.impl: "container_setSizeChanged".} =
  for listener in self.sizeChangeListeners:
    if listener != nil and listener.containerSizeChanged != nil:
      listener.containerSizeChanged(size)

proc setContainerChanged(self: Container, slot: int32) {.impl: "container_setContainerChanged".} =
  for listener in self.contentChangeListeners:
    if listener != nil and listener.containerContentChanged != nil:
      listener.containerContentChanged(slot)

proc setContainerMoved(self: Container) {.impl: "container_setContainerMoved".} =
  var keep: seq[ptr ContainerContentChangeListener]
  for listener in self.contentChangeListeners:
    if listener == nil:
      keep.add listener
  self.contentChangeListeners.clear()
  for listener in keep:
    self.contentChangeListeners.incl listener

proc setCustomName(self: Container, name: string) {.impl: "container_setCustomName".} =
  self.customName = true
  self.name = name

proc hasCustomName(self: Container): bool {.impl: "container_hasCustomName".} =
  self.customName

proc readAdditionalSaveData(self: Container, tag: CompoundTag) {.impl: "container_readAdditionalSaveData".} =
  let size = self.getContainerSize()
  var i = 0'i32
  while i < size:
    let it = self.getItem(i)
    if present(it):
      self.setItem(i, ItemInstance.EMPTY_ITEM)
    inc i
  let list = tag.getList("Items")
  if list != nil:
    var k = 0'i32
    while k < list.size():
      let entry = list.get(k)
      if entry.getId() == tagCompound:
        let ct = CompoundTag(entry)
        let slot = int32(ct.getByte("Slot"))
        if slot < size:
          self.setItem(slot, ItemInstance.fromTag(ct))
      inc k
  if tag.contains("CustomName"):
    self.name = tag.getString("CustomName")
  self.customName = tag.getBoolean("HasCustomName")

proc addAdditionalSaveData(self: Container, tag: CompoundTag) {.impl: "container_addAdditionalSaveData".} =
  let list = newListTag()
  let size = self.getContainerSize()
  var i = 0'i32
  while i < size:
    let it = self.getItem(i)
    if present(it):
      let ct = it.save()
      ct.putByte("Slot", uint8(i and 0xff))
      list.add(ct)
    inc i
  tag.put("Items", list)
  if self.name.len != 0:
    tag.putString("CustomName", self.name)
  tag.putBoolean("HasCustomName", self.customName)

proc StringToContainerType(T: typedesc[Container], name: string): ContainerType {.impl: "container_StringToContainerType".} =
  const names = [
    ("INVENTORY", ctInventory), ("CONTAINER", ctContainer), ("WORKBENCH", ctWorkbench),
    ("FURNACE", ctFurnace), ("ENCHANTMENT", ctEnchantment), ("BREWING_STAND", ctBrewingStand),
    ("ANVIL", ctAnvil), ("DISPENSER", ctDispenser), ("DROPPER", ctDropper), ("HOPPER", ctHopper),
    ("CAULDRON", ctCauldron), ("MINECART_CHEST", ctMinecartChest),
    ("MINECART_HOPPER", ctMinecartHopper), ("MINECART_COMMAND_BLOCK", ctMinecartCommandBlock),
    ("HORSE", ctHorse)]
  let upper = Util.toUpper(name)
  for (n, t) in names:
    if n == upper:
      return t
  ContainerType(-9)
