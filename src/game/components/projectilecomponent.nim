import gamemath
import api
import game/components/componentstypes
import game/mobs/gamemobsutil

proc construct(self: ProjectileComponent, entity: Entity) {.impl: "projectilecomponent_construct".} =
  self.inGround = false
  self.ownerId = EntityUniqueID(id: 0)
  self.entity = entity
  self.unk28 = false
  self.unk38 = BlockPos(x: -1, y: -1, z: -1)
  self.hitResult = HitResult(kind: hrtNoHit)
  self.unkac = 6
  self.unke0.filter.environment.every.unk4 = 1.0
  self.unke0.filter.environment.every.unk8 = 0x1000000
  self.unke0.filter.environment.any.unk4 = 1.0
  self.unke0.filter.environment.any.unk8 = 0x1000000
  self.filter = EntityType(0x100)
  self.onFireTime = 5.0
  self.splashRange = 4.0
  self.knockback = true
  self.inertia = 0.99
  self.liquidInertia = 0.6
  self.isDangerous = false
  self.shootTarget = true
  self.unk188 = false
  self.unk18c = false
  self.targetId = EntityUniqueID(id: -1)
  self.unk1a0 = EntityUniqueID(id: -1)
  self.shouldBounce = true
  self.unk1c4 = false
  self.unk1c8 = HitResult(kind: hrtNoHit)
  self.thrownPos = entity.getPos()

proc initFromDefinition(self: ProjectileComponent) {.impl: "projectilecomponent_initFromDefinition".} =
  let d = self.entity.description.projectile
  self.throwPower = d.power
  self.offset = d.offset
  self.particleType = d.particle
  self.gravity = d.gravity
  self.throwUpAngleOffset = d.angleOffset
  self.unke0 = d.unk64
  self.uncertaintyMultiplier = d.uncertaintyMultiplier
  self.uncertaintyBase = d.uncertaintyBase
  self.semiRandomDiffDamage = d.semiRandomDiffDamage
  self.isDangerous = d.isDangerous
  self.shootTarget = d.shootTarget
  self.filter = d.filter
  self.onFireTime = d.onFireTime
  self.potionEffect = d.potionEffect
  self.splashRange = d.splashRange
  self.knockback = d.knockback
  self.catchFire = d.catchFire
  self.splashPotion = d.splashPotion
  self.hitSound = GlobalScope.soundEventFromString(d.hitSound)
  self.shootSound = GlobalScope.soundEventFromString(d.shootSound)
  self.anchor = d.anchor
  self.inertia = d.inertia
  self.liquidInertia = d.liquidInertia
  self.unk18c = d.homing
  self.reflectOnHurt = d.reflectOnHurt
  self.destroyOnHurt = d.destroyOnHurt
  self.critParticleOnHurt = d.critParticleOnHurt
  self.shouldBounce = d.shouldBounce
  self.onHit.setLen(0)
  for sub in d.onHit:
    self.onHit.add unowned(sub)

proc addAdditionalSaveData(self: ProjectileComponent, tag: CompoundTag) {.impl: "projectilecomponent_addAdditionalSaveData".} =
  tag.putInt64("TargetID", self.unk1a0.id)

proc readAdditionalSaveData(self: ProjectileComponent, tag: CompoundTag) {.impl: "projectilecomponent_readAdditionalSaveData".} =
  self.targetId = EntityUniqueID(id: tag.getInt64("TargetID"))

proc getUncertainty(self: ProjectileComponent, difficulty: Difficulty): float32 {.impl: "projectilecomponent_getUncertainty".} =
  let v = self.uncertaintyBase - float32(int32(difficulty)) * self.uncertaintyMultiplier
  if 0'f32 > v: 0'f32 else: v
proc getUncertaintyBase(self: ProjectileComponent): float32 {.impl: "projectilecomponent_getUncertaintyBase".} = self.uncertaintyBase

proc getUncertaintyMultiplier(self: ProjectileComponent): float32 {.impl: "projectilecomponent_getUncertaintyMultiplier".} = self.uncertaintyMultiplier

proc getThrowUpAngleOffset(self: ProjectileComponent): float32 {.impl: "projectilecomponent_getThrowUpAngleOffset".} = self.throwUpAngleOffset

proc getGravity(self: ProjectileComponent): float32 {.impl: "projectilecomponent_getGravity".} = self.gravity

proc getParticleType(self: ProjectileComponent): ParticleType {.impl: "projectilecomponent_getParticleType".} = self.particleType

proc getSemiRandomDiffDamage(self: ProjectileComponent): bool {.impl: "projectilecomponent_getSemiRandomDiffDamage".} = self.semiRandomDiffDamage

proc getIsDangerous(self: ProjectileComponent): bool {.impl: "projectilecomponent_getIsDangerous".} = self.isDangerous

proc getShootTarget(self: ProjectileComponent): bool {.impl: "projectilecomponent_getShootTarget".} = self.shootTarget

proc onHit(self: ProjectileComponent, hit: HitResult) {.impl: "projectilecomponent_onHit".} =
  self.hitResult = hit
  self.entity.getLevel().broadcastSoundEvent(self.entity.getRegion(), self.hitSound, self.entity.getPos(), -1,
    EntityType(1), false, false)
  for sub in self.onHit:
    sub.doOnHitEffect(self)
  if self.hitResult.kind == hrtEntity:
    self.hitResult.entity.setChainedDamageEffects(false)

proc hurt(self: ProjectileComponent, source: EntityDamageSource) {.impl: "projectilecomponent_hurt".} =
  if source.isEntitySource():
    let attacker = source.getEntity()
    if attacker.hasCategory(EntityCategory(2)):
      if self.reflectOnHurt:
        var v = attacker.getViewVector(1'f32)
        let len = sqrt((v.z * v.z + v.x * v.x) + v.y * v.y)
        if len >= 0.0001'f32:
          let inv = 1'f32 / len
          v = Vec3(x: v.x * inv, y: v.y * inv, z: v.z * inv)
        else:
          v = Vec3()
        self.entity.velocity = v
        self.entity.setOwner(attacker.getUniqueID())
        if self.entity.getProjectileComponent() != nil:
          self.entity.getProjectileComponent().unk188 = true
          self.unk1c4 = false
          self.unk1c8 = HitResult(kind: hrtNoHit)
      if self.destroyOnHurt:
        if attacker.hasCategory(EntityCategory(2)):
          self.entity.remove()
      if self.critParticleOnHurt:
        self.entity.getLevel().broadcastLevelEvent(LevelEvent(0x7dc), self.entity.getPos(), 0xf, nil)

proc isCritical(self: ProjectileComponent): bool {.impl: "projectilecomponent_isCritical".} = self.entity.getStatusFlag(EntityFlags(0xd))

proc getPotionEffect(self: ProjectileComponent): int32 {.impl: "projectilecomponent_getPotionEffect".} = self.potionEffect

proc getKnockback(self: ProjectileComponent): bool {.impl: "projectilecomponent_getKnockback".} = self.knockback

proc getKnockbackForce(self: ProjectileComponent): float32 {.impl: "projectilecomponent_getKnockbackForce".} = self.knockbackForce

proc setKnockbackForce(self: ProjectileComponent, force: float32) {.impl: "projectilecomponent_setKnockbackForce".} = self.knockbackForce = force

proc getIgniteOnHit(self: ProjectileComponent): bool {.impl: "projectilecomponent_getIgniteOnHit".} = self.catchFire

proc getCatchFire(self: ProjectileComponent): bool {.impl: "projectilecomponent_getCatchFire".} = self.catchFire

proc getShakeTime(self: ProjectileComponent): int32 {.impl: "projectilecomponent_getShakeTime".} = self.shakeTime

proc getAnchor(self: ProjectileComponent): ProjectileAnchor {.impl: "projectilecomponent_getAnchor".} = self.anchor

proc getOffset(self: ProjectileComponent): Vec3 {.impl: "projectilecomponent_getOffset".} = self.offset

proc getShootSound(self: ProjectileComponent): LevelSoundEvent {.impl: "projectilecomponent_getShootSound".} = self.shootSound

proc getHitSound(self: ProjectileComponent): LevelSoundEvent {.impl: "projectilecomponent_getHitSound".} = self.hitSound

proc getBlockStuckTo(self: ProjectileComponent): BlockPos {.impl: "projectilecomponent_getBlockStuckTo".} = self.blockStuckTo

proc setBlockStuckTo(self: ProjectileComponent, pos: BlockPos) {.impl: "projectilecomponent_setBlockStuckTo".} = self.blockStuckTo = pos

proc setInGround(self: ProjectileComponent, inGround: bool) {.impl: "projectilecomponent_setInGround".} =
  self.inGround = inGround
  self.entity.onGround = inGround

proc setShakeTime(self: ProjectileComponent, time: int32) {.impl: "projectilecomponent_setShakeTime".} = self.shakeTime = time

proc setFlightTime(self: ProjectileComponent, time: int32) {.impl: "projectilecomponent_setFlightTime".} = self.flightTime = time

proc setShouldBounce(self: ProjectileComponent, bounce: bool) {.impl: "projectilecomponent_setShouldBounce".} = self.shouldBounce = bounce

proc getShouldBounce(self: ProjectileComponent): bool {.impl: "projectilecomponent_getShouldBounce".} = self.shouldBounce

proc setOwnerId(self: ProjectileComponent, id: EntityUniqueID) {.impl: "projectilecomponent_setOwnerId".} = self.ownerId = id

proc setSplashRange(self: ProjectileComponent, range: float32) {.impl: "projectilecomponent_setSplashRange".} = self.splashRange = range

proc sinIndex(x: float32): int =
  truncInt32(x) and 0xffff

proc getShooterAngle(self: ProjectileComponent, shooter: Mob): Vec3 {.impl: "projectilecomponent_getShooterAngle".} =
  let s = Math.DEGRAD
  let sc = Math.mSinScale
  let cosYaw = Math.mSin[sinIndex(shooter.getRotation().y * s * sc + 16384'f32)]
  let sinYaw = Math.mSin[sinIndex(shooter.getRotation().y * s * sc)]
  let cosPitch = Math.mSin[sinIndex(shooter.getRotation().x * s * sc + 16384'f32)]
  let x = sinYaw * cosPitch
  let y = Math.mSin[sinIndex((s * sc) * (self.throwUpAngleOffset + shooter.getRotation().x))]
  let cosPitch2 = Math.mSin[sinIndex(s * shooter.getRotation().x * sc + 16384'f32)]
  Vec3(x: -x, y: -y, z: cosYaw * cosPitch2)

proc shoot(self: ProjectileComponent, shooter: Mob) {.impl: "projectilecomponent_shoot".} =
  let level = shooter.getLevel()
  let angle = self.getShooterAngle(shooter)
  let power = self.throwPower
  let v = self.uncertaintyBase - float32(int32(level.getDifficulty())) * self.uncertaintyMultiplier
  let uncertainty = if 0'f32 > v: 0'f32 else: v
  self.shoot(angle, power, uncertainty, Vec3(), nil)

proc shoot(self: ProjectileComponent, dir: Vec3, power: float32, uncertainty: float32, baseVelocity: Vec3, target: Entity) {.impl: "projectilecomponent_shootV2".} =
  let entity = self.entity
  entity.velocity = dir
  self.homingTarget = target
  if target != nil:
    self.selectNextMoveDirection(ProjectileComponentEAxis(-1))
    self.unk1a0 = self.homingTarget.getUniqueID()
  let force = if self.unk18c: 0'f32 else: power
  let v = entity.velocity
  let len = sqrt((v.z * v.z + v.x * v.x) + v.y * v.y)
  if len >= 0.001'f32:
    let inv = 1'f32 / len
    entity.velocity = Vec3(x: v.x * inv, y: v.y * inv, z: v.z * inv)
  else:
    entity.velocity = Vec3()
  let k = uncertainty * 0.0075'f32
  entity.velocity.x = nextGaussian(entity.getLevel().getRandom()) * k + entity.velocity.x
  entity.velocity.y = nextGaussian(entity.getLevel().getRandom()) * k + entity.velocity.y
  entity.velocity.z = nextGaussian(entity.getLevel().getRandom()) * k + entity.velocity.z
  entity.velocity.x = entity.velocity.x * force + baseVelocity.x
  entity.velocity.y = force * entity.velocity.y + baseVelocity.y
  entity.velocity.z = entity.velocity.z * force + baseVelocity.z
  self.entity.pos.x = self.entity.pos.x + baseVelocity.x
  self.entity.pos.y = self.entity.pos.y + baseVelocity.y
  self.entity.pos.z = self.entity.pos.z + baseVelocity.z
  let vx = entity.velocity.x
  let vz = entity.velocity.z
  let horizontal = sqrt(vz * vz + vx * vx)
  let invPi = 1'f32 / Math.PI
  let yaw = (float32(arctan2(float64(vx), float64(vz))) * 180'f32) * invPi
  self.entity.rot.y = yaw
  self.entity.rotPrev.y = yaw
  let pitch = (180'f32 * float32(arctan2(float64(entity.velocity.y), float64(horizontal)))) * invPi
  self.entity.rot.x = pitch
  self.entity.rotPrev.x = pitch
  self.unk30 = 0

proc getThrowPower(self: ProjectileComponent): float32 {.impl: "projectilecomponent_getThrowPower".} = self.throwPower

proc selectNextMoveDirection(self: ProjectileComponent, axis: ProjectileComponentEAxis) {.impl: "projectilecomponent_selectNextMoveDirection".} =
  var target: BlockPos
  var offsetY: float32
  if self.homingTarget != nil:
    let t = self.homingTarget
    offsetY = sqrt(t.height * t.height + t.width * t.width) * 0.5'f32
    let px = self.homingTarget.getPos().x
    let py = self.homingTarget.getPos().y + offsetY
    let pz = self.homingTarget.getPos().z
    target = initBlockPos(px, py, pz)
  else:
    target = initBlockPos(self.entity.getPos())
    target.y = target.y -% 1
    offsetY = 0.5'f32
  var goalX = float32(target.x)
  let targetY = float32(target.y)
  var goalZ = float32(target.z)
  var goalY: float32
  var dir = self.entity.random.genrand_int32() mod 6
  let dx = (0.5'f32 - self.entity.getPos().x) + goalX
  let dy = (0.5'f32 - self.entity.getPos().y) + targetY
  let dz = (0.5'f32 - self.entity.getPos().z) + goalZ
  if not (dz * dz + dx * dx + dy * dy >= 4'f32):
    goalX = goalX + 0.5'f32
    goalY = offsetY + targetY
    goalZ = goalZ + 0.5'f32
  else:
    let cur = initBlockPos(self.entity.getPos())
    var options: seq[uint8]
    let axisValue = int32(axis)
    if axisValue != 0:
      if cur.x < target.x:
        if self.entity.getRegion().isEmptyBlock(BlockPos(x: cur.x +% 1, y: cur.y, z: cur.z)):
          options.add 5'u8
      elif cur.x > target.x:
        if self.entity.getRegion().isEmptyBlock(BlockPos(x: cur.x -% 1, y: cur.y, z: cur.z)):
          options.add 4'u8
    if axisValue != 1:
      if cur.y < target.y:
        if self.entity.getRegion().isEmptyBlock(BlockPos(x: cur.x, y: cur.y +% 1, z: cur.z)):
          options.add 1'u8
      elif cur.y > target.y:
        if self.entity.getRegion().isEmptyBlock(BlockPos(x: cur.x, y: cur.y -% 1, z: cur.z)):
          options.add 0'u8
    if axisValue != 2:
      if cur.z < target.z:
        if self.entity.getRegion().isEmptyBlock(BlockPos(x: cur.x, y: cur.y, z: cur.z +% 1)):
          options.add 3'u8
      elif cur.z > target.z:
        if self.entity.getRegion().isEmptyBlock(BlockPos(x: cur.x, y: cur.y, z: cur.z -% 1)):
          options.add 2'u8
    if options.len != 0:
      dir = uint32(options[int(self.entity.random.genrand_int32() mod uint32(options.len))])
    else:
      var tries = 5
      while true:
        let region = self.entity.getRegion()
        let empty = region.isEmptyBlock(cur.relative(cast[int8](uint8(dir and 0xff)), 1))
        if tries <= 0 or empty:
          break
        dir = self.entity.random.genrand_int32() mod 6
        tries = tries - 1
    let face = dir and 0xff
    var step = if face == 5: 1'f32 else: 0'f32
    if face == 4:
      step = -1'f32
    goalX = step + self.entity.getPos().x
    step = if face == 1: 1'f32 else: 0'f32
    if face == 0:
      step = -1'f32
    goalY = step + self.entity.getPos().y
    step = if face == 3: 1'f32 else: 0'f32
    if face == 2:
      step = -1'f32
    goalZ = step + self.entity.getPos().z
  let face = dir and 0xff
  if (face and 0xfe) == 4:
    self.homingAxis = 0
  elif face <= 1:
    self.homingAxis = 1
  else:
    self.homingAxis = 2
  let vx = goalX - self.entity.getPos().x
  let vy = goalY - self.entity.getPos().y
  let vz = goalZ - self.entity.getPos().z
  let len = sqrt(vz * vz + vx * vx + vy * vy)
  if len < 0'f32 or len > 0'f32:
    let inv = 1'f32 / len
    self.homingVelocity = Vec3(x: vx * inv * 0.15000000596046448'f32, y: vy * inv * 0.15000000596046448'f32,
      z: vz * inv * 0.15000000596046448'f32)
  else:
    self.homingVelocity = Vec3(x: 0, y: 0, z: 0)
  self.homingTimer = int32(self.entity.random.genrand_int32() mod 5) * 10 + 10

func noHit(kind: HitResultType): bool {.inline.} = (ord(kind) and not 1) == 2

func distanceTo(a, b: Vec3): float32 {.inline.} =
  let dx = a.x - b.x
  let dy = a.y - b.y
  let dz = a.z - b.z
  sqrt(dz * dz + dx * dx + dy * dy)

proc tickStuck(self: ProjectileComponent, region: BlockSource) =
  self.entity.velocity.z = 0
  self.entity.velocity.y = 0
  self.entity.velocity.x = 0
  let blk = region.getBlock(self.blockStuckTo)
  if blk.isType(Block.mTNT):
    if self.entity.isOnFire():
      Block.mTNT.destroy(region, self.blockStuckTo, 1, self.entity)
      discard region.setBlock(self.blockStuckTo.x, self.blockStuckTo.y, self.blockStuckTo.z, BlockID.AIR, 3)
  elif blk.isHeavy():
    let heavy = HeavyBlock(region.getBlock(self.blockStuckTo))
    if heavy.isFree(region, self.blockStuckTo):
      heavy.triggerFallCheck(region, self.blockStuckTo)
  var shape = initAABB()
  if blk.getCollisionShape(shape, region, self.blockStuckTo, self.entity) and not shape.isEmpty() and
      shape.intersectsInner(initAABB(self.stuckPos, self.stuckPos)):
    self.unk30 = self.unk30 + 1
    if self.unk30 == 1200:
      self.entity.remove()
    else:
      let box = initAABB(self.entity.pos, self.entity.pos).grow(Vec3(x: 0.125, y: 0.125, z: 0.125))
      self.entity.checkBlockCollisions(box)
    return
  self.inGround = false
  self.entity.onGround = false
  var r = float32(float64(self.entity.getLevel().getRandom().genrand_int32()) * 2.3283064365386963e-10)
  self.entity.velocity.x = self.entity.velocity.x * 0.20000000298023224'f32 * r
  r = float32(float64(self.entity.getLevel().getRandom().genrand_int32()) * 2.3283064365386963e-10)
  self.entity.velocity.y = self.entity.velocity.y * 0.20000000298023224'f32 * r
  r = float32(float64(self.entity.getLevel().getRandom().genrand_int32()) * 2.3283064365386963e-10)
  self.entity.velocity.z = 0.20000000298023224'f32 * self.entity.velocity.z * r
  self.unk30 = 0
  self.flightTime = 0

proc tickFlight(self: ProjectileComponent, region: BlockSource) =
  self.flightTime = self.flightTime + 1
  let start = self.entity.pos
  let finish = Vec3(x: self.entity.velocity.x + self.entity.pos.x, y: self.entity.velocity.y + self.entity.pos.y,
    z: self.entity.velocity.z + self.entity.pos.z)
  self.hitResult = region.clip(start, finish, false, true, 200, true)
  let owner = self.entity
  let box = owner.aabb.expanded(owner.velocity).grow(Vec3(x: 1, y: 1, z: 1))
  let list = region.getEntities(owner, box)
  var best = 0'f32
  if not noHit(self.hitResult.kind):
    best = distanceTo(self.hitResult.pos, start)
  var hit: Entity = nil
  var i = 0
  while i < list[].len:
    let cand = list[][i]
    inc i
    if not cand.isPickable():
      continue
    if cand.getUniqueID().id == self.entity.getSourceUniqueID().id and self.flightTime < 5:
      continue
    if not self.unk188:
      if cand.getUniqueID().id == self.entity.getOwnerId().id:
        continue
    if int32(cand.riders.len) > cand.getControllingSeat():
      let rider = cand.riders[cand.getControllingSeat()]
      if rider.getUniqueID().id == self.entity.getOwnerId().id:
        continue
    if cand.subBBs.len == 0:
      let bb = cand.aabb.grow(Vec3(x: 0.30000001192092896, y: 0.30000001192092896, z: 0.30000001192092896))
      if bb.contains(start):
        hit = cand
        break
      let clipped = bb.clip(start, finish)
      if noHit(clipped.kind):
        continue
      let dist = distanceTo(clipped.pos, start)
      if not (dist >= best) or not (best < 0'f32 or best > 0'f32):
        best = dist
        hit = cand
    else:
      for sub in cand.subBBs:
        let bb = sub.grow(Vec3(x: 0.30000001192092896, y: 0.30000001192092896, z: 0.30000001192092896))
        if bb.contains(start):
          best = 0'f32
          hit = cand
          break
        let clipped = bb.clip(start, finish)
        if noHit(clipped.kind):
          continue
        let dist = distanceTo(clipped.pos, start)
        if not (best < 0'f32 or best > 0'f32) or not (dist >= best):
          cand.setLastHitBB(clipped.pos, Vec3(x: 0.3100000023841858, y: 0.3100000023841858, z: 0.3100000023841858))
          best = dist
          hit = cand
  if hit != nil:
    self.hitResult = initHitResult(hit)
  if self.reflectOnHurt and self.hitResult.kind == hrtEntity and self.hitResult.entity.getEntityTypeId() == 0x13f:
    self.unk1c8 = self.hitResult
    self.unk1c4 = true
  elif not noHit(self.hitResult.kind):
    self.onHit(self.hitResult)
  if self.unk18c:
    self.handleMovementHoming()
  else:
    self.handleMovementGravity()

proc tick(self: ProjectileComponent) {.impl: "projectilecomponent_tick".} =
  if self.unk1c4:
    if cast[uint32](self.unk1c0) <= 4'u32:
      self.unk1c0 = self.unk1c0 + 1
      return
    self.unk1c0 = 0
    self.onHit(self.unk1c8)
    self.unk1c4 = false
  if not self.unk28:
    self.apexPos = self.entity.getPos()
  if self.targetId.id != -1:
    if self.entity.level.fetchEntity(self.targetId, false) != nil:
      self.unk1a0 = self.targetId
      self.targetId = EntityUniqueID(id: -1)
      self.selectNextMoveDirection(ProjectileComponentEAxis(-1))
  self.homingTarget = self.entity.level.fetchEntity(self.unk1a0, false)
  block:
    let e = self.entity
    let px = e.rotPrev.x
    let py = e.rotPrev.y
    if (not (px < 0'f32 or px > 0'f32) and not (py < 0'f32 or py > 0'f32)) or self.unk18c:
      let vx = e.velocity.x
      let vz = e.velocity.z
      let horizontal = sqrt(vz * vz + vx * vx)
      let yaw = arctan2(vx, vz) * Math.RADDEG
      e.rot.y = yaw
      self.entity.rotPrev.y = yaw
      let e2 = self.entity
      let pitch = Math.RADDEG * arctan2(e2.velocity.y, horizontal)
      e2.rot.x = pitch
      self.entity.rotPrev.x = pitch
  if self.shakeTime > 0:
    self.shakeTime = self.shakeTime - 1
  let region = self.entity.getRegion()
  if self.inGround:
    self.tickStuck(region)
  else:
    self.tickFlight(region)
  if 0'f32 >= self.entity.velocity.y and self.entity.velocity.y == self.entity.velocity.y:
    self.unk28 = true

proc homingClamp(v: float32): float32 =
  if 1'f32 < v: 1'f32 else: maxss(v, -1'f32)

proc homingClampZ(v: float32): float32 =
  if 1'f32 < v: 1'f32 else: maxss(-1'f32, v)

proc handleMovementHoming(self: ProjectileComponent) {.impl: "projectilecomponent_handleMovementHoming".} =
  let entity = self.entity
  if not entity.level.isClientSide():
    let target = self.homingTarget
    if target == nil or not target.isAlive():
      entity.velocity.y = float32(float64(entity.velocity.y) + -0.04)
    else:
      self.homingVelocity.x = homingClamp(self.homingVelocity.x * 1.025'f32)
      self.homingVelocity.y = homingClamp(self.homingVelocity.y * 1.025'f32)
      self.homingVelocity.z = homingClampZ(1.025'f32 * self.homingVelocity.z)
      entity.velocity.x = (self.homingVelocity.x - entity.velocity.x) * 0.2'f32 + entity.velocity.x
      entity.velocity.y = (self.homingVelocity.y - entity.velocity.y) * 0.2'f32 + entity.velocity.y
      entity.velocity.z = (self.homingVelocity.z - entity.velocity.z) * 0.2'f32 + entity.velocity.z
  entity.setPos(Vec3(x: entity.velocity.x + entity.pos.x, y: entity.velocity.y + entity.pos.y,
    z: entity.velocity.z + entity.pos.z))
  if not entity.level.isClientSide() and self.homingTarget != nil and not self.homingTarget.isRemoved():
    if self.homingTimer > 0:
      self.homingTimer = self.homingTimer - 1
      if self.homingTimer == 0:
        self.selectNextMoveDirection(ProjectileComponentEAxis(self.homingAxis))
    if self.homingAxis != -1:
      let here = initBlockPos(entity.pos)
      let axis = self.homingAxis
      let next = here.relative(int8(axis), 1)
      if not entity.region.isSolidBlockingBlock(next):
        let there = initBlockPos(self.homingTarget.getPos())
        if axis == 2:
          if here.z != there.z:
            return
        elif axis == 1:
          if here.y != there.y:
            return
        else:
          if axis != 0:
            return
          if here.x != there.x:
            return
      self.selectNextMoveDirection(ProjectileComponentEAxis(axis))

proc handleMovementGravity(self: ProjectileComponent) {.impl: "projectilecomponent_handleMovementGravity".} =
  let entity = self.entity
  entity.pos.x = entity.pos.x + entity.velocity.x
  entity.pos.y = entity.pos.y + entity.velocity.y
  entity.pos.z = entity.pos.z + entity.velocity.z
  let x = entity.velocity.x
  let z = entity.velocity.z
  entity.rot.y = arctan2(x, z) * Math.RADDEG
  entity.rot.x = arctan2(entity.velocity.y, sqrt(z * z + x * x)) * Math.RADDEG
  entity.rot.x = (entity.rot.x - entity.rotPrev.x) * 0.2'f32 + entity.rotPrev.x
  entity.rot.y = (entity.rot.y - entity.rotPrev.y) * 0.2'f32 + entity.rotPrev.y
  if not self.inGround:
    var inertia = self.inertia
    let gravity = self.gravity
    if entity.isInWater():
      inertia = self.liquidInertia
    entity.velocity.x = entity.velocity.x * inertia
    entity.velocity.y = entity.velocity.y * inertia
    entity.velocity.z = inertia * entity.velocity.z
    entity.velocity.y = entity.velocity.y - gravity
  entity.setPos(entity.pos)

proc lerpMotion(self: ProjectileComponent, motion: Vec3) {.impl: "projectilecomponent_lerpMotion".} =
  let entity = self.entity
  entity.velocity = motion
  if zfEq(entity.rotPrev.x, 0'f32) and zfEq(entity.rotPrev.y, 0'f32):
    let invPi = 1'f32 / Math.PI
    let yaw = (float32(arctan2(float64(motion.x), float64(motion.z))) * 180'f32) * invPi
    entity.rot.y = yaw
    entity.rotPrev.y = yaw
    let pitch = (180'f32 * float32(arctan2(float64(motion.y), float64(sqrt(motion.z * motion.z + motion.x * motion.x))))) * invPi
    entity.rot.x = pitch
    entity.rotPrev.x = pitch

proc getApexPos(self: ProjectileComponent): Vec3 {.impl: "projectilecomponent_getApexPos".} = self.apexPos

proc getThrownPos(self: ProjectileComponent): Vec3 {.impl: "projectilecomponent_getThrownPos".} = self.thrownPos
