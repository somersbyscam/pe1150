import gamemath
import api
import game/mobs/gamemobsutil

proc construct(self: Minecart, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "minecart_construct".} =
  construct(Entity(self), definitions, identifier)
  self.customName = ""
  construct(self.interpolator)
  self.unkd04 = 0
  self.baseLoopingSound = 0
  self.ridingLoopingSound = 0
  self.unkd18 = 0
  self.categories = self.categories or 0x10000
  self.unkf4 = 0x26
  self.enableAutoSendPosRot(true)
  self.defineData(0xb, 0'i32)
  self.defineData(0xc, 1'i32)
  self.defineData(0x10, 0'i32)
  self.defineData(0x11, 6'i32)
  self.defineData(0x12, 0'i8)
  self.setData(1, 0x28'i32)

proc setHealth(self: Minecart, health: int32) {.impl: "minecart_setHealth".} =
  self.setData(1, health)

proc destruct(self: Minecart) {.impl: "minecart_destruct".} =
  if self.level != nil:
    let player = self.getLevel().soundPlayer
    player.unregisterLoop(self.ridingLoopingSound)
    player.unregisterLoop(self.baseLoopingSound)
  Entity_destruct(self)

proc reloadHardcoded(self: Minecart, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "minecart_reloadHardcoded".} =
  if not self.initialized:
    self.unk1d8 = true
    self.setSize(0.98'f32, 0.7'f32)
    self.heightOffset = self.height * 0.5'f32
    self.unk1d9 = true
    self.registerLoopingSounds()

proc registerLoopingSounds(self: Minecart) {.impl: "minecart_registerLoopingSounds".} =
  let self {.cursor.} = self
  let player = self.getLevel().soundPlayer
  player.unregisterLoop(self.ridingLoopingSound)
  player.unregisterLoop(self.baseLoopingSound)
  self.ridingLoopingSound = player.registerLoop("minecart.inside", proc (state: var LoopingSoundState) {.closure, raises: [].} =
    state.volume = 0.0'f32
    if 0.0010000000474974513'f32 > self.unkd18 or not self.isRide():
      return
    let speed = self.unkd18
    let rolling = (if 0.0'f32 > speed: 0.0'f32 else: speed) * 0.699999988079071'f32
    state.volume = if 0.5'f32 < speed: 0.3499999940395355'f32 else: rolling
    state.pitch = 1.0'f32
    state.pos = self.getPos())
  self.baseLoopingSound = player.registerLoop("minecart.base", proc (state: var LoopingSoundState) {.closure, raises: [].} =
    state.volume = 0.0'f32
    if 0.0010000000474974513'f32 > self.unkd18 or self.isRide():
      return
    let speed = self.unkd18
    let rolling = (if speed > 0.0'f32: speed else: 0.0'f32) * 0.699999988079071'f32
    state.volume = if 0.5'f32 < speed: 0.3499999940395355'f32 else: rolling
    let pitch = state.pitch + 0.05000000074505806'f32
    let low = if 0.0'f32 > pitch: 0.0'f32 else: pitch
    state.pitch = if 1.0'f32 < pitch: 1.0'f32 else: low
    state.pos = self.getPos())

proc reloadHardcodedClient(self: Minecart, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "minecart_reloadHardcodedClient".} =
  self.unk1d8 = true
  self.unk1d9 = true
  self.setSize(0.98'f32, 0.7'f32)
  self.heightOffset = self.height * 0.5'f32
  self.registerLoopingSounds()

proc isPushable(self: Minecart): bool {.impl: "minecart_isPushable".} =
  true

proc hurtImpl(self: Minecart, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "minecart_hurtImpl".} =
  if self.getLevel().isClientSide():
    return true
  if self.isRemoved():
    return true
  self.setData(0xc, 0'i32 -% self.entityData.getInt(0xc))
  self.setData(0xb, 10'i32)
  self.markHurt()
  self.setData(1, self.entityData.getInt(1) -% (damage *% 8))
  let attacker = source.getEntity()
  let creative = attacker != nil and attacker.hasCategory(EntityCategory(1)) and
    Player(attacker).abilities.getBool(Abilities.INSTABUILD)
  if not creative:
    if self.entityData.getInt(1) > 0:
      return true
  self.removeAllRiders(true, false)
  for i in 0 ..< 4:
    var x = self.pos.x
    x = self.getLevel().getRandom().nextFloat() * 0.30000001192092896'f32 + -0.15000000596046448'f32 + x
    var y = self.pos.y
    y = self.getLevel().getRandom().nextFloat() * 0.10000000149011612'f32 + y
    var z = self.pos.z + -0.15000000596046448'f32
    z = self.getLevel().getRandom().nextFloat() * 0.30000001192092896'f32 + z
    discard self.getLevel().addParticle(ParticleType(4), Vec3(x: x, y: y, z: z), Vec3.ZERO, 0)
  let drops = if creative: false else: self.getLevel().getGameRules().getBool(GameRules.DO_ENTITY_DROPS)
  self.destroy(source, drops)
  true

proc setHurtDir(self: Minecart, dir: int32) {.impl: "minecart_setHurtDir".} =
  self.setData(0xc, dir)

proc getHurtDir(self: Minecart): int32 {.impl: "minecart_getHurtDir".} =
  self.entityData.getInt(0xc)

proc setHurtTime(self: Minecart, time: int32) {.impl: "minecart_setHurtTime".} =
  self.setData(0xb, time)

proc getHealth(self: Minecart): int32 {.impl: "minecart_getHealth".} =
  self.entityData.getInt(1)

proc destroy(self: Minecart, source: EntityDamageSource, dropMinecartComponents: bool) {.impl: "minecart_destroy".} =
  if dropMinecartComponents:
    discard self.spawnAtLocation(initItemInstance(Item.mMinecart, 1), 0.0'f32)
  if self.containerComponent != nil:
    self.containerComponent.container.dropContents(self.getRegion(), self.pos, true)
  self.remove()

proc animateHurt(self: Minecart) {.impl: "minecart_animateHurt".} =
  if self.entityData.getInt(0xb) == 0:
    self.setData(0xc, 0'i32 -% self.entityData.getInt(0xc))
    self.setData(0xb, 10'i32)
    self.setData(1, -10'i32)
    self.markHurt()

proc getHurtTime(self: Minecart): int32 {.impl: "minecart_getHurtTime".} =
  self.entityData.getInt(0xb)

proc isPickable(self: Minecart): bool {.impl: "minecart_isPickable".} =
  not self.isRemoved()

proc updateRidersAndSpeed(self: Minecart) =
  let count = self.riders.len
  for i in 0 ..< count:
    let rider = self.riders[i]
    rider.setPreviousPosRot(rider.pos, rider.rot)
    self.positionRider(self.riders[i], 0.0'f32)
  let dx = self.pos.x - self.posOld.x
  let dy = self.pos.y - self.posOld.y
  let dz = self.pos.z - self.posOld.z
  let moved = sqrt(dz * dz + dx * dx + dy * dy)
  self.unkd18 = moved * 0.05000000074505806'f32 + self.unkd18 * 0.949999988079071'f32

proc normalTick(self: Minecart) {.impl: "minecart_normalTick".} =
  self.setPreviousPosRot(self.pos, self.rot)
  if self.getLevel().isClientSide():
    self.interpolator.tick(self)
    self.updateRidersAndSpeed()
    return
  if self.entityData.getInt(0xb) > 0:
    self.setData(0xb, self.entityData.getInt(0xb) - 1)
  if self.entityData.getInt(1) <= 0x13:
    self.setData(1, self.entityData.getInt(1) + 1)
  if -16.0'f32 > self.pos.y:
    self.outOfWorld()
  self.velocity.y = self.velocity.y + -0.03999999910593033'f32
  let region = self.getRegion()
  var spot = initBlockPos(self.pos)
  if BaseRailBlock.isRail(region, BlockPos(x: spot.x, y: spot.y -% 1, z: spot.z)):
    spot.y = spot.y -% 1
    self.fallDistance = 0.0'f32
  let full = region.getBlockAndData(spot)
  if BaseRailBlock.isRail(int32(full.id.value)):
    self.applyNaturalSlowdown()
  Entity_normalTick(self)
  self.checkInsideBlocks(0.0010000000474974513'f32)
  self.rot.x = 0.0'f32
  let dx = self.posOld.x - self.pos.x
  let dz = self.posOld.z - self.pos.z
  var yaw: float32
  if float64(dz * dz + dx * dx) > 0.001:
    yaw = float32(arctan2(float64(dz), float64(dx))) * 180.0'f32 / Math.PI
    self.rot.y = yaw
    if self.flipped:
      yaw = yaw + 180.0'f32
      self.rot.y = yaw
  else:
    yaw = self.rot.y
  var turn = (yaw - self.rotPrev.y) mod 360.0'f32
  if not (turn < 180.0'f32):
    turn = -360.0'f32 + turn
  if turn < -180.0'f32:
    turn = 360.0'f32 + turn
  if not (turn >= -170.0'f32) or turn >= 170.0'f32:
    self.rot.y = yaw + 180.0'f32
    self.flipped = not self.flipped
  self.setRot(self.rot)
  let box = self.aabb.grow(Vec3(x: 0.20000000298023224'f32, y: 0.0'f32, z: 0.20000000298023224'f32))
  let nearby = region.getEntities(self, box)[]
  for entity in nearby:
    if entity != nil and entity.isPushable() and entity.hasCategory(EntityCategory(0x10000)) and
        not self.isRider(entity):
      entity.push(self, false)
  discard self.updateWaterState()
  self.updateInsideBlock()
  self.updateRidersAndSpeed()

proc getShadowHeightOffs(self: Minecart): float32 {.impl: "minecart_getShadowHeightOffs".} =
  0

proc push(self: Minecart, other: Entity, a1: bool) {.impl: "minecart_push".} =
  if self.getLevel().isClientSide():
    return
  if other.canBePulledIntoVehicle() and self.getType() == 0 and self.canAddRider(other):
    discard other.startRiding(self)
  let dx = other.pos.x - self.pos.x
  let dz = other.pos.z - self.pos.z
  var distSqr = dz * dz + dx * dx
  if not (9.999999747378752e-05'f32 <= distSqr):
    return
  let inv = 1.0'f32 / sqrt(distSqr)
  var limit = inv
  limit = minss(inv, 1.0'f32)
  let k = limit * 0.10000000149011612'f32 * (1.0'f32 - self.unk144)
  let px = dx * inv * k
  let pz = k * (dz * inv)
  let hx = px * 0.5'f32
  let hz = pz * 0.5'f32
  if other.getEntityTypeId() != 0x80054:
    self.push(Vec3(x: -hx, y: 0.0'f32, z: -hz))
    if not a1:
      other.push(Vec3(x: px * 0.125'f32, y: 0.0'f32, z: pz * 0.125'f32))
    return
  var ox = other.pos.x - self.pos.x
  var oz = other.pos.z - self.pos.z
  var oy: float32
  let length = sqrt(oz * oz + ox * ox)
  if 9.999999747378752e-05'f32 <= length:
    let scale = 1.0'f32 / length
    ox = ox * scale
    oz = oz * scale
    oy = 0.0'f32
  else:
    ox = Vec3.ZERO.x
    oy = Vec3.ZERO.y
    oz = Vec3.ZERO.z
  let angle = Math.DEGRAD * self.rot.y * Math.mSinScale
  var c = Math.mSin[ftoi(angle + 16384.0'f32) and 0xffff]
  var s = Math.mSin[ftoi(angle) and 0xffff]
  var cy: float32
  let norm = sqrt(s * s + c * c)
  if 9.999999747378752e-05'f32 <= norm:
    let scale = 1.0'f32 / norm
    c = c * scale
    s = s * scale
    cy = 0.0'f32
  else:
    c = Vec3.ZERO.x
    cy = Vec3.ZERO.y
    s = Vec3.ZERO.z
  if not (abs(s * oz + c * ox + cy * oy) >= 0.800000011920929'f32):
    return
  let vx = self.velocity.x
  let vz = self.velocity.z
  let wx = other.velocity.x
  let wz = other.velocity.z
  let cart = Minecart(other)
  if cart.getType() == 0 and self.getType() != 0:
    self.velocity.x = self.velocity.x * 0.20000000298023224'f32
    self.velocity.z = 0.20000000298023224'f32 * self.velocity.z
    self.push(Vec3(x: other.velocity.x - hx, y: 0.0'f32, z: other.velocity.z - hz))
    other.velocity.x = other.velocity.x * 0.949999988079071'f32
    other.velocity.z = 0.949999988079071'f32 * other.velocity.z
    return
  if cart.getType() != 0 and self.getType() == 0:
    other.velocity.x = other.velocity.x * 0.20000000298023224'f32
    other.velocity.z = 0.20000000298023224'f32 * other.velocity.z
    other.push(Vec3(x: hx + self.velocity.x, y: 0.0'f32, z: hz + self.velocity.z))
    self.velocity.x = self.velocity.x * 0.949999988079071'f32
    self.velocity.z = 0.949999988079071'f32 * self.velocity.z
    return
  self.velocity.x = self.velocity.x * 0.20000000298023224'f32
  self.velocity.z = self.velocity.z * 0.20000000298023224'f32
  self.push(Vec3(x: ((vx + wx) - px) * 0.5'f32, y: 0.0'f32, z: ((vz + wz) - pz) * 0.5'f32))
  other.velocity.x = other.velocity.x * 0.20000000298023224'f32
  other.velocity.z = 0.20000000298023224'f32 * other.velocity.z
  other.push(Vec3(x: (vx + wx + px) * 0.5'f32, y: 0.0'f32, z: (vz + wz + pz) * 0.5'f32))

proc push(self: Minecart, delta: Vec3) {.impl: "minecart_pushV2".} =
  Entity_push(self, delta)

proc lerpTo(self: Minecart, pos: Vec3, rot: Vec2, steps: int32) {.impl: "minecart_lerpTo".} =
  self.interpolator.lerpTo(pos, rot, steps)

proc getDisplayBlock(self: Minecart): Block {.impl: "minecart_getDisplayBlock".} =
  if self.entityData.getInt8(0x12) == 1:
    let id = uint32(self.entityData.getInt(0x10)) and 0xffff'u32
    if id - 1 < 0xfe'u32:
      return Block.mBlocks[int(id)]
    return nil
  self.getDefaultDisplayBlock()

proc hasCustomDisplay(self: Minecart): bool {.impl: "minecart_hasCustomDisplay".} =
  self.entityData.getInt8(0x12) == 1

proc getDefaultDisplayBlock(self: Minecart): Block {.impl: "minecart_getDefaultDisplayBlock".} =
  nil

proc getDisplayData(self: Minecart): int32 {.impl: "minecart_getDisplayData".} =
  if self.entityData.getInt8(0x12) == 1:
    return ashr(self.entityData.getInt(0x10), 16)
  self.getDefaultDisplayData()

proc getDefaultDisplayData(self: Minecart): int32 {.impl: "minecart_getDefaultDisplayData".} =
  0

proc getDisplayOffset(self: Minecart): int32 {.impl: "minecart_getDisplayOffset".} =
  if self.entityData.getInt8(0x12) == 1:
    return self.entityData.getInt(0x11)
  self.getDefaultDisplayOffset()

proc getDefaultDisplayOffset(self: Minecart): int32 {.impl: "minecart_getDefaultDisplayOffset".} =
  6

proc setDisplayBlock(self: Minecart, blockId: int32) {.impl: "minecart_setDisplayBlock".} =
  var data: int32
  if self.entityData.getInt8(0x12) == 1:
    data = ashr(self.entityData.getInt(0x10), 16)
  else:
    data = self.getDefaultDisplayData()
  self.setData(0x10, (data shl 16) or (blockId and 0xffff))
  self.setData(0x12, 1'i8)

proc setCustomDisplay(self: Minecart, custom: bool) {.impl: "minecart_setCustomDisplay".} =
  self.setData(0x12, int8(custom))

proc setDisplayData(self: Minecart, data: int32) {.impl: "minecart_setDisplayData".} =
  var blockValue = 0'i32
  var blk: Block
  var inRange = true
  if self.entityData.getInt8(0x12) == 1:
    let id = uint32(self.entityData.getInt(0x10)) and 0xffff'u32
    if id - 1 < 0xfe'u32:
      blk = Block.mBlocks[int(id)]
    else:
      inRange = false
  else:
    blk = self.getDefaultDisplayBlock()
  if inRange and blk != nil:
    blockValue = int32(blk.blockId.value)
  self.setData(0x10, blockValue or (data shl 16))
  self.setData(0x12, 1'i8)

proc setDisplayOffset(self: Minecart, offset: int32) {.impl: "minecart_setDisplayOffset".} =
  self.setData(0x11, offset)
  self.setData(0x12, 1'i8)

proc setCustomName(self: Minecart, name: string) {.impl: "minecart_setCustomName".} =
  self.customName = name

proc getAName(self: Minecart): string {.impl: "minecart_getAName".} =
  if self.customName.len != 0:
    return self.customName
  ""

proc hasCustomName(self: Minecart): bool {.impl: "minecart_hasCustomName".} =
  self.customName.len != 0

proc getCustomName(self: Minecart): string {.impl: "minecart_getCustomName".} =
  self.customName

proc applyNaturalSlowdown(self: Minecart) {.impl: "minecart_applyNaturalSlowdown".} =
  let factor = if self.isRide(): 0.997'f32 else: 0.9599999785423279'f32
  self.velocity.x = self.velocity.x * factor
  self.velocity.y = 0
  self.velocity.z = factor * self.velocity.z

proc readAdditionalSaveData(self: Minecart, tag: CompoundTag) {.impl: "minecart_readAdditionalSaveData".} =
  if tag.getBoolean("CustomDisplayTile"):
    self.setDisplayBlock(tag.getInt("DisplayTile"))
    self.setDisplayData(tag.getInt("DisplayData"))
    self.setData(0x11, tag.getInt("DisplayOffset"))
    self.setData(0x12, 1'i8)
  var hasName = false
  if tag.contains("CustomName"):
    hasName = tag.getString("CustomName").len != 0
  if hasName:
    self.customName = tag.getString("CustomName")

proc addAdditionalSaveData(self: Minecart, tag: CompoundTag) {.impl: "minecart_addAdditionalSaveData".} =
  if self.entityData.getInt8(0x12) == 1:
    tag.putBoolean("CustomDisplayTile", true)
    let blk = self.getDisplayBlock()
    tag.putInt("DisplayTile", if blk != nil: int32(blk.blockId.value) else: 0'i32)
    tag.putInt("DisplayData", self.getDisplayData())
    tag.putInt("DisplayOffset", self.getDisplayOffset())
  if self.customName.len != 0:
    tag.putString("CustomName", self.customName)

proc getEntityTypeId(self: Minecart): int32 {.impl: "minecart_getEntityTypeId".} =
  0x80054

proc getShadowRadius(self: Minecart): float32 {.impl: "minecart_getShadowRadius".} =
  0

proc getControllingPlayer(self: Minecart): EntityUniqueID {.impl: "minecart_getControllingPlayer".} =
  EntityUniqueID(id: -1)

proc onBounceStarted(self: Minecart, pos: BlockPos, blk: FullBlock) {.impl: "minecart_onBounceStarted".} =
  self.velocity.y = self.velocity.y * 0.949999988079071'f32
