import gamemath
import api
import game/world/worldtypes

proc actionPacket(player: Entity, pos: BlockPos, face: int32, action: int32): PlayerActionPacket =
  PlayerActionPacket(unk4: 2, unk8: 1, pos: pos, face: face, action: action, runtimeId: player.getRuntimeID())

proc construct(self: GameMode, packetSender: PacketSender, level: Level) {.impl: "gamemode_construct".} =
  self.packetSender = packetSender
  self.level = level
  self.destroyBlockPos = BlockPos(x: -1, y: -1, z: -1)
  self.oldDestroyProgress = 0
  self.destroyProgress = 0
  self.unk20 = 0
  self.longPickRange = false
  self.nextBuildTime = 0
  self.unk34 = 0
  self.unk3c = 0
  self.unk44 = 250
  self.buildDelay = 200
  self.unk54 = 200

proc destruct(self: GameMode) {.impl: "gamemode_destruct".} =
  discard

proc interact(self: GameMode, player: Player, entity: Entity): bool {.impl: "gamemode_interact".} =
  player.interact(entity)

proc attack(self: GameMode, player: Player, entity: Entity) {.impl: "gamemode_attack".} =
  if not self.level.getAdventureSettings().noPvM or not entity.hasCategory(EntityCategory(2)):
    player.attack(entity)

proc canDestroy(self: GameMode, player: Player, pos: BlockPos, face: int8): bool {.impl: "gamemode_canDestroy".} =
  let selected = player.getSupplies().getSelectedItem()
  player.getRegion().checkBlockDestroyPermissions(player, pos, selected, Item.mGenerateDenyParticleEffect)

proc startDestroyBlock(self: GameMode, player: Player, pos: BlockPos, face: int8, hasDestroyedBlock: var bool): bool {.impl: "gamemode_startDestroyBlock".} =
  let region = player.getRegion()
  let selected = player.getSupplies().getSelectedItem()
  let deny = Item.mGenerateDenyParticleEffect
  let allowed = region.checkBlockDestroyPermissions(player, pos, selected, deny)
  hasDestroyedBlock = false
  if not allowed:
    let clientSide = player.getLevel().isClientSide()
    if deny and clientSide:
      sendPacket(self.packetSender, actionPacket(player, pos, int32(face), 0x11))
    return false
  if player.isCreative():
    if self.creativeDestroyBlock(player, pos, face):
      hasDestroyedBlock = true
      self.unk34 = self.unk44 *% 1000000 +% steadyClockNowNs()
      return true
    return false
  discard self.level.extinguishFire(player.getRegion(), pos, face)
  let blockId = player.getRegion().getBlockID(pos)
  if blockId.value != 0 and zfEq(self.destroyProgress, 0.0'f32):
    if not Block.mBlocks[int(blockId.value)].attack(player, pos):
      return false
    if player.getLevel().isClientSide():
      sendPacket(self.packetSender, actionPacket(player, pos, int32(face), 0))
  self.unk20 = getTimeS()
  if blockId.value != 0:
    let progress = player.getDestroyProgress(Block.mBlocks[int(blockId.value)])
    if 1.0'f32 <= progress:
      if self.destroyBlock(player, pos, face):
        self.unk34 = self.unk44 *% 1000000 +% steadyClockNowNs()
        hasDestroyedBlock = true
        return false
  true

proc creativeDestroyBlock(self: GameMode, player: Player, pos: BlockPos, face: int8): bool {.impl: "gamemode_creativeDestroyBlock".} =
  if not self.level.extinguishFire(player.getRegion(), pos, face):
    if not self.destroyBlock(player, pos, face):
      return false
  elif player.getLevel().isClientSide():
    sendPacket(self.packetSender, actionPacket(player, pos, int32(face), 0))
  true

proc destroyBlock(self: GameMode, player: Player, pos: BlockPos, face: int8): bool {.impl: "gamemode_destroyBlock".} =
  let region = player.getRegion()
  let full = region.getBlockAndData(pos)
  let blk = Block.mBlocks[int(full.id.value)]
  if not player.canUseCommandBlocks():
    if blk.isType(Block.mCommandBlock) or blk.isType(Block.mChainCommandBlock) or
        blk.isType(Block.mRepeatingCommandBlock):
      return false
  if not player.isCreative():
    result = self.destroyBlockInternal(player, pos, 0)
    let canDestroy = player.canDestroy(blk)
    var held = player.getSelectedItem()[]
    var copy = initItemInstance(held)
    if copy.valid and copy.item != nil and not copy.isNull():
      copy.mineBlock(full.id, pos.x, pos.y, pos.z, player)
      if not copy.valid or copy.item == nil or copy.isNull():
        let slot = player.getSupplies().getSelectedSlot()
        player.getSupplies().clearSlot(slot.slot, slot.containerId)
      else:
        player.setSelectedItem(copy)
    if canDestroy and result:
      blk.playerDestroy(player, pos, int32(full.data))
  else:
    let carried = player.getCarriedItem()
    if not carried.valid or carried.item == nil or carried[].isNull() or carried.item.canDestroyInCreative():
      result = self.destroyBlockInternal(player, pos, 0)
    else:
      result = false

proc canUseBlock(self: GameMode, player: Player, blk: Block): bool {.impl: "gamemode_canUseBlock".} =
  if player.canUseCommandBlocks():
    return true
  not (blk.isType(Block.mCommandBlock) or blk.isType(Block.mChainCommandBlock) or
    blk.isType(Block.mRepeatingCommandBlock))

proc destroyBlockInternal(self: GameMode, player: Player, pos: BlockPos, face: int8): bool {.impl: "gamemode_destroyBlockInternal".} =
  let region = player.getRegion()
  let blk = region.getBlock(pos)
  if blk.isType(Block.mAir):
    return false
  let before = region.getBlockAndData(pos)
  result = blk.playerWillDestroy(player, pos, int32(before.data))
  let after = region.getBlockAndData(pos)
  if result and (after.id.value != before.id.value or after.data != before.data):
    let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
    let center = initVec3(BlockPos(x: half.x + pos.x, y: half.y + pos.y, z: half.z + pos.z))
    self.level.broadcastDimensionEvent(player.getRegion(), LevelEvent(0x7d1), center,
      int32(before.id.value) or (int32(before.data) shl 8), nil)
    MinecraftEventing.fireEventBlockBroken(player, before, MinecraftEventingBlockPlacementMethod(0))
    sendPacket(self.packetSender, actionPacket(player, BlockPos(), 0, 2))
    sendPacket(self.packetSender, RemoveBlockPacket(unk4: 2, unk8: 1, pos: pos))

proc continueDestroyBlock(self: GameMode, player: Player, pos: BlockPos, face: int8, hasDestroyedBlock: var bool): bool {.impl: "gamemode_continueDestroyBlock".} =
  let now = steadyClockNowNs()
  hasDestroyedBlock = false
  let selected = player.getSupplies().getSelectedItem()
  if not player.getRegion().checkBlockDestroyPermissions(player, pos, selected, Item.mGenerateDenyParticleEffect):
    return false
  if player.isCreative():
    if self.unk34 < now:
      self.unk34 = self.unk44 *% 1000000 +% now
      if not self.creativeDestroyBlock(player, pos, face):
        return false
      hasDestroyedBlock = true
    return true
  let region = player.getRegion()
  if now < self.unk34:
    return true
  if pos.x == self.destroyBlockPos.x and pos.y == self.destroyBlockPos.y and
      pos.z == self.destroyBlockPos.z and player.destroying:
    let blk = region.getBlock(pos)
    if blk.isType(Block.mAir):
      return true
    let elapsed = float32(getTimeS() - self.unk20)
    self.destroyProgress = self.getDestroyRate(player, blk) * 20.0'f32 * elapsed + self.destroyProgress
    if self.unk3c < now:
      self.unk3c = self.unk54 *% 1000000 +% now
      let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
      let center = initVec3(BlockPos(x: half.x + pos.x, y: half.y + pos.y, z: half.z + pos.z))
      player.getLevel().playSynchronizedSound(player.getRegion(), LevelSoundEvent(1), center,
        int32(blk.blockId.value), EntityType(1), false, false)
    self.unk20 = getTimeS()
    if 1.0'f32 > self.destroyProgress:
      return true
    discard self.destroyBlock(player, pos, face)
    self.destroyProgress = 0
    self.oldDestroyProgress = 0
    hasDestroyedBlock = true
    self.unk34 = self.unk44 *% 1000000 +% steadyClockNowNs()
    return true
  self.stopDestroyBlock(player)
  self.destroyProgress = 0
  self.oldDestroyProgress = 0
  self.destroyBlockPos = pos
  self.unk20 = getTimeS()
  if player.getLevel().isClientSide():
    sendPacket(self.packetSender, actionPacket(player, pos, int32(face), 0))
  else:
    discard self.level.extinguishFire(player.getRegion(), pos, face)
  region.getBlock(pos).attack(player, pos)

proc getDestroyRate(self: GameMode, player: Player, blk: Block): float32 {.impl: "gamemode_getDestroyRate".} =
  result = player.getDestroyProgress(blk)
  if player.hasEffect(MobEffect.DIG_SPEED):
    let amplifier = player.getEffect(MobEffect.DIG_SPEED)[].getAmplifier()
    result = float32(float64(result) * pow(1.2000000476837158, float64(amplifier + 1)))
  if player.hasEffect(MobEffect.DIG_SLOWDOWN):
    let amplifier = player.getEffect(MobEffect.DIG_SLOWDOWN)[].getAmplifier()
    result = float32(float64(result) * pow(0.699999988079071, float64(amplifier + 1)))

proc stopDestroyBlock(self: GameMode, player: Player) {.impl: "gamemode_stopDestroyBlock".} =
  if not player.isCreative():
    if player.getLevel().isClientSide():
      sendPacket(self.packetSender, actionPacket(player, self.destroyBlockPos, 0, 1))
    self.destroyProgress = 0
    self.unk34 = 0

proc startBuildBlock(self: GameMode, player: Player, pos: BlockPos, face: int8) {.impl: "gamemode_startBuildBlock".} =
  discard self.buildBlock(player, pos, face)
  self.nextBuildTime = self.buildDelay *% 1000000 +% steadyClockNowNs()

proc buildBlock(self: GameMode, player: Player, pos: BlockPos, face: int8): bool {.impl: "gamemode_buildBlock".} =
  var held = player.getSelectedItem()[]
  var item = initItemInstance(held)
  let before = initItemInstance(item)
  let hit = self.level.getHitResult()
  var done = false
  if item.valid and item.item != nil and not item.isNull() and item.isLiquidClipItem() and hit.isHitLiquid:
    done = self.useItemOn(player, item, hit.liquid, hit.liquidFace, hit.liquidPos)
  if not done:
    done = self.useItemOn(player, item, pos, face, hit.pos)
  if before != item:
    player.setSelectedItem(item)
  if done:
    player.swing()
  done

proc continueBuildBlock(self: GameMode, player: Player, pos: BlockPos, face: int8) {.impl: "gamemode_continueBuildBlock".} =
  if self.nextBuildTime < steadyClockNowNs():
    self.nextBuildTime = self.buildDelay *% 1000000 +% steadyClockNowNs()
    discard self.buildBlock(player, pos, face)

proc stopBuildBlock(self: GameMode, player: Player) {.impl: "gamemode_stopBuildBlock".} =
  discard

proc useItemOn(self: GameMode, player: Player, item: var ItemInstance, pos: BlockPos, face: int8, clickPos: Vec3): bool {.impl: "gamemode_useItemOn".} =
  let origin = initVec3(pos)
  let offsetX = clickPos.x - origin.x
  let offsetY = clickPos.y - origin.y
  let offsetZ = clickPos.z - origin.z
  let blockId = player.getRegion().getBlockID(pos)
  if player.getLevel().isClientSide():
    let slot = player.getSupplies().getSelectedSlot()
    sendPacket(self.packetSender, UseItemPacket(unk4: 2, unk8: 1, pos: pos, blockId: blockId.value,
      face: face, playerPos: player.getPos(), clickPos: Vec3(x: offsetX, y: offsetY, z: offsetZ),
      item: initItemInstance(item), slot: slot.slot))
  if blockId.value == Block.mInvisibleBedrock.blockId.value:
    return false
  var held = player.getCarriedItem()
  if (not player.isSneaking() or not held.valid or held.item == nil or held[].isNull()) and
      blockId.value > BlockID.AIR.value:
    if Block.mBlocks[int(blockId.value)].use(player, pos):
      return true
  if not item.valid or item.item == nil or item.isNull():
    return false
  let placed = item.blockObj
  if placed != nil and not player.canUseCommandBlocks():
    if placed.isType(Block.mCommandBlock) or placed.isType(Block.mChainCommandBlock) or
        placed.isType(Block.mRepeatingCommandBlock):
      return false
  var used: bool
  if not player.isCreative():
    used = item.useOn(player, pos.x, pos.y, pos.z, face, offsetX, offsetY, offsetZ)
  else:
    let aux = item.getAuxValue()
    let count = item.count
    used = item.useOn(player, pos.x, pos.y, pos.z, face, offsetX, offsetY, offsetZ)
    item.setAuxValue(int16(aux))
    item.count = min(count, item.getMaxStackSize())
  if not used:
    return false
  if item.valid and item.item != nil:
    if not item.isNull() and item.count == 0:
      let slot = player.getSupplies().getSelectedSlot()
      player.getSupplies().clearSlot(slot.slot, slot.containerId)
  true

proc useItem(self: GameMode, player: Player, item: var ItemInstance): bool {.impl: "gamemode_useItem".} =
  let count = item.count
  let before = initItemInstance(item)
  let used = item.use(player)
  if player.getLevel().isClientSide():
    let slot = player.getSupplies().getSelectedSlot()
    sendPacket(self.packetSender, UseItemPacket(unk4: 2, unk8: 1, blockId: 0, face: -1,
      item: initItemInstance(before), slot: slot.slot))
  (used != addr item) or (used.count != count)

proc getPickRange(self: GameMode, player: Player, inputMode: InputMode, vr: bool): float32 {.impl: "gamemode_getPickRange".} =
  if self.longPickRange:
    return 1000.0'f32
  result = 12.0'f32
  if vr:
    if player != nil:
      result = if player.isCreative(): 12.0'f32 else: 7.0'f32
  elif inputMode == InputMode.mouse:
    result = 5.699999809265137'f32
  elif inputMode == InputMode.gamePad or inputMode == InputMode.motionController:
    result = 5.599999904632568'f32
  elif player != nil:
    result = if player.isCreative(): 12.0'f32 else: 6.699999809265137'f32

proc releaseUsingItem(self: GameMode, player: Player) {.impl: "gamemode_releaseUsingItem".} =
  var carried = player.getCarriedItem()
  if not player.isCreative() or not carried.valid or carried.item == nil or carried[].isNull():
    if self.level.isClientSide():
      sendPacket(self.packetSender, actionPacket(player, BlockPos(), 0, 5))
    player.releaseUsingItem()
    return
  let heldItem = carried.item
  let aux = carried[].getAuxValue()
  if self.level.isClientSide():
    sendPacket(self.packetSender, actionPacket(player, BlockPos(), 0, 5))
  player.releaseUsingItem()
  if heldItem == nil:
    return
  carried = player.getCarriedItem()
  if not carried.valid or carried.item == nil or carried[].isNull():
    return
  if player.getCarriedItem().item != heldItem:
    return
  var copy = initItemInstance(player.getCarriedItem()[])
  copy.setAuxValue(int16(aux))
  player.setCarriedItem(copy)

proc releaseUsingItemInternal(self: GameMode, player: Player) {.impl: "gamemode_releaseUsingItemInternal".} =
  if self.level.isClientSide():
    sendPacket(self.packetSender, actionPacket(player, BlockPos(), 0, 5))
  player.releaseUsingItem()

proc getOldDestroyProgress(self: GameMode): float32 {.impl: "gamemode_getOldDestroyProgress".} =
  self.oldDestroyProgress

proc getDestroyProgress(self: GameMode): float32 {.impl: "gamemode_getDestroyProgress".} =
  self.destroyProgress

proc setTrialMode(self: GameMode, value: bool) {.impl: "gamemode_setTrialMode".} =
  discard

proc isInTrialMode(self: GameMode): bool {.impl: "gamemode_isInTrialMode".} =
  false

proc tick(self: GameMode) {.impl: "gamemode_tick".} =
  self.oldDestroyProgress = self.destroyProgress

proc getHitProgress(self: GameMode, a: float32): float32 {.impl: "gamemode_getHitProgress".} =
  if not (0.0'f32 >= self.destroyProgress):
    (self.destroyProgress - self.oldDestroyProgress) * a + self.oldDestroyProgress
  else:
    0.0'f32

proc registerUpsellScreenCallback(self: GameMode, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "gamemode_registerUpsellScreenCallback".} =
  discard

proc toggleLongPickRange(self: GameMode) {.impl: "gamemode_toggleLongPickRange".} =
  self.longPickRange = not self.longPickRange
