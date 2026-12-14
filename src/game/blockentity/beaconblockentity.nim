import api
import game/achievements/progress
import game/blockentity/blockentitycontainer

proc construct(self: BeaconBlockEntity, pos: BlockPos) {.impl: "beaconblockentity_construct".} =
  construct(BlockEntity(self), betBeacon, pos, "beacon")
  let owned = BlockEntityContainer(owner: self)
  construct(Container(owned), ctBeacon)
  self.container = owned
  self.primaryEffect = 0
  self.secondaryEffect = 0
  self.tickDelay = 0
  self.beamSections = @[]
  self.unkb8 = 0
  self.numLevels = 0
  self.rendererId = BlockEntityRendererId(10)

proc destruct(self: BeaconBlockEntity) {.impl: "beaconblockentity_destruct".} =
  Container_destruct(self.container)
  BlockEntity_destruct(self)

proc tick(self: BeaconBlockEntity, region: BlockSource) {.impl: "beaconblockentity_tick".} =
  self.bb.max.y = float32(region.maxHeight)
  BlockEntity_tick(self, region)
  let delay = self.tickDelay
  self.tickDelay = delay -% 1
  if delay > 1:
    return
  self.tickDelay = 80
  self.checkShape(region)
  self.beamSections.setLen(0)
  if self.numLevels <= 0:
    return
  let color = Color.WHITE
  var pos = self.position
  pos.y = pos.y +% 1
  if self.position.y >= int32(region.maxHeight):
    return
  while true:
    let start = pos.y
    var y = start
    var blocked = false
    if start <= int32(region.maxHeight):
      while true:
        let blk = region.getBlock(pos)
        if not (Block.mLightBlock[int(blk.blockId.value)] < Brightness.MAX) and blk.blockId.value != Block.mBedrock.blockId.value:
          blocked = true
          break
        pos.y = pos.y +% 1
        let last = y
        y = y +% 1
        if last >= int32(region.maxHeight):
          break
    if y >= start:
      self.beamSections.add BeaconBeamSection(height: y -% start +% 1, color: color)
    if blocked:
      self.beamSections.setLen(0)
      return
    let current = pos.y
    pos.y = current +% 1
    if current >= int32(region.maxHeight):
      break
  if self.beamSections.len != 0:
    self.applyEffects(region)

proc checkShape(self: BeaconBlockEntity, region: BlockSource) {.impl: "beaconblockentity_checkShape".} =
  self.numLevels = 0
  var layer = 1'i32
  block count:
    while layer < 5:
      let side = layer * 2 + 1
      for dx in 0'i32 ..< side:
        for dz in 0'i32 ..< side:
          let blk = region.getBlock(self.position.x -% layer +% dx, self.position.y -% layer, self.position.z -% layer +% dz)
          if not (blk.isType(Block.mEmeraldBlock) or blk.isType(Block.mGoldBlock) or blk.isType(Block.mDiamondBlock) or
              blk.isType(Block.mIronBlock)):
            self.numLevels = layer - 1
            break count
      inc layer
    self.numLevels = 4
    if not region.getLevel2().isClientSide() and self.prevNumLevels < self.numLevels:
      let x = float32(self.position.x)
      let y = float32(self.position.y)
      let z = float32(self.position.z)
      let area = initAABB(x + -10.0'f32, y + -7.0'f32, z + -10.0'f32, x + 10.0'f32, y + 7.0'f32, z + 10.0'f32)
      region.getDimension2().forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
        if area.contains(player.getPos()):
          let packet = newEventPacket(player, MinecraftEventingAchievementIds(0x3f), true)
          player.sendEventPacket(packet)
          achievementsGrant(player, achFullBeacon)
        true)
  if self.prevNumLevels < self.numLevels:
    self.prevNumLevels = self.numLevels

proc isActive(self: BeaconBlockEntity): bool {.impl: "beaconblockentity_isActive".} =
  self.numLevels > 0

proc applyEffects(self: BeaconBlockEntity, region: BlockSource) {.impl: "beaconblockentity_applyEffects".} =
  if self.numLevels == 0:
    return
  if region.getLevel2().isClientSide():
    return
  let levels = self.numLevels
  let primary = self.primaryEffect
  let tiers = BeaconBlockEntity.getTierEffects()
  var ids: seq[int32] = @[]
  block findPrimary:
    var tier = 0'i32
    while tier < self.numLevels:
      for effect in tiers[][tier]:
        if effect.getId() == primary:
          ids = @[self.primaryEffect]
          break findPrimary
      inc tier
  if levels == 4:
    let secondary = self.secondaryEffect
    block findSecondary:
      var tier = 0'i32
      while tier < self.numLevels:
        for effect in tiers[][tier]:
          if effect.getId() == secondary:
            if self.primaryEffect == secondary or MobEffect.REGENERATION.getId() == secondary:
              ids.add self.secondaryEffect
            break findSecondary
        inc tier
  if ids.len == 0:
    return
  const ranges = [0.0'f32, 20.0'f32, 30.0'f32, 40.0'f32, 50.0'f32]
  let reach = ranges[self.numLevels] + 1.0'f32
  let center = initVec3(self.getPosition())
  var players: seq[Mob] = @[]
  region.getDimension2().forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    let p = player.getPos()
    if not (center.x - reach >= p.x) and not (p.x >= center.x + reach) and not (center.y - reach >= p.y) and
        not (center.z - reach >= p.z) and not (p.z >= center.z + reach):
      players.add Mob(player)
    true)
  var amplifier = 0'i32
  var count = ids.len
  if count >= 2 and ids[0] == ids[1]:
    amplifier = int32(self.numLevels == 4)
    dec count
  for i in 0 ..< count:
    let effect = MobEffect.getById(ids[i])
    if effect != nil:
      var instance: MobEffectInstance
      construct(instance, effect.getId(), self.numLevels * 40 + 180, amplifier, true, true)
      for mob in players:
        mob.addEffect(instance)

proc getUpdatePacket(self: BeaconBlockEntity, region: BlockSource): Packet {.impl: "beaconblockentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  discard self.saveClientSideState(tag)
  BlockEntityDataPacket(unk4: 2, unk8: 1, pos: self.position, data: newCompoundTag(tag))

proc getBeaconData(self: BeaconBlockEntity): CompoundTag {.impl: "beaconblockentity_getBeaconData".} =
  result = newCompoundTag()
  discard self.saveClientSideState(result)

proc onUpdatePacket(self: BeaconBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "beaconblockentity_onUpdatePacket".} =
  self.load(tag)

proc save(self: BeaconBlockEntity, tag: CompoundTag): bool {.impl: "beaconblockentity_save".} =
  self.saveClientSideState(tag)

proc saveClientSideState(self: BeaconBlockEntity, tag: CompoundTag): bool {.impl: "beaconblockentity_saveClientSideState".} =
  if not BlockEntity_save(self, tag):
    return false
  let primary = MobEffect.getById(self.primaryEffect)
  tag.putInt("primary", if primary != nil: primary.getId() else: 0)
  let secondary = MobEffect.getById(self.secondaryEffect)
  tag.putInt("secondary", if secondary != nil: secondary.getId() else: 0)
  true

proc load(self: BeaconBlockEntity, tag: CompoundTag) {.impl: "beaconblockentity_load".} =
  self.loadClientSideState(tag)

proc loadClientSideState(self: BeaconBlockEntity, tag: CompoundTag) {.impl: "beaconblockentity_loadClientSideState".} =
  BlockEntity_load(self, tag)
  if tag.contains("primary"):
    self.primaryEffect = tag.getInt("primary")
  if tag.contains("secondary"):
    self.secondaryEffect = tag.getInt("secondary")

proc hasAlphaLayer(self: BeaconBlockEntity): bool {.impl: "beaconblockentity_hasAlphaLayer".} =
  true

proc getItem(self: BeaconBlockEntity, slot: int32): var ItemInstance {.impl: "beaconblockentity_getItem".} =
  ItemInstance.EMPTY_ITEM

proc setItem(self: BeaconBlockEntity, slot: int32, item: ItemInstance) {.impl: "beaconblockentity_setItem".} =
  discard

proc removeItem(self: BeaconBlockEntity, slot: int32, count: int32) {.impl: "beaconblockentity_removeItem".} =
  discard

proc getName(self: BeaconBlockEntity): string {.impl: "beaconblockentity_getName".} =
  "beacon.container"

proc getContainerSize(self: BeaconBlockEntity): int32 {.impl: "beaconblockentity_getContainerSize".} =
  9

proc getMaxStackSize(self: BeaconBlockEntity): int32 {.impl: "beaconblockentity_getMaxStackSize".} =
  64

proc startOpen(self: BeaconBlockEntity, player: Player) {.impl: "beaconblockentity_startOpen".} =
  discard

proc stopOpen(self: BeaconBlockEntity, player: Player) {.impl: "beaconblockentity_stopOpen".} =
  discard

proc getEffects(T: typedesc[BeaconBlockEntity]): ptr seq[MobEffect] {.impl: "beaconblockentity_getEffects".} =
  if BeaconBlockEntity.effectList.len == 0:
    BeaconBlockEntity.effectList = @[MobEffect.MOVEMENT_SPEED, MobEffect.DIG_SPEED, MobEffect.DAMAGE_RESISTANCE,
      MobEffect.JUMP, MobEffect.DAMAGE_BOOST, MobEffect.REGENERATION]
  addr BeaconBlockEntity.effectList

proc getTierEffects(T: typedesc[BeaconBlockEntity]): ptr seq[seq[MobEffect]] {.impl: "beaconblockentity_getTierEffects".} =
  if BeaconBlockEntity.tierEffectList.len == 0:
    BeaconBlockEntity.tierEffectList = @[@[MobEffect.MOVEMENT_SPEED, MobEffect.DIG_SPEED],
      @[MobEffect.DAMAGE_RESISTANCE, MobEffect.JUMP], @[MobEffect.DAMAGE_BOOST], @[MobEffect.REGENERATION]]
  addr BeaconBlockEntity.tierEffectList

proc getMaxSelections(self: BeaconBlockEntity): int32 {.impl: "beaconblockentity_getMaxSelections".} =
  const table = [1'i32, 1, 1, 2]
  if uint32(self.numLevels - 1) < 4:
    return table[self.numLevels - 1]
  0

proc setPrimaryEffect(self: BeaconBlockEntity, effectId: int32): bool {.impl: "beaconblockentity_setPrimaryEffect".} =
  self.setChanged()
  let tiers = BeaconBlockEntity.getTierEffects()
  var tier = 0'i32
  while tier < self.numLevels:
    for effect in tiers[][tier]:
      if effect.getId() == effectId:
        self.primaryEffect = effectId
        self.primaryTier = self.getEffectTier(effectId)
        return true
    inc tier
  false

proc setEffect(self: BeaconBlockEntity, effectId: int32, primary: var int32, secondary: var int32): bool {.impl: "beaconblockentity_setEffect".} =
  let tiers = BeaconBlockEntity.getTierEffects()
  var tier = 0'i32
  while tier < self.numLevels:
    for effect in tiers[][tier]:
      if effect.getId() == effectId:
        primary = effectId
        secondary = self.getEffectTier(effectId)
        return true
    inc tier
  false

proc setSecondaryEffect(self: BeaconBlockEntity, effectId: int32): bool {.impl: "beaconblockentity_setSecondaryEffect".} =
  let tiers = BeaconBlockEntity.getTierEffects()
  var found = false
  block search:
    var tier = 0'i32
    while tier < self.numLevels:
      for effect in tiers[][tier]:
        if effect.getId() == effectId:
          self.secondaryEffect = effectId
          self.secondaryTier = self.getEffectTier(effectId)
          found = true
          break search
      inc tier
  let wanted = self.secondaryEffect
  var tier = 0'i32
  while tier < self.numLevels:
    for effect in tiers[][tier]:
      if effect.getId() == wanted:
        if self.primaryEffect == wanted:
          return found
        if MobEffect.REGENERATION.getId() == wanted:
          return found
        self.secondaryEffect = 0
        return found
    inc tier
  self.secondaryEffect = 0
  found

proc isSecondaryEffectValid(self: BeaconBlockEntity, effectId: int32): bool {.impl: "beaconblockentity_isSecondaryEffectValid".} =
  let tiers = BeaconBlockEntity.getTierEffects()
  var tier = 0'i32
  while tier < self.numLevels:
    for effect in tiers[][tier]:
      if effect.getId() == effectId:
        if self.primaryEffect == effectId:
          return true
        return MobEffect.REGENERATION.getId() == effectId
    inc tier
  false

proc isEffectAvailable(self: BeaconBlockEntity, effectId: int32): bool {.impl: "beaconblockentity_isEffectAvailable".} =
  self.getEffectTier(effectId) <= self.numLevels

proc getEffectTier(self: BeaconBlockEntity, effectId: int32): int32 {.impl: "beaconblockentity_getEffectTier".} =
  let tiers = BeaconBlockEntity.getTierEffects()
  for tier in 0 ..< 4:
    for effect in tiers[][tier]:
      if effect.getId() == effectId:
        return int32(tier + 1)
  -1

proc isSecondaryAvailable(self: BeaconBlockEntity): bool {.impl: "beaconblockentity_isSecondaryAvailable".} =
  self.numLevels == 4

proc isPaymentItem(T: typedesc[BeaconBlockEntity], item: ItemInstance): bool {.impl: "beaconblockentity_isPaymentItem".} =
  if not item.valid or item.item == nil or item.isNull():
    return false
  let id = item.getId()
  id == int32(Item.mIronIngot.id) or id == int32(Item.mGoldIngot.id) or id == int32(Item.mDiamond.id) or id == int32(Item.mEmerald.id)

proc isEffectValid(self: BeaconBlockEntity, effectId: int32): bool {.impl: "beaconblockentity_isEffectValid".} =
  let tiers = BeaconBlockEntity.getTierEffects()
  var tier = 0'i32
  while tier < self.numLevels:
    for effect in tiers[][tier]:
      if effect.getId() == effectId:
        return true
    inc tier
  false
