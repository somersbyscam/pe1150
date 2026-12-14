func glmMul*(a, b: Matrix): Matrix =
  for j in 0 ..< 4:
    for r in 0 ..< 4:
      let p0 = b.m[j * 4] * a.m[r]
      let p1 = b.m[j * 4 + 1] * a.m[4 + r]
      let p2 = b.m[j * 4 + 2] * a.m[8 + r]
      let p3 = b.m[j * 4 + 3] * a.m[12 + r]
      result.m[j * 4 + r] = (p3 + (p2 + p0)) + p1

template Projection*(T: typedesc[MatrixStack]): untyped = MatrixStack.camera.projectionMatrixStack
template World*(T: typedesc[MatrixStack]): untyped = MatrixStack.camera.worldMatrixStack
template View*(T: typedesc[MatrixStack]): untyped = MatrixStack.camera.viewMatrixStack

template moveAssign*[T](dest: var T, src: var T) =
  dest = move(src)

proc construct*[T](self: var MPMCQueue[T]) {.raises: [].} =
  mixin threadAtomicXchg8
  self.queue = @[]
  discard threadAtomicXchg8(addr self.lock, 0)

proc destruct*[T](self: var MPMCQueue[T]) {.raises: [].} =
  self.queue = @[]

proc push*[T](self: var MPMCQueue[T], v: sink T) {.raises: [].} =
  mixin threadSpinLock, threadSpinUnlock
  threadSpinLock(addr self.lock)
  self.queue.add v
  threadSpinUnlock(addr self.lock)

proc pop*[T](self: var MPMCQueue[T], dest: var T): bool {.raises: [].} =
  mixin moveAssign, threadSpinLock, threadSpinUnlock
  threadSpinLock(addr self.lock)
  if self.queue.len != 0:
    moveAssign(dest, self.queue[0])
    self.queue.delete(0)
    result = true
  threadSpinUnlock(addr self.lock)

proc size*[T](self: var MPMCQueue[T]): uint32 {.raises: [].} =
  mixin threadSpinLock, threadSpinUnlock
  threadSpinLock(addr self.lock)
  result = uint32(self.queue.len)
  threadSpinUnlock(addr self.lock)

proc spscAlignUp(p: uint, alignment: uint): uint {.inline, raises: [].} =
  p + ((0'u - p) and (alignment - 1))

proc spscMakeBlock*[T](capacity: uint32): ptr SPSCQueueBlock[T] {.raises: [].} =
  let size = sizeof(SPSCQueueBlock[T]) + alignof(SPSCQueueBlock[T]) - 1 + sizeof(T) * int(capacity) + alignof(T) - 1
  let raw = alloc(size)
  if raw == nil:
    return nil
  let header = spscAlignUp(cast[uint](raw), uint(alignof(SPSCQueueBlock[T])))
  let slots = spscAlignUp(header + uint(sizeof(SPSCQueueBlock[T])), uint(alignof(T)))
  result = cast[ptr SPSCQueueBlock[T]](header)
  result.front = 0
  result.localTail = 0
  result.tail = 0
  result.localFront = 0
  result.next = nil
  result.data = cast[ptr UncheckedArray[T]](slots)
  result.sizeMask = capacity - 1
  result.rawThis = raw

proc spscConstructAt[T](slot: ptr T, v: sink T) {.inline, raises: [].} =
  wasMoved(slot[])
  slot[] = v

proc construct*[T](self: var SPSCQueue[T]) {.raises: [].} =
  mixin threadFence
  self.largestBlockSize = 16
  let first = spscMakeBlock[T](16)

  first.next = first
  self.frontBlock = first
  self.tailBlock = first
  threadFence()

proc destruct*[T](self: var SPSCQueue[T]) {.raises: [].} =
  mixin threadFence
  threadFence()
  let frontBlock = self.frontBlock
  var blk = frontBlock
  while true:
    let nextBlock = blk.next
    var i = blk.front
    let blockTail = blk.tail
    while i != blockTail:
      `=destroy`(blk.data[i])
      i = (i + 1) and blk.sizeMask
    dealloc(blk.rawThis)
    blk = nextBlock
    if blk == frontBlock:
      break

proc innerEnqueue*[T](self: var SPSCQueue[T], v: sink T): bool {.raises: [].} =
  mixin threadAtomicLoad32, threadAtomicLoadPtr, threadAtomicStore32, threadAtomicStorePtr
  let tailBlock = cast[ptr SPSCQueueBlock[T]](threadAtomicLoadPtr(addr self.tailBlock))
  let blockFront = tailBlock.localFront
  let blockTail = threadAtomicLoad32(addr tailBlock.tail)
  let nextBlockTail = (blockTail + 1) and tailBlock.sizeMask
  var room = nextBlockTail != blockFront
  if not room:
    let front = threadAtomicLoad32(addr tailBlock.front)
    tailBlock.localFront = front
    room = blockFront != front
  if room:
    spscConstructAt(addr tailBlock.data[blockTail], v)
    threadAtomicStore32(addr tailBlock.tail, nextBlockTail)
    return true
  if threadAtomicLoadPtr(addr tailBlock.next) != threadAtomicLoadPtr(addr self.frontBlock):

    let tailBlockNext = cast[ptr SPSCQueueBlock[T]](threadAtomicLoadPtr(addr tailBlock.next))
    let nextBlockFront = threadAtomicLoad32(addr tailBlockNext.front)
    tailBlockNext.localFront = nextBlockFront
    let tailNext = threadAtomicLoad32(addr tailBlockNext.tail)
    tailBlockNext.localFront = nextBlockFront
    spscConstructAt(addr tailBlockNext.data[tailNext], v)
    threadAtomicStore32(addr tailBlockNext.tail, (tailNext + 1) and tailBlockNext.sizeMask)
    threadAtomicStorePtr(addr self.tailBlock, tailBlockNext)
    return true

  var newBlockSize = self.largestBlockSize
  if newBlockSize < 0x200:
    newBlockSize = newBlockSize shl 1
  let newBlock = spscMakeBlock[T](newBlockSize)
  if newBlock == nil:
    return false
  self.largestBlockSize = newBlockSize
  spscConstructAt(addr newBlock.data[0], v)
  newBlock.localTail = 1
  threadAtomicStore32(addr newBlock.tail, 1)
  threadAtomicStorePtr(addr newBlock.next, threadAtomicLoadPtr(addr tailBlock.next))
  threadAtomicStorePtr(addr tailBlock.next, newBlock)
  threadAtomicStorePtr(addr self.tailBlock, newBlock)
  true

proc tryDequeue*[T](self: var SPSCQueue[T], dest: var T): bool {.raises: [].} =
  mixin threadAtomicLoad32, threadAtomicLoadPtr, threadAtomicStore32, threadAtomicStorePtr
  var frontBlock = cast[ptr SPSCQueueBlock[T]](threadAtomicLoadPtr(addr self.frontBlock))
  let blockTail = frontBlock.localTail
  var blockFront = threadAtomicLoad32(addr frontBlock.front)
  var found = blockFront != blockTail
  if not found:
    let tail = threadAtomicLoad32(addr frontBlock.tail)
    frontBlock.localTail = tail
    found = blockTail != tail
  if not found:
    if frontBlock == cast[ptr SPSCQueueBlock[T]](threadAtomicLoadPtr(addr self.tailBlock)):
      return false
    frontBlock = cast[ptr SPSCQueueBlock[T]](threadAtomicLoadPtr(addr self.frontBlock))
    let tail = threadAtomicLoad32(addr frontBlock.tail)
    frontBlock.localTail = tail
    blockFront = threadAtomicLoad32(addr frontBlock.front)
    if blockFront == tail:

      let nextBlock = cast[ptr SPSCQueueBlock[T]](threadAtomicLoadPtr(addr frontBlock.next))
      blockFront = threadAtomicLoad32(addr nextBlock.front)
      nextBlock.localTail = threadAtomicLoad32(addr nextBlock.tail)
      threadAtomicStorePtr(addr self.frontBlock, nextBlock)
      frontBlock = nextBlock
  let element = addr frontBlock.data[blockFront]
  dest = move(element[])
  `=destroy`(element[])
  threadAtomicStore32(addr frontBlock.front, (blockFront + 1) and frontBlock.sizeMask)
  true

proc sizeApprox*[T](self: SPSCQueue[T]): uint32 {.raises: [].} =
  let frontBlock = self.frontBlock
  var blk = frontBlock
  while true:
    let front = blk.front
    let tail = blk.tail
    result += (tail - front) and blk.sizeMask
    blk = blk.next
    if blk == frontBlock:
      break

func initStringHash*(s: string): StringHash =
  var h = 0x811c9dc5'u32
  for c in s:
    h = (h xor cast[uint32](int32(cast[int8](c)))) * 0x1000193'u32
  StringHash(hash: h)

func `==`*(a, b: StringHash): bool = a.hash == b.hash
func stdHash*(h: StringHash): uint32 = h.hash

func fmtArg*(v: int32): FormatArg = FormatArg(kind: faInt, i: int64(v))
func fmtArg*(v: uint32): FormatArg = FormatArg(kind: faInt, i: int64(v))
func fmtArg*(v: int64): FormatArg = FormatArg(kind: faInt, i: v)
func fmtArg*(v: uint64): FormatArg = FormatArg(kind: faInt, i: cast[int64](v))
func fmtArg*(v: bool): FormatArg = FormatArg(kind: faInt, i: int64(v))
func fmtArg*(v: float32): FormatArg = FormatArg(kind: faFloat, f: float64(v))
func fmtArg*(v: float64): FormatArg = FormatArg(kind: faFloat, f: v)
func fmtArg*(v: string): FormatArg = FormatArg(kind: faString, s: v)

proc setVillagerParameter*(self: var VariantParameterList, name: string, villager: Entity) {.raises: [].} =
  if not VariantParameterList.villagerClassIdSet:
    VariantParameterList.villagerClassId = cast[int64](ClassID.getNextID())
    VariantParameterList.villagerClassIdSet = true
  self.parameters[name] = VariantParameter(classId: VariantParameterList.villagerClassId,
    value: RootRef(villager))

proc setMobParameter*(self: var VariantParameterList, name: string, mob: Entity) {.raises: [].} =
  if not VariantParameterList.mobClassIdSet:
    VariantParameterList.mobClassId = cast[int64](ClassID.getNextID())
    VariantParameterList.mobClassIdSet = true
  self.parameters[name] = VariantParameter(classId: VariantParameterList.mobClassId,
    value: RootRef(mob))

proc setParameter*(self: var VariantParameterList, name: string, entity: Entity) {.raises: [].} =
  if not VariantParameterList.entityClassIdSet:
    VariantParameterList.entityClassId = cast[int64](ClassID.getNextID())
    VariantParameterList.entityClassIdSet = true
  self.parameters[name] = VariantParameter(classId: VariantParameterList.entityClassId,
    value: RootRef(entity))

proc setPlayerParameter*(self: var VariantParameterList, name: string, player: Entity) {.raises: [].} =
  if not VariantParameterList.playerClassIdSet:
    VariantParameterList.playerClassId = cast[int64](ClassID.getNextID())
    VariantParameterList.playerClassIdSet = true
  self.parameters[name] = VariantParameter(classId: VariantParameterList.playerClassId,
    value: RootRef(player))

proc mobClassIdValue*(): int64 {.raises: [].} =
  if not VariantParameterList.mobClassIdSet:
    VariantParameterList.mobClassId = cast[int64](ClassID.getNextID())
    VariantParameterList.mobClassIdSet = true
  VariantParameterList.mobClassId

func getEntityParameter*(self: VariantParameterList, name: string): Entity {.raises: [].} =
  let p = self.parameters.getOrDefault(name)
  if p.value == nil: nil else: Entity(p.value)

const entityTypeMap* = [
  (0x400067'i32, "evocation_fang", "evocationfang"),
  (0x400065'i32, "lingering_potion", "lingeringpotion"),
  (0x400066'i32, "llama_spit", "llama.spit"),
  (0x40005e'i32, "small_fireball", "fireball.small"),
  (0x5d'i32, "lightning_bolt", "lightningbolt"),
  (0x5b'i32, "wither_skull_dangerous", "wither.skull.dangerous"),
  (0x40004c'i32, "shulker_bullet", "shulkerbullet"),
  (0x400059'i32, "wither_skull", "wither.skull"),
  (0x47'i32, "ender_crystal", "endercrystal"),
  (0x400057'i32, "ender_pearl", "thrownenderpearl"),
  (0x45'i32, "xp_orb", "xporb"),
  (0x400044'i32, "xp_bottle", "potion.experience"),
  (0x400055'i32, "fireball", "fireball.large"),
  (0x43'i32, "moving_block", "movingblock"),
  (0x400053'i32, "painting", ""),
  (0x41'i32, "tnt", "primedtnt"),
  (0x4d'i32, "fishing_hook", "fishinghook"),
  (0x80064'i32, "command_block_minecart", "commandblockminecart"),
  (0x80062'i32, "chest_minecart", "minecartchest"),
  (0x80061'i32, "tnt_minecart", "minecarttnt"),
  (0x80060'i32, "hopper_minecart", "minecarthopper"),
  (0x400058'i32, "leash_knot", "leashknot"),
  (0x46'i32, "eye_of_ender_signal", "eyeofender"),
  (0x13f'i32, "player", ""),
  (0xb39'i32, "vindicator", ""),
  (0xb36'i32, "shulker", ""),
  (0xb35'i32, "ender_dragon", "dragon"),
  (0x5f'i32, "area_effect_cloud", "areaeffectcloud"),
  (0x10b34'i32, "wither", "wither.boss"),
  (0xb32'i32, "elder_guardian", "guardian.elder"),
  (0x110b30'i32, "wither_skeleton", "skeleton.wither"),
  (0xb31'i32, "guardian", ""),
  (0x110b2e'i32, "stray", "skeleton.stray"),
  (0x30b2c'i32, "zombie_villager", "zombievillager"),
  (0xb2b'i32, "blaze", ""),
  (0xb29'i32, "ghast", ""),
  (0x400052'i32, "egg", "thrownegg"),
  (0x40'i32, "item", ""),
  (0x40b28'i32, "cave_spider", "cavespider"),
  (0xb26'i32, "enderman", ""),
  (0x40b23'i32, "spider", ""),
  (0xb25'i32, "slime", ""),
  (0x110b22'i32, "skeleton", ""),
  (0xb21'i32, "creeper", ""),
  (0x5a'i32, "boat", ""),
  (0x30b20'i32, "zombie", ""),
  (0x215b1b'i32, "zombie_horse", "zombiehorse"),
  (0xb2d'i32, "witch", ""),
  (0x215b1a'i32, "skeleton_horse", "skeletonhorse"),
  (0xb69'i32, "vex", "vex"),
  (0x205319'i32, "mule", ""),
  (0xb68'i32, "evocation_illager", "evocationillager"),
  (0x205318'i32, "donkey", ""),
  (0x131c'i32, "polar_bear", "polarbear"),
  (0x40b37'i32, "endermite", ""),
  (0x10b24'i32, "zombie_pigman", "pig_zombie"),
  (0x131d'i32, "llama", ""),
  (0x30b2f'i32, "husk", ""),
  (0x5316'i32, "ocelot", ""),
  (0x315'i32, "snow_golem", "snowgolem"),
  (0x314'i32, "iron_golem", "irongolem"),
  (0x8113'i32, "bat", ""),
  (0x400056'i32, "splash_potion", "thrownpotion"),
  (0x1312'i32, "rabbit", ""),
  (0x2311'i32, "squid", ""),
  (0x42'i32, "falling_block", "fallingblock"),
  (0x1310'i32, "mooshroom", "mushroomcow"),
  (0xb2a'i32, "magma_cube", "magmacube"),
  (0x30f'i32, "villager", ""),
  (0x205317'i32, "horse", ""),
  (0x530e'i32, "wolf", ""),
  (0x400051'i32, "snowball", ""),
  (0x40b27'i32, "silverfish", ""),
  (0x130d'i32, "sheep", ""),
  (0x400050'i32, "arrow", "arrow.skeleton"),
  (0x130c'i32, "pig", ""),
  (0x40004f'i32, "dragon_fireball", "fireball.dragon"),
  (0x80054'i32, "minecart", ""),
  (0x130b'i32, "cow", ""),
  (0x130a'i32, "chicken", ""),
]

const
  abilityInvulnerable* = "invulnerable"
  abilityFlying* = "flying"
  abilityInstabuild* = "instabuild"
  abilityLightning* = "lightning"
  abilityFlySpeed* = "flySpeed"
  abilityWalkSpeed* = "walkSpeed"
  abilityNoclip* = "noclip"
  abilityMayfly* = "mayfly"
  abilityWorldbuilder* = "worldbuilder"
  abilityMute* = "mute"
  gameRuleKeepInventory* = "keepinventory"
  gameRuleGlobalMute* = "globalmute"
  gameRuleDrowningDamage* = "drowningdamage"
  gameRuleFireDamage* = "firedamage"
  gameRuleFallDamage* = "falldamage"
  gameRulePvp* = "pvp"

proc replaceCurrentItem*(player: Player, item: var ItemInstance) {.raises: [].} =
  player.inventory.setSelectedItem(item)
  if not player.isLocalPlayer():
    let slot = player.inventory.getSelectedSlot()
    let packet = ReplaceItemInSlotPacket(unk4: 2, unk8: 1, item: initItemInstance(item), slot: slot.slot)
    player.getRegion().getLevel().getPacketSender().send(player.clientId, packet)

proc addItem*(player: Player, item: var ItemInstance) {.raises: [].} =
  if player.isLocalPlayer():
    if not player.inventory.add(item, true):
      player.drop(item, false)
  else:
    player.sendInventory()
    let packet = AddItemPacket(unk4: 2, unk8: 1, item: initItemInstance(item))
    player.getRegion().getLevel().getPacketSender().send(player.clientId, packet)

method getContainerId*(self: BaseContainerMenuManager): ContainerID = self.menu.getContainerId()
method setContainerId*(self: BaseContainerMenuManager, id: ContainerID) = self.menu.setContainerId(id)
method getContainerType*(self: BaseContainerMenuManager): ContainerType = self.menu.getContainerType()
method setContainerType*(self: BaseContainerMenuManager, containerType: ContainerType) = self.menu.setContainerType(containerType)
method getItems*(self: BaseContainerMenuManager): seq[ItemInstance] = self.menu.getItems()
method setSlot*(self: BaseContainerMenuManager, slot: int32, item: ItemInstance) = self.menu.setSlot(slot, item)
method getSlot*(self: BaseContainerMenuManager, slot: int32): var ItemInstance = self.menu.getSlot(slot)
method setData*(self: BaseContainerMenuManager, id: int32, value: int32) = self.menu.setData(id, value)
method broadcastChanges*(self: BaseContainerMenuManager) = self.menu.broadcastChanges()

func hash*(item: Item): int =
  int(cast[uint](cast[pointer](item)) shr 4)

proc copyItemGroups*(groups: openArray[ItemGroup]): seq[ItemGroup] =
  result = newSeqOfCap[ItemGroup](groups.len)
  for group in groups:
    result.add(ItemGroup(item: initItemInstance(group.item), count: group.count))

proc copyItems*(items: openArray[ItemInstance]): seq[ItemInstance] =
  result = newSeqOfCap[ItemInstance](items.len)
  for item in items:
    result.add(initItemInstance(item))

func stdHash*(k: ItemPackIdAux): uint32 =
  cast[uint32](k.aux) xor cast[uint32](k.id)

func stdHash*(r: PortalRecord): uint32 =
  uint32(r.pos.y) * 0xef88b'u32 + uint32(r.pos.x) * 0x88f9fa'u32 + uint32(r.pos.z)

func stdHash*(id: EntityUniqueID): uint32 =
  let hi = cast[uint32](int32(id.id shr 32)) + 0x9e3779b9'u32
  ((hi shr 2) + 0x9e3779b9'u32 + (hi shl 6) + uint32(cast[uint64](id.id) and 0xffffffff'u64)) xor hi

func `<`*(a, b: EntityUniqueID): bool = a.id < b.id

method getMinecraft*(self: IMinecraftApp): Minecraft {.base, raises: [].} =
  stubHit("IMinecraftApp slot 2")
method getAutomationClient*(self: IMinecraftApp): AutomationAutomationClient {.base, raises: [].} =
  stubHit("IMinecraftApp slot 3")
method isEduMode*(self: IMinecraftApp): bool {.base, raises: [].} =
  stubHit("IMinecraftApp slot 4")
method isDedicatedServer*(self: IMinecraftApp): bool {.base, raises: [].} =
  stubHit("IMinecraftApp slot 5")
method getDefaultNetworkMaxPlayers*(self: IMinecraftApp): int32 {.base, raises: [].} =
  stubHit("IMinecraftApp slot 6")
method onNetworkMaxPlayersChanged*(self: IMinecraftApp, count: uint32) {.base, raises: [].} =
  stubHit("IMinecraftApp slot 7")

method getMinecraft*(self: MinecraftGameApp): Minecraft {.raises: [].} =
  self.game.getMinecraft()
method getAutomationClient*(self: MinecraftGameApp): AutomationAutomationClient {.raises: [].} =
  self.game.getAutomationClient()
method isEduMode*(self: MinecraftGameApp): bool {.raises: [].} =
  self.game.isEduMode()
method isDedicatedServer*(self: MinecraftGameApp): bool {.raises: [].} =
  self.game.isDedicatedServer()
method getDefaultNetworkMaxPlayers*(self: MinecraftGameApp): int32 {.raises: [].} =
  self.game.getDefaultNetworkMaxPlayers()
method onNetworkMaxPlayersChanged*(self: MinecraftGameApp, count: uint32) {.raises: [].} =
  self.game.onNetworkMaxPlayersChanged(count)

func stdHash*(id: EntityRuntimeID): uint32 =
  let hi = uint32(id.id shr 32) + 0x9e3779b9'u32
  ((hi shr 2) + 0x9e3779b9'u32 + (hi shl 6) + uint32(id.id and 0xffffffff'u64)) xor hi

func stdHash*(u: MceUUID): uint32 =
  let aLo = uint32(u.hi and 0xffffffff'u64)
  let aHi = uint32(u.hi shr 32)
  let bLo = uint32(u.lo and 0xffffffff'u64)
  let bHi = uint32(u.lo shr 32)
  let carry = uint32((uint64(bLo) * 0x1f1f1f1f'u64) shr 32)
  (aLo * 0x1f1f1f1f'u32) xor bLo xor (bHi * 0x1f1f1f1f'u32 + carry) xor aHi

var
  nbLevelRandomDeviceHook*: proc (): uint32 {.nimcall, raises: [].}

func `<`*(a, b: EntityType): bool = int32(a) < int32(b)

proc fill*(self: GuiComponent, a0: int32, a1: int32, a2: int32, a3: int32, a4: Color) =
  ScreenRenderer.singleton()[].fill(a0, a1, a2, a3, a4)
proc fill*(self: GuiComponent, a0: float32, a1: float32, a2: float32, a3: float32, a4: Color) =
  ScreenRenderer.singleton()[].fill(a0, a1, a2, a3, a4)
proc fillGradient*(self: GuiComponent, a0: int32, a1: int32, a2: int32, a3: int32, a4: Color, a5: Color) =
  ScreenRenderer.singleton()[].fillGradient(a0, a1, a2, a3, a4, a5)
proc fillHorizontalGradient*(self: GuiComponent, a0: int32, a1: int32, a2: int32, a3: int32, a4: Color, a5: Color) =
  ScreenRenderer.singleton()[].fillHorizontalGradient(a0, a1, a2, a3, a4, a5)
proc drawRect*(self: GuiComponent, a0: int32, a1: int32, a2: int32, a3: int32, a4: Color, a5: int32) =
  ScreenRenderer.singleton()[].drawRect(a0, a1, a2, a3, a4, a5)
proc drawRect*(self: GuiComponent, a0: int32, a1: int32, a2: int32, a3: int32, a4: Color, a5: Color, a6: Color, a7: Color, a8: int32) =
  ScreenRenderer.singleton()[].drawRect(a0, a1, a2, a3, a4, a5, a6, a7, a8)
proc drawString*(self: GuiComponent, a0: Font, a1: string, a2: int32, a3: int32, a4: Color) =
  ScreenRenderer.singleton()[].drawString(a0, a1, a2, a3, a4)
proc drawCenteredString*(self: GuiComponent, a0: Font, a1: string, a2: int32, a3: int32, a4: Color) =
  ScreenRenderer.singleton()[].drawCenteredString(a0, a1, a2, a3, a4)
proc blit*(self: GuiComponent, a0: MceTexturePtr, a1: IntRectangle) =
  ScreenRenderer.singleton()[].blit(a0, a1)
proc blit*(self: GuiComponent, a0: MceTexturePtr, a1: int32, a2: int32, a3: int32, a4: int32, a5: int32, a6: int32, a7: int32, a8: int32, a9: ptr MceMaterialPtr) =
  ScreenRenderer.singleton()[].blit(a0, a1, a2, a3, a4, a5, a6, a7, a8, a9)
proc blit*(self: GuiComponent, a0: MceTexturePtr, a1: float32, a2: float32, a3: int32, a4: int32, a5: float32, a6: float32, a7: int32, a8: int32, a9: ptr MceMaterialPtr) =
  ScreenRenderer.singleton()[].blit(a0, a1, a2, a3, a4, a5, a6, a7, a8, a9)
proc blit*(self: GuiComponent, a0: MceTexturePtr, a1: seq[BlitParams]) =
  ScreenRenderer.singleton()[].blit(a0, a1)

proc carriedTexturePtr*(self: BlockGraphics, face: int8, variant: int32, index: int32): ptr TextureUVCoordinateSet =
  let n = self.carriedTextureItems[face].uvs.len
  if n != 0:
    var v = 0
    if variant > -1:
      v = int(variant)
    if n <= int(variant):
      v = 0

    return addr self.carriedTextureItems[face].uvs[v][index]
  var tv = 0
  if variant >= 0 and int(variant) < self.textureItems[face].uvs.len:
    tv = int(variant)
  let list = addr self.textureItems[face].uvs[tv]
  var i = int(index)
  if index < 0 or i >= list[].len:
    i = 0
  addr list[][i]

func stdHash*(k: (uint16, int32, int32, int32, int32, int)): uint32 =
  stdHashCombine(result, uint32(k[0]))
  stdHashCombine(result, cast[uint32](k[1]))
  stdHashCombine(result, cast[uint32](k[2]))
  stdHashCombine(result, cast[uint32](k[3]))
  stdHashCombine(result, cast[uint32](k[4]))
  stdHashCombine(result, uint32(cast[uint](k[5]) and 0xffffffff'u))

proc LoadObjModel*(model: var ObjModel, location: ResourceLocation): bool {.importc: "nb_objmodel_load", nimcall.}

func `<`*(a, b: FontTextKey): bool =
  if a.text < b.text: return true
  if b.text < a.text: return false
  if a.color.r < b.color.r: return true
  if b.color.r < a.color.r: return false
  if a.color.g < b.color.g: return true
  if b.color.g < a.color.g: return false
  if a.color.b < b.color.b: return true
  if b.color.b < a.color.b: return false
  a.color.a < b.color.a

proc ldbCrcTables(): array[4, array[256, uint32]] {.compileTime.} =
  var t: array[4, array[256, uint32]]
  for i in 0 ..< 256:
    var c = uint32(i)
    for _ in 0 ..< 8:
      c = if (c and 1) != 0: (c shr 1) xor 0x82f63b78'u32 else: c shr 1
    t[0][i] = c
  for i in 0 ..< 256:
    for k in 1 ..< 4:
      t[k][i] = (t[k - 1][i] shr 8) xor t[0][int(t[k - 1][i] and 0xff)]
  t

const ldbCrcTable* = ldbCrcTables()

proc memRef*(m: ptr LeveldbMemTable) {.raises: [].} =
  inc m.refs

proc memUnref*(m: ptr LeveldbMemTable) {.raises: [].} =
  dec m.refs
  if m.refs <= 0:
    destruct(m[])
    reset(m[])
    dealloc(m)

const leveldbSkipListMaxHeight* = 12

proc randomNext*(seed: var uint32): uint32 {.raises: [].} =
  const m = 2147483647'u64
  const a = 16807'u64
  let product = uint64(seed) * a
  seed = uint32((product shr 31) + (product and m))
  if seed > uint32(m):
    seed -= uint32(m)
  seed

proc newNode*[T, U](self: var LeveldbSkipList[T, U], key: T, height: int32): ptr LeveldbSkipListNode[T, U] {.raises: [].} =
  discard self.arena[].allocateAligned(uint32(4 + 4 * height))
  let mem = alloc0(sizeof(T) + sizeof(pointer) * int(height))
  self.hostNodes.add mem
  result = cast[ptr LeveldbSkipListNode[T, U]](mem)
  result.key = key

proc init*[T, U](self: var LeveldbSkipList[T, U], cmp: U, arena: ptr LeveldbArena) {.raises: [].} =
  self.compare = cmp
  self.arena = arena
  self.head = newNode[T, U](self, default(T), leveldbSkipListMaxHeight)
  self.maxHeight = 1
  self.rnd = 0xdeadbeef'u32 and 0x7fffffff'u32
  for i in 0 ..< leveldbSkipListMaxHeight:
    self.head.next[i] = nil

proc release*[T, U](self: var LeveldbSkipList[T, U]) {.raises: [].} =
  for mem in self.hostNodes:
    dealloc(mem)
  self.hostNodes.setLen(0)
  self.head = nil

proc keyIsAfterNode*[T, U](self: LeveldbSkipList[T, U], key: T, n: ptr LeveldbSkipListNode[T, U]): bool {.raises: [].} =
  mixin call
  n != nil and self.compare.call(n.key, key) < 0

proc findGreaterOrEqual*[T, U](self: LeveldbSkipList[T, U], key: T, prev: ptr UncheckedArray[ptr LeveldbSkipListNode[T, U]]): ptr LeveldbSkipListNode[T, U] {.raises: [].} =
  var x = self.head
  var level = self.maxHeight - 1
  while true:
    let next = x.next[level]
    if keyIsAfterNode[T, U](self, key, next):

      x = next
    else:
      if prev != nil:
        prev[level] = x
      if level == 0:
        return next

      dec level

proc findLessThan*[T, U](self: LeveldbSkipList[T, U], key: T): ptr LeveldbSkipListNode[T, U] {.raises: [].} =
  mixin call
  var x = self.head
  var level = self.maxHeight - 1
  while true:
    let next = x.next[level]
    if next == nil or self.compare.call(next.key, key) >= 0:
      if level == 0:
        return x
      dec level
    else:
      x = next

proc findLast*[T, U](self: LeveldbSkipList[T, U]): ptr LeveldbSkipListNode[T, U] {.raises: [].} =
  var x = self.head
  var level = self.maxHeight - 1
  while true:
    let next = x.next[level]
    if next == nil:
      if level == 0:
        return x
      dec level
    else:
      x = next

proc randomHeight*[T, U](self: var LeveldbSkipList[T, U]): int32 {.raises: [].} =
  const kBranching = 4'u32
  var height = 1'i32
  while height < leveldbSkipListMaxHeight and (randomNext(self.rnd) mod kBranching) == 0:
    inc height
  height

proc insert*[T, U](self: var LeveldbSkipList[T, U], key: T) {.raises: [].} =
  var prev: array[leveldbSkipListMaxHeight, ptr LeveldbSkipListNode[T, U]]
  discard self.findGreaterOrEqual(key, cast[ptr UncheckedArray[ptr LeveldbSkipListNode[T, U]]](addr prev[0]))
  let height = self.randomHeight()
  if height > self.maxHeight:
    for i in self.maxHeight ..< height:
      prev[i] = self.head
    self.maxHeight = height
  let x = newNode[T, U](self, key, height)
  for i in 0 ..< height:
    x.next[i] = prev[i].next[i]
    prev[i].next[i] = x

proc initVersion*(v: var LeveldbVersion, vset: ptr LeveldbVersionSet) {.raises: [].} =
  v.vset = vset
  v.next = addr v
  v.prev = addr v
  v.refs = 0
  v.fileToCompact = nil
  v.fileToCompactLevel = -1
  v.compactionScore = -1.0
  v.compactionLevel = -1

proc newVersion*(vset: ptr LeveldbVersionSet): ptr LeveldbVersion {.raises: [].} =
  result = cast[ptr LeveldbVersion](alloc0(sizeof(LeveldbVersion)))
  initVersion(result[], vset)

proc newLevelFileNumIterator*(icmp: LeveldbInternalKeyComparator, flist: ptr seq[ptr LeveldbFileMetaData]): LeveldbVersionLevelFileNumIterator {.raises: [].} =
  result = LeveldbVersionLevelFileNumIterator()
  construct(LeveldbIterator(result))
  result.icmp = LeveldbInternalKeyComparator(userComparator: icmp.userComparator)
  result.flist = flist
  result.index = uint32(flist[].len)

proc totalFileSize*(files: seq[ptr LeveldbFileMetaData]): int64 {.raises: [].} =
  var sum = 0'u64
  for f in files:
    sum += f.fileSize
  cast[int64](sum)

proc newFileNumber*(self: var LeveldbVersionSet): uint64 {.raises: [].} =
  result = self.nextFileNumber
  self.nextFileNumber += 1

proc reuseFileNumber*(self: var LeveldbVersionSet, fileNumber: uint64) {.raises: [].} =
  if self.nextFileNumber == fileNumber + 1:
    self.nextFileNumber = fileNumber

proc needsCompaction*(self: LeveldbVersionSet): bool {.raises: [].} =
  let v = self.current
  not (1.0 > v.compactionScore) or v.fileToCompact != nil

proc repGrow*(self: var LeveldbWriteBatch, len: uint32) {.raises: [].} =
  let old = self.repCapacity
  if len > old:
    var cap = len
    if cap < 2'u32 * old:
      cap = 2'u32 * old
    let adj = cap + 1 + 12 + 16
    if adj > 4096:
      cap += 4096 - adj mod 4096
    self.repCapacity = cap

proc contents*(T: typedesc[LeveldbWriteBatchInternal], b: ptr LeveldbWriteBatch): LeveldbSlice {.raises: [].} =
  if b.rep[].len == 0:
    return LeveldbSlice()
  LeveldbSlice(data: cast[LeveldbBuf](addr b.rep[][0]), size: uint32(b.rep[].len))

proc byteSize*(T: typedesc[LeveldbWriteBatchInternal], b: ptr LeveldbWriteBatch): uint32 {.raises: [].} =
  uint32(b.rep[].len)

const
  ldbStatusOk* = LeveldbStatusCode(0)
  ldbStatusNotFound* = LeveldbStatusCode(1)
  ldbStatusCorruption* = LeveldbStatusCode(2)
  ldbStatusNotSupported* = LeveldbStatusCode(3)
  ldbStatusInvalidArgument* = LeveldbStatusCode(4)
  ldbStatusIOError* = LeveldbStatusCode(5)
  ldbTypeDeletion* = LeveldbValueType(0)
  ldbTypeValue* = LeveldbValueType(1)
  ldbLogFile* = LeveldbFileType(0)
  ldbDBLockFile* = LeveldbFileType(1)
  ldbTableFile* = LeveldbFileType(2)
  ldbDescriptorFile* = LeveldbFileType(3)
  ldbCurrentFile* = LeveldbFileType(4)
  ldbTempFile* = LeveldbFileType(5)
  ldbInfoLogFile* = LeveldbFileType(6)
  ldbMaxSequenceNumber* = (1'u64 shl 56) - 1
  ldbNumLevels* = 7'i32
  ldbBlockTrailerSize* = 5'u32
  ldbTableMagicNumber* = 0xdb4775248b80fb57'u64

func `==`*(a, b: LeveldbStatusCode): bool {.borrow.}
func `==`*(a, b: LeveldbValueType): bool {.borrow.}
func `==`*(a, b: LeveldbFileType): bool {.borrow.}
func `<=`*(a, b: LeveldbValueType): bool {.borrow.}

func ldbSlice*(data: LeveldbBuf, size: uint32): LeveldbSlice =
  LeveldbSlice(data: data, size: size)

func ldbSlice*(s: string): LeveldbSlice =
  if s.len == 0:
    return LeveldbSlice()
  LeveldbSlice(data: cast[LeveldbBuf](unsafeAddr s[0]), size: uint32(s.len))

proc ldbToString*(s: LeveldbSlice): string =
  result = newString(int(s.size))
  if s.size != 0:
    copyMem(addr result[0], s.data, int(s.size))

func ldbMemcmp*(a, b: pointer, n: uint32): int32 =
  if n == 0:
    return 0
  let pa = cast[ptr UncheckedArray[byte]](a)
  let pb = cast[ptr UncheckedArray[byte]](b)
  for i in 0 ..< int(n):
    if pa[i] != pb[i]:
      return if pa[i] < pb[i]: -1 else: 1
  0

func ldbCompare*(a, b: LeveldbSlice): int32 =
  let minLen = if a.size < b.size: a.size else: b.size
  result = ldbMemcmp(a.data, b.data, minLen)
  if result == 0:
    if a.size < b.size:
      result = -1
    elif a.size > b.size:
      result = 1

func ldbEquals*(a, b: LeveldbSlice): bool =
  a.size == b.size and ldbMemcmp(a.data, b.data, a.size) == 0

func ldbStartsWith*(s, x: LeveldbSlice): bool =
  s.size >= x.size and ldbMemcmp(s.data, x.data, x.size) == 0

func ldbRemovePrefix*(s: var LeveldbSlice, n: uint32) =
  s.data = cast[LeveldbBuf](cast[uint](s.data) + uint(n))
  s.size -= n

func ldbDecodeFixed32*(p: LeveldbBuf): uint32 =
  var v: uint32
  copyMem(addr v, p, 4)
  v

func ldbDecodeFixed64*(p: LeveldbBuf): uint64 =
  var v: uint64
  copyMem(addr v, p, 8)
  v

func ldbAt*(p: LeveldbBuf, i: uint32): LeveldbBuf =
  cast[LeveldbBuf](cast[uint](p) + uint(i))

func ldbReadOptions*(): LeveldbReadOptions =
  LeveldbReadOptions(verifyChecksums: false, fillCache: true)

func ldbLess*(a, b: LeveldbBuf): bool =
  cast[uint](a) < cast[uint](b)

func ldbDiff*(a, b: LeveldbBuf): int =
  int(cast[uint](a)) - int(cast[uint](b))

proc ldbAppend*(dst: ptr string, src: pointer, n: uint32) =
  if n == 0:
    return
  let old = dst[].len
  let base = if old > 0: cast[uint](addr dst[][0]) else: 0'u
  let s = cast[uint](src)
  if base != 0 and s >= base and s < base + uint(old):
    var tmp = newString(int(n))
    copyMem(addr tmp[0], src, int(n))
    dst[].setLen(old + int(n))
    copyMem(addr dst[][old], addr tmp[0], int(n))
  else:
    dst[].setLen(old + int(n))
    copyMem(addr dst[][old], src, int(n))
func ldbPackSequenceAndType*(seq: uint64, t: LeveldbValueType): uint64 =
  (seq shl 8) or uint64(cast[int32](t))

func ldbExtractUserKey*(internalKey: LeveldbSlice): LeveldbSlice =
  LeveldbSlice(data: internalKey.data, size: internalKey.size - 8)

func ldbExtractValueType*(internalKey: LeveldbSlice): LeveldbValueType =
  let num = ldbDecodeFixed64(ldbAt(internalKey.data, internalKey.size - 8))
  LeveldbValueType(int32(num and 0xff))

func ldbParseInternalKey*(internalKey: LeveldbSlice, res: var LeveldbParsedInternalKey): bool =
  let n = internalKey.size
  if n < 8:
    return false
  let num = ldbDecodeFixed64(ldbAt(internalKey.data, n - 8))
  let c = uint8(num and 0xff)
  res.sequence = num shr 8
  res.kind = LeveldbValueType(int32(c))
  res.userKey = LeveldbSlice(data: internalKey.data, size: n - 8)
  c <= 1'u8

func ldbMemtableKey*(k: LeveldbLookupKey): LeveldbSlice =
  LeveldbSlice(data: k.start, size: uint32(ldbDiff(k.endPtr, k.start)))

func ldbInternalKey*(k: LeveldbLookupKey): LeveldbSlice =
  LeveldbSlice(data: k.kstart, size: uint32(ldbDiff(k.endPtr, k.kstart)))

func ldbUserKey*(k: LeveldbLookupKey): LeveldbSlice =
  LeveldbSlice(data: k.kstart, size: uint32(ldbDiff(k.endPtr, k.kstart)) - 8)

proc ldbDestroyLookupKey*(k: var LeveldbLookupKey) =
  if k.start != cast[LeveldbBuf](addr k.space[0]):
    dealloc(k.start)
  k.start = nil

proc ldbMakeStatus*(code: LeveldbStatusCode, msg: string, msg2: string = ""): LevelDbStatus =
  result.construct(code, ldbSlice(msg), ldbSlice(msg2))
func ldbArenaAllocate*(a: var LeveldbArena, bytes: uint32): LeveldbBuf =
  if bytes <= a.allocBytesRemaining:
    result = a.allocPtr
    a.allocPtr = ldbAt(a.allocPtr, bytes)
    a.allocBytesRemaining -= bytes
  else:
    result = a.allocateFallback(bytes)

proc ldbWrapUpdate*(w: ptr LeveldbIteratorWrapper) =
  w.valid = w.iter.valid()
  if w.valid:
    w.keyVal = w.iter.key()

proc ldbWrapSet*(w: ptr LeveldbIteratorWrapper, it: LeveldbIterator) =
  if w.iter != nil:
    w.iter.destruct()
  w.iter = it
  if it == nil:
    w.valid = false
  else:
    ldbWrapUpdate(w)
func ldbFileMetaData*(): LeveldbFileMetaData =
  LeveldbFileMetaData(refs: 0, allowedSeeks: 1 shl 30, fileSize: 0)

proc rakNewArray*(size: uint64): pointer {.raises: [].} =
  let bytes = min(size, uint64(high(uint32)))
  when sizeof(int) == 4:
    if bytes > uint64(high(Natural)):
      raise newException(OutOfMemDefect, "array exceeds addressable size")
  allocShared0(Natural(bytes))

proc rakDeleteArray*(p: pointer) {.raises: [].} =
  if not p.isNil:
    deallocShared(p)

proc rakMallocEx*(size: uint32, file: cstring, line: uint32): pointer {.raises: [].} =
  (RakNet.rakMalloc_Ex)(size, file, line)

proc rakReallocEx*(p: pointer, size: uint32, file: cstring, line: uint32): pointer {.raises: [].} =
  (RakNet.rakRealloc_Ex)(p, size, file, line)

proc rakFreeEx*(p: pointer, file: cstring, line: uint32) {.raises: [].} =
  (RakNet.rakFree_Ex)(p, file, line)

proc listConstruct*[T](p: ptr T) {.raises: [].} =
  when T is RakNetRakString:
    construct(p[])
  elif T is RakSystemAddress:
    construct(p[])
  elif T is RakNetGuid:
    construct(p[])
  else:
    discard

proc listAssign*[T](dst: ptr T, src: ptr T) {.raises: [].} =
  when T is RakNetRakString:
    discard assign(dst[], src[])
  elif T is RakSystemAddress:
    assign(dst[], src[])
  else:
    dst[] = src[]

proc listGrow*[T](self: var DataStructuresList[T]) {.raises: [].} =
  let count = self.listSize
  let newSize = if count != 0: count * 2 else: 16'u32
  self.allocationSize = newSize
  var fresh: ptr UncheckedArray[T] = nil
  if newSize != 0:
    fresh = cast[ptr UncheckedArray[T]](rakNewArray(uint64(newSize) * uint64(sizeof(T))))
    for i in 0 ..< int(newSize):
      listConstruct(addr fresh[i])
  let old = self.listArray
  if not old.isNil:
    for i in 0 ..< int(count):
      listAssign(addr fresh[i], addr old[i])
    when T is RakNetRakString:
      for i in countdown(int(count) - 1, 0):
        destruct(old[i])
    rakDeleteArray(old)
  self.listArray = fresh

proc pop*[W, D](self: var DataStructuresHeap[W, D], startingIndex: uint32): D {.raises: [].} =
  let list = addr self.heap
  let result = list.listArray[int(startingIndex)].data
  let last = list.listArray[int(list.listSize) - 1]
  list.listArray[int(startingIndex)] = last
  list.listSize = list.listSize - 1
  let currentWeight = list.listArray[int(startingIndex)].weight
  var current = startingIndex
  var left = startingIndex * 2 + 1
  if left < list.listSize:
    while true:
      let right = current * 2 + 2
      let leftWeight = list.listArray[int(left)].weight
      var swapWith = 0'u32
      if list.listSize <= right:
        if leftWeight < currentWeight:
          let hold = list.listArray[int(left)]
          list.listArray[int(left)] = list.listArray[int(current)]
          list.listArray[int(current)] = hold
        return result
      let rightWeight = list.listArray[int(right)].weight
      if currentWeight <= leftWeight and currentWeight <= rightWeight:
        return result
      swapWith = if leftWeight < rightWeight: left else: right
      let hold = list.listArray[int(swapWith)]
      list.listArray[int(swapWith)] = list.listArray[int(current)]
      list.listArray[int(current)] = hold
      current = swapWith
      left = current * 2 + 1
      if list.listSize <= left:
        return result
  result

proc push*[W, D](self: var DataStructuresHeap[W, D], weight: W, data: D, file: cstring, line: uint32) {.raises: [].} =
  let list = addr self.heap
  let size = list.listSize
  if size == list.allocationSize:
    listGrow(list[])
  list.listArray[int(list.listSize)] = DataStructuresHeapHeapNode[W, D](weight: weight, data: data)
  list.listSize = list.listSize + 1
  var at = size
  while at != 0:
    let parent = (at - 1) shr 1
    if list.listArray[int(parent)].weight <= weight:
      break
    let hold = list.listArray[int(at)]
    list.listArray[int(at)] = list.listArray[int(parent)]
    list.listArray[int(parent)] = hold
    at = parent

proc pushSeries*[W, D](self: var DataStructuresHeap[W, D], weight: W, data: D, file: cstring, line: uint32) {.raises: [].} =
  let list = addr self.heap
  if not self.optimizeNextSeriesPush:
    let size = list.listSize
    if size != 0:
      var at = (size - 1) shr 1
      while at < size:
        if weight < list.listArray[int(at)].weight:
          push[W, D](self, weight, data, file, line)
          return
        inc at
    self.optimizeNextSeriesPush = true
  if list.listSize == list.allocationSize:
    listGrow(list[])
  list.listArray[int(list.listSize)] = DataStructuresHeapHeapNode[W, D](weight: weight, data: data)
  list.listSize = list.listSize + 1

proc insert*[T](self: var DataStructuresList[T], item: T, file: cstring, line: uint32) {.raises: [].} =
  if self.listSize == self.allocationSize:
    listGrow(self)
  listAssign(addr self.listArray[int(self.listSize)], unsafeAddr item)
  self.listSize = self.listSize + 1

proc insert*[T](self: var DataStructuresList[T], item: T, position: uint32, file: cstring, line: uint32) {.raises: [].} =
  if self.listSize == self.allocationSize:
    listGrow(self)
  let size = self.listSize
  var i = int(size)
  while i > int(position):
    self.listArray[i] = self.listArray[i - 1]
    dec i
  self.listArray[int(position)] = item
  self.listSize = size + 1

proc construct*[T](self: var DataStructuresList[T]) =
  self.allocationSize = 0
  self.listArray = nil
  self.listSize = 0

proc destruct*[T](self: var DataStructuresList[T]) =
  mixin rakDeleteArray
  if self.allocationSize > 0 and self.listArray != nil:
    when T is ref:
      for i in 0'u32 ..< self.allocationSize:
        reset(self.listArray[i])
    rakDeleteArray(self.listArray)

func size*[T](self: DataStructuresList[T]): uint32 {.inline.} =
  self.listSize

template `[]`*[T](self: DataStructuresList[T], position: uint32): untyped =
  self.listArray[position]

proc push*[T](self: var DataStructuresList[T], input: T, file: cstring, line: uint32) {.inline.} =
  insert[T](self, input, file, line)

proc removeAtIndex*[T](self: var DataStructuresList[T], position: uint32) =
  if position < self.listSize:
    var counter = position
    while counter < self.listSize - 1:
      self.listArray[counter] = self.listArray[counter + 1]
      inc counter
    dec self.listSize
    when T is ref:
      reset(self.listArray[self.listSize])

func getIndexOf*[T](self: DataStructuresList[T], input: T): uint32 =
  for i in 0'u32 ..< self.listSize:
    if self.listArray[i] == input:
      return i
  0xffffffff'u32

proc removeFromEnd*[T](self: var DataStructuresList[T], num: uint32) =
  when T is ref:
    for i in 0'u32 ..< num:
      reset(self.listArray[self.listSize - 1 - i])
  self.listSize = self.listSize - num

proc assign*[T](self: var DataStructuresList[T], original: DataStructuresList[T]) =
  mixin rakNewArray
  if unsafeAddr(original) != unsafeAddr(self):
    clear(self, false, nil, 0)
    if original.listSize == 0:
      self.listSize = 0
      self.allocationSize = 0
    else:
      self.listArray = cast[ptr UncheckedArray[T]](rakNewArray(uint64(original.listSize) * uint64(sizeof(T))))
      for counter in 0'u32 ..< original.listSize:
        self.listArray[counter] = original.listArray[counter]
      self.allocationSize = original.listSize
      self.listSize = original.listSize

proc removeAtIndexFast*[T](self: var DataStructuresList[T], position: uint32) =
  dec self.listSize
  self.listArray[position] = self.listArray[self.listSize]
  when T is ref:
    reset(self.listArray[self.listSize])

proc clear*[T](self: var DataStructuresList[T], doNotDeallocateSmallBlocks: bool, file: cstring, line: uint32) =
  mixin rakDeleteArray
  if self.allocationSize == 0:
    return
  if self.allocationSize > 512 or not doNotDeallocateSmallBlocks:
    if self.listArray != nil:
      when T is ref:
        for i in 0'u32 ..< self.allocationSize:
          reset(self.listArray[i])
      rakDeleteArray(self.listArray)
    self.allocationSize = 0
    self.listArray = nil
  self.listSize = 0

proc allocate*[T](self: var DataStructuresMemoryPool[T], file: cstring, line: uint32, binSize: uint32): ptr T {.raises: [].} =
  type Slot = DataStructuresMemoryPoolMemoryWithPage[T]
  type Pg = DataStructuresMemoryPoolPage[T]
  if self.availablePagesSize < 1:
    let page = cast[ptr Pg](rakMallocEx(uint32(sizeof(Pg)), file, line))
    self.availablePages = page
    if page.isNil:
      return nil
    self.availablePagesSize = 1
    let pageSize = self.memoryPoolPageSize
    page.blockMemory = cast[ptr UncheckedArray[Slot]](rakMallocEx(pageSize div binSize * uint32(sizeof(Slot)), file, line))
    if page.blockMemory.isNil:
      return nil
    let count = pageSize div binSize
    page.availableStack = cast[ptr UncheckedArray[ptr Slot]](rakMallocEx(count * uint32(sizeof(pointer)), file, line))
    if page.availableStack.isNil:
      rakFreeEx(page.blockMemory, file, line)
      return nil
    for i in 0 ..< int(count):
      page.blockMemory[i].parentPage = page
      page.availableStack[i] = addr page.blockMemory[i]
    page.availableStackSize = int32(count)
    let head = self.availablePages
    page.next = head
    page.prev = page
    let top = head.availableStackSize
    head.availableStackSize = top - 1
    return cast[ptr T](head.availableStack[top - 1])
  let page = self.availablePages
  let top = page.availableStackSize
  page.availableStackSize = top - 1
  let found = page.availableStack[top - 1]
  if top - 1 == 0:

    self.availablePagesSize = self.availablePagesSize - 1
    let nextPage = page.next
    self.availablePages = nextPage
    nextPage.prev = page.prev
    page.prev.next = nextPage
    let before = self.unavailablePagesSize
    self.unavailablePagesSize = before + 1
    if before == 0:
      self.unavailablePages = page
      page.next = page
      page.prev = page
    else:
      let u = self.unavailablePages
      page.next = u
      page.prev = u.prev
      u.prev.next = page
      u.prev = page
  cast[ptr T](found)

proc release*[T](self: var DataStructuresMemoryPool[T], item: ptr T, file: cstring, line: uint32, binSize: uint32) {.raises: [].} =
  type Slot = DataStructuresMemoryPoolMemoryWithPage[T]
  let page = cast[ptr Slot](item).parentPage
  let before = page.availableStackSize
  page.availableStackSize = before + 1
  page.availableStack[before] = cast[ptr Slot](item)
  if before == 0:
    let old = self.unavailablePagesSize
    self.unavailablePagesSize = old - 1
    let nextPage = page.next
    nextPage.prev = page.prev
    page.prev.next = nextPage
    if 1 < old and page == self.unavailablePages:
      self.unavailablePages = page.next
    let avail = self.availablePagesSize
    self.availablePagesSize = avail + 1
    if avail == 0:
      self.availablePages = page
      page.next = page
      page.prev = page
    else:
      let a = self.availablePages
      page.next = a
      page.prev = a.prev
      a.prev.next = page
      a.prev = page
  elif uint32(before + 1) == self.memoryPoolPageSize div binSize and 3 < self.availablePagesSize:

    let nextPage = page.next
    if page == self.availablePages:
      self.availablePages = nextPage
    let prevPage = page.prev
    prevPage.next = nextPage
    page.next.prev = prevPage
    self.availablePagesSize = self.availablePagesSize - 1
    rakFreeEx(page.availableStack, file, line)
    rakFreeEx(page.blockMemory, file, line)
    rakFreeEx(page, file, line)

proc construct*[T](self: var DataStructuresMemoryPool[T]) =
  self.availablePagesSize = 0
  self.unavailablePagesSize = 0
  self.memoryPoolPageSize = 16384

proc setPageSize*[T](self: var DataStructuresMemoryPool[T], size: int32) {.inline.} =
  self.memoryPoolPageSize = uint32(size)

proc clear*[T](self: var DataStructuresMemoryPool[T], file: cstring, line: uint32) =
  mixin rakFreeEx
  if self.availablePagesSize > 0:
    var cur = self.availablePages
    while true:
      rakFreeEx(cur.availableStack, file, line)
      rakFreeEx(cur.blockMemory, file, line)
      let freed = cur
      cur = cur.next
      let first = self.availablePages
      rakFreeEx(freed, file, line)
      if cur == first:
        break
  if self.unavailablePagesSize > 0:
    var cur = self.unavailablePages
    while true:
      rakFreeEx(cur.availableStack, file, line)
      rakFreeEx(cur.blockMemory, file, line)
      let freed = cur
      cur = cur.next
      let first = self.unavailablePages
      rakFreeEx(freed, file, line)
      if cur == first:
        break
  self.availablePagesSize = 0
  self.unavailablePagesSize = 0

proc destruct*[T](self: var DataStructuresMemoryPool[T]) =
  mixin rakDsMemoryPoolFile
  clear(self, rakDsMemoryPoolFile, 0x5b)

proc insert*[K, D](self: var DataStructuresOrderedList[K, D], key: K, data: D, assertOnDuplicate: bool, file: cstring, line: uint32,
                   cmp: proc (k: K, d: D): int32 {.nimcall, raises: [].}): uint32 {.raises: [].} =
  var size = self.orderedList.listSize
  var position = 0'u32
  if size != 0:
    var upper = int32(size) - 1
    var lower = 0'i32
    var index = int32(size) div 2
    while true:
      let r = cmp(key, self.orderedList.listArray[int(index)])
      if r == 0:
        return 0xffffffff'u32
      var next = index + 1
      if r < 0:
        next = lower
        upper = index - 1
      if upper < next:
        position = uint32(next)
        break
      position = 0
      index = next + (upper - next) div 2
      if index < 0:
        break
      lower = next
      if int32(size) <= index:
        break
    if position < size:
      insert[D](self.orderedList, data, position, file, line)
      return position
  insert[D](self.orderedList, data, file, line)
  size

proc push*[T](self: var DataStructuresQueue[T], item: T, file: cstring, line: uint32) {.raises: [].} =
  let size = self.allocationSize
  if size == 0:
    let fresh = cast[ptr UncheckedArray[T]](rakNewArray(16'u64 * uint64(sizeof(T))))
    for i in 0 ..< 16:
      listConstruct(addr fresh[i])
    self.queueArray = fresh
    self.head = 0
    self.tail = 1
    listAssign(addr fresh[0], unsafeAddr item)
    self.allocationSize = 16
    return
  let at = self.tail
  self.tail = at + 1
  listAssign(addr self.queueArray[int(at)], unsafeAddr item)
  if self.tail == size:
    self.tail = 0
  if self.tail == self.head and size != 0:
    let fresh = cast[ptr UncheckedArray[T]](rakNewArray(uint64(size) * 2 * uint64(sizeof(T))))
    for i in 0 ..< int(size) * 2:
      listConstruct(addr fresh[i])
    let old = self.queueArray
    for i in 0 ..< int(size):
      listAssign(addr fresh[i], addr old[int((self.head + uint32(i)) mod size)])
    self.head = 0
    self.tail = size
    self.allocationSize = size * 2
    rakDeleteArray(old)
    self.queueArray = fresh

proc construct*[T](self: var DataStructuresQueue[T]) =
  self.allocationSize = 0
  self.queueArray = nil
  self.head = 0
  self.tail = 0

proc destruct*[T](self: var DataStructuresQueue[T]) =
  mixin rakDeleteArray
  if self.allocationSize > 0 and self.queueArray != nil:
    rakDeleteArray(self.queueArray)

func size*[T](self: DataStructuresQueue[T]): uint32 {.inline.} =
  if self.head <= self.tail: self.tail - self.head
  else: self.allocationSize - self.head + self.tail

func isEmpty*[T](self: DataStructuresQueue[T]): bool {.inline.} =
  self.head == self.tail

template `[]`*[T](self: DataStructuresQueue[T], position: uint32): untyped =
  (if self.head + position >= self.allocationSize: self.queueArray[self.head + position - self.allocationSize]
   else: self.queueArray[self.head + position])

proc pop*[T](self: var DataStructuresQueue[T]): T =
  inc self.head
  if self.head == self.allocationSize:
    self.head = 0
  if self.head == 0:
    return self.queueArray[self.allocationSize - 1]
  self.queueArray[self.head - 1]

proc pushAtHead*[T](self: var DataStructuresQueue[T], input: T, index: uint32, file: cstring, line: uint32) =
  mixin push
  push(self, input, file, line)
  if size(self) == 1:
    return
  var writeIndex = size(self) - 1
  var readIndex = writeIndex - 1
  var trueWriteIndex, trueReadIndex: uint32
  while readIndex >= index:
    if self.head + writeIndex >= self.allocationSize:
      trueWriteIndex = self.head + writeIndex - self.allocationSize
    else:
      trueWriteIndex = self.head + writeIndex
    if self.head + readIndex >= self.allocationSize:
      trueReadIndex = self.head + readIndex - self.allocationSize
    else:
      trueReadIndex = self.head + readIndex
    self.queueArray[trueWriteIndex] = self.queueArray[trueReadIndex]
    if readIndex == 0:
      break
    dec writeIndex
    dec readIndex
  if self.head + index >= self.allocationSize:
    trueWriteIndex = self.head + index - self.allocationSize
  else:
    trueWriteIndex = self.head + index
  self.queueArray[trueWriteIndex] = input

proc removeAtIndex*[T](self: var DataStructuresQueue[T], position: uint32) =
  if self.head == self.tail or position >= size(self):
    return
  var index =
    if self.head + position >= self.allocationSize: self.head + position - self.allocationSize
    else: self.head + position
  var next = index + 1
  if next == self.allocationSize:
    next = 0
  while next != self.tail:
    self.queueArray[index] = self.queueArray[next]
    index = next
    inc next
    if next == self.allocationSize:
      next = 0
  if self.tail == 0:
    self.tail = self.allocationSize - 1
  else:
    dec self.tail

proc clear*[T](self: var DataStructuresQueue[T], file: cstring, line: uint32) =
  mixin rakDeleteArray
  if self.allocationSize == 0:
    return
  if self.allocationSize > 32:
    if self.queueArray != nil:
      rakDeleteArray(self.queueArray)
    self.allocationSize = 0
  self.head = 0
  self.tail = 0

proc clear*[T](self: var DataStructuresThreadsafeAllocatingQueue[T], file: cstring, line: uint32, binSize: uint32) {.raises: [].} =
  self.memoryPoolMutex.lock()
  var i = 0'u32
  while true:
    let head = self.queue.head
    let tail = self.queue.tail
    var count = tail - head
    if tail < head:
      count = count + self.queue.allocationSize
    if count <= i:
      break
    let wrap = if head + i < self.queue.allocationSize: 0'u32 else: self.queue.allocationSize
    let item = self.queue.queueArray[int((head - wrap) + i)]
    when T is RakNetRakPeerSocketQueryOutput:

      if item.sockets.allocationSize != 0 and not item.sockets.listArray.isNil:
        rakDeleteArray(item.sockets.listArray)
    release[T](self.memoryPool, item, file, line, binSize)
    inc i
  if self.queue.allocationSize != 0:
    if 0x20'u32 < self.queue.allocationSize:
      if not self.queue.queueArray.isNil:
        rakDeleteArray(self.queue.queueArray)
      self.queue.allocationSize = 0
    self.queue.head = 0
    self.queue.tail = 0
  self.memoryPoolMutex.unlock()
  self.memoryPoolMutex.lock()
  if 0 < self.memoryPool.availablePagesSize:
    var page = self.memoryPool.availablePages
    while true:
      rakFreeEx(page.availableStack, file, line)
      rakFreeEx(page.blockMemory, file, line)
      let nextPage = page.next
      let first = self.memoryPool.availablePages
      rakFreeEx(page, file, line)
      page = nextPage
      if nextPage == first:
        break
  if 0 < self.memoryPool.unavailablePagesSize:
    var page = self.memoryPool.unavailablePages
    while true:
      rakFreeEx(page.availableStack, file, line)
      rakFreeEx(page.blockMemory, file, line)
      let nextPage = page.next
      let first = self.memoryPool.unavailablePages
      rakFreeEx(page, file, line)
      page = nextPage
      if nextPage == first:
        break
  self.memoryPool.availablePagesSize = 0
  self.memoryPool.unavailablePagesSize = 0
  self.memoryPoolMutex.unlock()

proc construct*[T](self: var DataStructuresThreadsafeAllocatingQueue[T]) =
  construct(self.memoryPool)
  construct(self.memoryPoolMutex)
  construct(self.queue)
  construct(self.queueMutex)

proc destruct*[T](self: var DataStructuresThreadsafeAllocatingQueue[T]) =
  destruct(self.queueMutex)
  destruct(self.queue)
  destruct(self.memoryPoolMutex)
  destruct(self.memoryPool)

proc setPageSize*[T](self: var DataStructuresThreadsafeAllocatingQueue[T], size: int32) {.inline.} =
  setPageSize(self.memoryPool, size)

proc push*[T](self: var DataStructuresThreadsafeAllocatingQueue[T], s: ptr T) =
  self.queueMutex.lock()
  self.queue.push(s, "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet/DS_ThreadsafeAllocatingQueue.h", 0x3d)
  self.queueMutex.unlock()

proc pop*[T](self: var DataStructuresThreadsafeAllocatingQueue[T]): ptr T =
  self.queueMutex.lock()
  if self.queue.isEmpty():
    self.queueMutex.unlock()
    return nil
  result = self.queue.pop()
  self.queueMutex.unlock()

proc popInaccurate*[T](self: var DataStructuresThreadsafeAllocatingQueue[T]): ptr T =
  if self.queue.isEmpty():
    return nil
  self.queueMutex.lock()
  if not self.queue.isEmpty():
    result = self.queue.pop()
  self.queueMutex.unlock()

const
  rakDsMemoryPoolFile* = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet/DS_MemoryPool.h"

method onRNS2Recv*(self: RakNetRNS2EventHandler, recvStruct: ptr RakNetRNS2RecvStruct) {.base, raises: [].} =
  stubHit("RNS2EventHandler::OnRNS2Recv")

method deallocRNS2RecvStruct*(self: RakNetRNS2EventHandler, recvStruct: ptr RakNetRNS2RecvStruct, file: cstring, line: uint32) {.base, raises: [].} =
  stubHit("RNS2EventHandler::DeallocRNS2RecvStruct")

method allocRNS2RecvStruct*(self: RakNetRNS2EventHandler, file: cstring, line: uint32): ptr RakNetRNS2RecvStruct {.base, raises: [].} =
  stubHit("RNS2EventHandler::AllocRNS2RecvStruct")
  nil

func rakUnassignedGuid*(): RakNetGuid =
  RakNetGuid(g: 0xffffffffffffffff'u64, systemIndex: 0xffff'u16)

func rakUnassignedSystemAddress*(): RakSystemAddress =
  result.address[0] = 2
  result.systemIndex = 0xffff'u16

proc rakAddrU16*(a: RakSystemAddress, at: int): uint16 {.raises: [].} =
  uint16(a.address[at]) or (uint16(a.address[at + 1]) shl 8)

proc rakAddrU32*(a: RakSystemAddress, at: int): uint32 {.raises: [].} =
  uint32(a.address[at]) or (uint32(a.address[at + 1]) shl 8) or (uint32(a.address[at + 2]) shl 16) or (uint32(a.address[at + 3]) shl 24)

proc rakAddrSetU16*(a: var RakSystemAddress, at: int, v: uint16) {.raises: [].} =
  a.address[at] = uint8(v)
  a.address[at + 1] = uint8(v shr 8)

proc rakAddrSetU32*(a: var RakSystemAddress, at: int, v: uint32) {.raises: [].} =
  a.address[at] = uint8(v)
  a.address[at + 1] = uint8(v shr 8)
  a.address[at + 2] = uint8(v shr 16)
  a.address[at + 3] = uint8(v shr 24)

proc rakAddr6Compare*(a: RakSystemAddress, b: RakSystemAddress): int {.raises: [].} =
  for i in 8 ..< 24:
    if a.address[i] != b.address[i]:
      return int(a.address[i]) - int(b.address[i])
  0

proc rakSwap16*(v: uint16): uint16 {.raises: [].} =
  (v shl 8) or (v shr 8)

func rlU24*(a: RakNetUint24_t): uint32 = a.val and 0xffffff'u32
func rlUint24*(v: uint32): RakNetUint24_t = RakNetUint24_t(val: v)

func nbU64ToF64*(v: uint64): float64 = float64(v)

func nbF64ToI32*(d: float64): int32 =
  if d >= 2147483648.0 or d <= -2147483649.0 or d != d: low(int32) else: int32(d)

func nbF64ToU64*(d: float64): uint64 =
  let r = cast[uint64](ftoi64(if d < 9223372036854775808.0: d else: d - 9223372036854775808.0))
  if d >= 9223372036854775808.0: r xor 0x8000000000000000'u64 else: r

proc rakTemper*(x: uint32): uint32 {.raises: [].} =
  var v = x
  v = v shr 11 xor v
  v = (v and 0x13a58ad'u32) shl 7 xor v
  v = (v and 0x1df8c'u32) shl 15 xor v
  v shr 18 xor v

proc rakMtToFloat*(w: uint32): float32 {.raises: [].} =
  let base = cast[float64](0x4330000000000000'u64)
  let scale = cast[float64](0x3df0000000000000'u64)
  float32((cast[float64](cast[uint64](w) or 0x4330000000000000'u64) - base) * scale)

const
  rlFile* = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet\\ReliabilityLayer.cpp"
  rlHeaderFile* = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet/ReliabilityLayer.h"

proc rlQAt*[T](q: DataStructuresQueue[T], index: uint32): ptr T =
  let sum = index + q.head
  let sub = if sum < q.allocationSize: 0'u32 else: q.allocationSize
  addr q.queueArray[sum - sub]

proc rlListPreallocate*[T](l: var DataStructuresList[T], count: uint32) =
  if count > l.allocationSize:
    let grown = cast[ptr UncheckedArray[T]](rakNewArray(uint64(count) * uint64(sizeof(T))))
    l.allocationSize = count
    if not l.listArray.isNil:
      for i in 0'u32 ..< l.listSize:
        grown[i] = l.listArray[i]
      rakDeleteArray(l.listArray)
    l.listArray = grown

func rlRel*(ip: ptr RakNetInternalPacket): uint32 =
  cast[uint32](int32(ip.reliability))

func rlPrio*(ip: ptr RakNetInternalPacket): uint32 =
  cast[uint32](int32(ip.priority))

func rlInc24*(v: RakNetUint24_t): RakNetUint24_t =
  RakNetUint24_t(val: (v.val + 1'u32) and 0xffffff'u32)

func rlSext*(v: uint32): uint64 =
  cast[uint64](int64(cast[int32](v)))

proc rlBpsPush1*(t: var RakNetBPSTracker, time: uint64, value: uint64) =
  var item = RakNetBPSTrackerTimeAndValue2(value1: value, time: time)
  t.dataQueue.push(item, rlHeaderFile, 0xa3'u32)
  t.total1 = t.total1 + value
  t.lastSec1 = t.lastSec1 + value

func rlAlign*(offset: uint32): uint32 =
  offset + ((not (offset + 7'u32)) and 7'u32)

proc rlChannelIndex*(self: RakNetReliabilityLayer, key: uint16, exists: var bool): uint32 =
  let size = self.splitPacketChannelList.orderedList.listSize
  if size == 0:
    exists = false
    return 0
  var upper = int32(size) - 1
  var lower = 0'i32
  var middle = int32(size) div 2
  while true:
    let id = self.splitPacketChannelList.orderedList.listArray[middle].splitPacketId
    if key == id:
      exists = true
      return uint32(middle)
    if key < id:
      upper = middle - 1
    else:
      lower = middle + 1
    middle = lower + (upper - lower) div 2
    if lower > upper:
      exists = false
      return uint32(lower)
    if middle < 0 or middle >= int32(size):
      exists = false
      return 0

proc rlReadU24*(bitStream: ptr RakBitStream, value: var RakNetUint24_t): bool =
  bitStream.readOffset = rlAlign(bitStream.readOffset)
  if bitStream.readOffset + 0x18'u32 > bitStream.numberOfBitsUsed:
    return false
  let networkOrder = bool(RakBitStream.isNetworkOrderInternal())
  let at = bitStream.readOffset shr 3
  let b0 = uint32(bitStream.data[at])
  let b1 = uint32(bitStream.data[at + 1])
  let b2 = uint32(bitStream.data[at + 2])
  if not networkOrder:
    value.val = b0 or (b1 shl 8) or (b2 shl 16)
  else:
    value.val = (b0 shl 24) or (b1 shl 16) or (b2 shl 8)
  bitStream.readOffset = bitStream.readOffset + 0x18'u32
  true

proc rlWriteU24*(bitStream: ptr RakBitStream, value: RakNetUint24_t) =
  bitStream.numberOfBitsUsed = rlAlign(bitStream.numberOfBitsUsed)
  bitStream[].addBitsAndReallocate(0x18)
  let networkOrder = bool(RakBitStream.isNetworkOrderInternal())
  let at = bitStream.numberOfBitsUsed shr 3
  let v = value.val
  if not networkOrder:
    bitStream.data[at] = uint8(v and 0xff'u32)
    bitStream.data[at + 1] = uint8((v shr 8) and 0xff'u32)
    bitStream.data[at + 2] = uint8((v shr 16) and 0xff'u32)
  else:
    bitStream.data[at] = uint8(v shr 24)
    bitStream.data[at + 1] = uint8((v shr 16) and 0xff'u32)
    bitStream.data[at + 2] = uint8((v shr 8) and 0xff'u32)
  bitStream.numberOfBitsUsed = bitStream.numberOfBitsUsed + 0x18'u32

const rlHeaderBits* = [0x30'u32, 0x30, 0x30, 0x18, 0x30, 0x30]

const sock2File* = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet\\RakNetSocket2.cpp"

proc bindSendTest*(self: RakNetRNS2_Berkley, params: ptr RakNetRNS2_BerkleyBindParameters, file: cstring, line: uint32): int32 =
  var test = 0'u32
  var send: RakNetRNS2_SendParameters
  construct(send.systemAddress)
  send.data = cast[ptr char](addr test)
  send.length = 4
  send.systemAddress = self.boundAddress
  send.ttl = 0

  let sent = RakNetRNS2_Linux(self).send(addr send, sock2File, 0x150)
  if sent < 0:
    return 3
  self.binding = params[]
  0

proc sfhStep*(data: ptr UncheckedArray[uint8], i: int, hash: uint32): uint32 {.raises: [].} =
  let lo = uint32(data[i]) or (uint32(data[i + 1]) shl 8)
  let hi = uint32(data[i + 2]) or (uint32(data[i + 3]) shl 8)
  let t = lo + hash
  let h = (t * 0x10000'u32) xor t xor (hi shl 11)
  (h shr 11) + h

proc sfhAvalanche*(hash: uint32): uint32 {.raises: [].} =
  var h = hash
  h = (h * 8) xor h
  h = (h shr 5) + h
  h = (h * 0x10) xor h
  h = (h shr 17) + h
  h = (h * 0x2000000'u32) xor h
  (h shr 6) + h

proc sfhIncremental*(data: ptr UncheckedArray[uint8], length: int32, hash: uint32): uint32 {.raises: [].} =
  if data.isNil or length < 1:
    return 0
  var h = hash
  let tail = length and 3
  var pos = 0
  for _ in 0 ..< (length shr 2):
    h = sfhStep(data, pos, h)
    pos += 4
  if tail == 1:
    let t = uint32(int32(cast[int8](data[pos]))) + h
    let m = (t * 0x400'u32) xor t
    h = (m shr 1) + m
  elif tail == 2:
    let t = (uint32(data[pos]) or (uint32(data[pos + 1]) shl 8)) + h
    let m = (t * 0x800'u32) xor t
    h = (m shr 17) + m
  elif tail == 3:
    let t = (uint32(data[pos]) or (uint32(data[pos + 1]) shl 8)) + h
    let m = uint32(int32(cast[int8](data[pos + 2])) shl 18) xor t xor (t * 0x10000'u32)
    h = (m shr 11) + m
  sfhAvalanche(h)

proc sfhChunk*(data: ptr UncheckedArray[uint8], hash: uint32): uint32 {.raises: [].} =
  var h = hash
  var pos = 0
  for _ in 0 ..< 0x4000:
    h = sfhStep(data, pos, h)
    pos += 4
  sfhAvalanche(h)

const tcpFile* = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet\\TCPInterface.cpp"
const tcpPoolFile* = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet/DS_MemoryPool.h"

proc tcpFdSet*(s: var LibcFdSet, fd: int32) =
  s.bits[int(fd shr 3)] = s.bits[int(fd shr 3)] or (1'u8 shl (fd and 7))

proc tcpFdIsSet*(s: LibcFdSet, fd: int32): bool =
  ((s.bits[int(fd shr 3)] shr (fd and 7)) and 1) != 0

proc tcpPluginCount*(self: RakNetTCPInterface): uint32 = self.messageHandlerList.listSize

proc tcpFreePacket*(self: RakNetTCPInterface, packet: ptr RakPacket) =
  if not packet.deleteData:
    rakFreeEx(packet.data, tcpFile, 0x281)
    deallocShared(packet)
  else:
    rakFreeEx(packet.data, tcpFile, 0x27b)
    lock(self.incomingMessages.memoryPoolMutex)
    release(self.incomingMessages.memoryPool, packet, tcpFile, 0x27c)
    unlock(self.incomingMessages.memoryPoolMutex)

proc tcpClientsCreate*(count: uint32): ptr UncheckedArray[RakNetRemoteClient] =
  let raw = cast[ptr uint64](allocShared0(sizeof(uint64) + int(count) * sizeof(RakNetRemoteClient)))
  raw[] = uint64(count)
  let array = cast[ptr UncheckedArray[RakNetRemoteClient]](cast[uint](raw) + uint(sizeof(uint64)))
  for i in 0 ..< int(count):
    construct(array[i].systemAddress)
    construct(array[i].outgoingData)
    construct(array[i].outgoingDataMutex)
    construct(array[i].isActiveMutex)
    array[i].isActive = false
    array[i].socket = 0
  array

proc tcpClientsDestroy*(array: ptr UncheckedArray[RakNetRemoteClient]) =
  let raw = cast[ptr uint64](cast[uint](array) - uint(sizeof(uint64)))
  var i = int(raw[])
  while i > 0:
    dec i
    destruct(array[i].isActiveMutex)
    destruct(array[i].outgoingDataMutex)
    destruct(array[i].outgoingData)
  deallocShared(raw)

proc tcpDeactivate*(rc: var RakNetRemoteClient) =
  lock(rc.isActiveMutex)
  setActive(rc, false)
  unlock(rc.isActiveMutex)

proc tcpTaqDestruct*[T](self: var DataStructuresThreadsafeAllocatingQueue[T]) =
  destruct(self.queueMutex)
  if self.queue.allocationSize != 0 and not self.queue.queueArray.isNil:
    rakDeleteArray(self.queue.queueArray)
  destruct(self.memoryPoolMutex)
  if 0 < self.memoryPool.availablePagesSize:
    var page = self.memoryPool.availablePages
    while true:
      rakFreeEx(page.availableStack, tcpPoolFile, 0x5b)
      rakFreeEx(page.blockMemory, tcpPoolFile, 0x5b)
      let nextPage = page.next
      let first = self.memoryPool.availablePages
      rakFreeEx(page, tcpPoolFile, 0x5b)
      page = nextPage
      if nextPage == first:
        break
  if 0 < self.memoryPool.unavailablePagesSize:
    var page = self.memoryPool.unavailablePages
    while true:
      rakFreeEx(page.availableStack, tcpPoolFile, 0x5b)
      rakFreeEx(page.blockMemory, tcpPoolFile, 0x5b)
      let nextPage = page.next
      let first = self.memoryPool.unavailablePages
      rakFreeEx(page, tcpPoolFile, 0x5b)
      page = nextPage
      if nextPage == first:
        break
  self.memoryPool.availablePagesSize = 0
  self.memoryPool.unavailablePagesSize = 0

proc tcpQueueAddress*(self: RakNetTCPInterface, queue: var DataStructuresThreadsafeAllocatingQueue[RakSystemAddress], address: RakSystemAddress, line: uint32) =
  lock(queue.memoryPoolMutex)
  let slot = allocate(queue.memoryPool, tcpFile, line)
  unlock(queue.memoryPoolMutex)
  construct(slot[])
  assign(slot[], address)
  push[RakSystemAddress](queue, slot)

method onLevelCorrupt*(self: GameCallbacks) {.base, raises: [].} =
  stubHit("GameCallbacks slot 2")
method onGameModeChanged*(self: GameCallbacks) {.base, raises: [].} =
  stubHit("GameCallbacks slot 3")
method onTick*(self: GameCallbacks, a0: int32, a1: int32) {.base, raises: [].} =
  stubHit("GameCallbacks slot 4")
method onInternetUpdate*(self: GameCallbacks) {.base, raises: [].} =
  stubHit("GameCallbacks slot 5")
method onGameSessionReset*(self: GameCallbacks) {.base, raises: [].} =
  stubHit("GameCallbacks slot 6")
method onLevelExit*(self: GameCallbacks) {.base, raises: [].} =
  stubHit("GameCallbacks slot 7")

method onLevelCorrupt*(self: NullGameCallbacks) {.raises: [].} = discard
method onGameModeChanged*(self: NullGameCallbacks) {.raises: [].} = discard
method onTick*(self: NullGameCallbacks, a0: int32, a1: int32) {.raises: [].} = discard
method onInternetUpdate*(self: NullGameCallbacks) {.raises: [].} = discard
method onGameSessionReset*(self: NullGameCallbacks) {.raises: [].} = discard
method onLevelExit*(self: NullGameCallbacks) {.raises: [].} = discard

method onLevelCorrupt*(self: ClientInstanceCallbacks) {.raises: [].} =
  self.client.onLevelCorrupt()
method onGameModeChanged*(self: ClientInstanceCallbacks) {.raises: [].} =
  self.client.onGameModeChanged()
method onTick*(self: ClientInstanceCallbacks, a0: int32, a1: int32) {.raises: [].} =
  self.client.onTick(a0, a1)
method onInternetUpdate*(self: ClientInstanceCallbacks) {.raises: [].} =
  self.client.onInternetUpdate()
method onGameSessionReset*(self: ClientInstanceCallbacks) {.raises: [].} =
  self.client.onGameSessionReset()
method onLevelExit*(self: ClientInstanceCallbacks) {.raises: [].} =
  self.client.onLevelExit()

func unassignedNetworkId*(idType: int32 = 0): NetworkIdentifier =
  NetworkIdentifier(guid: 0xffffffffffffffff'u64, systemIndex: 0xffff'u16, idType: idType)

func stdHash*(id: NetworkIdentifier): uint32 =
  id.getHash()

func `==`*(a, b: NetworkIdentifier): bool =
  a.idType == b.idType and a.equalsTypeData(b)

method onConnectionStateChange*(self: ConnectorConnectionStateListener, source: string, target: string, oldState: int32, newState: int32, a4: int32, a5: string) {.base, raises: [].} =
  discard

method onConnectionStateChange*(self: UPNPInterfaceConnectionStateListener, source: string, target: string, oldState: int32, newState: int32, a4: int32, a5: string) {.base, raises: [].} =
  discard

var
  nbTimeOfDayHook*: proc (sec: var int32, usec: var int32) {.nimcall, raises: [].}
  nbEpochNsHook*: proc (): int64 {.nimcall, raises: [].}
  nbSteadyNsHook*: proc (): int64 {.nimcall, raises: [].}
  nbSleepUsHook*: proc (us: int32) {.nimcall, raises: [].}
  nbTimeStartSec*: int32

proc getTimeS*(): float64 {.raises: [].} =
  var sec, usec: int32
  if nbTimeOfDayHook.isNil:
    stubHit("gettimeofday")
  else:
    nbTimeOfDayHook(sec, usec)
  float64(usec) * 1e-06 + float64(cast[uint32](sec -% nbTimeStartSec))

proc getTimeMs*(): int32 {.raises: [].} =
  let ms = getTimeS() * 1000.0
  if ms >= -2147483648.0 and ms < 2147483648.0: int32(ms) else: low(int32)

proc getEpochTimeS*(): int64 {.raises: [].} =
  if nbSteadyNsHook.isNil:
    stubHit("steady_clock::now")
    return 0
  nbSteadyNsHook() div 1000000000

proc steadyClockNowNs*(): int64 {.raises: [].} =
  if nbSteadyNsHook.isNil:
    stubHit("steady_clock::now")
    return 0
  nbSteadyNsHook()

proc sleepMs*(ms: int32) {.raises: [].} =
  if nbSleepUsHook.isNil:
    stubHit("usleep")
  else:
    nbSleepUsHook(ms *% 1000)

proc systemClockNowNs*(): int64 {.raises: [].} =
  if nbEpochNsHook.isNil:
    stubHit("system_clock::now")
    return 0
  nbEpochNsHook()

proc timeOfDay*(sec: var int32, usec: var int32) {.raises: [].} =
  if nbTimeOfDayHook.isNil:
    stubHit("gettimeofday")
    return
  nbTimeOfDayHook(sec, usec)

proc libcTime*(): int32 {.raises: [].} =
  var sec, usec: int32
  timeOfDay(sec, usec)
  sec

var
  nbRand48State*: uint64 = 0x1234abcd330e'u64

proc srand48*(seed: int32) {.raises: [].} =
  nbRand48State = (uint64(cast[uint32](seed)) shl 16) or 0x330e'u64

proc lrand48*(): int32 {.raises: [].} =
  nbRand48State = (nbRand48State * 0x5deece66d'u64 + 0xb'u64) and 0xffffffffffff'u64
  int32(nbRand48State shr 17)

var
  nbOpensslAddAllAlgorithmsNoconfHook*: proc () {.nimcall, raises: [].}
  nbOpensslAddAllDigestsHook*: proc () {.nimcall, raises: [].}
  nbOpensslErrLoadEvpStringsHook*: proc () {.nimcall, raises: [].}
  nbOpensslErrLoadCryptoStringsHook*: proc () {.nimcall, raises: [].}
  nbOpensslErrLoadPKCS7StringsHook*: proc () {.nimcall, raises: [].}
  nbOpensslEvpCleanupHook*: proc () {.nimcall, raises: [].}
  nbOpensslD2iAutoPrivateKeyHook*: proc (a: pointer, pp: var pointer, length: int32): pointer {.nimcall, raises: [].}
  nbOpensslD2iPubkeyHook*: proc (a: pointer, pp: var pointer, length: int32): pointer {.nimcall, raises: [].}
  nbOpensslD2iEcPubkeyHook*: proc (a: pointer, pp: var pointer, length: int32): pointer {.nimcall, raises: [].}
  nbOpensslI2dPubkeyHook*: proc (pkey: pointer, pp: ptr pointer): int32 {.nimcall, raises: [].}
  nbOpensslI2dEcPubkeyHook*: proc (eckey: pointer, pp: ptr pointer): int32 {.nimcall, raises: [].}
  nbOpensslI2dPrivateKeyHook*: proc (pkey: pointer, pp: ptr pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyNewHook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpPkeyFreeHook*: proc (pkey: pointer) {.nimcall, raises: [].}
  nbOpensslEvpPkeyAssignHook*: proc (pkey: pointer, keyType: int32, key: pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyGet1EcKeyHook*: proc (pkey: pointer): pointer {.nimcall, raises: [].}
  nbOpensslEcKeySetAsn1FlagHook*: proc (eckey: pointer, flag: int32) {.nimcall, raises: [].}
  nbOpensslEcKeyFreeHook*: proc (eckey: pointer) {.nimcall, raises: [].}
  nbOpensslEvpPkeyCtxNewHook*: proc (pkey: pointer, engine: pointer): pointer {.nimcall, raises: [].}
  nbOpensslEvpPkeyCtxNewIdHook*: proc (id: int32, engine: pointer): pointer {.nimcall, raises: [].}
  nbOpensslEvpPkeyCtxFreeHook*: proc (ctx: pointer) {.nimcall, raises: [].}
  nbOpensslEvpPkeyCtxCtrlHook*: proc (ctx: pointer, keyType: int32, opType: int32, cmd: int32, p1: int32, p2: pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyEncryptInitHook*: proc (ctx: pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyEncryptHook*: proc (ctx: pointer, output: pointer, outLen: var uint32, input: pointer, inLen: uint32): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyDecryptInitHook*: proc (ctx: pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyDecryptHook*: proc (ctx: pointer, output: pointer, outLen: var uint32, input: pointer, inLen: uint32): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyParamgenInitHook*: proc (ctx: pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyParamgenHook*: proc (ctx: pointer, ppkey: var pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyKeygenInitHook*: proc (ctx: pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyKeygenHook*: proc (ctx: pointer, ppkey: var pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyDeriveInitHook*: proc (ctx: pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyDeriveSetPeerHook*: proc (ctx: pointer, peer: pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyDeriveHook*: proc (ctx: pointer, key: pointer, keyLen: var uint32): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeySignInitHook*: proc (ctx: pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeySignHook*: proc (ctx: pointer, sig: pointer, sigLen: var uint32, tbs: pointer, tbsLen: uint32): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyVerifyInitHook*: proc (ctx: pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpPkeyVerifyHook*: proc (ctx: pointer, sig: pointer, sigLen: uint32, tbs: pointer, tbsLen: uint32): int32 {.nimcall, raises: [].}
  nbOpensslEvpMd5Hook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpSha1Hook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpSha256Hook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpSha384Hook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpSha512Hook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslObjNid2snHook*: proc (n: int32): cstring {.nimcall, raises: [].}
  nbOpensslEvpGetDigestbynameHook*: proc (name: cstring): pointer {.nimcall, raises: [].}
  nbOpensslEvpMdCtxCreateHook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpDigestInitExHook*: proc (ctx: pointer, md: pointer, engine: pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpMdCtxDestroyHook*: proc (ctx: pointer) {.nimcall, raises: [].}
  nbOpensslEvpDigestUpdateHook*: proc (ctx: pointer, data: pointer, count: uint32): int32 {.nimcall, raises: [].}
  nbOpensslEvpMdCtxMdHook*: proc (ctx: pointer): pointer {.nimcall, raises: [].}
  nbOpensslEvpMdSizeHook*: proc (md: pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpDigestFinalExHook*: proc (ctx: pointer, md: pointer, size: var uint32): int32 {.nimcall, raises: [].}
  nbOpensslEvpCipherCtxNewHook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpCipherCtxFreeHook*: proc (ctx: pointer) {.nimcall, raises: [].}
  nbOpensslEvpAes128EcbHook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpAes128CbcHook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpAes128Cfb8Hook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpAes128OfbHook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpAes256EcbHook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpAes256CbcHook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpAes256Cfb8Hook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpAes256OfbHook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslEvpEncryptInitExHook*: proc (ctx: pointer, cipher: pointer, engine: pointer, key: pointer, iv: pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpDecryptInitExHook*: proc (ctx: pointer, cipher: pointer, engine: pointer, key: pointer, iv: pointer): int32 {.nimcall, raises: [].}
  nbOpensslEvpEncryptUpdateHook*: proc (ctx: pointer, output: pointer, outLen: var int32, input: pointer, inLen: int32): int32 {.nimcall, raises: [].}
  nbOpensslEvpEncryptFinalHook*: proc (ctx: pointer, output: pointer, outLen: var int32): int32 {.nimcall, raises: [].}
  nbOpensslEvpDecryptUpdateHook*: proc (ctx: pointer, output: pointer, outLen: var int32, input: pointer, inLen: int32): int32 {.nimcall, raises: [].}
  nbOpensslEvpDecryptFinalHook*: proc (ctx: pointer, output: pointer, outLen: var int32): int32 {.nimcall, raises: [].}
  nbOpensslBioSMemHook*: proc (): pointer {.nimcall, raises: [].}
  nbOpensslBioNewHook*: proc (bioType: pointer): pointer {.nimcall, raises: [].}
  nbOpensslBioPutsHook*: proc (bio: pointer, text: cstring): int32 {.nimcall, raises: [].}
  nbOpensslErrGetErrorHook*: proc (): uint32 {.nimcall, raises: [].}
  nbOpensslErrErrorStringHook*: proc (code: uint32, buf: cstring): cstring {.nimcall, raises: [].}
  nbOpensslPemReadBioPKCS7Hook*: proc (bio: pointer, x: pointer, cb: pointer, u: pointer): pointer {.nimcall, raises: [].}
  nbOpensslPKCS7VerifyHook*: proc (p7: pointer, certs: pointer, store: pointer, indata: pointer, output: pointer, flags: int32): int32 {.nimcall, raises: [].}
  nbOpensslObjObj2nidHook*: proc (obj: pointer): int32 {.nimcall, raises: [].}
  nbOpensslPkcs7TypeHook*: proc (p7: pointer): pointer {.nimcall, raises: [].}
  nbOpensslPkcs7ContentHook*: proc (p7: pointer, signedAndEnveloped: bool, length: var int32, data: var pointer) {.nimcall, raises: [].}

proc opensslAddAllAlgorithmsNoconf*() {.raises: [].} =
  if nbOpensslAddAllAlgorithmsNoconfHook.isNil:
    stubHit("OPENSSL_add_all_algorithms_noconf")
    return
  nbOpensslAddAllAlgorithmsNoconfHook()

proc opensslAddAllDigests*() {.raises: [].} =
  if nbOpensslAddAllDigestsHook.isNil:
    stubHit("OpenSSL_add_all_digests")
    return
  nbOpensslAddAllDigestsHook()

proc opensslErrLoadEvpStrings*() {.raises: [].} =
  if nbOpensslErrLoadEvpStringsHook.isNil:
    stubHit("ERR_load_EVP_strings")
    return
  nbOpensslErrLoadEvpStringsHook()

proc opensslErrLoadCryptoStrings*() {.raises: [].} =
  if nbOpensslErrLoadCryptoStringsHook.isNil:
    stubHit("ERR_load_CRYPTO_strings")
    return
  nbOpensslErrLoadCryptoStringsHook()

proc opensslErrLoadPKCS7Strings*() {.raises: [].} =
  if nbOpensslErrLoadPKCS7StringsHook.isNil:
    stubHit("ERR_load_PKCS7_strings")
    return
  nbOpensslErrLoadPKCS7StringsHook()

proc opensslEvpCleanup*() {.raises: [].} =
  if nbOpensslEvpCleanupHook.isNil:
    stubHit("EVP_cleanup")
    return
  nbOpensslEvpCleanupHook()

proc opensslD2iAutoPrivateKey*(a: pointer, pp: var pointer, length: int32): pointer {.raises: [].} =
  if nbOpensslD2iAutoPrivateKeyHook.isNil:
    stubHit("d2i_AutoPrivateKey")
    return nil
  nbOpensslD2iAutoPrivateKeyHook(a, pp, length)

proc opensslD2iPubkey*(a: pointer, pp: var pointer, length: int32): pointer {.raises: [].} =
  if nbOpensslD2iPubkeyHook.isNil:
    stubHit("d2i_PUBKEY")
    return nil
  nbOpensslD2iPubkeyHook(a, pp, length)

proc opensslD2iEcPubkey*(a: pointer, pp: var pointer, length: int32): pointer {.raises: [].} =
  if nbOpensslD2iEcPubkeyHook.isNil:
    stubHit("d2i_EC_PUBKEY")
    return nil
  nbOpensslD2iEcPubkeyHook(a, pp, length)

proc opensslI2dPubkey*(pkey: pointer, pp: ptr pointer): int32 {.raises: [].} =
  if nbOpensslI2dPubkeyHook.isNil:
    stubHit("i2d_PUBKEY")
    return 0
  nbOpensslI2dPubkeyHook(pkey, pp)

proc opensslI2dEcPubkey*(eckey: pointer, pp: ptr pointer): int32 {.raises: [].} =
  if nbOpensslI2dEcPubkeyHook.isNil:
    stubHit("i2d_EC_PUBKEY")
    return 0
  nbOpensslI2dEcPubkeyHook(eckey, pp)

proc opensslI2dPrivateKey*(pkey: pointer, pp: ptr pointer): int32 {.raises: [].} =
  if nbOpensslI2dPrivateKeyHook.isNil:
    stubHit("i2d_PrivateKey")
    return 0
  nbOpensslI2dPrivateKeyHook(pkey, pp)

proc opensslEvpPkeyNew*(): pointer {.raises: [].} =
  if nbOpensslEvpPkeyNewHook.isNil:
    stubHit("EVP_PKEY_new")
    return nil
  nbOpensslEvpPkeyNewHook()

proc opensslEvpPkeyFree*(pkey: pointer) {.raises: [].} =
  if nbOpensslEvpPkeyFreeHook.isNil:
    stubHit("EVP_PKEY_free")
    return
  nbOpensslEvpPkeyFreeHook(pkey)

proc opensslEvpPkeyAssign*(pkey: pointer, keyType: int32, key: pointer): int32 {.raises: [].} =
  if nbOpensslEvpPkeyAssignHook.isNil:
    stubHit("EVP_PKEY_assign")
    return 0
  nbOpensslEvpPkeyAssignHook(pkey, keyType, key)

proc opensslEvpPkeyGet1EcKey*(pkey: pointer): pointer {.raises: [].} =
  if nbOpensslEvpPkeyGet1EcKeyHook.isNil:
    stubHit("EVP_PKEY_get1_EC_KEY")
    return nil
  nbOpensslEvpPkeyGet1EcKeyHook(pkey)

proc opensslEcKeySetAsn1Flag*(eckey: pointer, flag: int32) {.raises: [].} =
  if nbOpensslEcKeySetAsn1FlagHook.isNil:
    stubHit("EC_KEY_set_asn1_flag")
    return
  nbOpensslEcKeySetAsn1FlagHook(eckey, flag)

proc opensslEcKeyFree*(eckey: pointer) {.raises: [].} =
  if nbOpensslEcKeyFreeHook.isNil:
    stubHit("EC_KEY_free")
    return
  nbOpensslEcKeyFreeHook(eckey)

proc opensslEvpPkeyCtxNew*(pkey: pointer, engine: pointer): pointer {.raises: [].} =
  if nbOpensslEvpPkeyCtxNewHook.isNil:
    stubHit("EVP_PKEY_CTX_new")
    return nil
  nbOpensslEvpPkeyCtxNewHook(pkey, engine)

proc opensslEvpPkeyCtxNewId*(id: int32, engine: pointer): pointer {.raises: [].} =
  if nbOpensslEvpPkeyCtxNewIdHook.isNil:
    stubHit("EVP_PKEY_CTX_new_id")
    return nil
  nbOpensslEvpPkeyCtxNewIdHook(id, engine)

proc opensslEvpPkeyCtxFree*(ctx: pointer) {.raises: [].} =
  if nbOpensslEvpPkeyCtxFreeHook.isNil:
    stubHit("EVP_PKEY_CTX_free")
    return
  nbOpensslEvpPkeyCtxFreeHook(ctx)

proc opensslEvpPkeyCtxCtrl*(ctx: pointer, keyType: int32, opType: int32, cmd: int32, p1: int32, p2: pointer): int32 {.raises: [].} =
  if nbOpensslEvpPkeyCtxCtrlHook.isNil:
    stubHit("EVP_PKEY_CTX_ctrl")
    return 0
  nbOpensslEvpPkeyCtxCtrlHook(ctx, keyType, opType, cmd, p1, p2)

proc opensslEvpPkeyEncryptInit*(ctx: pointer): int32 {.raises: [].} =
  if nbOpensslEvpPkeyEncryptInitHook.isNil:
    stubHit("EVP_PKEY_encrypt_init")
    return 0
  nbOpensslEvpPkeyEncryptInitHook(ctx)

proc opensslEvpPkeyEncrypt*(ctx: pointer, output: pointer, outLen: var uint32, input: pointer, inLen: uint32): int32 {.raises: [].} =
  if nbOpensslEvpPkeyEncryptHook.isNil:
    stubHit("EVP_PKEY_encrypt")
    return 0
  nbOpensslEvpPkeyEncryptHook(ctx, output, outLen, input, inLen)

proc opensslEvpPkeyDecryptInit*(ctx: pointer): int32 {.raises: [].} =
  if nbOpensslEvpPkeyDecryptInitHook.isNil:
    stubHit("EVP_PKEY_decrypt_init")
    return 0
  nbOpensslEvpPkeyDecryptInitHook(ctx)

proc opensslEvpPkeyDecrypt*(ctx: pointer, output: pointer, outLen: var uint32, input: pointer, inLen: uint32): int32 {.raises: [].} =
  if nbOpensslEvpPkeyDecryptHook.isNil:
    stubHit("EVP_PKEY_decrypt")
    return 0
  nbOpensslEvpPkeyDecryptHook(ctx, output, outLen, input, inLen)

proc opensslEvpPkeyParamgenInit*(ctx: pointer): int32 {.raises: [].} =
  if nbOpensslEvpPkeyParamgenInitHook.isNil:
    stubHit("EVP_PKEY_paramgen_init")
    return 0
  nbOpensslEvpPkeyParamgenInitHook(ctx)

proc opensslEvpPkeyParamgen*(ctx: pointer, ppkey: var pointer): int32 {.raises: [].} =
  if nbOpensslEvpPkeyParamgenHook.isNil:
    stubHit("EVP_PKEY_paramgen")
    return 0
  nbOpensslEvpPkeyParamgenHook(ctx, ppkey)

proc opensslEvpPkeyKeygenInit*(ctx: pointer): int32 {.raises: [].} =
  if nbOpensslEvpPkeyKeygenInitHook.isNil:
    stubHit("EVP_PKEY_keygen_init")
    return 0
  nbOpensslEvpPkeyKeygenInitHook(ctx)

proc opensslEvpPkeyKeygen*(ctx: pointer, ppkey: var pointer): int32 {.raises: [].} =
  if nbOpensslEvpPkeyKeygenHook.isNil:
    stubHit("EVP_PKEY_keygen")
    return 0
  nbOpensslEvpPkeyKeygenHook(ctx, ppkey)

proc opensslEvpPkeyDeriveInit*(ctx: pointer): int32 {.raises: [].} =
  if nbOpensslEvpPkeyDeriveInitHook.isNil:
    stubHit("EVP_PKEY_derive_init")
    return 0
  nbOpensslEvpPkeyDeriveInitHook(ctx)

proc opensslEvpPkeyDeriveSetPeer*(ctx: pointer, peer: pointer): int32 {.raises: [].} =
  if nbOpensslEvpPkeyDeriveSetPeerHook.isNil:
    stubHit("EVP_PKEY_derive_set_peer")
    return 0
  nbOpensslEvpPkeyDeriveSetPeerHook(ctx, peer)

proc opensslEvpPkeyDerive*(ctx: pointer, key: pointer, keyLen: var uint32): int32 {.raises: [].} =
  if nbOpensslEvpPkeyDeriveHook.isNil:
    stubHit("EVP_PKEY_derive")
    return 0
  nbOpensslEvpPkeyDeriveHook(ctx, key, keyLen)

proc opensslEvpPkeySignInit*(ctx: pointer): int32 {.raises: [].} =
  if nbOpensslEvpPkeySignInitHook.isNil:
    stubHit("EVP_PKEY_sign_init")
    return 0
  nbOpensslEvpPkeySignInitHook(ctx)

proc opensslEvpPkeySign*(ctx: pointer, sig: pointer, sigLen: var uint32, tbs: pointer, tbsLen: uint32): int32 {.raises: [].} =
  if nbOpensslEvpPkeySignHook.isNil:
    stubHit("EVP_PKEY_sign")
    return 0
  nbOpensslEvpPkeySignHook(ctx, sig, sigLen, tbs, tbsLen)

proc opensslEvpPkeyVerifyInit*(ctx: pointer): int32 {.raises: [].} =
  if nbOpensslEvpPkeyVerifyInitHook.isNil:
    stubHit("EVP_PKEY_verify_init")
    return 0
  nbOpensslEvpPkeyVerifyInitHook(ctx)

proc opensslEvpPkeyVerify*(ctx: pointer, sig: pointer, sigLen: uint32, tbs: pointer, tbsLen: uint32): int32 {.raises: [].} =
  if nbOpensslEvpPkeyVerifyHook.isNil:
    stubHit("EVP_PKEY_verify")
    return 0
  nbOpensslEvpPkeyVerifyHook(ctx, sig, sigLen, tbs, tbsLen)

proc opensslEvpMd5*(): pointer {.raises: [].} =
  if nbOpensslEvpMd5Hook.isNil:
    stubHit("EVP_md5")
    return nil
  nbOpensslEvpMd5Hook()

proc opensslEvpSha1*(): pointer {.raises: [].} =
  if nbOpensslEvpSha1Hook.isNil:
    stubHit("EVP_sha1")
    return nil
  nbOpensslEvpSha1Hook()

proc opensslEvpSha256*(): pointer {.raises: [].} =
  if nbOpensslEvpSha256Hook.isNil:
    stubHit("EVP_sha256")
    return nil
  nbOpensslEvpSha256Hook()

proc opensslEvpSha384*(): pointer {.raises: [].} =
  if nbOpensslEvpSha384Hook.isNil:
    stubHit("EVP_sha384")
    return nil
  nbOpensslEvpSha384Hook()

proc opensslEvpSha512*(): pointer {.raises: [].} =
  if nbOpensslEvpSha512Hook.isNil:
    stubHit("EVP_sha512")
    return nil
  nbOpensslEvpSha512Hook()

proc opensslObjNid2sn*(n: int32): cstring {.raises: [].} =
  if nbOpensslObjNid2snHook.isNil:
    stubHit("OBJ_nid2sn")
    return nil
  nbOpensslObjNid2snHook(n)

proc opensslEvpGetDigestbyname*(name: cstring): pointer {.raises: [].} =
  if nbOpensslEvpGetDigestbynameHook.isNil:
    stubHit("EVP_get_digestbyname")
    return nil
  nbOpensslEvpGetDigestbynameHook(name)

proc opensslEvpMdCtxCreate*(): pointer {.raises: [].} =
  if nbOpensslEvpMdCtxCreateHook.isNil:
    stubHit("EVP_MD_CTX_create")
    return nil
  nbOpensslEvpMdCtxCreateHook()

proc opensslEvpDigestInitEx*(ctx: pointer, md: pointer, engine: pointer): int32 {.raises: [].} =
  if nbOpensslEvpDigestInitExHook.isNil:
    stubHit("EVP_DigestInit_ex")
    return 0
  nbOpensslEvpDigestInitExHook(ctx, md, engine)

proc opensslEvpMdCtxDestroy*(ctx: pointer) {.raises: [].} =
  if nbOpensslEvpMdCtxDestroyHook.isNil:
    stubHit("EVP_MD_CTX_destroy")
    return
  nbOpensslEvpMdCtxDestroyHook(ctx)

proc opensslEvpDigestUpdate*(ctx: pointer, data: pointer, count: uint32): int32 {.raises: [].} =
  if nbOpensslEvpDigestUpdateHook.isNil:
    stubHit("EVP_DigestUpdate")
    return 0
  nbOpensslEvpDigestUpdateHook(ctx, data, count)

proc opensslEvpMdCtxMd*(ctx: pointer): pointer {.raises: [].} =
  if nbOpensslEvpMdCtxMdHook.isNil:
    stubHit("EVP_MD_CTX_md")
    return nil
  nbOpensslEvpMdCtxMdHook(ctx)

proc opensslEvpMdSize*(md: pointer): int32 {.raises: [].} =
  if nbOpensslEvpMdSizeHook.isNil:
    stubHit("EVP_MD_size")
    return 0
  nbOpensslEvpMdSizeHook(md)

proc opensslEvpDigestFinalEx*(ctx: pointer, md: pointer, size: var uint32): int32 {.raises: [].} =
  if nbOpensslEvpDigestFinalExHook.isNil:
    stubHit("EVP_DigestFinal_ex")
    return 0
  nbOpensslEvpDigestFinalExHook(ctx, md, size)

proc opensslEvpCipherCtxNew*(): pointer {.raises: [].} =
  if nbOpensslEvpCipherCtxNewHook.isNil:
    stubHit("EVP_CIPHER_CTX_new")
    return nil
  nbOpensslEvpCipherCtxNewHook()

proc opensslEvpCipherCtxFree*(ctx: pointer) {.raises: [].} =
  if nbOpensslEvpCipherCtxFreeHook.isNil:
    stubHit("EVP_CIPHER_CTX_free")
    return
  nbOpensslEvpCipherCtxFreeHook(ctx)

proc opensslEvpAes128Ecb*(): pointer {.raises: [].} =
  if nbOpensslEvpAes128EcbHook.isNil:
    stubHit("EVP_aes_128_ecb")
    return nil
  nbOpensslEvpAes128EcbHook()

proc opensslEvpAes128Cbc*(): pointer {.raises: [].} =
  if nbOpensslEvpAes128CbcHook.isNil:
    stubHit("EVP_aes_128_cbc")
    return nil
  nbOpensslEvpAes128CbcHook()

proc opensslEvpAes128Cfb8*(): pointer {.raises: [].} =
  if nbOpensslEvpAes128Cfb8Hook.isNil:
    stubHit("EVP_aes_128_cfb8")
    return nil
  nbOpensslEvpAes128Cfb8Hook()

proc opensslEvpAes128Ofb*(): pointer {.raises: [].} =
  if nbOpensslEvpAes128OfbHook.isNil:
    stubHit("EVP_aes_128_ofb")
    return nil
  nbOpensslEvpAes128OfbHook()

proc opensslEvpAes256Ecb*(): pointer {.raises: [].} =
  if nbOpensslEvpAes256EcbHook.isNil:
    stubHit("EVP_aes_256_ecb")
    return nil
  nbOpensslEvpAes256EcbHook()

proc opensslEvpAes256Cbc*(): pointer {.raises: [].} =
  if nbOpensslEvpAes256CbcHook.isNil:
    stubHit("EVP_aes_256_cbc")
    return nil
  nbOpensslEvpAes256CbcHook()

proc opensslEvpAes256Cfb8*(): pointer {.raises: [].} =
  if nbOpensslEvpAes256Cfb8Hook.isNil:
    stubHit("EVP_aes_256_cfb8")
    return nil
  nbOpensslEvpAes256Cfb8Hook()

proc opensslEvpAes256Ofb*(): pointer {.raises: [].} =
  if nbOpensslEvpAes256OfbHook.isNil:
    stubHit("EVP_aes_256_ofb")
    return nil
  nbOpensslEvpAes256OfbHook()

proc opensslEvpEncryptInitEx*(ctx: pointer, cipher: pointer, engine: pointer, key: pointer, iv: pointer): int32 {.raises: [].} =
  if nbOpensslEvpEncryptInitExHook.isNil:
    stubHit("EVP_EncryptInit_ex")
    return 0
  nbOpensslEvpEncryptInitExHook(ctx, cipher, engine, key, iv)

proc opensslEvpDecryptInitEx*(ctx: pointer, cipher: pointer, engine: pointer, key: pointer, iv: pointer): int32 {.raises: [].} =
  if nbOpensslEvpDecryptInitExHook.isNil:
    stubHit("EVP_DecryptInit_ex")
    return 0
  nbOpensslEvpDecryptInitExHook(ctx, cipher, engine, key, iv)

proc opensslEvpEncryptUpdate*(ctx: pointer, output: pointer, outLen: var int32, input: pointer, inLen: int32): int32 {.raises: [].} =
  if nbOpensslEvpEncryptUpdateHook.isNil:
    stubHit("EVP_EncryptUpdate")
    return 0
  nbOpensslEvpEncryptUpdateHook(ctx, output, outLen, input, inLen)

proc opensslEvpEncryptFinal*(ctx: pointer, output: pointer, outLen: var int32): int32 {.raises: [].} =
  if nbOpensslEvpEncryptFinalHook.isNil:
    stubHit("EVP_EncryptFinal")
    return 0
  nbOpensslEvpEncryptFinalHook(ctx, output, outLen)

proc opensslEvpDecryptUpdate*(ctx: pointer, output: pointer, outLen: var int32, input: pointer, inLen: int32): int32 {.raises: [].} =
  if nbOpensslEvpDecryptUpdateHook.isNil:
    stubHit("EVP_DecryptUpdate")
    return 0
  nbOpensslEvpDecryptUpdateHook(ctx, output, outLen, input, inLen)

proc opensslEvpDecryptFinal*(ctx: pointer, output: pointer, outLen: var int32): int32 {.raises: [].} =
  if nbOpensslEvpDecryptFinalHook.isNil:
    stubHit("EVP_DecryptFinal")
    return 0
  nbOpensslEvpDecryptFinalHook(ctx, output, outLen)

proc opensslBioSMem*(): pointer {.raises: [].} =
  if nbOpensslBioSMemHook.isNil:
    stubHit("BIO_s_mem")
    return nil
  nbOpensslBioSMemHook()

proc opensslBioNew*(bioType: pointer): pointer {.raises: [].} =
  if nbOpensslBioNewHook.isNil:
    stubHit("BIO_new")
    return nil
  nbOpensslBioNewHook(bioType)

proc opensslBioPuts*(bio: pointer, text: cstring): int32 {.raises: [].} =
  if nbOpensslBioPutsHook.isNil:
    stubHit("BIO_puts")
    return 0
  nbOpensslBioPutsHook(bio, text)

proc opensslErrGetError*(): uint32 {.raises: [].} =
  if nbOpensslErrGetErrorHook.isNil:
    stubHit("ERR_get_error")
    return 0
  nbOpensslErrGetErrorHook()

proc opensslErrErrorString*(code: uint32, buf: cstring): cstring {.raises: [].} =
  if nbOpensslErrErrorStringHook.isNil:
    stubHit("ERR_error_string")
    return nil
  nbOpensslErrErrorStringHook(code, buf)

proc opensslPemReadBioPKCS7*(bio: pointer, x: pointer, cb: pointer, u: pointer): pointer {.raises: [].} =
  if nbOpensslPemReadBioPKCS7Hook.isNil:
    stubHit("PEM_read_bio_PKCS7")
    return nil
  nbOpensslPemReadBioPKCS7Hook(bio, x, cb, u)

proc opensslPKCS7Verify*(p7: pointer, certs: pointer, store: pointer, indata: pointer, output: pointer, flags: int32): int32 {.raises: [].} =
  if nbOpensslPKCS7VerifyHook.isNil:
    stubHit("PKCS7_verify")
    return 0
  nbOpensslPKCS7VerifyHook(p7, certs, store, indata, output, flags)

proc opensslObjObj2nid*(obj: pointer): int32 {.raises: [].} =
  if nbOpensslObjObj2nidHook.isNil:
    stubHit("OBJ_obj2nid")
    return 0
  nbOpensslObjObj2nidHook(obj)

proc opensslPkcs7Type*(p7: pointer): pointer {.raises: [].} =
  if nbOpensslPkcs7TypeHook.isNil:
    stubHit("inline read of p7->type")
    return nil
  nbOpensslPkcs7TypeHook(p7)

proc opensslPkcs7Content*(p7: pointer, signedAndEnveloped: bool, length: var int32, data: var pointer) {.raises: [].} =
  if nbOpensslPkcs7ContentHook.isNil:
    stubHit("inline read of the content octet string of a pkcs7 object, length and data, the signedAndEnveloped form reads the state word of the contents as the string pointer")
    return
  nbOpensslPkcs7ContentHook(p7, signedAndEnveloped, length, data)

var
  nbStdioFopenHook*: proc (path: string, mode: string): ptr SFILE {.nimcall, raises: [].}
  nbStdioFcloseHook*: proc (file: ptr SFILE): int32 {.nimcall, raises: [].}
  nbStdioFreadHook*: proc (dst: pointer, size: uint32, count: uint32, file: ptr SFILE): uint32 {.nimcall, raises: [].}
  nbStdioFwriteHook*: proc (src: pointer, size: uint32, count: uint32, file: ptr SFILE): uint32 {.nimcall, raises: [].}
  nbStdioFseekHook*: proc (file: ptr SFILE, offset: int32, origin: int32): int32 {.nimcall, raises: [].}
  nbStdioFtellHook*: proc (file: ptr SFILE): int32 {.nimcall, raises: [].}
  nbStdioRewindHook*: proc (file: ptr SFILE) {.nimcall, raises: [].}
  nbStdioFgetsHook*: proc (file: ptr SFILE, size: int32, line: var string): bool {.nimcall, raises: [].}
  nbStdioFprintfHook*: proc (file: ptr SFILE, text: string): int32 {.nimcall, raises: [].}
  nbStdioRemoveHook*: proc (path: string): int32 {.nimcall, raises: [].}
  nbStdioRenameHook*: proc (source: string, target: string): int32 {.nimcall, raises: [].}
  nbStdioMkdirHook*: proc (path: string, mode: uint32): int32 {.nimcall, raises: [].}
  nbStdioRmdirHook*: proc (path: string): int32 {.nimcall, raises: [].}
  nbStdioAccessHook*: proc (path: string, mode: int32): int32 {.nimcall, raises: [].}
  nbStdioStatHook*: proc (path: string, stat: var McFileStat): int32 {.nimcall, raises: [].}
  nbStdioOpendirHook*: proc (path: string): pointer {.nimcall, raises: [].}
  nbStdioReaddirHook*: proc (dir: pointer, name: var string): bool {.nimcall, raises: [].}
  nbStdioClosedirHook*: proc (dir: pointer): int32 {.nimcall, raises: [].}
  nbFstreamWriteTextHook*: proc (path: string, text: string): bool {.nimcall, raises: [].}
  nbFstreamCopyFileHook*: proc (source: string, target: string): bool {.nimcall, raises: [].}
  nbAssetManagerOfActivityHook*: proc (activity: pointer): pointer {.nimcall, raises: [].}
  nbAssetOpenHook*: proc (manager: pointer, path: string, mode: int32): pointer {.nimcall, raises: [].}
  nbAssetCloseHook*: proc (asset: pointer) {.nimcall, raises: [].}
  nbAssetGetLengthHook*: proc (asset: pointer): int32 {.nimcall, raises: [].}
  nbAssetGetBufferHook*: proc (asset: pointer): pointer {.nimcall, raises: [].}
  nbAssetReadHook*: proc (asset: pointer, dst: pointer, count: uint32): int32 {.nimcall, raises: [].}
  nbAssetSeek64Hook*: proc (asset: pointer, offset: int64, origin: int32): int64 {.nimcall, raises: [].}
  nbAssetGetLength64Hook*: proc (asset: pointer): int64 {.nimcall, raises: [].}
  nbAssetGetRemainingLength64Hook*: proc (asset: pointer): int64 {.nimcall, raises: [].}
  nbAssetOpenDirHook*: proc (manager: pointer, path: string): pointer {.nimcall, raises: [].}
  nbAssetDirNextFileNameHook*: proc (dir: pointer, name: var string): bool {.nimcall, raises: [].}
  nbAssetDirCloseHook*: proc (dir: pointer) {.nimcall, raises: [].}
  nbUnzOpen64Hook*: proc (path: string, fileFuncs: pointer): pointer {.nimcall, raises: [].}
  nbUnzLocateFileHook*: proc (zip: pointer, name: string, caseSensitivity: int32): int32 {.nimcall, raises: [].}
  nbUnzOpenCurrentFileHook*: proc (zip: pointer): int32 {.nimcall, raises: [].}
  nbUnzReadCurrentFileHook*: proc (zip: pointer, dst: pointer, size: uint32): int32 {.nimcall, raises: [].}
  nbUnzCloseCurrentFileHook*: proc (zip: pointer): int32 {.nimcall, raises: [].}
  nbUnzCloseHook*: proc (zip: pointer): int32 {.nimcall, raises: [].}

proc stdioFopen*(path: string, mode: string): ptr SFILE {.raises: [].} =
  if nbStdioFopenHook.isNil:
    stubHit("fopen")
    return nil
  nbStdioFopenHook(path, mode)

proc stdioFclose*(file: ptr SFILE): int32 {.raises: [].} =
  if nbStdioFcloseHook.isNil:
    stubHit("fclose")
    return -1
  nbStdioFcloseHook(file)

proc stdioFread*(dst: pointer, size: uint32, count: uint32, file: ptr SFILE): uint32 {.raises: [].} =
  if nbStdioFreadHook.isNil:
    stubHit("fread")
    return 0'u32
  nbStdioFreadHook(dst, size, count, file)

proc stdioFwrite*(src: pointer, size: uint32, count: uint32, file: ptr SFILE): uint32 {.raises: [].} =
  if nbStdioFwriteHook.isNil:
    stubHit("fwrite")
    return 0'u32
  nbStdioFwriteHook(src, size, count, file)

proc stdioFseek*(file: ptr SFILE, offset: int32, origin: int32): int32 {.raises: [].} =
  if nbStdioFseekHook.isNil:
    stubHit("fseek")
    return -1
  nbStdioFseekHook(file, offset, origin)

proc stdioFtell*(file: ptr SFILE): int32 {.raises: [].} =
  if nbStdioFtellHook.isNil:
    stubHit("ftell")
    return -1
  nbStdioFtellHook(file)

proc stdioRewind*(file: ptr SFILE) {.raises: [].} =
  if nbStdioRewindHook.isNil:
    stubHit("rewind")
  else:
    nbStdioRewindHook(file)

proc stdioFgets*(file: ptr SFILE, size: int32, line: var string): bool {.raises: [].} =
  if nbStdioFgetsHook.isNil:
    stubHit("fgets")
    return false
  nbStdioFgetsHook(file, size, line)

proc stdioFprintf*(file: ptr SFILE, text: string): int32 {.raises: [].} =
  if nbStdioFprintfHook.isNil:
    stubHit("fprintf")
    return -1
  nbStdioFprintfHook(file, text)

proc stdioRemove*(path: string): int32 {.raises: [].} =
  if nbStdioRemoveHook.isNil:
    stubHit("remove")
    return -1
  nbStdioRemoveHook(path)

proc stdioRename*(source: string, target: string): int32 {.raises: [].} =
  if nbStdioRenameHook.isNil:
    stubHit("rename")
    return -1
  nbStdioRenameHook(source, target)

proc stdioMkdir*(path: string, mode: uint32): int32 {.raises: [].} =
  if nbStdioMkdirHook.isNil:
    stubHit("mkdir")
    return -1
  nbStdioMkdirHook(path, mode)

proc stdioRmdir*(path: string): int32 {.raises: [].} =
  if nbStdioRmdirHook.isNil:
    stubHit("rmdir")
    return -1
  nbStdioRmdirHook(path)

proc stdioAccess*(path: string, mode: int32): int32 {.raises: [].} =
  if nbStdioAccessHook.isNil:
    stubHit("access")
    return -1
  nbStdioAccessHook(path, mode)

proc stdioStat*(path: string, stat: var McFileStat): int32 {.raises: [].} =
  if nbStdioStatHook.isNil:
    stubHit("stat")
    return -1
  nbStdioStatHook(path, stat)

proc stdioOpendir*(path: string): pointer {.raises: [].} =
  if nbStdioOpendirHook.isNil:
    stubHit("opendir")
    return nil
  nbStdioOpendirHook(path)

proc stdioReaddir*(dir: pointer, name: var string): bool {.raises: [].} =
  if nbStdioReaddirHook.isNil:
    stubHit("readdir")
    return false
  nbStdioReaddirHook(dir, name)

proc stdioClosedir*(dir: pointer): int32 {.raises: [].} =
  if nbStdioClosedirHook.isNil:
    stubHit("closedir")
    return -1
  nbStdioClosedirHook(dir)

proc fstreamWriteText*(path: string, text: string): bool {.raises: [].} =
  if nbFstreamWriteTextHook.isNil:
    stubHit("std::ofstream open trunc and write")
    return false
  nbFstreamWriteTextHook(path, text)

proc fstreamCopyFile*(source: string, target: string): bool {.raises: [].} =
  if nbFstreamCopyFileHook.isNil:
    stubHit("std::ifstream copied into std::ofstream")
    return false
  nbFstreamCopyFileHook(source, target)

proc assetManagerOfActivity*(activity: pointer): pointer {.raises: [].} =
  if nbAssetManagerOfActivityHook.isNil:
    stubHit("ANativeActivity assetManager field at 0x20")
    return nil
  nbAssetManagerOfActivityHook(activity)

proc assetOpen*(manager: pointer, path: string, mode: int32): pointer {.raises: [].} =
  if nbAssetOpenHook.isNil:
    stubHit("AAssetManager_open")
    return nil
  nbAssetOpenHook(manager, path, mode)

proc assetClose*(asset: pointer) {.raises: [].} =
  if nbAssetCloseHook.isNil:
    stubHit("AAsset_close")
  else:
    nbAssetCloseHook(asset)

proc assetGetLength*(asset: pointer): int32 {.raises: [].} =
  if nbAssetGetLengthHook.isNil:
    stubHit("AAsset_getLength")
    return 0
  nbAssetGetLengthHook(asset)

proc assetGetBuffer*(asset: pointer): pointer {.raises: [].} =
  if nbAssetGetBufferHook.isNil:
    stubHit("AAsset_getBuffer")
    return nil
  nbAssetGetBufferHook(asset)

proc assetRead*(asset: pointer, dst: pointer, count: uint32): int32 {.raises: [].} =
  if nbAssetReadHook.isNil:
    stubHit("AAsset_read")
    return -1
  nbAssetReadHook(asset, dst, count)

proc assetSeek64*(asset: pointer, offset: int64, origin: int32): int64 {.raises: [].} =
  if nbAssetSeek64Hook.isNil:
    stubHit("AAsset_seek64")
    return -1'i64
  nbAssetSeek64Hook(asset, offset, origin)

proc assetGetLength64*(asset: pointer): int64 {.raises: [].} =
  if nbAssetGetLength64Hook.isNil:
    stubHit("AAsset_getLength64")
    return 0'i64
  nbAssetGetLength64Hook(asset)

proc assetGetRemainingLength64*(asset: pointer): int64 {.raises: [].} =
  if nbAssetGetRemainingLength64Hook.isNil:
    stubHit("AAsset_getRemainingLength64")
    return 0'i64
  nbAssetGetRemainingLength64Hook(asset)

proc assetOpenDir*(manager: pointer, path: string): pointer {.raises: [].} =
  if nbAssetOpenDirHook.isNil:
    stubHit("AAssetManager_openDir")
    return nil
  nbAssetOpenDirHook(manager, path)

proc assetDirNextFileName*(dir: pointer, name: var string): bool {.raises: [].} =
  if nbAssetDirNextFileNameHook.isNil:
    stubHit("AAssetDir_getNextFileName")
    return false
  nbAssetDirNextFileNameHook(dir, name)

proc assetDirClose*(dir: pointer) {.raises: [].} =
  if nbAssetDirCloseHook.isNil:
    stubHit("AAssetDir_close")
  else:
    nbAssetDirCloseHook(dir)

proc unzOpen64*(path: string, fileFuncs: pointer): pointer {.raises: [].} =
  if nbUnzOpen64Hook.isNil:
    stubHit("unzOpen64")
    return nil
  nbUnzOpen64Hook(path, fileFuncs)

proc unzLocateFile*(zip: pointer, name: string, caseSensitivity: int32): int32 {.raises: [].} =
  if nbUnzLocateFileHook.isNil:
    stubHit("unzLocateFile")
    return -1
  nbUnzLocateFileHook(zip, name, caseSensitivity)

proc unzOpenCurrentFile*(zip: pointer): int32 {.raises: [].} =
  if nbUnzOpenCurrentFileHook.isNil:
    stubHit("unzOpenCurrentFile")
    return -1
  nbUnzOpenCurrentFileHook(zip)

proc unzReadCurrentFile*(zip: pointer, dst: pointer, size: uint32): int32 {.raises: [].} =
  if nbUnzReadCurrentFileHook.isNil:
    stubHit("unzReadCurrentFile")
    return -1
  nbUnzReadCurrentFileHook(zip, dst, size)

proc unzCloseCurrentFile*(zip: pointer): int32 {.raises: [].} =
  if nbUnzCloseCurrentFileHook.isNil:
    stubHit("unzCloseCurrentFile")
    return -1
  nbUnzCloseCurrentFileHook(zip)

proc unzClose*(zip: pointer): int32 {.raises: [].} =
  if nbUnzCloseHook.isNil:
    stubHit("unzClose")
    return -1
  nbUnzCloseHook(zip)

var
  nbStdioFeofHook*: proc (file: ptr SFILE): int32 {.nimcall, raises: [].}
  nbZipOpen64Hook*: proc (path: string, append: int32): pointer {.nimcall, raises: [].}
  nbZipOpenNewFileInZip364Hook*: proc (zip: pointer, name: string, info: ZipFileInfo, compressionMethod: int32, level: int32, raw: int32, windowBits: int32, memLevel: int32, strategy: int32, password: string, crcForCrypting: uint32, zip64: int32): int32 {.nimcall, raises: [].}
  nbZipWriteInFileInZipHook*: proc (zip: pointer, buf: pointer, len: uint32): int32 {.nimcall, raises: [].}
  nbZipCloseFileInZipHook*: proc (zip: pointer): int32 {.nimcall, raises: [].}
  nbZipCloseHook*: proc (zip: pointer): int32 {.nimcall, raises: [].}
  nbUnzOpenHook*: proc (path: string, fileFuncs: pointer): pointer {.nimcall, raises: [].}
  nbUnzGetGlobalInfoHook*: proc (zip: pointer, numberEntry: var uint32): int32 {.nimcall, raises: [].}
  nbUnzGetCurrentFileInfoHook*: proc (zip: pointer, name: var string, nameBufSize: uint32): int32 {.nimcall, raises: [].}
  nbUnzGoToFirstFileHook*: proc (zip: pointer): int32 {.nimcall, raises: [].}
  nbUnzGoToNextFileHook*: proc (zip: pointer): int32 {.nimcall, raises: [].}
  nbUnzOpenCurrentFilePasswordHook*: proc (zip: pointer): int32 {.nimcall, raises: [].}

proc stdioFeof*(file: ptr SFILE): int32 {.raises: [].} =
  if nbStdioFeofHook.isNil:
    stubHit("feof")
    return 1
  nbStdioFeofHook(file)

proc zipOpen64*(path: string, append: int32): pointer {.raises: [].} =
  if nbZipOpen64Hook.isNil:
    stubHit("zipOpen64")
    return nil
  nbZipOpen64Hook(path, append)

proc zipOpenNewFileInZip364*(zip: pointer, name: string, info: ZipFileInfo, compressionMethod: int32, level: int32, raw: int32, windowBits: int32, memLevel: int32, strategy: int32, password: string, crcForCrypting: uint32, zip64: int32): int32 {.raises: [].} =
  if nbZipOpenNewFileInZip364Hook.isNil:
    stubHit("zipOpenNewFileInZip3_64")
    return -1
  nbZipOpenNewFileInZip364Hook(zip, name, info, compressionMethod, level, raw, windowBits, memLevel, strategy, password, crcForCrypting, zip64)

proc zipWriteInFileInZip*(zip: pointer, buf: pointer, len: uint32): int32 {.raises: [].} =
  if nbZipWriteInFileInZipHook.isNil:
    stubHit("zipWriteInFileInZip")
    return -1
  nbZipWriteInFileInZipHook(zip, buf, len)

proc zipCloseFileInZip*(zip: pointer): int32 {.raises: [].} =
  if nbZipCloseFileInZipHook.isNil:
    stubHit("zipCloseFileInZip")
    return -1
  nbZipCloseFileInZipHook(zip)

proc zipClose*(zip: pointer): int32 {.raises: [].} =
  if nbZipCloseHook.isNil:
    stubHit("zipClose")
    return -1
  nbZipCloseHook(zip)

proc unzOpen*(path: string, fileFuncs: pointer): pointer {.raises: [].} =
  if nbUnzOpenHook.isNil:
    stubHit("unzOpen")
    return nil
  nbUnzOpenHook(path, fileFuncs)

proc unzGetGlobalInfo*(zip: pointer, numberEntry: var uint32): int32 {.raises: [].} =
  if nbUnzGetGlobalInfoHook.isNil:
    stubHit("unzGetGlobalInfo")
    return -1
  nbUnzGetGlobalInfoHook(zip, numberEntry)

proc unzGetCurrentFileInfo*(zip: pointer, name: var string, nameBufSize: uint32): int32 {.raises: [].} =
  if nbUnzGetCurrentFileInfoHook.isNil:
    stubHit("unzGetCurrentFileInfo")
    return -1
  nbUnzGetCurrentFileInfoHook(zip, name, nameBufSize)

proc unzGoToFirstFile*(zip: pointer): int32 {.raises: [].} =
  if nbUnzGoToFirstFileHook.isNil:
    stubHit("unzGoToFirstFile")
    return -1
  nbUnzGoToFirstFileHook(zip)

proc unzGoToNextFile*(zip: pointer): int32 {.raises: [].} =
  if nbUnzGoToNextFileHook.isNil:
    stubHit("unzGoToNextFile")
    return -1
  nbUnzGoToNextFileHook(zip)

proc unzOpenCurrentFilePassword*(zip: pointer): int32 {.raises: [].} =
  if nbUnzOpenCurrentFilePasswordHook.isNil:
    stubHit("unzOpenCurrentFilePassword")
    return -1
  nbUnzOpenCurrentFilePasswordHook(zip)

var
  nbLibcMbstowcsHook*: proc (dst: ptr int32, src: string, n: uint32): uint32 {.nimcall, raises: [].}
  nbLibcWcstombsHook*: proc (dst: pointer, src: seq[int32], n: uint32): uint32 {.nimcall, raises: [].}

proc libcMbstowcs*(dst: ptr int32, src: string, n: uint32): uint32 {.raises: [].} =
  if nbLibcMbstowcsHook.isNil:
    stubHit("mbstowcs")
    return 0'u32
  nbLibcMbstowcsHook(dst, src, n)

proc libcWcstombs*(dst: pointer, src: seq[int32], n: uint32): uint32 {.raises: [].} =
  if nbLibcWcstombsHook.isNil:
    stubHit("wcstombs")
    return 0'u32
  nbLibcWcstombsHook(dst, src, n)

var
  nbLibcGmtimeHook*: proc (time: int32, tm: var LibcTm): bool {.nimcall, raises: [].}
  nbLibcStrftimeHook*: proc (format: string, size: uint32, tm: LibcTm): string {.nimcall, raises: [].}

proc libcGmtime*(time: int32, tm: var LibcTm): bool {.raises: [].} =
  if nbLibcGmtimeHook.isNil:
    stubHit("gmtime")
    return false
  nbLibcGmtimeHook(time, tm)

proc libcStrftime*(format: string, size: uint32, tm: LibcTm): string {.raises: [].} =
  if nbLibcStrftimeHook.isNil:
    stubHit("strftime")
    return ""
  nbLibcStrftimeHook(format, size, tm)

var
  nbFstreamOpenHook*: proc (path: string, mode: int32): pointer {.nimcall, raises: [].}
  nbFstreamRdstateHook*: proc (stream: pointer): int32 {.nimcall, raises: [].}
  nbFstreamGetlineHook*: proc (stream: pointer, delimiter: uint8, text: var string) {.nimcall, raises: [].}
  nbFstreamWriteHook*: proc (stream: pointer, text: string) {.nimcall, raises: [].}
  nbFstreamCloseHook*: proc (stream: pointer) {.nimcall, raises: [].}
  nbFstreamDestroyHook*: proc (stream: pointer) {.nimcall, raises: [].}

proc fstreamOpen*(path: string, mode: int32): pointer {.raises: [].} =
  if nbFstreamOpenHook.isNil:
    stubHit("std::fstream constructor")
    return nil
  nbFstreamOpenHook(path, mode)

proc fstreamRdstate*(stream: pointer): int32 {.raises: [].} =
  if nbFstreamRdstateHook.isNil:
    stubHit("std::ios::rdstate")
    return 4
  nbFstreamRdstateHook(stream)

proc fstreamGetline*(stream: pointer, delimiter: uint8, text: var string) {.raises: [].} =
  if nbFstreamGetlineHook.isNil:
    stubHit("std::getline")
  else:
    nbFstreamGetlineHook(stream, delimiter, text)

proc fstreamWrite*(stream: pointer, text: string) {.raises: [].} =
  if nbFstreamWriteHook.isNil:
    stubHit("std::ostream::write")
  else:
    nbFstreamWriteHook(stream, text)

proc fstreamClose*(stream: pointer) {.raises: [].} =
  if nbFstreamCloseHook.isNil:
    stubHit("std::fstream::close")
  else:
    nbFstreamCloseHook(stream)

proc fstreamDestroy*(stream: pointer) {.raises: [].} =
  if nbFstreamDestroyHook.isNil:
    stubHit("std::fstream destructor")
  else:
    nbFstreamDestroyHook(stream)

var
  nbLibcUnlinkHook*: proc (path: string): int32 {.nimcall, raises: [].}
  nbLibcChmodHook*: proc (path: string, mode: uint32): int32 {.nimcall, raises: [].}
  nbLibcUtimeHook*: proc (path: string, actime: int32, modtime: int32): int32 {.nimcall, raises: [].}
  nbLibcPutsHook*: proc (text: string): int32 {.nimcall, raises: [].}
  nbLibcStderrHook*: proc (): ptr SFILE {.nimcall, raises: [].}

proc libcUnlink*(path: string): int32 {.raises: [].} =
  if nbLibcUnlinkHook.isNil:
    stubHit("unlink")
    return -1
  nbLibcUnlinkHook(path)

proc libcChmod*(path: string, mode: uint32): int32 {.raises: [].} =
  if nbLibcChmodHook.isNil:
    stubHit("chmod")
    return -1
  nbLibcChmodHook(path, mode)

proc libcUtime*(path: string, actime: int32, modtime: int32): int32 {.raises: [].} =
  if nbLibcUtimeHook.isNil:
    stubHit("utime")
    return -1
  nbLibcUtimeHook(path, actime, modtime)

proc libcPuts*(text: string): int32 {.raises: [].} =
  if nbLibcPutsHook.isNil:
    stubHit("puts")
    return -1
  nbLibcPutsHook(text)

proc libcStderr*(): ptr SFILE {.raises: [].} =
  if nbLibcStderrHook.isNil:
    stubHit("stderr")
    return nil
  nbLibcStderrHook()

var
  nbUnzGetGlobalInfo64Hook*: proc (zip: pointer, numberEntry: var uint64): int32 {.nimcall, raises: [].}
  nbUnzGetCurrentFileInfo64Hook*: proc (zip: pointer, name: var string, nameBufSize: uint32): int32 {.nimcall, raises: [].}

proc unzGetGlobalInfo64*(zip: pointer, numberEntry: var uint64): int32 {.raises: [].} =
  if nbUnzGetGlobalInfo64Hook.isNil:
    stubHit("unzGetGlobalInfo64")
    return -1
  nbUnzGetGlobalInfo64Hook(zip, numberEntry)

proc unzGetCurrentFileInfo64*(zip: pointer, name: var string, nameBufSize: uint32): int32 {.raises: [].} =
  if nbUnzGetCurrentFileInfo64Hook.isNil:
    stubHit("unzGetCurrentFileInfo64")
    return -1
  nbUnzGetCurrentFileInfo64Hook(zip, name, nameBufSize)

var
  nbPosixOpenHook*: proc (path: string, flags: int32, mode: uint32): int32 {.nimcall, raises: [].}
  nbPosixPreadHook*: proc (fd: int32, dst: pointer, count: uint32, offset: int32): int32 {.nimcall, raises: [].}
  nbPosixMmapHook*: proc (length: uint32, prot: int32, flags: int32, fd: int32, offset: int32): pointer {.nimcall, raises: [].}
  nbPosixMunmapHook*: proc (base: pointer, length: uint32): int32 {.nimcall, raises: [].}
  nbPosixFsyncHook*: proc (fd: int32): int32 {.nimcall, raises: [].}
  nbPosixFdatasyncHook*: proc (file: ptr SFILE): int32 {.nimcall, raises: [].}
  nbPosixFcntlSetLkHook*: proc (fd: int32, lockType: int16): int32 {.nimcall, raises: [].}

proc posixOpen*(path: string, flags: int32, mode: uint32): int32 {.raises: [].} =
  if nbPosixOpenHook.isNil:
    stubHit("open")
    return -1
  nbPosixOpenHook(path, flags, mode)

proc posixPread*(fd: int32, dst: pointer, count: uint32, offset: int32): int32 {.raises: [].} =
  if nbPosixPreadHook.isNil:
    stubHit("pread")
    return -1
  nbPosixPreadHook(fd, dst, count, offset)

proc posixMmap*(length: uint32, prot: int32, flags: int32, fd: int32, offset: int32): pointer {.raises: [].} =
  if nbPosixMmapHook.isNil:
    stubHit("mmap")
    return cast[pointer](-1)
  nbPosixMmapHook(length, prot, flags, fd, offset)

proc posixMunmap*(base: pointer, length: uint32): int32 {.raises: [].} =
  if nbPosixMunmapHook.isNil:
    stubHit("munmap")
    return -1
  nbPosixMunmapHook(base, length)

proc posixFsync*(fd: int32): int32 {.raises: [].} =
  if nbPosixFsyncHook.isNil:
    stubHit("fsync")
    return -1
  nbPosixFsyncHook(fd)

proc posixFdatasync*(file: ptr SFILE): int32 {.raises: [].} =
  if nbPosixFdatasyncHook.isNil:
    stubHit("fdatasync")
    return -1
  nbPosixFdatasyncHook(file)

proc posixFcntlSetLk*(fd: int32, lockType: int16): int32 {.raises: [].} =
  if nbPosixFcntlSetLkHook.isNil:
    stubHit("fcntl")
    return -1
  nbPosixFcntlSetLkHook(fd, lockType)

var
  nbStdioFputsHook*: proc (text: cstring, file: ptr SFILE): int32 {.nimcall, raises: [].}

proc stdioFputs*(text: cstring, file: ptr SFILE): int32 {.raises: [].} =
  if nbStdioFputsHook.isNil:
    stubHit("fputs")
    return -1
  nbStdioFputsHook(text, file)

const
  nbFmodFailed* = 1'i32
var
  nbFmodSystemCreateHook*: proc (system: var pointer): int32 {.nimcall, raises: [].}
  nbFmodSystemGetVersionHook*: proc (system: pointer, version: var uint32): int32 {.nimcall, raises: [].}
  nbFmodSystemSetOutputHook*: proc (system: pointer, output: int32): int32 {.nimcall, raises: [].}
  nbFmodSystemInitHook*: proc (system: pointer, maxChannels: int32, flags: uint32, extraDriverData: pointer): int32 {.nimcall, raises: [].}
  nbFmodSystemSet3DSettingsHook*: proc (system: pointer, dopplerScale: float32, distanceFactor: float32, rolloffScale: float32): int32 {.nimcall, raises: [].}
  nbFmodSystemCreateChannelGroupHook*: proc (system: pointer, name: string, group: var pointer): int32 {.nimcall, raises: [].}
  nbFmodSystemGetMasterChannelGroupHook*: proc (system: pointer, group: var pointer): int32 {.nimcall, raises: [].}
  nbFmodChannelGroupAddGroupHook*: proc (parent: pointer, child: pointer, propagateDspClock: bool): int32 {.nimcall, raises: [].}
  nbFmodSystemGetNumDriversHook*: proc (system: pointer, count: var int32): int32 {.nimcall, raises: [].}
  nbFmodSystemGetDriverInfoHook*: proc (system: pointer, id: int32, nameLength: int32, guid: var SoundSystemGUID): int32 {.nimcall, raises: [].}
  nbFmodSystemSetDriverHook*: proc (system: pointer, id: int32): int32 {.nimcall, raises: [].}
  nbFmodSystemCloseHook*: proc (system: pointer): int32 {.nimcall, raises: [].}
  nbFmodSystemReleaseHook*: proc (system: pointer): int32 {.nimcall, raises: [].}
  nbFmodSystemMixerSuspendHook*: proc (system: pointer): int32 {.nimcall, raises: [].}
  nbFmodSystemMixerResumeHook*: proc (system: pointer): int32 {.nimcall, raises: [].}
  nbFmodSystemUpdateHook*: proc (system: pointer): int32 {.nimcall, raises: [].}
  nbFmodSystemCreateSoundHook*: proc (system: pointer, data: string, mode: uint32, length: uint32, sound: var pointer): int32 {.nimcall, raises: [].}
  nbFmodSystemCreateStreamHook*: proc (system: pointer, path: string, mode: uint32, sound: var pointer): int32 {.nimcall, raises: [].}
  nbFmodSystemPlaySoundHook*: proc (system: pointer, sound: pointer, group: pointer, paused: bool, channel: var pointer): int32 {.nimcall, raises: [].}
  nbFmodSystemGetSoftwareFormatHook*: proc (system: pointer, sampleRate: var int32): int32 {.nimcall, raises: [].}
  nbFmodSystemSet3DListenerAttributesHook*: proc (system: pointer, listener: int32, pos: Vec3, vel: Vec3, forward: Vec3, up: Vec3): int32 {.nimcall, raises: [].}
  nbFmodSoundReleaseHook*: proc (sound: pointer): int32 {.nimcall, raises: [].}
  nbFmodSoundGetTypeHook*: proc (sound: pointer, soundType: var int32): int32 {.nimcall, raises: [].}
  nbFmodSoundSetModeHook*: proc (sound: pointer, mode: uint32): int32 {.nimcall, raises: [].}
  nbFmodSoundSet3DMinMaxDistanceHook*: proc (sound: pointer, minDistance: float32, maxDistance: float32): int32 {.nimcall, raises: [].}
  nbFmodSoundGetNumSubSoundsHook*: proc (sound: pointer, count: var int32): int32 {.nimcall, raises: [].}
  nbFmodSoundGetSubSoundHook*: proc (sound: pointer, index: int32, subSound: var pointer): int32 {.nimcall, raises: [].}
  nbFmodChannelSetVolumeHook*: proc (channel: pointer, volume: float32): int32 {.nimcall, raises: [].}
  nbFmodChannelSetPitchHook*: proc (channel: pointer, pitch: float32): int32 {.nimcall, raises: [].}
  nbFmodChannelSetPausedHook*: proc (channel: pointer, paused: bool): int32 {.nimcall, raises: [].}
  nbFmodChannelSetMuteHook*: proc (channel: pointer, muted: bool): int32 {.nimcall, raises: [].}
  nbFmodChannelStopHook*: proc (channel: pointer): int32 {.nimcall, raises: [].}
  nbFmodChannelSet3DAttributesHook*: proc (channel: pointer, pos: Vec3, vel: Vec3): int32 {.nimcall, raises: [].}
  nbFmodChannelIsPlayingHook*: proc (channel: pointer, playing: var bool): int32 {.nimcall, raises: [].}
  nbFmodChannelGetDspClockHook*: proc (channel: pointer, dspClock: ptr uint64, parentClock: ptr uint64): int32 {.nimcall, raises: [].}
  nbFmodChannelAddFadePointHook*: proc (channel: pointer, dspClock: uint64, volume: float32): int32 {.nimcall, raises: [].}
  nbFmodChannelSetDelayHook*: proc (channel: pointer, startClock: uint64, endClock: uint64, stopChannels: bool): int32 {.nimcall, raises: [].}

proc fmodSystemCreate*(system: var pointer): int32 {.raises: [].} =
  if nbFmodSystemCreateHook.isNil:
    stubHit("FMOD_System_Create")
    return nbFmodFailed
  nbFmodSystemCreateHook(system)

proc fmodSystemGetVersion*(system: pointer, version: var uint32): int32 {.raises: [].} =
  if nbFmodSystemGetVersionHook.isNil:
    stubHit("FMOD::System::getVersion")
    return nbFmodFailed
  nbFmodSystemGetVersionHook(system, version)

proc fmodSystemSetOutput*(system: pointer, output: int32): int32 {.raises: [].} =
  if nbFmodSystemSetOutputHook.isNil:
    stubHit("FMOD::System::setOutput")
    return nbFmodFailed
  nbFmodSystemSetOutputHook(system, output)

proc fmodSystemInit*(system: pointer, maxChannels: int32, flags: uint32, extraDriverData: pointer): int32 {.raises: [].} =
  if nbFmodSystemInitHook.isNil:
    stubHit("FMOD::System::init")
    return nbFmodFailed
  nbFmodSystemInitHook(system, maxChannels, flags, extraDriverData)

proc fmodSystemSet3DSettings*(system: pointer, dopplerScale: float32, distanceFactor: float32, rolloffScale: float32): int32 {.raises: [].} =
  if nbFmodSystemSet3DSettingsHook.isNil:
    stubHit("FMOD::System::set3DSettings")
    return nbFmodFailed
  nbFmodSystemSet3DSettingsHook(system, dopplerScale, distanceFactor, rolloffScale)

proc fmodSystemCreateChannelGroup*(system: pointer, name: string, group: var pointer): int32 {.raises: [].} =
  if nbFmodSystemCreateChannelGroupHook.isNil:
    stubHit("FMOD::System::createChannelGroup")
    return nbFmodFailed
  nbFmodSystemCreateChannelGroupHook(system, name, group)

proc fmodSystemGetMasterChannelGroup*(system: pointer, group: var pointer): int32 {.raises: [].} =
  if nbFmodSystemGetMasterChannelGroupHook.isNil:
    stubHit("FMOD::System::getMasterChannelGroup")
    return nbFmodFailed
  nbFmodSystemGetMasterChannelGroupHook(system, group)

proc fmodChannelGroupAddGroup*(parent: pointer, child: pointer, propagateDspClock: bool): int32 {.raises: [].} =
  if nbFmodChannelGroupAddGroupHook.isNil:
    stubHit("FMOD::ChannelGroup::addGroup")
    return nbFmodFailed
  nbFmodChannelGroupAddGroupHook(parent, child, propagateDspClock)

proc fmodSystemGetNumDrivers*(system: pointer, count: var int32): int32 {.raises: [].} =
  if nbFmodSystemGetNumDriversHook.isNil:
    stubHit("FMOD::System::getNumDrivers")
    return nbFmodFailed
  nbFmodSystemGetNumDriversHook(system, count)

proc fmodSystemGetDriverInfo*(system: pointer, id: int32, nameLength: int32, guid: var SoundSystemGUID): int32 {.raises: [].} =
  if nbFmodSystemGetDriverInfoHook.isNil:
    stubHit("FMOD::System::getDriverInfo")
    return nbFmodFailed
  nbFmodSystemGetDriverInfoHook(system, id, nameLength, guid)

proc fmodSystemSetDriver*(system: pointer, id: int32): int32 {.raises: [].} =
  if nbFmodSystemSetDriverHook.isNil:
    stubHit("FMOD::System::setDriver")
    return nbFmodFailed
  nbFmodSystemSetDriverHook(system, id)

proc fmodSystemClose*(system: pointer): int32 {.raises: [].} =
  if nbFmodSystemCloseHook.isNil:
    stubHit("FMOD::System::close")
    return nbFmodFailed
  nbFmodSystemCloseHook(system)

proc fmodSystemRelease*(system: pointer): int32 {.raises: [].} =
  if nbFmodSystemReleaseHook.isNil:
    stubHit("FMOD::System::release")
    return nbFmodFailed
  nbFmodSystemReleaseHook(system)

proc fmodSystemMixerSuspend*(system: pointer): int32 {.raises: [].} =
  if nbFmodSystemMixerSuspendHook.isNil:
    stubHit("FMOD::System::mixerSuspend")
    return nbFmodFailed
  nbFmodSystemMixerSuspendHook(system)

proc fmodSystemMixerResume*(system: pointer): int32 {.raises: [].} =
  if nbFmodSystemMixerResumeHook.isNil:
    stubHit("FMOD::System::mixerResume")
    return nbFmodFailed
  nbFmodSystemMixerResumeHook(system)

proc fmodSystemUpdate*(system: pointer): int32 {.raises: [].} =
  if nbFmodSystemUpdateHook.isNil:
    stubHit("FMOD::System::update")
    return nbFmodFailed
  nbFmodSystemUpdateHook(system)

proc fmodSystemCreateSound*(system: pointer, data: string, mode: uint32, length: uint32, sound: var pointer): int32 {.raises: [].} =
  if nbFmodSystemCreateSoundHook.isNil:
    stubHit("FMOD::System::createSound")
    return nbFmodFailed
  nbFmodSystemCreateSoundHook(system, data, mode, length, sound)

proc fmodSystemCreateStream*(system: pointer, path: string, mode: uint32, sound: var pointer): int32 {.raises: [].} =
  if nbFmodSystemCreateStreamHook.isNil:
    stubHit("FMOD::System::createStream")
    return nbFmodFailed
  nbFmodSystemCreateStreamHook(system, path, mode, sound)

proc fmodSystemPlaySound*(system: pointer, sound: pointer, group: pointer, paused: bool, channel: var pointer): int32 {.raises: [].} =
  if nbFmodSystemPlaySoundHook.isNil:
    stubHit("FMOD::System::playSound")
    return nbFmodFailed
  nbFmodSystemPlaySoundHook(system, sound, group, paused, channel)

proc fmodSystemGetSoftwareFormat*(system: pointer, sampleRate: var int32): int32 {.raises: [].} =
  if nbFmodSystemGetSoftwareFormatHook.isNil:
    stubHit("FMOD::System::getSoftwareFormat")
    return nbFmodFailed
  nbFmodSystemGetSoftwareFormatHook(system, sampleRate)

proc fmodSystemSet3DListenerAttributes*(system: pointer, listener: int32, pos: Vec3, vel: Vec3, forward: Vec3, up: Vec3): int32 {.raises: [].} =
  if nbFmodSystemSet3DListenerAttributesHook.isNil:
    stubHit("FMOD::System::set3DListenerAttributes")
    return nbFmodFailed
  nbFmodSystemSet3DListenerAttributesHook(system, listener, pos, vel, forward, up)

proc fmodSoundRelease*(sound: pointer): int32 {.raises: [].} =
  if nbFmodSoundReleaseHook.isNil:
    stubHit("FMOD::Sound::release")
    return nbFmodFailed
  nbFmodSoundReleaseHook(sound)

proc fmodSoundGetType*(sound: pointer, soundType: var int32): int32 {.raises: [].} =
  if nbFmodSoundGetTypeHook.isNil:
    stubHit("FMOD::Sound::getFormat")
    return nbFmodFailed
  nbFmodSoundGetTypeHook(sound, soundType)

proc fmodSoundSetMode*(sound: pointer, mode: uint32): int32 {.raises: [].} =
  if nbFmodSoundSetModeHook.isNil:
    stubHit("FMOD::Sound::setMode")
    return nbFmodFailed
  nbFmodSoundSetModeHook(sound, mode)

proc fmodSoundSet3DMinMaxDistance*(sound: pointer, minDistance: float32, maxDistance: float32): int32 {.raises: [].} =
  if nbFmodSoundSet3DMinMaxDistanceHook.isNil:
    stubHit("FMOD::Sound::set3DMinMaxDistance")
    return nbFmodFailed
  nbFmodSoundSet3DMinMaxDistanceHook(sound, minDistance, maxDistance)

proc fmodSoundGetNumSubSounds*(sound: pointer, count: var int32): int32 {.raises: [].} =
  if nbFmodSoundGetNumSubSoundsHook.isNil:
    stubHit("FMOD::Sound::getNumSubSounds")
    return nbFmodFailed
  nbFmodSoundGetNumSubSoundsHook(sound, count)

proc fmodSoundGetSubSound*(sound: pointer, index: int32, subSound: var pointer): int32 {.raises: [].} =
  if nbFmodSoundGetSubSoundHook.isNil:
    stubHit("FMOD::Sound::getSubSound")
    return nbFmodFailed
  nbFmodSoundGetSubSoundHook(sound, index, subSound)

proc fmodChannelSetVolume*(channel: pointer, volume: float32): int32 {.raises: [].} =
  if nbFmodChannelSetVolumeHook.isNil:
    stubHit("FMOD::ChannelControl::setVolume")
    return nbFmodFailed
  nbFmodChannelSetVolumeHook(channel, volume)

proc fmodChannelSetPitch*(channel: pointer, pitch: float32): int32 {.raises: [].} =
  if nbFmodChannelSetPitchHook.isNil:
    stubHit("FMOD::ChannelControl::setPitch")
    return nbFmodFailed
  nbFmodChannelSetPitchHook(channel, pitch)

proc fmodChannelSetPaused*(channel: pointer, paused: bool): int32 {.raises: [].} =
  if nbFmodChannelSetPausedHook.isNil:
    stubHit("FMOD::ChannelControl::setPaused")
    return nbFmodFailed
  nbFmodChannelSetPausedHook(channel, paused)

proc fmodChannelSetMute*(channel: pointer, muted: bool): int32 {.raises: [].} =
  if nbFmodChannelSetMuteHook.isNil:
    stubHit("FMOD::ChannelControl::setMute")
    return nbFmodFailed
  nbFmodChannelSetMuteHook(channel, muted)

proc fmodChannelStop*(channel: pointer): int32 {.raises: [].} =
  if nbFmodChannelStopHook.isNil:
    stubHit("FMOD::ChannelControl::stop")
    return nbFmodFailed
  nbFmodChannelStopHook(channel)

proc fmodChannelSet3DAttributes*(channel: pointer, pos: Vec3, vel: Vec3): int32 {.raises: [].} =
  if nbFmodChannelSet3DAttributesHook.isNil:
    stubHit("FMOD::ChannelControl::set3DAttributes")
    return nbFmodFailed
  nbFmodChannelSet3DAttributesHook(channel, pos, vel)

proc fmodChannelIsPlaying*(channel: pointer, playing: var bool): int32 {.raises: [].} =
  if nbFmodChannelIsPlayingHook.isNil:
    stubHit("FMOD::ChannelControl::isPlaying")
    return nbFmodFailed
  nbFmodChannelIsPlayingHook(channel, playing)

proc fmodChannelGetDspClock*(channel: pointer, dspClock: ptr uint64, parentClock: ptr uint64): int32 {.raises: [].} =
  if nbFmodChannelGetDspClockHook.isNil:
    stubHit("FMOD::ChannelControl::getDSPClock")
    return nbFmodFailed
  nbFmodChannelGetDspClockHook(channel, dspClock, parentClock)

proc fmodChannelAddFadePoint*(channel: pointer, dspClock: uint64, volume: float32): int32 {.raises: [].} =
  if nbFmodChannelAddFadePointHook.isNil:
    stubHit("FMOD::ChannelControl::addFadePoint")
    return nbFmodFailed
  nbFmodChannelAddFadePointHook(channel, dspClock, volume)

proc fmodChannelSetDelay*(channel: pointer, startClock: uint64, endClock: uint64, stopChannels: bool): int32 {.raises: [].} =
  if nbFmodChannelSetDelayHook.isNil:
    stubHit("FMOD::ChannelControl::setDelay")
    return nbFmodFailed
  nbFmodChannelSetDelayHook(channel, startClock, endClock, stopChannels)

const
  nbRtldDefault* = -1
var
  nbGladLoadGles2LoaderHook*: proc (loader: proc (name: cstring): pointer {.nimcall, raises: [].}): int32 {.nimcall, raises: [].}
  nbGladEs30Hook*: proc (): bool {.nimcall, raises: [].}
  nbGladExtDiscardFramebufferHook*: proc (): bool {.nimcall, raises: [].}
  nbGladExtMultisampledRenderToTextureHook*: proc (): bool {.nimcall, raises: [].}
  nbGladImgMultisampledRenderToTextureHook*: proc (): bool {.nimcall, raises: [].}
  nbGlActiveTextureHook*: proc (texture: uint32) {.nimcall, raises: [].}
  nbGlAttachShaderHook*: proc (program: uint32, shader: uint32) {.nimcall, raises: [].}
  nbGlBindBufferHook*: proc (target: uint32, buffer: uint32) {.nimcall, raises: [].}
  nbGlBindFramebufferHook*: proc (target: uint32, framebuffer: uint32) {.nimcall, raises: [].}
  nbGlBindRenderbufferHook*: proc (target: uint32, renderbuffer: uint32) {.nimcall, raises: [].}
  nbGlBindTextureHook*: proc (target: uint32, texture: uint32) {.nimcall, raises: [].}
  nbGlBlendFuncHook*: proc (sfactor: uint32, dfactor: uint32) {.nimcall, raises: [].}
  nbGlBlendFuncSeparateHook*: proc (srcRgb: uint32, dstRgb: uint32, srcAlpha: uint32, dstAlpha: uint32) {.nimcall, raises: [].}
  desktopTexelAA*: bool
  nbGlBlitFramebufferHook*: proc (srcX0: int32, srcY0: int32, srcX1: int32, srcY1: int32, dstX0: int32, dstY0: int32, dstX1: int32, dstY1: int32, mask: uint32, filter: uint32) {.nimcall, raises: [].}
  nbGlBufferDataHook*: proc (target: uint32, size: int32, data: pointer, usage: uint32) {.nimcall, raises: [].}
  nbGlBufferSubDataHook*: proc (target: uint32, offset: int32, size: int32, data: pointer) {.nimcall, raises: [].}
  nbGlCheckFramebufferStatusHook*: proc (target: uint32): uint32 {.nimcall, raises: [].}
  nbGlClearHook*: proc (mask: uint32) {.nimcall, raises: [].}
  nbGlClearColorHook*: proc (red: float32, green: float32, blue: float32, alpha: float32) {.nimcall, raises: [].}
  nbGlClearDepthfHook*: proc (depth: float32) {.nimcall, raises: [].}
  nbGlClearStencilHook*: proc (s: int32) {.nimcall, raises: [].}
  nbGlColorMaskHook*: proc (red: bool, green: bool, blue: bool, alpha: bool) {.nimcall, raises: [].}
  nbGlCompileShaderHook*: proc (shader: uint32) {.nimcall, raises: [].}
  nbGlCreateProgramHook*: proc (): uint32 {.nimcall, raises: [].}
  nbGlCreateShaderHook*: proc (shaderType: uint32): uint32 {.nimcall, raises: [].}
  nbGlCullFaceHook*: proc (mode: uint32) {.nimcall, raises: [].}
  nbGlDeleteBuffersHook*: proc (n: int32, buffers: ptr uint32) {.nimcall, raises: [].}
  nbGlDeleteFramebuffersHook*: proc (n: int32, framebuffers: ptr uint32) {.nimcall, raises: [].}
  nbGlDeleteProgramHook*: proc (program: uint32) {.nimcall, raises: [].}
  nbGlDeleteRenderbuffersHook*: proc (n: int32, renderbuffers: ptr uint32) {.nimcall, raises: [].}
  nbGlDeleteShaderHook*: proc (shader: uint32) {.nimcall, raises: [].}
  nbGlDeleteTexturesHook*: proc (n: int32, textures: ptr uint32) {.nimcall, raises: [].}
  nbGlDepthFuncHook*: proc (fn: uint32) {.nimcall, raises: [].}
  nbGlDepthMaskHook*: proc (flag: bool) {.nimcall, raises: [].}
  nbGlDepthRangefHook*: proc (near: float32, far: float32) {.nimcall, raises: [].}
  nbGlDisableHook*: proc (cap: uint32) {.nimcall, raises: [].}
  nbGlDiscardFramebufferExtHook*: proc (target: uint32, numAttachments: int32, attachments: ptr uint32) {.nimcall, raises: [].}
  nbGlDrawArraysHook*: proc (mode: uint32, first: int32, count: int32) {.nimcall, raises: [].}
  nbGlDrawElementsHook*: proc (mode: uint32, count: int32, indexType: uint32, indices: pointer) {.nimcall, raises: [].}
  nbGlEnableHook*: proc (cap: uint32) {.nimcall, raises: [].}
  nbGlEnableVertexAttribArrayHook*: proc (index: uint32) {.nimcall, raises: [].}
  nbGlFlushHook*: proc () {.nimcall, raises: [].}
  nbGlFramebufferRenderbufferHook*: proc (target: uint32, attachment: uint32, renderbufferTarget: uint32, renderbuffer: uint32) {.nimcall, raises: [].}
  nbGlFramebufferTexture2DHook*: proc (target: uint32, attachment: uint32, textarget: uint32, texture: uint32, level: int32) {.nimcall, raises: [].}
  nbGlFramebufferTexture2DMultisampleExtHook*: proc (target: uint32, attachment: uint32, textarget: uint32, texture: uint32, level: int32, samples: int32) {.nimcall, raises: [].}
  nbGlFramebufferTexture2DMultisampleImgHook*: proc (target: uint32, attachment: uint32, textarget: uint32, texture: uint32, level: int32, samples: int32) {.nimcall, raises: [].}
  nbGlGenBuffersHook*: proc (n: int32, buffers: ptr uint32) {.nimcall, raises: [].}
  nbGlGenFramebuffersHook*: proc (n: int32, framebuffers: ptr uint32) {.nimcall, raises: [].}
  nbGlGenRenderbuffersHook*: proc (n: int32, renderbuffers: ptr uint32) {.nimcall, raises: [].}
  nbGlGenTexturesHook*: proc (n: int32, textures: ptr uint32) {.nimcall, raises: [].}
  nbGlGetActiveAttribHook*: proc (program: uint32, index: uint32, bufSize: int32, length: ptr int32, size: ptr int32, attribType: ptr uint32, name: ptr char) {.nimcall, raises: [].}
  nbGlGetActiveUniformHook*: proc (program: uint32, index: uint32, bufSize: int32, length: ptr int32, size: ptr int32, uniformType: ptr uint32, name: ptr char) {.nimcall, raises: [].}
  nbGlGetAttribLocationHook*: proc (program: uint32, name: ptr char): int32 {.nimcall, raises: [].}
  nbGlGetErrorHook*: proc (): uint32 {.nimcall, raises: [].}
  nbGlGetIntegervHook*: proc (pname: uint32, data: ptr int32) {.nimcall, raises: [].}
  nbGlGetProgramInfoLogHook*: proc (program: uint32, bufSize: int32, length: ptr int32, infoLog: ptr char) {.nimcall, raises: [].}
  nbGlGetProgramivHook*: proc (program: uint32, pname: uint32, params: ptr int32) {.nimcall, raises: [].}
  nbGlGetShaderInfoLogHook*: proc (shader: uint32, bufSize: int32, length: ptr int32, infoLog: ptr char) {.nimcall, raises: [].}
  nbGlGetShaderPrecisionFormatHook*: proc (shaderType: uint32, precisionType: uint32, range: ptr int32, precision: ptr int32) {.nimcall, raises: [].}
  nbGlGetShaderivHook*: proc (shader: uint32, pname: uint32, params: ptr int32) {.nimcall, raises: [].}
  nbGlGetStringHook*: proc (name: uint32): cstring {.nimcall, raises: [].}
  nbGlGetTexParameterivHook*: proc (target: uint32, pname: uint32, params: ptr int32) {.nimcall, raises: [].}
  nbGlGetUniformLocationHook*: proc (program: uint32, name: ptr char): int32 {.nimcall, raises: [].}
  nbGlInvalidateFramebufferHook*: proc (target: uint32, numAttachments: int32, attachments: ptr uint32) {.nimcall, raises: [].}
  nbGlIsTextureHook*: proc (texture: uint32): bool {.nimcall, raises: [].}
  nbGlLinkProgramHook*: proc (program: uint32) {.nimcall, raises: [].}
  nbGlPixelStoreiHook*: proc (pname: uint32, param: int32) {.nimcall, raises: [].}
  nbGlPolygonOffsetHook*: proc (factor: float32, units: float32) {.nimcall, raises: [].}
  nbGlReadPixelsHook*: proc (x: int32, y: int32, width: int32, height: int32, format: uint32, pixelType: uint32, pixels: pointer) {.nimcall, raises: [].}
  nbGlReleaseShaderCompilerHook*: proc () {.nimcall, raises: [].}
  nbGlRenderbufferStorageHook*: proc (target: uint32, internalformat: uint32, width: int32, height: int32) {.nimcall, raises: [].}
  nbGlRenderbufferStorageMultisampleHook*: proc (target: uint32, samples: int32, internalformat: uint32, width: int32, height: int32) {.nimcall, raises: [].}
  nbGlRenderbufferStorageMultisampleExtHook*: proc (target: uint32, samples: int32, internalformat: uint32, width: int32, height: int32) {.nimcall, raises: [].}
  nbGlRenderbufferStorageMultisampleImgHook*: proc (target: uint32, samples: int32, internalformat: uint32, width: int32, height: int32) {.nimcall, raises: [].}
  nbGlScissorHook*: proc (x: int32, y: int32, width: int32, height: int32) {.nimcall, raises: [].}
  nbGlShaderSourceHook*: proc (shader: uint32, count: int32, sources: ptr cstring, lengths: ptr int32) {.nimcall, raises: [].}
  nbGlStencilFuncSeparateHook*: proc (face: uint32, fn: uint32, reference: int32, mask: uint32) {.nimcall, raises: [].}
  nbGlStencilMaskHook*: proc (mask: uint32) {.nimcall, raises: [].}
  nbGlStencilOpSeparateHook*: proc (face: uint32, sfail: uint32, dpfail: uint32, dppass: uint32) {.nimcall, raises: [].}
  nbGlTexImage2DHook*: proc (target: uint32, level: int32, internalformat: int32, width: int32, height: int32, border: int32, format: uint32, pixelType: uint32, pixels: pointer) {.nimcall, raises: [].}
  nbGlTexParameteriHook*: proc (target: uint32, pname: uint32, param: int32) {.nimcall, raises: [].}
  nbGlTexStorage2DHook*: proc (target: uint32, levels: int32, internalformat: uint32, width: int32, height: int32) {.nimcall, raises: [].}
  nbGlTexStorage2DMultisampleHook*: proc (target: uint32, samples: int32, internalformat: uint32, width: int32, height: int32, fixedSampleLocations: bool) {.nimcall, raises: [].}
  nbGlTexSubImage2DHook*: proc (target: uint32, level: int32, xoffset: int32, yoffset: int32, width: int32, height: int32, format: uint32, pixelType: uint32, pixels: pointer) {.nimcall, raises: [].}
  nbGlTexSubImage3DHook*: proc (target: uint32, level: int32, xoffset: int32, yoffset: int32, zoffset: int32, width: int32, height: int32, depth: int32, format: uint32, pixelType: uint32, pixels: pointer) {.nimcall, raises: [].}
  nbGlUniform1fvHook*: proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].}
  nbGlUniform1iHook*: proc (location: int32, v0: int32) {.nimcall, raises: [].}
  nbGlUniform1ivHook*: proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].}
  nbGlUniform2fvHook*: proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].}
  nbGlUniform2ivHook*: proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].}
  nbGlUniform3fvHook*: proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].}
  nbGlUniform3ivHook*: proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].}
  nbGlUniform4fvHook*: proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].}
  nbGlUniform4ivHook*: proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].}
  nbGlUniformMatrix2fvHook*: proc (location: int32, count: int32, transpose: bool, value: pointer) {.nimcall, raises: [].}
  nbGlUniformMatrix3fvHook*: proc (location: int32, count: int32, transpose: bool, value: pointer) {.nimcall, raises: [].}
  nbGlUniformMatrix4fvHook*: proc (location: int32, count: int32, transpose: bool, value: pointer) {.nimcall, raises: [].}
  nbGlUseProgramHook*: proc (program: uint32) {.nimcall, raises: [].}
  nbGlVertexAttribPointerHook*: proc (index: uint32, size: int32, attribType: uint32, normalized: bool, stride: int32, offset: pointer) {.nimcall, raises: [].}
  nbGlViewportHook*: proc (x: int32, y: int32, width: int32, height: int32) {.nimcall, raises: [].}
  nbEglGetProcAddressHook*: proc (name: cstring): pointer {.nimcall, raises: [].}
  nbEglSwapIntervalHook*: proc (display: pointer, interval: int32): bool {.nimcall, raises: [].}
  nbEglSwapBuffersHook*: proc (display: pointer, surface: pointer): bool {.nimcall, raises: [].}

proc gladLoadGles2Loader*(loader: proc (name: cstring): pointer {.nimcall, raises: [].}): int32 {.raises: [].} =
  if nbGladLoadGles2LoaderHook.isNil:
    stubHit("gladLoadGLES2Loader")
    return 0
  nbGladLoadGles2LoaderHook(loader)

proc gladEs30*(): bool {.raises: [].} =
  if nbGladEs30Hook.isNil:
    stubHit("GLAD_GL_ES_VERSION_3_0")
    return false
  nbGladEs30Hook()

proc gladExtDiscardFramebuffer*(): bool {.raises: [].} =
  if nbGladExtDiscardFramebufferHook.isNil:
    stubHit("GLAD_GL_EXT_discard_framebuffer")
    return false
  nbGladExtDiscardFramebufferHook()

proc gladExtMultisampledRenderToTexture*(): bool {.raises: [].} =
  if nbGladExtMultisampledRenderToTextureHook.isNil:
    stubHit("GLAD_GL_EXT_multisampled_render_to_texture")
    return false
  nbGladExtMultisampledRenderToTextureHook()

proc gladImgMultisampledRenderToTexture*(): bool {.raises: [].} =
  if nbGladImgMultisampledRenderToTextureHook.isNil:
    stubHit("GLAD_GL_IMG_multisampled_render_to_texture")
    return false
  nbGladImgMultisampledRenderToTextureHook()

proc glHasDiscardFramebufferExt*(): bool {.raises: [].} = not nbGlDiscardFramebufferExtHook.isNil
proc glHasRenderbufferStorageMultisample*(): bool {.raises: [].} = not nbGlRenderbufferStorageMultisampleHook.isNil
proc glHasRenderbufferStorageMultisampleExt*(): bool {.raises: [].} = not nbGlRenderbufferStorageMultisampleExtHook.isNil
proc glHasRenderbufferStorageMultisampleImg*(): bool {.raises: [].} = not nbGlRenderbufferStorageMultisampleImgHook.isNil
proc glHasFramebufferTexture2DMultisampleExt*(): bool {.raises: [].} = not nbGlFramebufferTexture2DMultisampleExtHook.isNil
proc glHasFramebufferTexture2DMultisampleImg*(): bool {.raises: [].} = not nbGlFramebufferTexture2DMultisampleImgHook.isNil

proc glActiveTexture*(texture: uint32) {.raises: [].} =
  if nbGlActiveTextureHook.isNil:
    stubHit("glActiveTexture")
    return
  nbGlActiveTextureHook(texture)

proc glAttachShader*(program: uint32, shader: uint32) {.raises: [].} =
  if nbGlAttachShaderHook.isNil:
    stubHit("glAttachShader")
    return
  nbGlAttachShaderHook(program, shader)

proc glBindBuffer*(target: uint32, buffer: uint32) {.raises: [].} =
  if nbGlBindBufferHook.isNil:
    stubHit("glBindBuffer")
    return
  nbGlBindBufferHook(target, buffer)

proc glBindFramebuffer*(target: uint32, framebuffer: uint32) {.raises: [].} =
  if nbGlBindFramebufferHook.isNil:
    stubHit("glBindFramebuffer")
    return
  nbGlBindFramebufferHook(target, framebuffer)

proc glBindRenderbuffer*(target: uint32, renderbuffer: uint32) {.raises: [].} =
  if nbGlBindRenderbufferHook.isNil:
    stubHit("glBindRenderbuffer")
    return
  nbGlBindRenderbufferHook(target, renderbuffer)

proc glBindTexture*(target: uint32, texture: uint32) {.raises: [].} =
  if nbGlBindTextureHook.isNil:
    stubHit("glBindTexture")
    return
  nbGlBindTextureHook(target, texture)

proc glBlendFunc*(sfactor: uint32, dfactor: uint32) {.raises: [].} =
  if nbGlBlendFuncHook.isNil:
    stubHit("glBlendFunc")
    return
  nbGlBlendFuncHook(sfactor, dfactor)

proc glBlendFuncSeparate*(srcRgb: uint32, dstRgb: uint32, srcAlpha: uint32, dstAlpha: uint32) {.raises: [].} =
  if nbGlBlendFuncSeparateHook.isNil:
    stubHit("glBlendFuncSeparate")
    return
  nbGlBlendFuncSeparateHook(srcRgb, dstRgb, srcAlpha, dstAlpha)

proc glBlitFramebuffer*(srcX0: int32, srcY0: int32, srcX1: int32, srcY1: int32, dstX0: int32, dstY0: int32, dstX1: int32, dstY1: int32, mask: uint32, filter: uint32) {.raises: [].} =
  if nbGlBlitFramebufferHook.isNil:
    stubHit("glBlitFramebuffer")
    return
  nbGlBlitFramebufferHook(srcX0, srcY0, srcX1, srcY1, dstX0, dstY0, dstX1, dstY1, mask, filter)

proc glBufferData*(target: uint32, size: int32, data: pointer, usage: uint32) {.raises: [].} =
  if nbGlBufferDataHook.isNil:
    stubHit("glBufferData")
    return
  nbGlBufferDataHook(target, size, data, usage)

proc glBufferSubData*(target: uint32, offset: int32, size: int32, data: pointer) {.raises: [].} =
  if nbGlBufferSubDataHook.isNil:
    stubHit("glBufferSubData")
    return
  nbGlBufferSubDataHook(target, offset, size, data)

proc glCheckFramebufferStatus*(target: uint32): uint32 {.raises: [].} =
  if nbGlCheckFramebufferStatusHook.isNil:
    stubHit("glCheckFramebufferStatus")
    return 0
  nbGlCheckFramebufferStatusHook(target)

proc glClear*(mask: uint32) {.raises: [].} =
  if nbGlClearHook.isNil:
    stubHit("glClear")
    return
  nbGlClearHook(mask)

proc glClearColor*(red: float32, green: float32, blue: float32, alpha: float32) {.raises: [].} =
  if nbGlClearColorHook.isNil:
    stubHit("glClearColor")
    return
  nbGlClearColorHook(red, green, blue, alpha)

proc glClearDepthf*(depth: float32) {.raises: [].} =
  if nbGlClearDepthfHook.isNil:
    stubHit("glClearDepthf")
    return
  nbGlClearDepthfHook(depth)

proc glClearStencil*(s: int32) {.raises: [].} =
  if nbGlClearStencilHook.isNil:
    stubHit("glClearStencil")
    return
  nbGlClearStencilHook(s)

proc glColorMask*(red: bool, green: bool, blue: bool, alpha: bool) {.raises: [].} =
  if nbGlColorMaskHook.isNil:
    stubHit("glColorMask")
    return
  nbGlColorMaskHook(red, green, blue, alpha)

proc glCompileShader*(shader: uint32) {.raises: [].} =
  if nbGlCompileShaderHook.isNil:
    stubHit("glCompileShader")
    return
  nbGlCompileShaderHook(shader)

proc glCreateProgram*(): uint32 {.raises: [].} =
  if nbGlCreateProgramHook.isNil:
    stubHit("glCreateProgram")
    return 0
  nbGlCreateProgramHook()

proc glCreateShader*(shaderType: uint32): uint32 {.raises: [].} =
  if nbGlCreateShaderHook.isNil:
    stubHit("glCreateShader")
    return 0
  nbGlCreateShaderHook(shaderType)

proc glCullFace*(mode: uint32) {.raises: [].} =
  if nbGlCullFaceHook.isNil:
    stubHit("glCullFace")
    return
  nbGlCullFaceHook(mode)

proc glDeleteBuffers*(n: int32, buffers: ptr uint32) {.raises: [].} =
  if nbGlDeleteBuffersHook.isNil:
    stubHit("glDeleteBuffers")
    return
  nbGlDeleteBuffersHook(n, buffers)

proc glDeleteFramebuffers*(n: int32, framebuffers: ptr uint32) {.raises: [].} =
  if nbGlDeleteFramebuffersHook.isNil:
    stubHit("glDeleteFramebuffers")
    return
  nbGlDeleteFramebuffersHook(n, framebuffers)

proc glDeleteProgram*(program: uint32) {.raises: [].} =
  if nbGlDeleteProgramHook.isNil:
    stubHit("glDeleteProgram")
    return
  nbGlDeleteProgramHook(program)

proc glDeleteRenderbuffers*(n: int32, renderbuffers: ptr uint32) {.raises: [].} =
  if nbGlDeleteRenderbuffersHook.isNil:
    stubHit("glDeleteRenderbuffers")
    return
  nbGlDeleteRenderbuffersHook(n, renderbuffers)

proc glDeleteShader*(shader: uint32) {.raises: [].} =
  if nbGlDeleteShaderHook.isNil:
    stubHit("glDeleteShader")
    return
  nbGlDeleteShaderHook(shader)

proc glDeleteTextures*(n: int32, textures: ptr uint32) {.raises: [].} =
  if nbGlDeleteTexturesHook.isNil:
    stubHit("glDeleteTextures")
    return
  nbGlDeleteTexturesHook(n, textures)

proc glDepthFunc*(fn: uint32) {.raises: [].} =
  if nbGlDepthFuncHook.isNil:
    stubHit("glDepthFunc")
    return
  nbGlDepthFuncHook(fn)

proc glDepthMask*(flag: bool) {.raises: [].} =
  if nbGlDepthMaskHook.isNil:
    stubHit("glDepthMask")
    return
  nbGlDepthMaskHook(flag)

proc glDepthRangef*(near: float32, far: float32) {.raises: [].} =
  if nbGlDepthRangefHook.isNil:
    stubHit("glDepthRangef")
    return
  nbGlDepthRangefHook(near, far)

proc glDisable*(cap: uint32) {.raises: [].} =
  if nbGlDisableHook.isNil:
    stubHit("glDisable")
    return
  nbGlDisableHook(cap)

proc glDiscardFramebufferExt*(target: uint32, numAttachments: int32, attachments: ptr uint32) {.raises: [].} =
  if nbGlDiscardFramebufferExtHook.isNil:
    stubHit("glDiscardFramebufferEXT")
    return
  nbGlDiscardFramebufferExtHook(target, numAttachments, attachments)

proc glDrawArrays*(mode: uint32, first: int32, count: int32) {.raises: [].} =
  if nbGlDrawArraysHook.isNil:
    stubHit("glDrawArrays")
    return
  nbGlDrawArraysHook(mode, first, count)

proc glDrawElements*(mode: uint32, count: int32, indexType: uint32, indices: pointer) {.raises: [].} =
  if nbGlDrawElementsHook.isNil:
    stubHit("glDrawElements")
    return
  nbGlDrawElementsHook(mode, count, indexType, indices)

proc glEnable*(cap: uint32) {.raises: [].} =
  if nbGlEnableHook.isNil:
    stubHit("glEnable")
    return
  nbGlEnableHook(cap)

proc glEnableVertexAttribArray*(index: uint32) {.raises: [].} =
  if nbGlEnableVertexAttribArrayHook.isNil:
    stubHit("glEnableVertexAttribArray")
    return
  nbGlEnableVertexAttribArrayHook(index)

proc glFlush*() {.raises: [].} =
  if nbGlFlushHook.isNil:
    stubHit("glFlush")
    return
  nbGlFlushHook()

proc glFramebufferRenderbuffer*(target: uint32, attachment: uint32, renderbufferTarget: uint32, renderbuffer: uint32) {.raises: [].} =
  if nbGlFramebufferRenderbufferHook.isNil:
    stubHit("glFramebufferRenderbuffer")
    return
  nbGlFramebufferRenderbufferHook(target, attachment, renderbufferTarget, renderbuffer)

proc glFramebufferTexture2D*(target: uint32, attachment: uint32, textarget: uint32, texture: uint32, level: int32) {.raises: [].} =
  if nbGlFramebufferTexture2DHook.isNil:
    stubHit("glFramebufferTexture2D")
    return
  nbGlFramebufferTexture2DHook(target, attachment, textarget, texture, level)

proc glFramebufferTexture2DMultisampleExt*(target: uint32, attachment: uint32, textarget: uint32, texture: uint32, level: int32, samples: int32) {.raises: [].} =
  if nbGlFramebufferTexture2DMultisampleExtHook.isNil:
    stubHit("glFramebufferTexture2DMultisampleEXT")
    return
  nbGlFramebufferTexture2DMultisampleExtHook(target, attachment, textarget, texture, level, samples)

proc glFramebufferTexture2DMultisampleImg*(target: uint32, attachment: uint32, textarget: uint32, texture: uint32, level: int32, samples: int32) {.raises: [].} =
  if nbGlFramebufferTexture2DMultisampleImgHook.isNil:
    stubHit("glFramebufferTexture2DMultisampleIMG")
    return
  nbGlFramebufferTexture2DMultisampleImgHook(target, attachment, textarget, texture, level, samples)

proc glGenBuffers*(n: int32, buffers: ptr uint32) {.raises: [].} =
  if nbGlGenBuffersHook.isNil:
    stubHit("glGenBuffers")
    return
  nbGlGenBuffersHook(n, buffers)

proc glGenFramebuffers*(n: int32, framebuffers: ptr uint32) {.raises: [].} =
  if nbGlGenFramebuffersHook.isNil:
    stubHit("glGenFramebuffers")
    return
  nbGlGenFramebuffersHook(n, framebuffers)

proc glGenRenderbuffers*(n: int32, renderbuffers: ptr uint32) {.raises: [].} =
  if nbGlGenRenderbuffersHook.isNil:
    stubHit("glGenRenderbuffers")
    return
  nbGlGenRenderbuffersHook(n, renderbuffers)

proc glGenTextures*(n: int32, textures: ptr uint32) {.raises: [].} =
  if nbGlGenTexturesHook.isNil:
    stubHit("glGenTextures")
    return
  nbGlGenTexturesHook(n, textures)

proc glGetActiveAttrib*(program: uint32, index: uint32, bufSize: int32, length: ptr int32, size: ptr int32, attribType: ptr uint32, name: ptr char) {.raises: [].} =
  if nbGlGetActiveAttribHook.isNil:
    stubHit("glGetActiveAttrib")
    return
  nbGlGetActiveAttribHook(program, index, bufSize, length, size, attribType, name)

proc glGetActiveUniform*(program: uint32, index: uint32, bufSize: int32, length: ptr int32, size: ptr int32, uniformType: ptr uint32, name: ptr char) {.raises: [].} =
  if nbGlGetActiveUniformHook.isNil:
    stubHit("glGetActiveUniform")
    return
  nbGlGetActiveUniformHook(program, index, bufSize, length, size, uniformType, name)

proc glGetAttribLocation*(program: uint32, name: ptr char): int32 {.raises: [].} =
  if nbGlGetAttribLocationHook.isNil:
    stubHit("glGetAttribLocation")
    return -1
  nbGlGetAttribLocationHook(program, name)

proc glGetError*(): uint32 {.raises: [].} =
  if nbGlGetErrorHook.isNil:
    stubHit("glGetError")
    return 0
  nbGlGetErrorHook()

proc glGetIntegerv*(pname: uint32, data: ptr int32) {.raises: [].} =
  if nbGlGetIntegervHook.isNil:
    stubHit("glGetIntegerv")
    return
  nbGlGetIntegervHook(pname, data)

proc glGetProgramInfoLog*(program: uint32, bufSize: int32, length: ptr int32, infoLog: ptr char) {.raises: [].} =
  if nbGlGetProgramInfoLogHook.isNil:
    stubHit("glGetProgramInfoLog")
    return
  nbGlGetProgramInfoLogHook(program, bufSize, length, infoLog)

proc glGetProgramiv*(program: uint32, pname: uint32, params: ptr int32) {.raises: [].} =
  if nbGlGetProgramivHook.isNil:
    stubHit("glGetProgramiv")
    return
  nbGlGetProgramivHook(program, pname, params)

proc glGetShaderInfoLog*(shader: uint32, bufSize: int32, length: ptr int32, infoLog: ptr char) {.raises: [].} =
  if nbGlGetShaderInfoLogHook.isNil:
    stubHit("glGetShaderInfoLog")
    return
  nbGlGetShaderInfoLogHook(shader, bufSize, length, infoLog)

proc glGetShaderPrecisionFormat*(shaderType: uint32, precisionType: uint32, range: ptr int32, precision: ptr int32) {.raises: [].} =
  if nbGlGetShaderPrecisionFormatHook.isNil:
    stubHit("glGetShaderPrecisionFormat")
    return
  nbGlGetShaderPrecisionFormatHook(shaderType, precisionType, range, precision)

proc glGetShaderiv*(shader: uint32, pname: uint32, params: ptr int32) {.raises: [].} =
  if nbGlGetShaderivHook.isNil:
    stubHit("glGetShaderiv")
    return
  nbGlGetShaderivHook(shader, pname, params)

proc glGetString*(name: uint32): cstring {.raises: [].} =
  if nbGlGetStringHook.isNil:
    stubHit("glGetString")
    return nil
  nbGlGetStringHook(name)

proc glGetTexParameteriv*(target: uint32, pname: uint32, params: ptr int32) {.raises: [].} =
  if nbGlGetTexParameterivHook.isNil:
    stubHit("glGetTexParameteriv")
    return
  nbGlGetTexParameterivHook(target, pname, params)

proc glGetUniformLocation*(program: uint32, name: ptr char): int32 {.raises: [].} =
  if nbGlGetUniformLocationHook.isNil:
    stubHit("glGetUniformLocation")
    return -1
  nbGlGetUniformLocationHook(program, name)

proc glInvalidateFramebuffer*(target: uint32, numAttachments: int32, attachments: ptr uint32) {.raises: [].} =
  if nbGlInvalidateFramebufferHook.isNil:
    stubHit("glInvalidateFramebuffer")
    return
  nbGlInvalidateFramebufferHook(target, numAttachments, attachments)

proc glIsTexture*(texture: uint32): bool {.raises: [].} =
  if nbGlIsTextureHook.isNil:
    stubHit("glIsTexture")
    return false
  nbGlIsTextureHook(texture)

proc glLinkProgram*(program: uint32) {.raises: [].} =
  if nbGlLinkProgramHook.isNil:
    stubHit("glLinkProgram")
    return
  nbGlLinkProgramHook(program)

proc glPixelStorei*(pname: uint32, param: int32) {.raises: [].} =
  if nbGlPixelStoreiHook.isNil:
    stubHit("glPixelStorei")
    return
  nbGlPixelStoreiHook(pname, param)

proc glPolygonOffset*(factor: float32, units: float32) {.raises: [].} =
  if nbGlPolygonOffsetHook.isNil:
    stubHit("glPolygonOffset")
    return
  nbGlPolygonOffsetHook(factor, units)

proc glReadPixels*(x: int32, y: int32, width: int32, height: int32, format: uint32, pixelType: uint32, pixels: pointer) {.raises: [].} =
  if nbGlReadPixelsHook.isNil:
    stubHit("glReadPixels")
    return
  nbGlReadPixelsHook(x, y, width, height, format, pixelType, pixels)

proc glReleaseShaderCompiler*() {.raises: [].} =
  if nbGlReleaseShaderCompilerHook.isNil:
    stubHit("glReleaseShaderCompiler")
    return
  nbGlReleaseShaderCompilerHook()

proc glRenderbufferStorage*(target: uint32, internalformat: uint32, width: int32, height: int32) {.raises: [].} =
  if nbGlRenderbufferStorageHook.isNil:
    stubHit("glRenderbufferStorage")
    return
  nbGlRenderbufferStorageHook(target, internalformat, width, height)

proc glRenderbufferStorageMultisample*(target: uint32, samples: int32, internalformat: uint32, width: int32, height: int32) {.raises: [].} =
  if nbGlRenderbufferStorageMultisampleHook.isNil:
    stubHit("glRenderbufferStorageMultisample")
    return
  nbGlRenderbufferStorageMultisampleHook(target, samples, internalformat, width, height)

proc glRenderbufferStorageMultisampleExt*(target: uint32, samples: int32, internalformat: uint32, width: int32, height: int32) {.raises: [].} =
  if nbGlRenderbufferStorageMultisampleExtHook.isNil:
    stubHit("glRenderbufferStorageMultisampleEXT")
    return
  nbGlRenderbufferStorageMultisampleExtHook(target, samples, internalformat, width, height)

proc glRenderbufferStorageMultisampleImg*(target: uint32, samples: int32, internalformat: uint32, width: int32, height: int32) {.raises: [].} =
  if nbGlRenderbufferStorageMultisampleImgHook.isNil:
    stubHit("glRenderbufferStorageMultisampleIMG")
    return
  nbGlRenderbufferStorageMultisampleImgHook(target, samples, internalformat, width, height)

proc glScissor*(x: int32, y: int32, width: int32, height: int32) {.raises: [].} =
  if nbGlScissorHook.isNil:
    stubHit("glScissor")
    return
  nbGlScissorHook(x, y, width, height)

proc glShaderSource*(shader: uint32, count: int32, sources: ptr cstring, lengths: ptr int32) {.raises: [].} =
  if nbGlShaderSourceHook.isNil:
    stubHit("glShaderSource")
    return
  nbGlShaderSourceHook(shader, count, sources, lengths)

proc glStencilFuncSeparate*(face: uint32, fn: uint32, reference: int32, mask: uint32) {.raises: [].} =
  if nbGlStencilFuncSeparateHook.isNil:
    stubHit("glStencilFuncSeparate")
    return
  nbGlStencilFuncSeparateHook(face, fn, reference, mask)

proc glStencilMask*(mask: uint32) {.raises: [].} =
  if nbGlStencilMaskHook.isNil:
    stubHit("glStencilMask")
    return
  nbGlStencilMaskHook(mask)

proc glStencilOpSeparate*(face: uint32, sfail: uint32, dpfail: uint32, dppass: uint32) {.raises: [].} =
  if nbGlStencilOpSeparateHook.isNil:
    stubHit("glStencilOpSeparate")
    return
  nbGlStencilOpSeparateHook(face, sfail, dpfail, dppass)

proc glTexImage2D*(target: uint32, level: int32, internalformat: int32, width: int32, height: int32, border: int32, format: uint32, pixelType: uint32, pixels: pointer) {.raises: [].} =
  if nbGlTexImage2DHook.isNil:
    stubHit("glTexImage2D")
    return
  nbGlTexImage2DHook(target, level, internalformat, width, height, border, format, pixelType, pixels)

proc glTexParameteri*(target: uint32, pname: uint32, param: int32) {.raises: [].} =
  if nbGlTexParameteriHook.isNil:
    stubHit("glTexParameteri")
    return
  nbGlTexParameteriHook(target, pname, param)

proc glTexStorage2D*(target: uint32, levels: int32, internalformat: uint32, width: int32, height: int32) {.raises: [].} =
  if nbGlTexStorage2DHook.isNil:
    stubHit("glTexStorage2D")
    return
  nbGlTexStorage2DHook(target, levels, internalformat, width, height)

proc glTexStorage2DMultisample*(target: uint32, samples: int32, internalformat: uint32, width: int32, height: int32, fixedSampleLocations: bool) {.raises: [].} =
  if nbGlTexStorage2DMultisampleHook.isNil:
    stubHit("glTexStorage2DMultisample")
    return
  nbGlTexStorage2DMultisampleHook(target, samples, internalformat, width, height, fixedSampleLocations)

proc glTexSubImage2D*(target: uint32, level: int32, xoffset: int32, yoffset: int32, width: int32, height: int32, format: uint32, pixelType: uint32, pixels: pointer) {.raises: [].} =
  if nbGlTexSubImage2DHook.isNil:
    stubHit("glTexSubImage2D")
    return
  nbGlTexSubImage2DHook(target, level, xoffset, yoffset, width, height, format, pixelType, pixels)

proc glTexSubImage3D*(target: uint32, level: int32, xoffset: int32, yoffset: int32, zoffset: int32, width: int32, height: int32, depth: int32, format: uint32, pixelType: uint32, pixels: pointer) {.raises: [].} =
  if nbGlTexSubImage3DHook.isNil:
    stubHit("glTexSubImage3D")
    return
  nbGlTexSubImage3DHook(target, level, xoffset, yoffset, zoffset, width, height, depth, format, pixelType, pixels)

proc glUniform1fv*(location: int32, count: int32, value: pointer) {.raises: [].} =
  if nbGlUniform1fvHook.isNil:
    stubHit("glUniform1fv")
    return
  nbGlUniform1fvHook(location, count, value)

proc glUniform1i*(location: int32, v0: int32) {.raises: [].} =
  if nbGlUniform1iHook.isNil:
    stubHit("glUniform1i")
    return
  nbGlUniform1iHook(location, v0)

proc glUniform1iv*(location: int32, count: int32, value: pointer) {.raises: [].} =
  if nbGlUniform1ivHook.isNil:
    stubHit("glUniform1iv")
    return
  nbGlUniform1ivHook(location, count, value)

proc glUniform2fv*(location: int32, count: int32, value: pointer) {.raises: [].} =
  if nbGlUniform2fvHook.isNil:
    stubHit("glUniform2fv")
    return
  nbGlUniform2fvHook(location, count, value)

proc glUniform2iv*(location: int32, count: int32, value: pointer) {.raises: [].} =
  if nbGlUniform2ivHook.isNil:
    stubHit("glUniform2iv")
    return
  nbGlUniform2ivHook(location, count, value)

proc glUniform3fv*(location: int32, count: int32, value: pointer) {.raises: [].} =
  if nbGlUniform3fvHook.isNil:
    stubHit("glUniform3fv")
    return
  nbGlUniform3fvHook(location, count, value)

proc glUniform3iv*(location: int32, count: int32, value: pointer) {.raises: [].} =
  if nbGlUniform3ivHook.isNil:
    stubHit("glUniform3iv")
    return
  nbGlUniform3ivHook(location, count, value)

proc glUniform4fv*(location: int32, count: int32, value: pointer) {.raises: [].} =
  if nbGlUniform4fvHook.isNil:
    stubHit("glUniform4fv")
    return
  nbGlUniform4fvHook(location, count, value)

proc glUniform4iv*(location: int32, count: int32, value: pointer) {.raises: [].} =
  if nbGlUniform4ivHook.isNil:
    stubHit("glUniform4iv")
    return
  nbGlUniform4ivHook(location, count, value)

proc glUniformMatrix2fv*(location: int32, count: int32, transpose: bool, value: pointer) {.raises: [].} =
  if nbGlUniformMatrix2fvHook.isNil:
    stubHit("glUniformMatrix2fv")
    return
  nbGlUniformMatrix2fvHook(location, count, transpose, value)

proc glUniformMatrix3fv*(location: int32, count: int32, transpose: bool, value: pointer) {.raises: [].} =
  if nbGlUniformMatrix3fvHook.isNil:
    stubHit("glUniformMatrix3fv")
    return
  nbGlUniformMatrix3fvHook(location, count, transpose, value)

proc glUniformMatrix4fv*(location: int32, count: int32, transpose: bool, value: pointer) {.raises: [].} =
  if nbGlUniformMatrix4fvHook.isNil:
    stubHit("glUniformMatrix4fv")
    return
  nbGlUniformMatrix4fvHook(location, count, transpose, value)

proc glUseProgram*(program: uint32) {.raises: [].} =
  if nbGlUseProgramHook.isNil:
    stubHit("glUseProgram")
    return
  nbGlUseProgramHook(program)

proc glVertexAttribPointer*(index: uint32, size: int32, attribType: uint32, normalized: bool, stride: int32, offset: pointer) {.raises: [].} =
  if nbGlVertexAttribPointerHook.isNil:
    stubHit("glVertexAttribPointer")
    return
  nbGlVertexAttribPointerHook(index, size, attribType, normalized, stride, offset)

proc glViewport*(x: int32, y: int32, width: int32, height: int32) {.raises: [].} =
  if nbGlViewportHook.isNil:
    stubHit("glViewport")
    return
  nbGlViewportHook(x, y, width, height)

proc eglGetProcAddress*(name: cstring): pointer {.raises: [].} =
  if nbEglGetProcAddressHook.isNil:
    stubHit("eglGetProcAddress")
    return nil
  nbEglGetProcAddressHook(name)

proc eglSwapInterval*(display: pointer, interval: int32): bool {.raises: [].} =
  if nbEglSwapIntervalHook.isNil:
    stubHit("eglSwapInterval")
    return false
  nbEglSwapIntervalHook(display, interval)

proc eglSwapBuffers*(display: pointer, surface: pointer): bool {.raises: [].} =
  if nbEglSwapBuffersHook.isNil:
    stubHit("eglSwapBuffers")
    return false
  nbEglSwapBuffersHook(display, surface)

var
  nbJheadReadJpegFileHook*: proc (state: var JheadState, path: string, readMode: int32): bool {.nimcall, raises: [].}
  nbJheadWriteJpegFileHook*: proc (state: var JheadState, path: string): bool {.nimcall, raises: [].}
  nbStbiLoadFromFileHook*: proc (file: ptr SFILE, x: var int32, y: var int32, comp: var int32, reqComp: int32): pointer {.nimcall, raises: [].}
  nbImageFreeHook*: proc (buffer: pointer) {.nimcall, raises: [].}
  nbStbirResizeHook*: proc (input: pointer, inputW: int32, inputH: int32, inputStride: int32, output: pointer, outputW: int32, outputH: int32, outputStride: int32, s0: float32, t0: float32, s1: float32, t1: float32, channels: int32, alphaChannel: int32, flags: int32, dataType: int32, hFilter: int32, vFilter: int32, edgeH: int32, edgeV: int32, colorSpace: int32): int32 {.nimcall, raises: [].}
  nbJpegStdErrorHook*: proc (): pointer {.nimcall, raises: [].}
  nbJpegCreateCompressHook*: proc (cinfo: var JpegCompress) {.nimcall, raises: [].}
  nbJpegStdioDestHook*: proc (cinfo: var JpegCompress, file: ptr SFILE) {.nimcall, raises: [].}
  nbJpegSetDefaultsHook*: proc (cinfo: var JpegCompress) {.nimcall, raises: [].}
  nbJpegSetQualityHook*: proc (cinfo: var JpegCompress, quality: int32, forceBaseline: int32) {.nimcall, raises: [].}
  nbJpegStartCompressHook*: proc (cinfo: var JpegCompress, writeAllTables: int32) {.nimcall, raises: [].}
  nbJpegWriteScanlinesHook*: proc (cinfo: var JpegCompress, row: pointer, count: uint32): uint32 {.nimcall, raises: [].}
  nbJpegFinishCompressHook*: proc (cinfo: var JpegCompress) {.nimcall, raises: [].}
  nbJpegDestroyCompressHook*: proc (cinfo: var JpegCompress) {.nimcall, raises: [].}

proc stbiLoadFromFile*(file: ptr SFILE, x: var int32, y: var int32, comp: var int32, reqComp: int32): pointer {.raises: [].} =
  if nbStbiLoadFromFileHook.isNil:
    stubHit("stbi_load_from_file")
    return nil
  nbStbiLoadFromFileHook(file, x, y, comp, reqComp)

proc imageFree*(buffer: pointer) {.raises: [].} =
  if nbImageFreeHook.isNil:
    stubHit("free of a stb_image buffer")
  else:
    nbImageFreeHook(buffer)

proc stbirResize*(input: pointer, inputW: int32, inputH: int32, inputStride: int32, output: pointer, outputW: int32, outputH: int32, outputStride: int32, s0: float32, t0: float32, s1: float32, t1: float32, channels: int32, alphaChannel: int32, flags: int32, dataType: int32, hFilter: int32, vFilter: int32, edgeH: int32, edgeV: int32, colorSpace: int32): int32 {.raises: [].} =
  if nbStbirResizeHook.isNil:
    stubHit("stb_image_resize 0x1871a80")
    return 0
  nbStbirResizeHook(input, inputW, inputH, inputStride, output, outputW, outputH, outputStride, s0, t0, s1, t1, channels, alphaChannel, flags, dataType, hFilter, vFilter, edgeH, edgeV, colorSpace)

proc jpegStdError*(): pointer {.raises: [].} =
  if nbJpegStdErrorHook.isNil:
    stubHit("jpeg_std_error")
    return nil
  nbJpegStdErrorHook()

proc jpegCreateCompress*(cinfo: var JpegCompress) {.raises: [].} =
  if nbJpegCreateCompressHook.isNil:
    stubHit("jpeg_CreateCompress")
  else:
    nbJpegCreateCompressHook(cinfo)

proc jpegStdioDest*(cinfo: var JpegCompress, file: ptr SFILE) {.raises: [].} =
  if nbJpegStdioDestHook.isNil:
    stubHit("jpeg_stdio_dest")
  else:
    nbJpegStdioDestHook(cinfo, file)

proc jpegSetDefaults*(cinfo: var JpegCompress) {.raises: [].} =
  if nbJpegSetDefaultsHook.isNil:
    stubHit("jpeg_set_defaults")
  else:
    nbJpegSetDefaultsHook(cinfo)

proc jpegSetQuality*(cinfo: var JpegCompress, quality: int32, forceBaseline: int32) {.raises: [].} =
  if nbJpegSetQualityHook.isNil:
    stubHit("jpeg_set_quality")
  else:
    nbJpegSetQualityHook(cinfo, quality, forceBaseline)

proc jpegStartCompress*(cinfo: var JpegCompress, writeAllTables: int32) {.raises: [].} =
  if nbJpegStartCompressHook.isNil:
    stubHit("jpeg_start_compress")
  else:
    nbJpegStartCompressHook(cinfo, writeAllTables)

proc jpegWriteScanlines*(cinfo: var JpegCompress, row: pointer, count: uint32): uint32 {.raises: [].} =
  if nbJpegWriteScanlinesHook.isNil:
    stubHit("jpeg_write_scanlines")
    cinfo.nextScanline = cinfo.imageHeight
    return 0
  nbJpegWriteScanlinesHook(cinfo, row, count)

proc jpegFinishCompress*(cinfo: var JpegCompress) {.raises: [].} =
  if nbJpegFinishCompressHook.isNil:
    stubHit("jpeg_finish_compress")
  else:
    nbJpegFinishCompressHook(cinfo)

proc jpegDestroyCompress*(cinfo: var JpegCompress) {.raises: [].} =
  if nbJpegDestroyCompressHook.isNil:
    stubHit("jpeg_destroy_compress")
  else:
    nbJpegDestroyCompressHook(cinfo)

proc jheadReadJpegFile*(state: var JheadState, path: string, readMode: int32): bool {.raises: [].} =
  if nbJheadReadJpegFileHook.isNil:
    stubHit("ReadJpegFile")
    return false
  nbJheadReadJpegFileHook(state, path, readMode)

proc jheadWriteJpegFile*(state: var JheadState, path: string): bool {.raises: [].} =
  if nbJheadWriteJpegFileHook.isNil:
    stubHit("WriteJpegFile")
    return false
  nbJheadWriteJpegFileHook(state, path)

var
  nbStbiLoadFromMemoryHook*: proc (buffer: pointer, len: int32, x: var int32, y: var int32, comp: var int32, reqComp: int32): pointer {.nimcall, raises: [].}

proc stbiLoadFromMemory*(buffer: pointer, len: int32, x: var int32, y: var int32, comp: var int32, reqComp: int32): pointer {.raises: [].} =
  if nbStbiLoadFromMemoryHook.isNil:
    stubHit("stbi_load_from_memory")
    return nil
  nbStbiLoadFromMemoryHook(buffer, len, x, y, comp, reqComp)

var
  nbMainThreadId*: uint32 = 1
  nbJniGetEnvHook*: proc (vm: pointer, env: var pointer, version: int32): int32 {.nimcall, raises: [].}
  nbJniAttachCurrentThreadHook*: proc (vm: pointer, env: var pointer, args: ptr JavaVMAttachArgs): int32 {.nimcall, raises: [].}
  nbJniDetachCurrentThreadHook*: proc (vm: pointer): int32 {.nimcall, raises: [].}
  nbJniPushLocalFrameHook*: proc (env: pointer, capacity: int32): int32 {.nimcall, raises: [].}
  nbJniPopLocalFrameHook*: proc (env: pointer, keep: pointer): pointer {.nimcall, raises: [].}
  nbJniExceptionOccurredHook*: proc (env: pointer): pointer {.nimcall, raises: [].}
  nbJniExceptionClearHook*: proc (env: pointer) {.nimcall, raises: [].}
  nbJniFindClassHook*: proc (env: pointer, name: string): pointer {.nimcall, raises: [].}
  nbJniNewGlobalRefHook*: proc (env: pointer, obj: pointer): pointer {.nimcall, raises: [].}
  nbJniDeleteGlobalRefHook*: proc (env: pointer, obj: pointer) {.nimcall, raises: [].}
  nbJniGetMethodIdHook*: proc (env: pointer, clazz: pointer, name: string, signature: string): pointer {.nimcall, raises: [].}
  nbJniGetStaticMethodIdHook*: proc (env: pointer, clazz: pointer, name: string, signature: string): pointer {.nimcall, raises: [].}
  nbJniGetStaticFieldIdHook*: proc (env: pointer, clazz: pointer, name: string, signature: string): pointer {.nimcall, raises: [].}
  nbJniCallObjectMethodHook*: proc (env: pointer, target: pointer, methodId: pointer): pointer {.nimcall, raises: [].}
  nbJniGetStringUtfHook*: proc (env: pointer, text: pointer, value: var string): bool {.nimcall, raises: [].}
  nbJniCallStringMethodHook*: proc (env: pointer, target: pointer, methodId: pointer, value: var string): bool {.nimcall, raises: [].}
  nbJavaTickHook*: proc (env: pointer, target: pointer, methodId: pointer) {.nimcall, raises: [].}
  nbJavaFinishHook*: proc (env: pointer, target: pointer, methodId: pointer) {.nimcall, raises: [].}
  nbJavaGetCursorPositionHook*: proc (env: pointer, target: pointer, methodId: pointer): int32 {.nimcall, raises: [].}
  nbJavaShowDialogHook*: proc (env: pointer, target: pointer, methodId: pointer, dialogId: int32) {.nimcall, raises: [].}
  nbJavaUserInputInitiateHook*: proc (env: pointer, target: pointer, methodId: pointer, mode: int32) {.nimcall, raises: [].}
  nbJavaUserInputStatusHook*: proc (env: pointer, target: pointer, methodId: pointer): int32 {.nimcall, raises: [].}
  nbJavaUserInputStringHook*: proc (env: pointer, target: pointer, methodId: pointer): seq[string] {.nimcall, raises: [].}
  nbJavaGetFormattedDateStringHook*: proc (env: pointer, target: pointer, methodId: pointer, time: int32): string {.nimcall, raises: [].}
  nbJavaGetFileTimestampHook*: proc (env: pointer, target: pointer, methodId: pointer, time: int32): string {.nimcall, raises: [].}
  nbJavaGetPlatformStringVarHook*: proc (env: pointer, target: pointer, methodId: pointer, id: int32): string {.nimcall, raises: [].}
  nbJavaVibrateHook*: proc (env: pointer, target: pointer, methodId: pointer, milliseconds: int32) {.nimcall, raises: [].}
  nbJavaIsNetworkEnabledHook*: proc (env: pointer, target: pointer, methodId: pointer, wifiOnly: bool): bool {.nimcall, raises: [].}
  nbJavaGetPixelsPerMillimeterHook*: proc (env: pointer, target: pointer, methodId: pointer): float32 {.nimcall, raises: [].}
  nbJavaGetKeyFromKeyCodeHook*: proc (env: pointer, target: pointer, methodId: pointer, keyCode: int32, metaState: int32, deviceId: int32): int32 {.nimcall, raises: [].}
  nbJavaUpdateLocalizationHook*: proc (env: pointer, target: pointer, methodId: pointer, language: string, region: string) {.nimcall, raises: [].}
  nbJavaShowKeyboardHook*: proc (env: pointer, target: pointer, methodId: pointer, text: string, maxLength: int32, limitInput: bool, numbersOnly: bool) {.nimcall, raises: [].}
  nbJavaHideKeyboardHook*: proc (env: pointer, target: pointer, methodId: pointer) {.nimcall, raises: [].}
  nbJavaGetKeyboardHeightHook*: proc (env: pointer, target: pointer, methodId: pointer): float32 {.nimcall, raises: [].}
  nbJavaUpdateTextboxTextHook*: proc (env: pointer, target: pointer, methodId: pointer, text: string) {.nimcall, raises: [].}
  nbJavaGetBroadcastAddressesHook*: proc (env: pointer, target: pointer, methodId: pointer): seq[string] {.nimcall, raises: [].}
  nbJavaGetIpAddressesHook*: proc (env: pointer, target: pointer, methodId: pointer): seq[string] {.nimcall, raises: [].}
  nbJavaGetTotalMemoryHook*: proc (env: pointer, target: pointer, methodId: pointer): int64 {.nimcall, raises: [].}
  nbJavaGetUsedMemoryHook*: proc (env: pointer, target: pointer, methodId: pointer): int64 {.nimcall, raises: [].}
  nbJavaGetAvailableMemoryHook*: proc (env: pointer, target: pointer, methodId: pointer): int64 {.nimcall, raises: [].}
  nbJavaLaunchUriHook*: proc (env: pointer, target: pointer, methodId: pointer, uri: string) {.nimcall, raises: [].}
  nbJavaSetClipboardHook*: proc (env: pointer, target: pointer, methodId: pointer, text: string) {.nimcall, raises: [].}
  nbJavaCreateAndroidLaunchIntentHook*: proc (env: pointer, target: pointer, methodId: pointer): pointer {.nimcall, raises: [].}
  nbJavaCalculateAvailableDiskFreeSpaceHook*: proc (env: pointer, target: pointer, methodId: pointer, path: string): int64 {.nimcall, raises: [].}
  nbJavaStartTextToSpeechHook*: proc (env: pointer, target: pointer, methodId: pointer, text: string) {.nimcall, raises: [].}
  nbJavaStopTextToSpeechHook*: proc (env: pointer, target: pointer, methodId: pointer) {.nimcall, raises: [].}
  nbJavaIsTextToSpeechInProgressHook*: proc (env: pointer, target: pointer, methodId: pointer): bool {.nimcall, raises: [].}
  nbJavaSetTextToSpeechEnabledHook*: proc (env: pointer, target: pointer, methodId: pointer, enabled: bool) {.nimcall, raises: [].}
  nbJavaRequestStoragePermissionHook*: proc (env: pointer, target: pointer, methodId: pointer, reason: int32) {.nimcall, raises: [].}
  nbJavaHasWriteExternalStoragePermissionHook*: proc (env: pointer, target: pointer, methodId: pointer): bool {.nimcall, raises: [].}
  nbJavaPickImageHook*: proc (env: pointer, target: pointer, methodId: pointer, callback: ImagePickingCallback) {.nimcall, raises: [].}
  nbJavaGetImageDataHook*: proc (env: pointer, target: pointer, methodId: pointer, path: string): seq[uint32] {.nimcall, raises: [].}
  nbJavaGetFileDataBytesHook*: proc (env: pointer, target: pointer, methodId: pointer, path: string, found: var bool): seq[uint8] {.nimcall, raises: [].}
  nbJavaGetScreenWidthHook*: proc (env: pointer, target: pointer, methodId: pointer): int32 {.nimcall, raises: [].}
  nbJavaGetScreenHeightHook*: proc (env: pointer, target: pointer, methodId: pointer): int32 {.nimcall, raises: [].}
  nbJavaGetAndroidVersionHook*: proc (env: pointer, target: pointer, methodId: pointer): int32 {.nimcall, raises: [].}
  nbJavaIsFirstSnooperStartHook*: proc (env: pointer, target: pointer, methodId: pointer): bool {.nimcall, raises: [].}
  nbJavaHasHardwareChangedHook*: proc (env: pointer, target: pointer, methodId: pointer): bool {.nimcall, raises: [].}
  nbJavaIsTabletHook*: proc (env: pointer, target: pointer, methodId: pointer): bool {.nimcall, raises: [].}
  nbJavaHardwareStringHook*: proc (env: pointer, clazz: pointer, methodId: pointer, value: var string) {.nimcall, raises: [].}
  nbJavaHardwareNumCoresHook*: proc (env: pointer, clazz: pointer, methodId: pointer): int32 {.nimcall, raises: [].}

proc jniGetEnv*(vm: pointer, env: var pointer, version: int32): int32 {.raises: [].} =
  if nbJniGetEnvHook.isNil:
    stubHit("JavaVM::GetEnv")
    return -1
  nbJniGetEnvHook(vm, env, version)

proc jniAttachCurrentThread*(vm: pointer, env: var pointer, args: ptr JavaVMAttachArgs): int32 {.raises: [].} =
  if nbJniAttachCurrentThreadHook.isNil:
    stubHit("JavaVM::AttachCurrentThread")
    return -1
  nbJniAttachCurrentThreadHook(vm, env, args)

proc jniDetachCurrentThread*(vm: pointer): int32 {.raises: [].} =
  if nbJniDetachCurrentThreadHook.isNil:
    stubHit("JavaVM::DetachCurrentThread")
    return -1
  nbJniDetachCurrentThreadHook(vm)

proc jniPushLocalFrame*(env: pointer, capacity: int32): int32 {.raises: [].} =
  if nbJniPushLocalFrameHook.isNil:
    stubHit("JNIEnv::PushLocalFrame")
    return -1
  nbJniPushLocalFrameHook(env, capacity)

proc jniPopLocalFrame*(env: pointer, keep: pointer): pointer {.raises: [].} =
  if nbJniPopLocalFrameHook.isNil:
    stubHit("JNIEnv::PopLocalFrame")
    return nil
  nbJniPopLocalFrameHook(env, keep)

proc jniExceptionOccurred*(env: pointer): pointer {.raises: [].} =
  if nbJniExceptionOccurredHook.isNil:
    stubHit("JNIEnv::ExceptionOccurred")
    return nil
  nbJniExceptionOccurredHook(env)

proc jniExceptionClear*(env: pointer) {.raises: [].} =
  if nbJniExceptionClearHook.isNil:
    stubHit("JNIEnv::ExceptionClear")
  else:
    nbJniExceptionClearHook(env)

proc jniFindClass*(env: pointer, name: string): pointer {.raises: [].} =
  if nbJniFindClassHook.isNil:
    stubHit("JNIEnv::FindClass")
    return nil
  nbJniFindClassHook(env, name)

proc jniNewGlobalRef*(env: pointer, obj: pointer): pointer {.raises: [].} =
  if nbJniNewGlobalRefHook.isNil:
    stubHit("JNIEnv::NewGlobalRef")
    return nil
  nbJniNewGlobalRefHook(env, obj)

proc jniDeleteGlobalRef*(env: pointer, obj: pointer) {.raises: [].} =
  if nbJniDeleteGlobalRefHook.isNil:
    stubHit("JNIEnv::DeleteGlobalRef")
  else:
    nbJniDeleteGlobalRefHook(env, obj)

proc jniGetMethodId*(env: pointer, clazz: pointer, name: string, signature: string): pointer {.raises: [].} =
  if nbJniGetMethodIdHook.isNil:
    stubHit("JNIEnv::GetMethodID")
    return nil
  nbJniGetMethodIdHook(env, clazz, name, signature)

proc jniGetStaticMethodId*(env: pointer, clazz: pointer, name: string, signature: string): pointer {.raises: [].} =
  if nbJniGetStaticMethodIdHook.isNil:
    stubHit("JNIEnv::GetStaticMethodID")
    return nil
  nbJniGetStaticMethodIdHook(env, clazz, name, signature)

proc jniGetStaticFieldId*(env: pointer, clazz: pointer, name: string, signature: string): pointer {.raises: [].} =
  if nbJniGetStaticFieldIdHook.isNil:
    stubHit("JNIEnv::GetStaticFieldID")
    return nil
  nbJniGetStaticFieldIdHook(env, clazz, name, signature)

proc jniCallObjectMethod*(env: pointer, target: pointer, methodId: pointer): pointer {.raises: [].} =
  if nbJniCallObjectMethodHook.isNil:
    stubHit("JNIEnv::CallObjectMethod without arguments")
    return nil
  nbJniCallObjectMethodHook(env, target, methodId)

proc jniGetStringUtf*(env: pointer, text: pointer, value: var string): bool {.raises: [].} =
  if nbJniGetStringUtfHook.isNil:
    stubHit("JNIEnv::GetStringUTFChars copied out then ReleaseStringUTFChars, false when no chars")
    return false
  nbJniGetStringUtfHook(env, text, value)

proc jniCallStringMethod*(env: pointer, target: pointer, methodId: pointer, value: var string): bool {.raises: [].} =
  if nbJniCallStringMethodHook.isNil:
    stubHit("JNIEnv::CallObjectMethod of a string getter then GetStringUTFChars and Release, false when null")
    return false
  nbJniCallStringMethodHook(env, target, methodId, value)

proc javaTick*(env: pointer, target: pointer, methodId: pointer) {.raises: [].} =
  if nbJavaTickHook.isNil:
    stubHit("MainActivity.tick ()V")
  else:
    nbJavaTickHook(env, target, methodId)

proc javaFinish*(env: pointer, target: pointer, methodId: pointer) {.raises: [].} =
  if nbJavaFinishHook.isNil:
    stubHit("MainActivity.quit ()V")
  else:
    nbJavaFinishHook(env, target, methodId)

proc javaGetCursorPosition*(env: pointer, target: pointer, methodId: pointer): int32 {.raises: [].} =
  if nbJavaGetCursorPositionHook.isNil:
    stubHit("MainActivity.getCursorPosition ()I")
    return 0
  nbJavaGetCursorPositionHook(env, target, methodId)

proc javaShowDialog*(env: pointer, target: pointer, methodId: pointer, dialogId: int32) {.raises: [].} =
  if nbJavaShowDialogHook.isNil:
    stubHit("MainActivity.displayDialog (I)V")
  else:
    nbJavaShowDialogHook(env, target, methodId, dialogId)

proc javaUserInputInitiate*(env: pointer, target: pointer, methodId: pointer, mode: int32) {.raises: [].} =
  if nbJavaUserInputInitiateHook.isNil:
    stubHit("MainActivity.initiateUserInput (I)V")
  else:
    nbJavaUserInputInitiateHook(env, target, methodId, mode)

proc javaUserInputStatus*(env: pointer, target: pointer, methodId: pointer): int32 {.raises: [].} =
  if nbJavaUserInputStatusHook.isNil:
    stubHit("MainActivity.getUserInputStatus ()I")
    return -2
  nbJavaUserInputStatusHook(env, target, methodId)

proc javaUserInputString*(env: pointer, target: pointer, methodId: pointer): seq[string] {.raises: [].} =
  if nbJavaUserInputStringHook.isNil:
    stubHit("MainActivity.getUserInputString ()[Ljava/lang/String; with GetArrayLength, GetObjectArrayElement and GetStringUTFChars of every element")
    return @[]
  nbJavaUserInputStringHook(env, target, methodId)

proc javaGetFormattedDateString*(env: pointer, target: pointer, methodId: pointer, time: int32): string {.raises: [].} =
  if nbJavaGetFormattedDateStringHook.isNil:
    stubHit("MainActivity.getFormattedDateString (I)Ljava/lang/String; read as utf-8")
    return ""
  nbJavaGetFormattedDateStringHook(env, target, methodId, time)

proc javaGetFileTimestamp*(env: pointer, target: pointer, methodId: pointer, time: int32): string {.raises: [].} =
  if nbJavaGetFileTimestampHook.isNil:
    stubHit("MainActivity.getFileTimestamp (I)Ljava/lang/String; read as utf-8")
    return ""
  nbJavaGetFileTimestampHook(env, target, methodId, time)

proc javaGetPlatformStringVar*(env: pointer, target: pointer, methodId: pointer, id: int32): string {.raises: [].} =
  if nbJavaGetPlatformStringVarHook.isNil:
    stubHit("MainActivity.getPlatformStringVar (I)Ljava/lang/String; read as utf-8")
    return ""
  nbJavaGetPlatformStringVarHook(env, target, methodId, id)

proc javaVibrate*(env: pointer, target: pointer, methodId: pointer, milliseconds: int32) {.raises: [].} =
  if nbJavaVibrateHook.isNil:
    stubHit("MainActivity.vibrate (I)V")
  else:
    nbJavaVibrateHook(env, target, methodId, milliseconds)

proc javaIsNetworkEnabled*(env: pointer, target: pointer, methodId: pointer, wifiOnly: bool): bool {.raises: [].} =
  if nbJavaIsNetworkEnabledHook.isNil:
    stubHit("MainActivity.isNetworkEnabled (Z)Z")
    return false
  nbJavaIsNetworkEnabledHook(env, target, methodId, wifiOnly)

proc javaGetPixelsPerMillimeter*(env: pointer, target: pointer, methodId: pointer): float32 {.raises: [].} =
  if nbJavaGetPixelsPerMillimeterHook.isNil:
    stubHit("MainActivity.getPixelsPerMillimeter ()F")
    return 10'f32
  nbJavaGetPixelsPerMillimeterHook(env, target, methodId)

proc javaGetKeyFromKeyCode*(env: pointer, target: pointer, methodId: pointer, keyCode: int32, metaState: int32, deviceId: int32): int32 {.raises: [].} =
  if nbJavaGetKeyFromKeyCodeHook.isNil:
    stubHit("MainActivity.getKeyFromKeyCode (III)I")
    return 0
  nbJavaGetKeyFromKeyCodeHook(env, target, methodId, keyCode, metaState, deviceId)

proc javaUpdateLocalization*(env: pointer, target: pointer, methodId: pointer, language: string, region: string) {.raises: [].} =
  if nbJavaUpdateLocalizationHook.isNil:
    stubHit("MainActivity.updateLocalization (Ljava/lang/String;Ljava/lang/String;)V")
  else:
    nbJavaUpdateLocalizationHook(env, target, methodId, language, region)

proc javaShowKeyboard*(env: pointer, target: pointer, methodId: pointer, text: string, maxLength: int32, limitInput: bool, numbersOnly: bool) {.raises: [].} =
  if nbJavaShowKeyboardHook.isNil:
    stubHit("MainActivity.showKeyboard (Ljava/lang/String;IZZ)V")
  else:
    nbJavaShowKeyboardHook(env, target, methodId, text, maxLength, limitInput, numbersOnly)

proc javaHideKeyboard*(env: pointer, target: pointer, methodId: pointer) {.raises: [].} =
  if nbJavaHideKeyboardHook.isNil:
    stubHit("MainActivity.hideKeyboard ()V")
  else:
    nbJavaHideKeyboardHook(env, target, methodId)

proc javaGetKeyboardHeight*(env: pointer, target: pointer, methodId: pointer): float32 {.raises: [].} =
  if nbJavaGetKeyboardHeightHook.isNil:
    stubHit("MainActivity.getKeyboardHeight ()F")
    return 0'f32
  nbJavaGetKeyboardHeightHook(env, target, methodId)

proc javaUpdateTextboxText*(env: pointer, target: pointer, methodId: pointer, text: string) {.raises: [].} =
  if nbJavaUpdateTextboxTextHook.isNil:
    stubHit("MainActivity.updateTextboxText (Ljava/lang/String;)V")
  else:
    nbJavaUpdateTextboxTextHook(env, target, methodId, text)

proc javaGetBroadcastAddresses*(env: pointer, target: pointer, methodId: pointer): seq[string] {.raises: [].} =
  if nbJavaGetBroadcastAddressesHook.isNil:
    stubHit("MainActivity.getBroadcastAddresses ()[Ljava/lang/String; with every element read as utf-8")
    return @[]
  nbJavaGetBroadcastAddressesHook(env, target, methodId)

proc javaGetIpAddresses*(env: pointer, target: pointer, methodId: pointer): seq[string] {.raises: [].} =
  if nbJavaGetIpAddressesHook.isNil:
    stubHit("MainActivity.getIPAddresses ()[Ljava/lang/String; with every element read as utf-8")
    return @[]
  nbJavaGetIpAddressesHook(env, target, methodId)

proc javaGetTotalMemory*(env: pointer, target: pointer, methodId: pointer): int64 {.raises: [].} =
  if nbJavaGetTotalMemoryHook.isNil:
    stubHit("MainActivity.getTotalMemory ()J")
    return 0'i64
  nbJavaGetTotalMemoryHook(env, target, methodId)

proc javaGetUsedMemory*(env: pointer, target: pointer, methodId: pointer): int64 {.raises: [].} =
  if nbJavaGetUsedMemoryHook.isNil:
    stubHit("MainActivity.getUsedMemory ()J")
    return 0'i64
  nbJavaGetUsedMemoryHook(env, target, methodId)

proc javaGetAvailableMemory*(env: pointer, target: pointer, methodId: pointer): int64 {.raises: [].} =
  if nbJavaGetAvailableMemoryHook.isNil:
    stubHit("MainActivity.getAvailableMemory ()J")
    return 0'i64
  nbJavaGetAvailableMemoryHook(env, target, methodId)

proc javaLaunchUri*(env: pointer, target: pointer, methodId: pointer, uri: string) {.raises: [].} =
  if nbJavaLaunchUriHook.isNil:
    stubHit("MainActivity.launchUri (Ljava/lang/String;)V")
  else:
    nbJavaLaunchUriHook(env, target, methodId, uri)

proc javaSetClipboard*(env: pointer, target: pointer, methodId: pointer, text: string) {.raises: [].} =
  if nbJavaSetClipboardHook.isNil:
    stubHit("MainActivity.setClipboard (Ljava/lang/String;)V")
  else:
    nbJavaSetClipboardHook(env, target, methodId, text)

proc javaCreateAndroidLaunchIntent*(env: pointer, target: pointer, methodId: pointer): pointer {.raises: [].} =
  if nbJavaCreateAndroidLaunchIntentHook.isNil:
    stubHit("MainActivity.createAndroidLaunchIntent ()Landroid/content/Intent;")
    return nil
  nbJavaCreateAndroidLaunchIntentHook(env, target, methodId)

proc javaCalculateAvailableDiskFreeSpace*(env: pointer, target: pointer, methodId: pointer, path: string): int64 {.raises: [].} =
  if nbJavaCalculateAvailableDiskFreeSpaceHook.isNil:
    stubHit("MainActivity.calculateAvailableDiskFreeSpace (Ljava/lang/String;)J")
    return 0'i64
  nbJavaCalculateAvailableDiskFreeSpaceHook(env, target, methodId, path)

proc javaStartTextToSpeech*(env: pointer, target: pointer, methodId: pointer, text: string) {.raises: [].} =
  if nbJavaStartTextToSpeechHook.isNil:
    stubHit("MainActivity.startTextToSpeech (Ljava/lang/String;)V")
  else:
    nbJavaStartTextToSpeechHook(env, target, methodId, text)

proc javaStopTextToSpeech*(env: pointer, target: pointer, methodId: pointer) {.raises: [].} =
  if nbJavaStopTextToSpeechHook.isNil:
    stubHit("MainActivity.stopTextToSpeech ()V")
  else:
    nbJavaStopTextToSpeechHook(env, target, methodId)

proc javaIsTextToSpeechInProgress*(env: pointer, target: pointer, methodId: pointer): bool {.raises: [].} =
  if nbJavaIsTextToSpeechInProgressHook.isNil:
    stubHit("MainActivity.isTextToSpeechInProgress ()Z")
    return false
  nbJavaIsTextToSpeechInProgressHook(env, target, methodId)

proc javaSetTextToSpeechEnabled*(env: pointer, target: pointer, methodId: pointer, enabled: bool) {.raises: [].} =
  if nbJavaSetTextToSpeechEnabledHook.isNil:
    stubHit("MainActivity.setTextToSpeechEnabled (Z)V")
  else:
    nbJavaSetTextToSpeechEnabledHook(env, target, methodId, enabled)

proc javaRequestStoragePermission*(env: pointer, target: pointer, methodId: pointer, reason: int32) {.raises: [].} =
  if nbJavaRequestStoragePermissionHook.isNil:
    stubHit("MainActivity.requestStoragePermission (I)V")
  else:
    nbJavaRequestStoragePermissionHook(env, target, methodId, reason)

proc javaHasWriteExternalStoragePermission*(env: pointer, target: pointer, methodId: pointer): bool {.raises: [].} =
  if nbJavaHasWriteExternalStoragePermissionHook.isNil:
    stubHit("MainActivity.hasWriteExternalStoragePermission ()Z")
    return false
  nbJavaHasWriteExternalStoragePermissionHook(env, target, methodId)

proc javaPickImage*(env: pointer, target: pointer, methodId: pointer, callback: ImagePickingCallback) {.raises: [].} =
  if nbJavaPickImageHook.isNil:
    stubHit("MainActivity.pickImage (J)V with the callback address as the jlong")
  else:
    nbJavaPickImageHook(env, target, methodId, callback)

proc javaGetImageData*(env: pointer, target: pointer, methodId: pointer, path: string): seq[uint32] {.raises: [].} =
  if nbJavaGetImageDataHook.isNil:
    stubHit("MainActivity.getImageData (Ljava/lang/String;)[I with GetArrayLength, GetIntArrayElements and ReleaseIntArrayElements")
    return @[]
  nbJavaGetImageDataHook(env, target, methodId, path)

proc javaGetFileDataBytes*(env: pointer, target: pointer, methodId: pointer, path: string, found: var bool): seq[uint8] {.raises: [].} =
  if nbJavaGetFileDataBytesHook.isNil:
    stubHit("MainActivity.getFileDataBytes (Ljava/lang/String;)[B with GetArrayLength, GetByteArrayElements and ReleaseByteArrayElements, found is false for a null array")
    return @[]
  nbJavaGetFileDataBytesHook(env, target, methodId, path, found)

proc javaGetScreenWidth*(env: pointer, target: pointer, methodId: pointer): int32 {.raises: [].} =
  if nbJavaGetScreenWidthHook.isNil:
    stubHit("MainActivity.getScreenWidth ()I")
    return 0
  nbJavaGetScreenWidthHook(env, target, methodId)

proc javaGetScreenHeight*(env: pointer, target: pointer, methodId: pointer): int32 {.raises: [].} =
  if nbJavaGetScreenHeightHook.isNil:
    stubHit("MainActivity.getScreenHeight ()I")
    return 0
  nbJavaGetScreenHeightHook(env, target, methodId)

proc javaGetAndroidVersion*(env: pointer, target: pointer, methodId: pointer): int32 {.raises: [].} =
  if nbJavaGetAndroidVersionHook.isNil:
    stubHit("MainActivity.getAndroidVersion ()I")
    return 0
  nbJavaGetAndroidVersionHook(env, target, methodId)

proc javaIsFirstSnooperStart*(env: pointer, target: pointer, methodId: pointer): bool {.raises: [].} =
  if nbJavaIsFirstSnooperStartHook.isNil:
    stubHit("MainActivity.isFirstSnooperStart ()Z")
    return false
  nbJavaIsFirstSnooperStartHook(env, target, methodId)

proc javaHasHardwareChanged*(env: pointer, target: pointer, methodId: pointer): bool {.raises: [].} =
  if nbJavaHasHardwareChangedHook.isNil:
    stubHit("MainActivity.hasHardwareChanged ()Z")
    return false
  nbJavaHasHardwareChangedHook(env, target, methodId)

proc javaIsTablet*(env: pointer, target: pointer, methodId: pointer): bool {.raises: [].} =
  if nbJavaIsTabletHook.isNil:
    stubHit("MainActivity.isTablet ()Z")
    return false
  nbJavaIsTabletHook(env, target, methodId)

proc javaHardwareString*(env: pointer, clazz: pointer, methodId: pointer, value: var string) {.raises: [].} =
  if nbJavaHardwareStringHook.isNil:
    stubHit("HardwareInformation static ()Ljava/lang/String; (getDeviceModelName, getAndroidVersion, getCPUType, getCPUName, getCPUFeatures) read through JStringToString")
  else:
    nbJavaHardwareStringHook(env, clazz, methodId, value)

proc javaHardwareNumCores*(env: pointer, clazz: pointer, methodId: pointer): int32 {.raises: [].} =
  if nbJavaHardwareNumCoresHook.isNil:
    stubHit("HardwareInformation.getNumCores ()I")
    return 0
  nbJavaHardwareNumCoresHook(env, clazz, methodId)

var
  nbAInputEventGetTypeHook*: proc (event: pointer): int32 {.nimcall, raises: [].}
  nbAInputEventGetDeviceIdHook*: proc (event: pointer): int32 {.nimcall, raises: [].}
  nbAKeyEventGetActionHook*: proc (event: pointer): int32 {.nimcall, raises: [].}
  nbAKeyEventGetKeyCodeHook*: proc (event: pointer): int32 {.nimcall, raises: [].}
  nbAKeyEventGetMetaStateHook*: proc (event: pointer): int32 {.nimcall, raises: [].}
  nbAKeyEventGetRepeatCountHook*: proc (event: pointer): int32 {.nimcall, raises: [].}
  nbAMotionEventGetActionHook*: proc (event: pointer): int32 {.nimcall, raises: [].}
  nbAMotionEventGetAxisValueHook*: proc (event: pointer, axis: int32, pointerIndex: uint32): float32 {.nimcall, raises: [].}
  nbAMotionEventGetRawXHook*: proc (event: pointer, pointerIndex: uint32): float32 {.nimcall, raises: [].}
  nbAMotionEventGetRawYHook*: proc (event: pointer, pointerIndex: uint32): float32 {.nimcall, raises: [].}

proc aInputEventGetType*(event: pointer): int32 {.raises: [].} =
  if nbAInputEventGetTypeHook.isNil:
    stubHit("AInputEvent_getType")
    return 0
  nbAInputEventGetTypeHook(event)

proc aInputEventGetDeviceId*(event: pointer): int32 {.raises: [].} =
  if nbAInputEventGetDeviceIdHook.isNil:
    stubHit("AInputEvent_getDeviceId")
    return 0
  nbAInputEventGetDeviceIdHook(event)

proc aKeyEventGetAction*(event: pointer): int32 {.raises: [].} =
  if nbAKeyEventGetActionHook.isNil:
    stubHit("AKeyEvent_getAction")
    return 0
  nbAKeyEventGetActionHook(event)

proc aKeyEventGetKeyCode*(event: pointer): int32 {.raises: [].} =
  if nbAKeyEventGetKeyCodeHook.isNil:
    stubHit("AKeyEvent_getKeyCode")
    return 0
  nbAKeyEventGetKeyCodeHook(event)

proc aKeyEventGetMetaState*(event: pointer): int32 {.raises: [].} =
  if nbAKeyEventGetMetaStateHook.isNil:
    stubHit("AKeyEvent_getMetaState")
    return 0
  nbAKeyEventGetMetaStateHook(event)

proc aKeyEventGetRepeatCount*(event: pointer): int32 {.raises: [].} =
  if nbAKeyEventGetRepeatCountHook.isNil:
    stubHit("AKeyEvent_getRepeatCount")
    return 0
  nbAKeyEventGetRepeatCountHook(event)

proc aMotionEventGetAction*(event: pointer): int32 {.raises: [].} =
  if nbAMotionEventGetActionHook.isNil:
    stubHit("AMotionEvent_getAction")
    return 0
  nbAMotionEventGetActionHook(event)

proc aMotionEventGetAxisValue*(event: pointer, axis: int32, pointerIndex: uint32): float32 {.raises: [].} =
  if nbAMotionEventGetAxisValueHook.isNil:
    stubHit("AMotionEvent_getAxisValue")
    return 0'f32
  nbAMotionEventGetAxisValueHook(event, axis, pointerIndex)

proc aMotionEventGetRawX*(event: pointer, pointerIndex: uint32): float32 {.raises: [].} =
  if nbAMotionEventGetRawXHook.isNil:
    stubHit("AMotionEvent_getRawX")
    return 0'f32
  nbAMotionEventGetRawXHook(event, pointerIndex)

proc aMotionEventGetRawY*(event: pointer, pointerIndex: uint32): float32 {.raises: [].} =
  if nbAMotionEventGetRawYHook.isNil:
    stubHit("AMotionEvent_getRawY")
    return 0'f32
  nbAMotionEventGetRawYHook(event, pointerIndex)

var
  nbRandomDeviceHook*: proc (): uint32 {.nimcall, raises: [].}

proc randomDeviceNext*(): uint32 {.raises: [].} =
  if nbRandomDeviceHook.isNil:
    stubHit("random_device")
    return 0
  nbRandomDeviceHook()

var
  nbLibcLocaltimeHook*: proc (time: int32, tm: var LibcTm): bool {.nimcall, raises: [].}
  nbLibcMktimeHook*: proc (tm: var LibcTm): int32 {.nimcall, raises: [].}
  nbTimePutDateHook*: proc (tm: LibcTm): string {.nimcall, raises: [].}
  nbThreadHardwareConcurrencyHook*: proc (): uint32 {.nimcall, raises: [].}

proc libcLocaltime*(time: int32, tm: var LibcTm): bool {.raises: [].} =
  if nbLibcLocaltimeHook.isNil:
    stubHit("localtime")
    return false
  nbLibcLocaltimeHook(time, tm)

proc libcMktime*(tm: var LibcTm): int32 {.raises: [].} =
  if nbLibcMktimeHook.isNil:
    stubHit("mktime")
    return -1
  nbLibcMktimeHook(tm)

proc timePutDate*(tm: LibcTm): string {.raises: [].} =
  if nbTimePutDateHook.isNil:
    stubHit("std::time_put<char>::put with the x date format of the global locale")
    return ""
  nbTimePutDateHook(tm)

proc threadHardwareConcurrency*(): uint32 {.raises: [].} =
  if nbThreadHardwareConcurrencyHook.isNil:
    stubHit("std::thread::hardware_concurrency")
    return 0'u32
  nbThreadHardwareConcurrencyHook()

var
  nbLibcInetPtonHook*: proc (family: int32, text: string, dst: pointer): int32 {.nimcall, raises: [].}
  nbLibcInetNtopHook*: proc (family: int32, src: pointer, size: uint32, text: var string): bool {.nimcall, raises: [].}
  nbLibcGetaddrinfoHook*: proc (node: string, entries: var seq[LibcAddrInfo]): int32 {.nimcall, raises: [].}

proc libcGetaddrinfo*(node: string, entries: var seq[LibcAddrInfo]): int32 {.raises: [].} =
  if nbLibcGetaddrinfoHook.isNil:
    stubHit("getaddrinfo")
    return -1
  nbLibcGetaddrinfoHook(node, entries)

proc libcInetPton*(family: int32, text: string, dst: pointer): int32 {.raises: [].} =
  if nbLibcInetPtonHook.isNil:
    stubHit("inet_pton")
    return -1
  nbLibcInetPtonHook(family, text, dst)

proc libcInetNtop*(family: int32, src: pointer, size: uint32, text: var string): bool {.raises: [].} =
  if nbLibcInetNtopHook.isNil:
    stubHit("inet_ntop")
    return false
  nbLibcInetNtopHook(family, src, size, text)

var
  nbLibcDlsymHook*: proc (handle: pointer, name: cstring): pointer {.nimcall, raises: [].}
  nbAndroidLogWriteHook*: proc (priority: int32, tag: cstring, text: cstring): int32 {.nimcall, raises: [].}
  nbAndroidLogBufWriteHook*: proc (writer: pointer, bufferId: int32, priority: int32, tag: cstring, text: cstring): int32 {.nimcall, raises: [].}
  nbAndroidLogPrintHook*: proc (priority: int32, tag: cstring, format: cstring, text: cstring): int32 {.nimcall, raises: [].}
  nbStdioFflushHook*: proc (file: ptr SFILE): int32 {.nimcall, raises: [].}

proc libcDlsym*(handle: pointer, name: cstring): pointer {.raises: [].} =
  if nbLibcDlsymHook.isNil:
    stubHit("dlsym")
    return nil
  nbLibcDlsymHook(handle, name)

proc androidLogWrite*(priority: int32, tag: cstring, text: cstring): int32 {.raises: [].} =
  if nbAndroidLogWriteHook.isNil:
    stubHit("__android_log_write")
    return 0
  nbAndroidLogWriteHook(priority, tag, text)

proc androidLogBufWrite*(writer: pointer, bufferId: int32, priority: int32, tag: cstring, text: cstring): int32 {.raises: [].} =
  if nbAndroidLogBufWriteHook.isNil:
    stubHit("__android_log_buf_write")
    return 0
  nbAndroidLogBufWriteHook(writer, bufferId, priority, tag, text)

proc androidLogPrint*(priority: int32, tag: cstring, format: cstring, text: cstring): int32 {.raises: [].} =
  if nbAndroidLogPrintHook.isNil:
    stubHit("__android_log_print")
    return 0
  nbAndroidLogPrintHook(priority, tag, format, text)

proc stdioFflush*(file: ptr SFILE): int32 {.raises: [].} =
  if nbStdioFflushHook.isNil:
    stubHit("fflush")
    return -1
  nbStdioFflushHook(file)

var
  nbLibcSocketHook*: proc (domain: int32, kind: int32, protocol: int32): int32 {.nimcall, raises: [].}
  nbLibcBindHook*: proc (fd: int32, address: pointer, length: uint32): int32 {.nimcall, raises: [].}
  nbLibcSetsockoptHook*: proc (fd: int32, level: int32, name: int32, value: pointer, length: uint32): int32 {.nimcall, raises: [].}
  nbLibcRecvfromHook*: proc (fd: int32, buffer: pointer, length: uint32, flags: int32, address: pointer, addressLength: var uint32): int32 {.nimcall, raises: [].}
  nbLibcSendtoHook*: proc (fd: int32, buffer: pointer, length: uint32, flags: int32, address: pointer, addressLength: uint32): int32 {.nimcall, raises: [].}
  nbLibcCloseHook*: proc (fd: int32): int32 {.nimcall, raises: [].}
  nbLibcRecvHook*: proc (fd: int32, buffer: pointer, length: uint32, flags: int32): int32 {.nimcall, raises: [].}
  nbLibcSendHook*: proc (fd: int32, buffer: pointer, length: uint32, flags: int32): int32 {.nimcall, raises: [].}
  nbLibcInetAddrHook*: proc (text: string): uint32 {.nimcall, raises: [].}

proc libcSocket*(domain: int32, kind: int32, protocol: int32): int32 {.raises: [].} =
  if nbLibcSocketHook.isNil:
    stubHit("socket")
    return -1
  nbLibcSocketHook(domain, kind, protocol)

proc libcBind*(fd: int32, address: pointer, length: uint32): int32 {.raises: [].} =
  if nbLibcBindHook.isNil:
    stubHit("bind")
    return -1
  nbLibcBindHook(fd, address, length)

proc libcSetsockopt*(fd: int32, level: int32, name: int32, value: pointer, length: uint32): int32 {.raises: [].} =
  if nbLibcSetsockoptHook.isNil:
    stubHit("setsockopt")
    return -1
  nbLibcSetsockoptHook(fd, level, name, value, length)

proc libcRecvfrom*(fd: int32, buffer: pointer, length: uint32, flags: int32, address: pointer, addressLength: var uint32): int32 {.raises: [].} =
  if nbLibcRecvfromHook.isNil:
    stubHit("recvfrom")
    return -1
  nbLibcRecvfromHook(fd, buffer, length, flags, address, addressLength)

proc libcSendto*(fd: int32, buffer: pointer, length: uint32, flags: int32, address: pointer, addressLength: uint32): int32 {.raises: [].} =
  if nbLibcSendtoHook.isNil:
    stubHit("sendto")
    return -1
  nbLibcSendtoHook(fd, buffer, length, flags, address, addressLength)

proc libcClose*(fd: int32): int32 {.raises: [].} =
  if nbLibcCloseHook.isNil:
    stubHit("close")
    return -1
  nbLibcCloseHook(fd)

proc libcRecv*(fd: int32, buffer: pointer, length: uint32, flags: int32): int32 {.raises: [].} =
  if nbLibcRecvHook.isNil:
    stubHit("recv")
    return -1
  nbLibcRecvHook(fd, buffer, length, flags)

proc libcSend*(fd: int32, buffer: pointer, length: uint32, flags: int32): int32 {.raises: [].} =
  if nbLibcSendHook.isNil:
    stubHit("send")
    return -1
  nbLibcSendHook(fd, buffer, length, flags)

proc libcInetAddr*(text: string): uint32 {.raises: [].} =
  if nbLibcInetAddrHook.isNil:
    stubHit("inet_addr")
    return 0xffffffff'u32
  nbLibcInetAddrHook(text)

var
  nbLibcGetaddrinfoHintsHook*: proc (node: cstring, service: cstring, flags: int32, family: int32, socktype: int32, protocol: int32, entries: var seq[LibcAddrInfo]): int32 {.nimcall, raises: [].}
  nbLibcGetnameinfoHook*: proc (address: pointer, addressLength: uint32, hostLength: uint32, flags: int32, host: var string): int32 {.nimcall, raises: [].}

proc libcGetaddrinfoHints*(node: cstring, service: cstring, flags: int32, family: int32, socktype: int32, protocol: int32, entries: var seq[LibcAddrInfo]): int32 {.raises: [].} =
  if nbLibcGetaddrinfoHintsHook.isNil:
    stubHit("getaddrinfo")
    return -1
  nbLibcGetaddrinfoHintsHook(node, service, flags, family, socktype, protocol, entries)

proc libcGetnameinfo*(address: pointer, addressLength: uint32, hostLength: uint32, flags: int32, host: var string): int32 {.raises: [].} =
  if nbLibcGetnameinfoHook.isNil:
    stubHit("getnameinfo")
    return -1
  nbLibcGetnameinfoHook(address, addressLength, hostLength, flags, host)

var
  nbLibcGetsocknameHook*: proc (fd: int32, address: pointer, length: var uint32): int32 {.nimcall, raises: [].}
  nbLibcGetsockoptHook*: proc (fd: int32, level: int32, name: int32, value: pointer, length: var uint32): int32 {.nimcall, raises: [].}
  nbLibcFcntlHook*: proc (fd: int32, command: int32, argument: int32): int32 {.nimcall, raises: [].}
  nbLibcIoctlHook*: proc (fd: int32, request: uint32, argument: pointer): int32 {.nimcall, raises: [].}
  nbLibcGethostnameHook*: proc (name: var string): int32 {.nimcall, raises: [].}
  nbLibcGethostbynameHook*: proc (name: cstring, address: var uint32): bool {.nimcall, raises: [].}

proc libcGetsockname*(fd: int32, address: pointer, length: var uint32): int32 {.raises: [].} =
  if nbLibcGetsocknameHook.isNil:
    stubHit("getsockname")
    return -1
  nbLibcGetsocknameHook(fd, address, length)

proc libcGetsockopt*(fd: int32, level: int32, name: int32, value: pointer, length: var uint32): int32 {.raises: [].} =
  if nbLibcGetsockoptHook.isNil:
    stubHit("getsockopt")
    return -1
  nbLibcGetsockoptHook(fd, level, name, value, length)

proc libcFcntl*(fd: int32, command: int32, argument: int32): int32 {.raises: [].} =
  if nbLibcFcntlHook.isNil:
    stubHit("fcntl")
    return -1
  nbLibcFcntlHook(fd, command, argument)

proc libcIoctl*(fd: int32, request: uint32, argument: pointer): int32 {.raises: [].} =
  if nbLibcIoctlHook.isNil:
    stubHit("ioctl")
    return -1
  nbLibcIoctlHook(fd, request, argument)

proc libcGethostname*(name: var string): int32 {.raises: [].} =
  if nbLibcGethostnameHook.isNil:
    stubHit("gethostname")
    return -1
  nbLibcGethostnameHook(name)

proc libcGethostbyname*(name: cstring, address: var uint32): bool {.raises: [].} =
  if nbLibcGethostbynameHook.isNil:
    stubHit("gethostbyname")
    return false
  nbLibcGethostbynameHook(name, address)

var
  nbLibcErrnoHook*: proc (): int32 {.nimcall, raises: [].}
  nbLibcSetErrnoHook*: proc (value: int32) {.nimcall, raises: [].}
  nbLibcStrerrorHook*: proc (errnum: int32): string {.nimcall, raises: [].}
  nbLibcAbortHook*: proc () {.nimcall, raises: [].}
  nbLibcGetenvHook*: proc (name: string, value: var string): bool {.nimcall, raises: [].}
  nbLibcGeteuidHook*: proc (): uint32 {.nimcall, raises: [].}

proc libcErrno*(): int32 {.raises: [].} =
  if nbLibcErrnoHook.isNil:
    stubHit("errno")
    return 0
  nbLibcErrnoHook()

proc libcSetErrno*(value: int32) {.raises: [].} =
  if nbLibcSetErrnoHook.isNil:
    stubHit("errno")
  else:
    nbLibcSetErrnoHook(value)

proc libcStrerror*(errnum: int32): string {.raises: [].} =
  if nbLibcStrerrorHook.isNil:
    stubHit("strerror")
    return ""
  nbLibcStrerrorHook(errnum)

proc libcAbort*() {.raises: [].} =
  if nbLibcAbortHook.isNil:
    stubHit("abort")
  else:
    nbLibcAbortHook()

proc libcGetenv*(name: string, value: var string): bool {.raises: [].} =
  if nbLibcGetenvHook.isNil:
    stubHit("getenv")
    return false
  nbLibcGetenvHook(name, value)

proc libcGeteuid*(): uint32 {.raises: [].} =
  if nbLibcGeteuidHook.isNil:
    stubHit("geteuid")
    return 0'u32
  nbLibcGeteuidHook()

var
  nbLibcConnectHook*: proc (fd: int32, address: pointer, length: uint32): int32 {.nimcall, raises: [].}
  nbLibcListenHook*: proc (fd: int32, backlog: int32): int32 {.nimcall, raises: [].}
  nbLibcAcceptHook*: proc (fd: int32, address: pointer, addressLength: var uint32): int32 {.nimcall, raises: [].}
  nbLibcShutdownHook*: proc (fd: int32, how: int32): int32 {.nimcall, raises: [].}
  nbLibcSelectHook*: proc (nfds: int32, readfds: ptr LibcFdSet, writefds: ptr LibcFdSet, exceptfds: ptr LibcFdSet, timeout: var LibcTimeval): int32 {.nimcall, raises: [].}

proc libcConnect*(fd: int32, address: pointer, length: uint32): int32 {.raises: [].} =
  if nbLibcConnectHook.isNil:
    stubHit("connect")
    return -1
  nbLibcConnectHook(fd, address, length)

proc libcListen*(fd: int32, backlog: int32): int32 {.raises: [].} =
  if nbLibcListenHook.isNil:
    stubHit("listen")
    return -1
  nbLibcListenHook(fd, backlog)

proc libcAccept*(fd: int32, address: pointer, addressLength: var uint32): int32 {.raises: [].} =
  if nbLibcAcceptHook.isNil:
    stubHit("accept")
    return -1
  nbLibcAcceptHook(fd, address, addressLength)

proc libcShutdown*(fd: int32, how: int32): int32 {.raises: [].} =
  if nbLibcShutdownHook.isNil:
    stubHit("shutdown")
    return -1
  nbLibcShutdownHook(fd, how)

proc libcSelect*(nfds: int32, readfds: ptr LibcFdSet, writefds: ptr LibcFdSet, exceptfds: ptr LibcFdSet, timeout: var LibcTimeval): int32 {.raises: [].} =
  if nbLibcSelectHook.isNil:
    stubHit("select")
    return -1
  nbLibcSelectHook(nfds, readfds, writefds, exceptfds, timeout)

var
  nbThreadSelfHook*: proc (): uint32 {.nimcall, raises: [].}
  nbThreadStartHook*: proc (entry: proc () {.closure, raises: [].}): uint32 {.nimcall, raises: [].}
  nbThreadJoinHook*: proc (thread: uint32) {.nimcall, raises: [].}
  nbThreadNameHook*: proc (name: string) {.nimcall, raises: [].}
  nbThreadYieldHook*: proc () {.nimcall, raises: [].}

proc threadSelf*(): uint32 {.raises: [].} =
  if nbThreadSelfHook.isNil:
    return 1
  nbThreadSelfHook()

proc threadStart*(entry: proc () {.closure, raises: [].}): uint32 {.raises: [].} =
  if nbThreadStartHook.isNil:
    stubHit("std::thread")
    return 0
  nbThreadStartHook(entry)

proc threadJoin*(thread: uint32) {.raises: [].} =
  if nbThreadJoinHook.isNil:
    stubHit("std::thread::join")
  else:
    nbThreadJoinHook(thread)

proc threadSetName*(name: string) {.raises: [].} =
  if not nbThreadNameHook.isNil:
    nbThreadNameHook(name)

proc threadYield*() {.raises: [].} =
  if nbThreadYieldHook.isNil:
    stubHit("sched_yield")
  else:
    nbThreadYieldHook()

var
  nbThreadMutexInitHook*: proc (mutex: pointer, attr: pointer) {.nimcall, raises: [].}
  nbThreadMutexDestroyHook*: proc (mutex: pointer) {.nimcall, raises: [].}
  nbThreadMutexLockHook*: proc (mutex: pointer) {.nimcall, raises: [].}
  nbThreadMutexUnlockHook*: proc (mutex: pointer) {.nimcall, raises: [].}
  nbThreadMutexAttrInitHook*: proc (attr: pointer) {.nimcall, raises: [].}
  nbThreadMutexAttrDestroyHook*: proc (attr: pointer) {.nimcall, raises: [].}
  nbThreadCondInitHook*: proc (cond: pointer, attr: pointer) {.nimcall, raises: [].}
  nbThreadCondDestroyHook*: proc (cond: pointer) {.nimcall, raises: [].}
  nbThreadCondSignalHook*: proc (cond: pointer) {.nimcall, raises: [].}
  nbThreadCondBroadcastHook*: proc (cond: pointer) {.nimcall, raises: [].}
  nbThreadCondWaitHook*: proc (cond: pointer, mutex: pointer): int32 {.nimcall, raises: [].}
  nbThreadCondTimedWaitHook*: proc (cond: pointer, mutex: pointer, sec: int32, nsec: int32): int32 {.nimcall, raises: [].}
  nbThreadOnceHook*: proc (control: pointer, init: proc () {.nimcall, raises: [].}): int32 {.nimcall, raises: [].}
  nbThreadAttrInitHook*: proc (attr: pointer): int32 {.nimcall, raises: [].}
  nbThreadAttrSetSchedParamHook*: proc (attr: pointer, priority: int32): int32 {.nimcall, raises: [].}
  nbThreadAttrSetStackSizeHook*: proc (attr: pointer, size: uint32): int32 {.nimcall, raises: [].}
  nbThreadAttrSetDetachStateHook*: proc (attr: pointer, state: int32): int32 {.nimcall, raises: [].}
  nbThreadCreateHook*: proc (thread: var uint32, attr: pointer, entry: proc (arg: pointer): pointer {.nimcall, raises: [].}, arg: pointer): int32 {.nimcall, raises: [].}

proc threadMutexInit*(mutex: pointer, attr: pointer = nil) {.raises: [].} =
  if not nbThreadMutexInitHook.isNil:
    nbThreadMutexInitHook(mutex, attr)

proc threadMutexDestroy*(mutex: pointer) {.raises: [].} =
  if not nbThreadMutexDestroyHook.isNil:
    nbThreadMutexDestroyHook(mutex)

proc threadMutexLock*(mutex: pointer) {.raises: [].} =
  if not nbThreadMutexLockHook.isNil:
    nbThreadMutexLockHook(mutex)

proc threadMutexUnlock*(mutex: pointer) {.raises: [].} =
  if not nbThreadMutexUnlockHook.isNil:
    nbThreadMutexUnlockHook(mutex)

proc threadMutexAttrInit*(attr: pointer) {.raises: [].} =
  if not nbThreadMutexAttrInitHook.isNil:
    nbThreadMutexAttrInitHook(attr)

proc threadMutexAttrDestroy*(attr: pointer) {.raises: [].} =
  if not nbThreadMutexAttrDestroyHook.isNil:
    nbThreadMutexAttrDestroyHook(attr)

proc threadCondInit*(cond: pointer, attr: pointer = nil) {.raises: [].} =
  if not nbThreadCondInitHook.isNil:
    nbThreadCondInitHook(cond, attr)

proc threadCondDestroy*(cond: pointer) {.raises: [].} =
  if not nbThreadCondDestroyHook.isNil:
    nbThreadCondDestroyHook(cond)

proc threadCondSignal*(cond: pointer) {.raises: [].} =
  if not nbThreadCondSignalHook.isNil:
    nbThreadCondSignalHook(cond)

proc threadCondBroadcast*(cond: pointer) {.raises: [].} =
  if not nbThreadCondBroadcastHook.isNil:
    nbThreadCondBroadcastHook(cond)

proc threadCondWait*(cond: pointer, mutex: pointer): int32 {.raises: [].} =
  if nbThreadCondWaitHook.isNil:
    stubHit("pthread_cond_wait")
    return 0
  nbThreadCondWaitHook(cond, mutex)

proc threadCondTimedWait*(cond: pointer, mutex: pointer, sec: int32, nsec: int32): int32 {.raises: [].} =
  if nbThreadCondTimedWaitHook.isNil:
    stubHit("pthread_cond_timedwait")
    return 110
  nbThreadCondTimedWaitHook(cond, mutex, sec, nsec)

proc threadOnce*(control: pointer, init: proc () {.nimcall, raises: [].}): int32 {.raises: [].} =
  if nbThreadOnceHook.isNil:

    let word = cast[ptr int32](control)
    if word[] == 0:
      word[] = 1
      init()
    return 0
  nbThreadOnceHook(control, init)

proc threadAttrInit*(attr: pointer): int32 {.raises: [].} =
  if nbThreadAttrInitHook.isNil:
    stubHit("pthread_attr_init")
    return -1
  nbThreadAttrInitHook(attr)

proc threadAttrSetSchedParam*(attr: pointer, priority: int32): int32 {.raises: [].} =
  if nbThreadAttrSetSchedParamHook.isNil:
    stubHit("pthread_attr_setschedparam")
    return -1
  nbThreadAttrSetSchedParamHook(attr, priority)

proc threadAttrSetStackSize*(attr: pointer, size: uint32): int32 {.raises: [].} =
  if nbThreadAttrSetStackSizeHook.isNil:
    stubHit("pthread_attr_setstacksize")
    return -1
  nbThreadAttrSetStackSizeHook(attr, size)

proc threadAttrSetDetachState*(attr: pointer, state: int32): int32 {.raises: [].} =
  if nbThreadAttrSetDetachStateHook.isNil:
    stubHit("pthread_attr_setdetachstate")
    return -1
  nbThreadAttrSetDetachStateHook(attr, state)

proc threadCreate*(thread: var uint32, attr: pointer, entry: proc (arg: pointer): pointer {.nimcall, raises: [].}, arg: pointer): int32 {.raises: [].} =
  if nbThreadCreateHook.isNil:
    stubHit("pthread_create")
    return -1
  nbThreadCreateHook(thread, attr, entry, arg)

var
  nbThreadAtomicAddHook*: proc (p: pointer, delta: int32): int32 {.nimcall, raises: [].}
  nbThreadAtomicXchg8Hook*: proc (p: pointer, v: uint8): uint8 {.nimcall, raises: [].}
  nbThreadAtomicCmpXchg8Hook*: proc (p: pointer, expected: uint8, desired: uint8): uint8 {.nimcall, raises: [].}
  nbThreadAtomicCmpXchg32Hook*: proc (p: pointer, expected: uint32, desired: uint32): uint32 {.nimcall, raises: [].}
  nbThreadFenceHook*: proc () {.nimcall, raises: [].}
  nbThreadAtomicXchg32Hook*: proc (p: pointer, v: uint32): uint32 {.nimcall, raises: [].}
  nbThreadAtomicLoadHook*: proc (p: pointer, size: int32): uint {.nimcall, raises: [].}
  nbThreadAtomicStoreHook*: proc (p: pointer, size: int32, v: uint) {.nimcall, raises: [].}

proc threadAtomicXchg32*(p: pointer, v: uint32): uint32 {.raises: [].} =
  if nbThreadAtomicXchg32Hook.isNil:
    let word = cast[ptr uint32](p)
    result = word[]
    word[] = v
    return
  nbThreadAtomicXchg32Hook(p, v)

proc threadAtomicLoad8*(p: pointer): uint8 {.raises: [].} =
  if nbThreadAtomicLoadHook.isNil:
    return cast[ptr uint8](p)[]
  uint8(nbThreadAtomicLoadHook(p, 1) and 0xff)

proc threadAtomicLoad32*(p: pointer): uint32 {.raises: [].} =
  if nbThreadAtomicLoadHook.isNil:
    return cast[ptr uint32](p)[]
  uint32(nbThreadAtomicLoadHook(p, 4) and 0xffffffff'u)

proc threadAtomicLoadPtr*(p: pointer): pointer {.raises: [].} =
  if nbThreadAtomicLoadHook.isNil:
    return cast[ptr pointer](p)[]
  cast[pointer](nbThreadAtomicLoadHook(p, int32(sizeof(pointer))))

proc threadAtomicStore8*(p: pointer, v: uint8) {.raises: [].} =
  if nbThreadAtomicStoreHook.isNil:
    cast[ptr uint8](p)[] = v
  else:
    nbThreadAtomicStoreHook(p, 1, uint(v))

proc threadAtomicStore32*(p: pointer, v: uint32) {.raises: [].} =
  if nbThreadAtomicStoreHook.isNil:
    cast[ptr uint32](p)[] = v
  else:
    nbThreadAtomicStoreHook(p, 4, uint(v))

proc threadAtomicStorePtr*(p: pointer, v: pointer) {.raises: [].} =
  if nbThreadAtomicStoreHook.isNil:
    cast[ptr pointer](p)[] = v
  else:
    nbThreadAtomicStoreHook(p, int32(sizeof(pointer)), cast[uint](v))

proc threadAtomicAdd*(p: pointer, delta: int32): int32 {.raises: [].} =
  if nbThreadAtomicAddHook.isNil:
    let word = cast[ptr int32](p)
    result = word[]
    word[] = result +% delta
    return
  nbThreadAtomicAddHook(p, delta)

proc threadAtomicXchg8*(p: pointer, v: uint8): uint8 {.raises: [].} =
  if nbThreadAtomicXchg8Hook.isNil:
    let byteRef = cast[ptr uint8](p)
    result = byteRef[]
    byteRef[] = v
    return
  nbThreadAtomicXchg8Hook(p, v)

proc threadAtomicCmpXchg8*(p: pointer, expected: uint8, desired: uint8): uint8 {.raises: [].} =
  if nbThreadAtomicCmpXchg8Hook.isNil:
    let byteRef = cast[ptr uint8](p)
    result = byteRef[]
    if result == expected:
      byteRef[] = desired
    return
  nbThreadAtomicCmpXchg8Hook(p, expected, desired)

proc threadAtomicCmpXchg32*(p: pointer, expected: uint32, desired: uint32): uint32 {.raises: [].} =
  if nbThreadAtomicCmpXchg32Hook.isNil:
    let word = cast[ptr uint32](p)
    result = word[]
    if result == expected:
      word[] = desired
    return
  nbThreadAtomicCmpXchg32Hook(p, expected, desired)

proc threadFence*() {.raises: [].} =
  if not nbThreadFenceHook.isNil:
    nbThreadFenceHook()

proc threadSpinLock*(flag: pointer) {.raises: [].} =
  while threadAtomicXchg8(flag, 1) != 0:
    discard

proc threadSpinTryLock*(flag: pointer): bool {.raises: [].} =
  threadAtomicXchg8(flag, 1) == 0

proc threadSpinUnlock*(flag: pointer) {.raises: [].} =
  threadAtomicStore8(flag, 0)

var
  nbThreadKeyCreateHook*: proc (key: var uint32, destructor: proc (p: pointer) {.nimcall, raises: [].}): int32 {.nimcall, raises: [].}
  nbThreadKeyDeleteHook*: proc (key: uint32): int32 {.nimcall, raises: [].}
  nbThreadGetSpecificHook*: proc (key: uint32): pointer {.nimcall, raises: [].}
  nbThreadSetSpecificHook*: proc (key: uint32, value: pointer): int32 {.nimcall, raises: [].}
  nbThreadSlots*: seq[pointer]

proc threadKeyCreate*(key: var uint32, destructor: proc (p: pointer) {.nimcall, raises: [].}): int32 {.raises: [].} =
  if nbThreadKeyCreateHook.isNil:
    key = uint32(nbThreadSlots.len)
    nbThreadSlots.add nil
    return 0
  nbThreadKeyCreateHook(key, destructor)

proc threadKeyDelete*(key: uint32): int32 {.raises: [].} =
  if nbThreadKeyDeleteHook.isNil:
    if int(key) < nbThreadSlots.len:
      nbThreadSlots[int(key)] = nil
    return 0
  nbThreadKeyDeleteHook(key)

proc threadGetSpecific*(key: uint32): pointer {.raises: [].} =
  if nbThreadGetSpecificHook.isNil:
    if int(key) < nbThreadSlots.len:
      return nbThreadSlots[int(key)]
    return nil
  nbThreadGetSpecificHook(key)

proc threadSetSpecific*(key: uint32, value: pointer): int32 {.raises: [].} =
  if nbThreadSetSpecificHook.isNil:
    if int(key) >= nbThreadSlots.len:
      return 22
    nbThreadSlots[int(key)] = value
    return 0
  nbThreadSetSpecificHook(key, value)

proc sharedMutexLock*(m: var SharedMutex) {.raises: [].} =
  threadMutexLock(addr m.mut)
  while (m.state and 0x80000000'u32) != 0:
    discard threadCondWait(addr m.gate1, addr m.mut)
  let state = m.state
  m.state = state or 0x80000000'u32
  if (state and 0x7fffffff'u32) != 0:
    while true:
      discard threadCondWait(addr m.gate2, addr m.mut)
      if (m.state and 0x7fffffff'u32) == 0:
        break
  threadMutexUnlock(addr m.mut)

proc sharedMutexLockShared*(m: var SharedMutex) {.raises: [].} =
  threadMutexLock(addr m.mut)
  var readers = 0'u32
  while true:
    let state = m.state
    readers = state and 0x7fffffff'u32
    if (state and 0x80000000'u32) == 0 and readers != 0x7fffffff'u32:
      break
    discard threadCondWait(addr m.gate1, addr m.mut)
  m.state = readers + 1
  threadMutexUnlock(addr m.mut)

proc sharedMutexUnlockShared*(m: var SharedMutex) {.raises: [].} =
  threadMutexLock(addr m.mut)
  let state = m.state
  let readers = (state and 0x7fffffff'u32) - 1
  m.state = (state and 0x80000000'u32) or readers
  if (state and 0x80000000'u32) != 0:
    if readers == 0:
      threadCondSignal(addr m.gate2)
  elif readers == 0x7ffffffe'u32:
    threadCondSignal(addr m.gate1)
  threadMutexUnlock(addr m.mut)

proc sharedMutexUnlock*(m: var SharedMutex) {.raises: [].} =
  threadMutexLock(addr m.mut)
  m.state = 0
  threadMutexUnlock(addr m.mut)
  threadCondBroadcast(addr m.gate1)

proc threadLocalDestroy*[H](p: pointer) {.nimcall, raises: [].} =
  discard

proc construct*[H](self: var ThreadLocal[H], factory: proc (): H {.closure, raises: [].}) {.raises: [].} =
  self.factory = factory
  self.locals = @[]
  self.mutex = 0
  self.keyCreated = false
  self.key = 0
  self.keyCreated = threadKeyCreate(self.key, threadLocalDestroy[H]) == 0

proc destruct*[H](self: var ThreadLocal[H]) {.raises: [].} =
  if self.keyCreated:
    discard threadKeyDelete(self.key)
  self.locals = @[]
  self.factory = nil

proc assign*[H](self: var ThreadLocal[H], other: var ThreadLocal[H]) {.raises: [].} =
  threadMutexLock(addr other.mutex)
  self.factory = other.factory
  other.factory = nil
  self.key = other.key
  self.keyCreated = other.keyCreated
  self.locals = move(other.locals)
  other.locals = @[]
  other.keyCreated = false
  threadMutexUnlock(addr other.mutex)

proc getLocal*[H](self: var ThreadLocal[H]): H {.raises: [].} =
  let found = threadGetSpecific(self.key)
  if found != nil:
    return cast[H](found)
  threadMutexLock(addr self.mutex)

  let created = self.factory()
  discard threadSetSpecific(self.key, cast[pointer](created))
  self.locals.add created
  threadMutexUnlock(addr self.mutex)
  created

proc getLocal*[H](self: ptr ThreadLocal[H]): H {.inline, raises: [].} =
  getLocal[H](self[])

var
  nbStdOnceFunctorLock*: ptr StdUniqueLockMutex
  nbStdOnceMutex*: uint32
  nbStdOnceFunctor*: proc () {.closure, raises: [].}

proc stdThrowFutureError*(code: int32) {.raises: [].} =
  doAssert false, "std::future_error " & $code

proc stdOnceProxy*() {.nimcall, raises: [].} =
  let call = move(nbStdOnceFunctor)
  nbStdOnceFunctor = nil
  let lock = nbStdOnceFunctorLock
  if lock != nil:
    nbStdOnceFunctorLock = nil
    threadMutexUnlock(lock.mutex)
    lock.owns = false
  call()

proc stdCallOnce*(once: var uint32, call: proc () {.closure, raises: [].}) {.raises: [].} =
  var functorLock = StdUniqueLockMutex(mutex: addr nbStdOnceMutex, owns: false)
  threadMutexLock(functorLock.mutex)
  functorLock.owns = true
  nbStdOnceFunctor = call
  nbStdOnceFunctorLock = addr functorLock
  let err = threadOnce(addr once, stdOnceProxy)
  if functorLock.owns:
    nbStdOnceFunctorLock = nil
  doAssert err == 0
  if functorLock.owns:
    threadMutexUnlock(functorLock.mutex)
    functorLock.owns = false

proc doSet*[T](self: var StdFutureStateObj[T], setter: proc (): ref StdFutureResult[T] {.closure, raises: [].}, didSet: var bool) {.raises: [].} =
  var res = setter()
  threadMutexLock(addr self.mutex)
  swap(self.result, res)
  threadMutexUnlock(addr self.mutex)
  didSet = true

proc setResult*[T](self: var StdFutureStateObj[T], setter: proc (): ref StdFutureResult[T] {.closure, raises: [].}, ignoreFailure = false) {.raises: [].} =
  var didSet = false
  let didSetRef = addr didSet
  let state = addr self
  stdCallOnce(self.once, proc () {.closure, raises: [].} = doSet[T](state[], setter, didSetRef[]))
  if didSet:
    threadCondBroadcast(addr self.cond)
  elif not ignoreFailure:
    stdThrowFutureError(2)

proc breakPromise*[T](self: var StdFutureStateObj[T], res: var ref StdFutureResult[T]) {.raises: [].} =
  if res != nil:
    res.error = 4
    threadMutexLock(addr self.mutex)
    swap(self.result, res)
    threadMutexUnlock(addr self.mutex)
    threadCondBroadcast(addr self.cond)

proc join*[T](self: var StdFutureStateObj[T]) {.raises: [].} =
  let state = addr self
  stdCallOnce(self.joinOnce, proc () {.closure, raises: [].} =
    threadJoin(state.thread)
    state.thread = 0)

proc completeAsync*[T](self: var StdFutureStateObj[T]) {.raises: [].} =
  if self.isAsync:
    join[T](self)

proc newStdFutureState*[T](): StdFutureState[T] {.raises: [].} =
  new(result)
  result.result = nil
  result.mutex = 0
  threadCondInit(addr result.cond)
  result.retrieved = false
  result.once = 0

proc wait*[T](self: var StdFutureStateObj[T]): ref StdFutureResult[T] {.raises: [].} =
  completeAsync[T](self)
  threadMutexLock(addr self.mutex)
  while self.result == nil:
    discard threadCondWait(addr self.cond, addr self.mutex)
  result = self.result
  threadMutexUnlock(addr self.mutex)

proc waitFor*[T](self: var StdFutureStateObj[T], relNs: int64): int32 {.raises: [].} =
  threadMutexLock(addr self.mutex)
  if self.result != nil:
    result = 0
  else:
    let deadline = systemClockNowNs() +% relNs
    let sec = deadline div 1000000000'i64
    let nsec = deadline -% sec *% 1000000000'i64
    while true:
      if self.result != nil:
        completeAsync[T](self)
        result = 0
        break
      discard threadCondTimedWait(addr self.cond, addr self.mutex, cast[int32](sec), int32(nsec))
      if systemClockNowNs() < deadline:
        continue
      if self.result != nil:
        completeAsync[T](self)
        result = 0
      else:
        result = 1
      break
  threadMutexUnlock(addr self.mutex)

proc waitFor*[T](self: StdFutureState[T], relNs: int64): int32 {.raises: [].} =
  if self == nil:
    stdThrowFutureError(3)
  waitFor[T](self[], relNs)

proc getResult*[T](self: StdFutureState[T]): ref StdFutureResult[T] {.raises: [].} =
  if self == nil:
    stdThrowFutureError(3)
  result = wait[T](self[])
  if result.error != 0:
    stdThrowFutureError(result.error)

proc retrieve*[T](self: StdFutureState[T]): StdFutureState[T] {.raises: [].} =
  if self == nil:
    stdThrowFutureError(3)
  if threadAtomicXchg8(addr self.retrieved, 1) != 0:
    stdThrowFutureError(1)
  self

proc construct*[T](self: var StdPromise[T]) {.raises: [].} =
  self.future = newStdFutureState[T]()
  new(self.storage)

proc setValue*[T](self: var StdPromise[T], value: T) {.raises: [].} =
  let state = self.future
  let promise = addr self
  setResult[T](state[], proc (): ref StdFutureResult[T] {.closure, raises: [].} =
    if promise.future == nil:
      stdThrowFutureError(3)
    promise.storage.value = value
    promise.storage.initialized = true
    result = move(promise.storage)
    promise.storage = nil)

proc getFuture*[T](self: var StdPromise[T]): StdFutureState[T] {.raises: [].} =
  retrieve[T](self.future)

proc stdAsync*[T](task: proc (): T {.closure, raises: [].}): StdFutureState[T] {.raises: [].} =
  let state = newStdFutureState[T]()
  state.isAsync = true
  state.thread = 0
  state.joinOnce = 0
  new(state.storage)
  let raw = addr state[]
  let thread = threadStart(proc () {.closure, raises: [].} =
    setResult[T](raw[], proc (): ref StdFutureResult[T] {.closure, raises: [].} =

      raw.storage.value = task()
      raw.storage.initialized = true
      result = move(raw.storage)
      raw.storage = nil))
  doAssert state.thread == 0
  state.thread = thread
  retrieve[T](state)

var
  nbUpnpCreatePortMappingAsyncHook*: proc (port: uint16, timeoutMs: uint32, description: string, ipv6: bool, callback: proc (result: UPNPResult) {.closure, raises: [].}) {.nimcall, raises: [].}
  nbUpnpGetExternalIpAsyncHook*: proc (timeoutMs: uint32, callback: proc (result: UPNPResult) {.closure, raises: [].}) {.nimcall, raises: [].}

proc upnpCreatePortMappingAsync*(port: uint16, timeoutMs: uint32, description: string, ipv6: bool, callback: proc (result: UPNPResult) {.closure, raises: [].}) {.raises: [].} =
  if nbUpnpCreatePortMappingAsyncHook.isNil:
    stubHit("UPNPCreatePortMappingAsync")
  else:
    nbUpnpCreatePortMappingAsyncHook(port, timeoutMs, description, ipv6, callback)

proc upnpGetExternalIpAsync*(timeoutMs: uint32, callback: proc (result: UPNPResult) {.closure, raises: [].}) {.raises: [].} =
  if nbUpnpGetExternalIpAsyncHook.isNil:
    stubHit("UPNPGetExternalIPAsync")
  else:
    nbUpnpGetExternalIpAsyncHook(timeoutMs, callback)

var
  nbZlibDeflateInit2Hook*: proc (strm: var ZStream, level: int32, compressionMethod: int32, windowBits: int32, memLevel: int32, strategy: int32): int32 {.nimcall, raises: [].}
  nbZlibDeflateHook*: proc (strm: var ZStream, flush: int32): int32 {.nimcall, raises: [].}
  nbZlibDeflateEndHook*: proc (strm: var ZStream): int32 {.nimcall, raises: [].}
  nbZlibInflateInit2Hook*: proc (strm: var ZStream, windowBits: int32): int32 {.nimcall, raises: [].}
  nbZlibInflateHook*: proc (strm: var ZStream, flush: int32): int32 {.nimcall, raises: [].}
  nbZlibInflateEndHook*: proc (strm: var ZStream): int32 {.nimcall, raises: [].}
  nbZlibGzopenHook*: proc (path: string, mode: string): pointer {.nimcall, raises: [].}
  nbZlibGzwriteHook*: proc (file: pointer, buf: pointer, len: uint32): int32 {.nimcall, raises: [].}
  nbZlibGzerrorHook*: proc (file: pointer, errnum: var int32) {.nimcall, raises: [].}
  nbZlibGzcloseHook*: proc (file: pointer): int32 {.nimcall, raises: [].}

proc zlibDeflateInit2*(strm: var ZStream, level: int32, compressionMethod: int32, windowBits: int32, memLevel: int32, strategy: int32): int32 {.raises: [].} =
  if nbZlibDeflateInit2Hook.isNil:
    stubHit("deflateInit2_")
    return -2
  nbZlibDeflateInit2Hook(strm, level, compressionMethod, windowBits, memLevel, strategy)

proc zlibDeflate*(strm: var ZStream, flush: int32): int32 {.raises: [].} =
  if nbZlibDeflateHook.isNil:
    stubHit("deflate")
    return -2
  nbZlibDeflateHook(strm, flush)

proc zlibDeflateEnd*(strm: var ZStream): int32 {.raises: [].} =
  if nbZlibDeflateEndHook.isNil:
    stubHit("deflateEnd")
    return -2
  nbZlibDeflateEndHook(strm)

proc zlibInflateInit2*(strm: var ZStream, windowBits: int32): int32 {.raises: [].} =
  if nbZlibInflateInit2Hook.isNil:
    stubHit("inflateInit2_")
    return -2
  nbZlibInflateInit2Hook(strm, windowBits)

proc zlibInflate*(strm: var ZStream, flush: int32): int32 {.raises: [].} =
  if nbZlibInflateHook.isNil:
    stubHit("inflate")
    return -2
  nbZlibInflateHook(strm, flush)

proc zlibInflateEnd*(strm: var ZStream): int32 {.raises: [].} =
  if nbZlibInflateEndHook.isNil:
    stubHit("inflateEnd")
    return -2
  nbZlibInflateEndHook(strm)

proc zlibGzopen*(path: string, mode: string): pointer {.raises: [].} =
  if nbZlibGzopenHook.isNil:
    stubHit("gzopen")
    return nil
  nbZlibGzopenHook(path, mode)

proc zlibGzwrite*(file: pointer, buf: pointer, len: uint32): int32 {.raises: [].} =
  if nbZlibGzwriteHook.isNil:
    stubHit("gzwrite")
    return 0
  nbZlibGzwriteHook(file, buf, len)

proc zlibGzerror*(file: pointer, errnum: var int32) {.raises: [].} =
  if nbZlibGzerrorHook.isNil:
    stubHit("gzerror")
  else:
    nbZlibGzerrorHook(file, errnum)

proc zlibGzclose*(file: pointer): int32 {.raises: [].} =
  if nbZlibGzcloseHook.isNil:
    stubHit("gzclose")
    return -2
  nbZlibGzcloseHook(file)

var
  nbZlibDeflateInitHook*: proc (strm: var ZStream, level: int32): int32 {.nimcall, raises: [].}
  nbZlibInflateInitHook*: proc (strm: var ZStream): int32 {.nimcall, raises: [].}
  nbZlibCompressBoundHook*: proc (sourceLen: uint32): uint32 {.nimcall, raises: [].}

proc zlibDeflateInit*(strm: var ZStream, level: int32): int32 {.raises: [].} =
  if nbZlibDeflateInitHook.isNil:
    stubHit("deflateInit_")
    return -2
  nbZlibDeflateInitHook(strm, level)

proc zlibInflateInit*(strm: var ZStream): int32 {.raises: [].} =
  if nbZlibInflateInitHook.isNil:
    stubHit("inflateInit_")
    return -2
  nbZlibInflateInitHook(strm)

proc zlibCompressBound*(sourceLen: uint32): uint32 {.raises: [].} =
  if nbZlibCompressBoundHook.isNil:
    stubHit("compressBound")
    return 0'u32
  nbZlibCompressBoundHook(sourceLen)

func stdHash*(k: (int16, uint8)): uint32 =
  cast[uint32](int32(cast[int8](k[1]))) xor cast[uint32](int32(k[0]))
