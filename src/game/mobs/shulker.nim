import api
import game/mobs/gamemobsutil

proc construct(self: Shulker, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "shulker_construct".} =
  construct(Mob(self), definitions, identifier)
  self.unkf98 = 6
  self.oldAttachPosition = default(BlockPos)
  self.unkfb0 = false
  self.unkfb1 = false
  self.unkf4 = 0x33
  self.defineData(0x41, 0'i8)
  self.defineData(0x43, BlockPos(x: 0, y: 0, z: 0))
  self.defineData(0x42, 0'i16)
  self.defineData(0x40, 0'i32)
  self.setCollidableMob(true)

proc reloadHardcoded(self: Shulker, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "shulker_reloadHardcoded".} =
  if int32(initMethod) == 2 and not self.initialized:
    self.rot.y = 180.0'f32
    self.rotPrev.y = 180.0'f32
    self.unkfb1 = false
    var body: ShulkerBodyControl
    new(body)
    construct(body, Mob(self))
    self.bodyControl = body
    self.setCollidableMob(true)
    let here = initBlockPos(self.pos)
    let rel = here.relative(self.entityData.getInt8(0x41), 1)
    let face = self.entityData.getInt8(0x41)
    if self.getRegion().isSolidBlockingBlock(rel):
      let blk = self.getRegion().getBlock(rel)
      if face != 0 or blk.blockId.value != Block.mPiston.blockId.value:
        let opposite = here.relative(Facing.OPPOSITE_FACING[int(self.entityData.getInt8(0x41))], 1)
        if not self.getRegion().isSolidBlockingBlock(opposite):
          self.calculateMbb()
          return
    var i = 0'i32
    while i < 6:
      let p = here.relative(int8(i), 1)
      var needsFace = false
      if i != 0:
        needsFace = not self.getRegion().isSolidBlockingBlock(here.relative(Facing.OPPOSITE_FACING[int(i)], 1))
      if self.getRegion().isSolidBlockingBlock(p):
        let blk = self.getRegion().getBlock(p)
        if needsFace or blk.blockId.value != Block.mPiston.blockId.value:
          self.setData(0x41, int8(i))
          break
      i = i + 1
    self.calculateMbb()
    self.setPersistent()

proc getAttachFace(self: Shulker): int32 {.impl: "shulker_getAttachFace".} =
  int32(self.entityData.getInt8(0x41))

proc isValidAttach(self: Shulker, pos: BlockPos, face: int8): bool {.impl: "shulker_isValidAttach".} =
  if not self.getRegion().isSolidBlockingBlock(pos):
    return false
  let blk = self.getRegion().getBlock(pos)
  not (face == 0 and blk.blockId.value == Block.mPiston.blockId.value)

proc calculateMbb(self: Shulker) {.impl: "shulker_calculateMbb".} =
  let half = 0.5'f32
  let s = Math.mSin[ftoi(Math.PI * Math.mSinScale * (self.peekAmount + half)) and 0xffff] * half
  let rest = half - s
  let g = (Math.mSin[ftoi((self.oldPeekAmount + half) * Math.PI * Math.mSinScale) and 0xffff] * half - half) + rest
  var push = Vec3(x: 0, y: 0, z: 0)
  let x = self.pos.x
  let y = self.pos.y
  let z = self.pos.z
  case self.entityData.getInt8(0x41)
  of 0:
    self.aabb = initAABB(x + -0.5'f32, y, -0.5'f32 + z, x + half, (1.5'f32 - s) + y, z + half)
    push.y = g
  of 1:
    self.aabb = initAABB(x + -0.5'f32, y - rest, -0.5'f32 + z, x + half, y + 1.0'f32, z + half)
    push.y = -g
  of 2:
    self.aabb = initAABB(x + -0.5'f32, y, -0.5'f32 + z, x + half, y + 1.0'f32, (1.0'f32 - s) + z)
    push.z = g
  of 3:
    self.aabb = initAABB(-0.5'f32 + x, y, (s + -1.0'f32) + z, x + half, 1.0'f32 + y, z + half)
    push.z = -g
  of 4:
    self.aabb = initAABB(x + -0.5'f32, y, -0.5'f32 + z, (1.0'f32 - s) + x, y + 1.0'f32, z + half)
    push.x = g
  of 5:
    self.aabb = initAABB((s + -1.0'f32) + x, y, -0.5'f32 + z, x + half, y + 1.0'f32, z + half)
    push.x = -g
  else:
    discard
  let dx = self.aabb.max.x - self.aabb.min.x
  let dz = self.aabb.max.z - self.aabb.min.z
  self.width = if not (dx >= dz): dz else: dx
  self.height = self.aabb.max.y - self.aabb.min.y
  if g > 0.0'f32:
    let found = self.getRegion().getEntities(self, self.aabb)
    var i = 0
    while i < found[].len:
      let other = found[][i]
      if other.getEntityTypeId() != 0xb36 and not other.unkd4:
        other.move(push)
      i = i + 1

proc setAttachFace(self: Shulker, face: int8) {.impl: "shulker_setAttachFace".} =
  self.setData(0x41, face)

proc getEntityTypeId(self: Shulker): int32 {.impl: "shulker_getEntityTypeId".} =
  0xb36

proc useNewAi(self: Shulker): bool {.impl: "shulker_useNewAi".} =
  true

proc aiStep(self: Shulker) {.impl: "shulker_aiStep".} =
  Mob_aiStep(self)
  self.velocity = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  self.rot.y = 0
  self.rotPrev.y = 0
  self.yBodyRot = 0

proc setAttachPos(self: Shulker, pos: BlockPos) {.impl: "shulker_setAttachPos".} =
  self.setData(0x43, pos)
  self.setData(0x42, 1'i16)
  self.unkfb0 = true

proc getAttachPos(self: Shulker): BlockPos {.impl: "shulker_getAttachPos".} =
  self.entityData.getPos(0x43)

proc getAttached(self: Shulker): bool {.impl: "shulker_getAttached".} =
  self.entityData.getShort(0x42) != 0

proc setPeekAmount(self: Shulker, amount: int32) {.impl: "shulker_setPeekAmount".} =
  self.setData(0x40, amount)

proc getPeekAmount(self: Shulker): int32 {.impl: "shulker_getPeekAmount".} =
  self.entityData.getInt(0x40)

proc findAttachFace(self: Shulker, attach: BlockPos) =
  let pistonId = Block.mPiston.blockId.value
  var dir = 0'i8
  while true:
    let side = attach.relative(dir, 1)
    if self.getRegion().isSolidBlockingBlock(side):
      let blk = self.getRegion().getBlock(side)
      if dir == 0:
        if blk.blockId.value == pistonId:
          dir = 1
          continue
      self.setData(0x41, dir)
      return
    dir = dir + 1
    if not (dir < 6):
      discard self.teleportSomewhere()
      return

proc normalTick(self: Shulker) {.impl: "shulker_normalTick".} =
  Mob_normalTick(self)
  var attach = self.entityData.getPos(0x43)
  var attached = self.entityData.getShort(0x42) != 0
  if not attached and not self.getLevel().isClientSide():
    attach = initBlockPos(self.pos)
    self.setAttachPos(attach)
    attached = true
  if self.isRiding():
    self.rot.y = self.ride.rot.y
    self.clientSideTeleportInterpolation = 0
    attached = false
  else:
    self.velocity = Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32)
    self.rot.y = 0.0'f32
    self.rotPrev.y = 0.0'f32
    self.yBodyRot = 0.0'f32
    let client = self.getLevel().isClientSide()
    if attached and not client:
      let behind = attach.relative(Facing.OPPOSITE_FACING[int(self.entityData.getInt8(0x41))], 1)
      let face = self.entityData.getInt8(0x41)
      var search = true
      if self.getRegion().isSolidBlockingBlock(behind):
        let opposite = Facing.OPPOSITE_FACING[int(face)]
        let blk = self.getRegion().getBlock(behind)
        if opposite != 0 or blk.blockId.value != Block.mPiston.blockId.value:
          search = false
      if search:
        self.findAttachFace(attach)
      let back = attach.relative(Facing.OPPOSITE_FACING[int(self.entityData.getInt8(0x41))], 1)
      if self.getRegion().isSolidBlockingBlock(back):
        discard self.teleportSomewhere()
  let target = float32(self.entityData.getInt(0x40)) * 0.009999999776482582'f32
  let old = self.peekAmount
  self.oldPeekAmount = old
  if old > target:
    let next = old + -0.05000000074505806'f32
    let low = if target > next: target else: next
    self.peekAmount = if 1.0'f32 < next: 1.0'f32 else: low
  elif not (old >= target):
    let next = old + 0.05000000074505806'f32
    let low = if 0.0'f32 > next: 0.0'f32 else: next
    self.peekAmount = if target < next: target else: low
  if attached:
    if self.getLevel().isClientSide():
      if self.clientSideTeleportInterpolation > 0 and self.unkfb1:
        self.clientSideTeleportInterpolation = self.clientSideTeleportInterpolation - 1
      else:
        self.oldAttachPosition = attach
    self.pos.x = float32(attach.x) + 0.5'f32
    self.pos.y = float32(attach.y)
    self.pos.z = float32(attach.z) + 0.5'f32
    self.calculateMbb()
  let grow = Vec3(x: 2.0'f32, y: 2.0'f32, z: 2.0'f32)
  let players = self.getRegion().getEntities(EntityType(0x100), self.aabb.grow(grow), nil)
  var i = 0
  while i < players[].len:
    players[][i].setCollidableMobNear(true)
    inc i
  let shulkers = self.getRegion().getEntities(EntityType(0x42), self.aabb.grow(grow), nil)
  i = 0
  while i < shulkers[].len:
    shulkers[][i].setCollidableMobNear(true)
    inc i

proc teleportSomewhere(self: Shulker): bool {.impl: "shulker_teleportSomewhere".} =
  if not self.isAlive():
    return true
  let origin = initBlockPos(self.pos)
  for attempt in 0 ..< 5:
    let rx = self.random.genrand_int32()
    let ry = self.random.genrand_int32()
    let rz = self.random.genrand_int32()
    let target = BlockPos(x: (8 - int32(rx mod 0x11'u32)) + origin.x, y: (8 - int32(ry mod 0x11'u32)) + origin.y,
                          z: (8 - int32(rz mod 0x11'u32)) + origin.z)
    if target.y > 0 and self.getRegion().isEmptyBlock(target):
      var face = -1'i8
      let below = target.relative(0, 1)
      if self.getRegion().isSolidBlockingBlock(below):
        let blk = self.getRegion().getBlock(below)
        if blk.blockId.value != Block.mPiston.blockId.value:
          face = 0
      if face < 0:
        for f in 1'i8 .. 5'i8:
          let side = target.relative(int8(f), 1)
          if self.getRegion().isSolidBlockingBlock(side):
            discard self.getRegion().getBlock(side)
            face = f
            break
      if face >= 0:
        self.setData(0x41, face)
        self.playSynchronizedSound(LevelSoundEvent(0x59), self.getPos(), -1, false)
        self.setAttachPos(target)
        self.setData(0x40, 0'i32)
        self.setTarget(nil)
        return true
  false

proc setPos(self: Shulker, pos: EntityPos) {.impl: "shulker_setPos".} =
  Entity_setPos(self, pos)
  let attach = self.entityData.getPos(0x43)
  let now = initBlockPos(self.pos.x, self.pos.y, self.pos.z)
  if now.x != attach.x or now.y != attach.y or now.z != attach.z:
    self.setAttachPos(now)
    self.setData(0x40, 0'i32)

proc isClosed(self: Shulker): bool {.impl: "shulker_isClosed".} =
  self.getPeekAmount() == 0

proc getClientPeekAmount(self: Shulker, a: float32): float32 {.impl: "shulker_getClientPeekAmount".} =
  (self.peekAmount - self.oldPeekAmount) * a + self.oldPeekAmount

proc isInvulnerableTo(self: Shulker, source: EntityDamageSource): bool {.impl: "shulker_isInvulnerableTo".} =
  if self.entityData.getInt(0x40) == 0:
    let attacker = source.getEntity()
    let damaging = source.getDamagingEntity()
    if attacker != nil and EntityClassTree.isInstanceOf(attacker, EntityType(0x400050)):
      return true
    if damaging != nil and EntityClassTree.isInstanceOf(damaging, EntityType(0x400050)):
      return true
  Entity_isInvulnerableTo(self, source)

proc getArmorValue(self: Shulker): int32 {.impl: "shulker_getArmorValue".} =
  if self.getPeekAmount() != 0: 0 else: 0x14

proc hurtImpl(self: Shulker, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "shulker_hurtImpl".} =
  if int32(source.getCause()) == 8:
    discard self.teleportSomewhere()
    return false
  if self.entityData.getInt(0x40) == 0 and int32(source.getCause()) == 3:
    return false
  if not self.getLevel().isClientSide() and self.entityData.getShort(0x42) != 0:
    let attach = self.entityData.getPos(0x43)
    let blk = self.getRegion().getBlock(attach)
    let data = self.getRegion().getData(attach)
    if not blk.getMaterial().isType(MaterialType(0)):
      if blk.blockId.value == Block.mPistonArm.blockId.value or blk.blockId.value == Block.mPiston.blockId.value:
        let state = Block.mPiston.getBlockState(BlockStateBlockStates(0xf))
        let shift = (1'u32 - state.numBits + state.endBit) and 0x1f
        let mask = 0xf'u32 shr ((4'u32 - state.numBits) and 0x1f)
        let facing = cast[int8](uint8((uint32(data) shr shift) and mask))
        let target = attach.relative(Facing.OPPOSITE_FACING[int(facing)], 1)
        self.setAttachPos(target)
        return false
  if not Mob_hurtImpl(self, source, damage, knock, ignite):
    return false
  let health = self.getHealth()
  let maxHealth = self.getMaxHealth()
  if not (float64(health) >= float64(maxHealth) * 0.5):
    if (self.random.genrand_int32() and 3) == 0:
      discard self.teleportSomewhere()
  true

proc addAdditionalSaveData(self: Shulker, tag: CompoundTag) {.impl: "shulker_addAdditionalSaveData".} =
  Mob_addAdditionalSaveData(self, tag)

proc readAdditionalSaveData(self: Shulker, tag: CompoundTag) {.impl: "shulker_readAdditionalSaveData".} =
  Mob_readAdditionalSaveData(self, tag)

proc isPushable(self: Shulker): bool {.impl: "shulker_isPushable".} =
  false

proc getAttackAnimationTick(self: Shulker): int32 {.impl: "shulker_getAttackAnimationTick".} =
  0

proc getShadowRadius(self: Shulker): float32 {.impl: "shulker_getShadowRadius".} =
  let radius = Entity_getShadowRadius(self) * 0.5'f32
  radius * (if self.isBaby(): 0.5'f32 else: 1.0'f32)

proc getClientSideTeleportInterpolation(self: Shulker): int32 {.impl: "shulker_getClientSideTeleportInterpolation".} =
  self.clientSideTeleportInterpolation

proc getOldAttachPosition(self: Shulker): BlockPos {.impl: "shulker_getOldAttachPosition".} =
  self.oldAttachPosition

proc getEyeHeight(self: Shulker): float32 {.impl: "shulker_getEyeHeight".} =
  0.5'f32

proc getMaxHeadXRot(self: Shulker): float32 {.impl: "shulker_getMaxHeadXRot".} =
  180'f32

proc getMaxHeadYRot(self: Shulker): float32 {.impl: "shulker_getMaxHeadYRot".} =
  180'f32

proc getPickRadius(self: Shulker): float32 {.impl: "shulker_getPickRadius".} =
  0

proc hasValidInterpolationPositions(self: Shulker): bool {.impl: "shulker_hasValidInterpolationPositions".} =
  self.unkfb1 and self.getAttached()

proc getExperienceReward(self: Shulker): int32 {.impl: "shulker_getExperienceReward".} =
  if self.unkd04 > 0: 5'i32 else: 0'i32

proc push(self: Shulker, other: Entity, a1: bool) {.impl: "shulker_push".} =
  discard

proc isInWall(self: Shulker): bool {.impl: "shulker_isInWall".} =
  let face = self.entityData.getInt8(0x41)
  var probe: Vec3
  if face == 1:
    probe = Vec3(x: self.pos.x, y: self.aabb.min.y, z: self.pos.y)
  else:
    let fx = if face == 4: -1.0'f32 elif face == 5: 1.0'f32 else: 0.0'f32
    let fy = if face == 0: -1.0'f32 else: 0.0'f32
    let fz = if face == 2: -1.0'f32 elif face == 3: 1.0'f32 else: 0.0'f32
    let hx = Mob_getHeadHeight(self)
    let hy = Mob_getHeadHeight(self)
    let hz = Mob_getHeadHeight(self)
    probe = Vec3(x: self.pos.x - fx * hx, y: self.pos.y - fy * hy, z: self.pos.z - fz * hz)
  self.region.isInWall(probe)

proc canAttack(self: Shulker, target: Entity, a1: bool): bool {.impl: "shulker_canAttack".} =
  if int32(self.getLevel().getDifficulty()) == 0:
    return false
  Mob_canAttack(self, target, a1)

proc shouldRender(self: Shulker): bool {.impl: "shulker_shouldRender".} =
  true

proc getHeadHeight(self: Shulker): float32 {.impl: "shulker_getHeadHeight".} =
  let face = self.entityData.getInt8(0x41)
  if face == 1:
    return -Mob_getHeadHeight(self)
  if face == 0:
    return Mob_getHeadHeight(self)
  0.0'f32

proc destruct(self: Shulker) {.impl: "shulker_destruct".} =
  Mob_destruct(self)

proc isLeashableType(self: Shulker): bool {.impl: "shulker_isLeashableType".} =
  false
