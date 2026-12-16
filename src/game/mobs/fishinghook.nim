import gamemath
import api
import game/mobs/gamemobsutil

proc construct(self: FishingHook, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "fishinghook_construct".} =
  construct(Entity(self), definitions, identifier)
  self.unkce4 = 0.4000000059604645'f32
  self.unkce8 = 1.5'f32
  self.unkcec = 5
  self.unkcf0 = false
  self.unkcf1 = false
  self.unkcf2 = false
  self.unkd40 = 0
  self.unkcf4 = 0
  self.unkcf8 = 0
  self.unkcfc = 0
  self.unkd00 = 0
  self.unkd04 = 0
  self.unkd08 = 0
  self.unkd0c = 0
  self.unkd10 = 0
  self.unkd14 = 0
  self.fishSpeed = 0
  self.lerpSteps = 0
  self.lerpPos = default(Vec3)
  self.lerpMotion = default(Vec3)
  self.unkf4 = 0x1d
  self.unkcc = 0
  self.defineData(0x22, 0'f32)
  self.defineData(0x23, 0'f32)
  self.defineData(0x24, 0'f32)
  self.defineData(6, 0'i64)

proc destruct(self: FishingHook) {.impl: "fishinghook_destruct".} =
  let owner = self.getLevel().fetchEntity(self.getSourceUniqueID(), false)
  if owner != nil:
    owner.unk1d4 = nil
  Entity_destruct(self)

proc getOwner(self: FishingHook): Entity {.impl: "fishinghook_getOwner".} =
  self.getLevel().fetchEntity(self.getSourceUniqueID(), false)

proc reloadHardcoded(self: FishingHook, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "fishinghook_reloadHardcoded".} =
  if self.initialized:
    return
  self.setSize(0.5'f32, 0.5'f32)
  var other: Entity = nil
  if params.hasParameter("other"):
    other = params.getEntityParameter("other")
  if other == nil or self.isRemoved():
    return
  let id = other.getUniqueID()
  self.setOwner(id)
  self.setData(5, id.id)

  self.getLevel().fetchEntity(self.getSourceUniqueID(), false).unk1d4 = self
  if int32(initMethod) != 2 or self.initialized:
    return
  let deg = Math.DEGRAD
  let scale = Math.mSinScale
  let yaw = self.rot.y * deg * scale
  let sinYaw = Math.mSin[ftoi(yaw) and 0xffff]
  let pitch = self.rot.x
  let cosPitch = Math.mSin[ftoi(deg * pitch * scale + 16384.0'f32) and 0xffff]
  let speed = self.unkce4
  self.velocity.x = -(sinYaw * cosPitch * speed)
  let cosYaw = Math.mSin[ftoi(yaw + 16384.0'f32) and 0xffff]
  self.velocity.z = cosPitch * cosYaw * speed
  self.velocity.y = -(speed * Math.mSin[ftoi(pitch * scale * deg) and 0xffff])
  let owner = self.getLevel().fetchEntity(self.getSourceUniqueID(), false)
  self.velocity.x = self.velocity.x + owner.velocity.x
  self.velocity.y = self.velocity.y + owner.velocity.y
  self.velocity.z = self.velocity.z + owner.velocity.z
  self.shoot(self.velocity, self.unkce8, 1.0'f32)

proc shoot(self: FishingHook, dir: Vec3, power: float32, uncertainty: float32) {.impl: "fishinghook_shoot".} =
  let sq = self.velocity.z * self.velocity.z + self.velocity.x * self.velocity.x + self.velocity.y * self.velocity.y
  let y = cast[float32](0x5f3759df'i32 -% ashr(cast[int32](sq), 1))
  let inv = (sq * -0.5'f32 * y * y + 1.5'f32) * y
  let dx = dir.x * inv
  let dy = dir.y * inv
  let dz = inv * dir.z
  let random = addr self.getLevel().getRandom()
  let spread = uncertainty * 0.007499999832361937'f32
  let gx = random[].nextGaussian()
  let gy = random[].nextGaussian()
  let gz = random[].nextGaussian()
  let vx = (dx + gx * spread) * power
  let vy = (dy + gy * spread) * power
  let vz = (dz + gz * spread) * power
  self.velocity.x = vx
  self.velocity.y = vy
  self.velocity.z = vz
  let horiz = sqrt(vz * vz + vx * vx)
  let yawRad = float32(arctan2(float64(vx), float64(vz)))
  let invPi = 1.0'f32 / Math.PI
  let yaw = yawRad * 180.0'f32 * invPi
  self.rot.y = yaw
  self.rotPrev.y = yaw
  let pitchRad = float32(arctan2(float64(vy), float64(horiz)))
  let pitch = 180.0'f32 * pitchRad * invPi
  self.rot.x = pitch
  self.rotPrev.x = pitch
  self.unkd04 = 0

proc save(self: FishingHook, tag: CompoundTag): bool {.impl: "fishinghook_save".} =
  false

proc lerpTo(self: FishingHook, pos: Vec3, rot: Vec2, steps: int32) {.impl: "fishinghook_lerpTo".} =
  self.lerpSteps = steps
  self.lerpPos = pos
  self.lerpRot = rot
  self.velocity = self.lerpMotion

proc lerpMotion(self: FishingHook, motion: Vec3) {.impl: "fishinghook_lerpMotion".} =
  self.velocity = motion
  self.lerpMotion = motion

proc pullCloser(self: FishingHook, target: Entity, speed: float32) {.impl: "fishinghook_pullCloser".} =
  let owner = self.getLevel().fetchEntity(self.getSourceUniqueID(), false)
  if owner == nil:
    return
  let a = owner.getPos()
  let b = target.getPos()
  let dx = (a.x - b.x) * speed
  let dy = (a.y - b.y) * speed
  let dz = (a.z - b.z) * speed
  if target.isRiding():
    target.stopRiding(true, false)
  target.velocity.x = dx
  target.velocity.y = sqrt(sqrt(dz * dz + dx * dx + dy * dy)) * 0.07999999821186066'f32 + dy
  target.velocity.z = dz
  if target.hasCategory(EntityCategory(1)) and not self.getLevel().isClientSide():
    let dimension = self.getDimension()
    let packet = SetEntityMotionPacket(unk4: 2, unk8: 1, runtimeId: target.getRuntimeID(), motion: target.getVelocity())
    dimension.sendPacketForEntity(target, packet, nil)

proc retrieve(self: FishingHook): int32 {.impl: "fishinghook_retrieve".} =
  let pos = self.getPos()
  let client = self.getLevel().isClientSide()
  let level = self.getLevel()
  let targetId = EntityUniqueID(id: self.entityData.getInt64(6))
  let target = level.fetchEntity(targetId, false)
  if client:
    if target != nil and target.isAlive():
      result = 3
    else:
      result = 0
      if 0 < self.unkd14:
        result = int32(self.getLevel().fetchEntity(self.getSourceUniqueID(), false) != nil)
        self.unkd14 = 0
    if self.unkcf0:
      result = 2
    return
  if target != nil and target.isAlive():
    self.pullCloser(target, 0.10000000149011612'f32)
    result = 3
  else:
    result = 0
    if 0 < self.unkd14:
      let owner = self.getLevel().fetchEntity(self.getSourceUniqueID(), false)
      if owner of Player:
        let spawner = self.getLevel().getSpawner()
        let region = owner.getRegion()
        let reward = self.createReward()

        let item = reward.getItem(self.getLevel().getRandom())
        let drop = spawner[].spawnItem(region, item, self, pos, 0)
        if drop != nil:
          self.pullCloser(drop, 0.10000000149011612'f32)
          Player(owner).addExperience(cast[int32](self.getLevel().getRandom().genrand_int32() mod 5 + 1))
          result = 1
      self.unkd14 = 0
  if self.unkcf0:
    result = 2
  self.remove()

proc getTargetUniqueID(self: FishingHook): EntityUniqueID {.impl: "fishinghook_getTargetUniqueID".} =
  EntityUniqueID(id: self.entityData.getInt64(6))

proc pickReward(list: ptr seq[FishReward], random: ptr Random): FishReward =
  var total = 0'u32
  for reward in list[]:
    total = total + cast[uint32](reward.weight)
  if list[].len == 0:
    return nil
  var pick = 0'u32
  if total != 0:
    pick = random[].genrand_int32() mod total
  for reward in list[]:
    pick = pick - cast[uint32](reward.weight)
    if cast[int32](pick) < 0:
      return reward
  nil

proc createReward(self: FishingHook): FishReward {.impl: "fishinghook_createReward".} =
  let roll = self.getLevel().getRandom().nextFloat()

  let owner = self.getLevel().fetchEntity(self.getSourceUniqueID(), false)
  var luck = 0'i32
  var lure = 0'i32
  if owner of Player:
    let held = Player(owner).getSelectedItem()
    if held.valid and held.item != nil and not held[].isNull():
      lure = EnchantUtils.getEnchantLevel(0x18, held[])
      luck = EnchantUtils.getEnchantLevel(0x17, held[])
  let trashChance = float32(luck) * -0.02500000037252903'f32 + 0.10000000149011612'f32
  if not (roll >= trashChance):
    let random = addr self.getLevel().getRandom()
    return pickReward(FishRewardMgr.GetPtr()[].getTrashList(), random)
  let rest = roll - trashChance
  let treasureChance = float32(lure +% luck) * 0.009999999776482582'f32 + 0.05000000074505806'f32
  let random = addr self.getLevel().getRandom()
  let manager = FishRewardMgr.GetPtr()
  if not (rest >= treasureChance):
    pickReward(manager[].getTreasureList(), random)
  else:
    pickReward(manager[].getFishList(), random)

proc lerpServerPos(self: FishingHook): bool {.impl: "fishinghook_lerpServerPos".} =
  let steps = self.lerpSteps
  if 0 < steps:
    let f = 1.0'f32 / float32(steps)
    let first = self.getPos()
    let second = self.getPos()
    let next = Vec3(x: (self.lerpPos.x - second.x) * f + first.x, y: (self.lerpPos.y - second.y) * f + first.y,
                    z: (self.lerpPos.z - second.z) * f + first.z)
    let target = self.lerpRot.y
    let yaw = self.rot.y
    var delta = (target - yaw) mod 360.0'f32
    if not (delta < 180.0'f32):
      delta = -360.0'f32 + delta
    if delta < -180.0'f32:
      delta = 360.0'f32 + delta
    self.rot.y = delta * f + yaw
    self.rot.x = (target - self.rot.x) * f + self.rot.x
    self.lerpSteps = self.lerpSteps -% 1
    self.setPos(next)
    self.setRot(self.rot)
  0 < steps

proc serverNibble(self: FishingHook): bool {.impl: "fishinghook_serverNibble".} =
  let ticks = self.unkd14
  if ticks < 1:
    return false
  self.unkd14 = ticks -% 1
  if ticks < 2:
    self.unkd10 = 0
    self.unkd0c = 0
  let level = self.getLevel()
  let a = float64(level.getRandom().genrand_int32()) * 2.3283064365386963e-10
  let b = level.getRandom().nextFloat()
  let c = level.getRandom().nextFloat()
  self.velocity.y = c * b * (float32(a) * -0.5'f32) + self.velocity.y
  true

proc getServerFishSpeed(self: FishingHook): int32 {.impl: "fishinghook_getServerFishSpeed".} =
  let level = self.getLevel()
  let pos = initBlockPos(self.getPos())
  let region = self.getRegion()
  result = 1
  if not (level.getRandom().nextFloat() >= 0.25'f32):
    result = int32(int32(region.getBiome(pos).getBiomeType()) == 10) + 1
  if not (level.getRandom().nextFloat() >= 0.25'f32):
    let weather = region.getDimensionConst().getWeather()
    if weather.isRainingAt(region, BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z)):
      result = 2
  if not (level.getRandom().nextFloat() >= 0.5'f32):
    if not region.canSeeSky(BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z)):
      result = result - 1

proc serverHooked(self: FishingHook): bool {.impl: "fishinghook_serverHooked".} =
  let random = addr self.getLevel().getRandom()
  var ticks = self.unkd0c
  if ticks <= 0:
    return false
  ticks = ticks -% self.fishSpeed
  self.unkd0c = ticks
  if ticks <= 0:
    self.unkd14 = cast[int32](random[].genrand_int32() mod 20 + 10)
    self.getLevel().broadcastEntityEvent(self, EntityEvent(0xd), 0)
    return true
  let angle = random[].nextGaussian() * 0.001953125'f32 + self.unkd00
  self.unkd00 = angle
  let degrees = angle * Math.RADDEG
  let scaled = Math.mSinScale * degrees
  let dist = float32(ticks)
  let dx = Math.mSin[ftoi(scaled) and 0xffff] * 0.10000000149011612'f32 * dist
  let dz = dist * 0.10000000149011612'f32 * Math.mSin[ftoi(scaled + 16384.0'f32) and 0xffff]
  self.setData(0x22, dx)
  self.setData(0x23, dz)
  self.setData(0x24, degrees)
  let spot = initBlockPos(dx + self.pos.x, float32(floorToInt(self.aabb.min.y)), dz + self.pos.z)
  if self.getRegion().getMaterial(spot).isType(MaterialType(5)):
    self.getLevel().broadcastEntityEvent(self, EntityEvent(0xc), 0)
  true

proc handleEntityEvent(self: FishingHook, event: EntityEvent, data: int32) {.impl: "fishinghook_handleEntityEvent".} =
  case int32(event)
  of 0xe:
    self.fishTeaseEvent()
  of 0xd:
    self.fishhookEvent()
  of 0xc:
    self.fishPosEvent()
  else:
    Entity_handleEntityEvent(self, event, data)

proc fishPosEvent(self: FishingHook) {.impl: "fishinghook_fishPosEvent".} =
  let random = addr self.getLevel().getRandom()
  let x = self.pos.x + self.entityData.getFloat(0x22)
  let y = float32(floorToInt(self.aabb.min.y)) + 0.8999999761581421'f32
  let z = self.pos.z + self.entityData.getFloat(0x23)
  let pos = Vec3(x: x, y: y, z: z)
  let scaled = Math.mSinScale * self.entityData.getFloat(0x24)
  let s = Math.mSin[ftoi(scaled) and 0xffff]
  let c = Math.mSin[ftoi(scaled + 16384.0'f32) and 0xffff]
  let cs = c * 0.004000000189989805'f32
  let ss = 0.004000000189989805'f32 * s
  if not (random[].nextFloat() >= 0.15000000596046448'f32):
    discard self.getLevel().addParticle(ParticleType(1), pos, Vec3(x: s, y: 0.10000000149011612'f32, z: c), 0)
  discard self.getLevel().addParticle(ParticleType(0x16), pos, Vec3(x: -cs, y: 0.009999999776482582'f32, z: ss), 0)
  discard self.getLevel().addParticle(ParticleType(0x16), pos, Vec3(x: cs, y: 0.009999999776482582'f32, z: -ss), 0)

proc fishhookEvent(self: FishingHook) {.impl: "fishinghook_fishhookEvent".} =
  self.velocity.y = self.velocity.y + -0.20000000298023224'f32
  self.playSynchronizedSound(LevelSoundEvent(0x19), self.getPos(), -1, false)
  let pos = Vec3(x: self.pos.x, y: float32(floorToInt(self.aabb.min.y)) + 1.0'f32, z: self.pos.z)
  let width = self.width
  let vel = Vec3(x: 20.0'f32 * width + 1.0'f32, y: 0.0'f32, z: width)
  discard self.getLevel().addParticle(ParticleType(1), pos, vel, 0)
  discard self.getLevel().addParticle(ParticleType(0x16), pos, vel, 0)

proc fishTeaseEvent(self: FishingHook) {.impl: "fishinghook_fishTeaseEvent".} =
  let x = self.pos.x + self.entityData.getFloat(0x22)
  let z = self.pos.z + self.entityData.getFloat(0x23)
  let y = float32(floorToInt(self.aabb.min.y))
  let spot = initBlockPos(x, y, z)
  if self.getRegion().getMaterial(spot).isType(MaterialType(5)):
    discard self.getLevel().addParticle(ParticleType(0x15), initVec3(spot), Vec3(x: 0.10000000149011612'f32, y: 0.0'f32, z: 0.10000000149011612'f32), 0)

proc serverTease(self: FishingHook): bool {.impl: "fishinghook_serverTease".} =
  let ticks = self.unkd10
  var chance: float32
  if ticks > 0x3b:
    chance = 0.15000000596046448'f32
  else:
    if ticks < 0x14:
      chance = float32(0x14 -% ticks) * 0.05000000074505806'f32
    elif ticks < 0x28:
      chance = float32(0x28 -% ticks) * 0.019999999552965164'f32
    else:
      chance = float32(0x3c -% ticks) * 0.009999999776482582'f32
    chance = chance + 0.15000000596046448'f32
  not (self.getLevel().getRandom().nextFloat() >= chance)

proc serverLured(self: FishingHook): bool {.impl: "fishinghook_serverLured".} =
  var ticks = self.unkd10
  if ticks <= 0:

    let owner = self.getLevel().fetchEntity(self.getSourceUniqueID(), false)
    if not (owner of Player): return false
    let held = Player(owner).getSelectedItem()
    var lure = 0'i32
    if held.valid and held.item != nil and not held[].isNull():
      lure = EnchantUtils.getEnchantLevel(0x18, held[]) *% 5
    let roll = self.getLevel().getRandom().genrand_int32()
    let wait = (cast[int32](roll mod 25) -% lure) +% 5
    self.unkd10 = (if wait > 0: wait else: 1) *% 20
    return false
  ticks = ticks -% self.fishSpeed
  self.unkd10 = ticks
  var chance: float32
  if ticks > 0x3b:
    chance = 0.15000000596046448'f32
  else:
    if ticks < 0x14:
      chance = float32(0x14 -% ticks) * 0.05000000074505806'f32
    elif ticks < 0x28:
      chance = float32(0x28 -% ticks) * 0.019999999552965164'f32
    else:
      chance = float32(0x3c -% ticks) * 0.009999999776482582'f32
    chance = chance + 0.15000000596046448'f32
  if not (self.getLevel().getRandom().nextFloat() >= chance):
    let turn = self.getLevel().getRandom().nextFloat()
    let reach = self.getLevel().getRandom().nextFloat()
    let scaled = Math.RADDEG * 360.0'f32 * turn * Math.mSinScale
    let s = Math.mSin[ftoi(scaled) and 0xffff]
    let px = self.pos.x
    let pz = self.pos.z
    let c = Math.mSin[ftoi(scaled + 16384.0'f32) and 0xffff]

    self.setData(0x22, s * 0.10000000149011612'f32 * (35.0'f32 * reach + 25.0'f32) + px)
    self.setData(0x23, (reach * 3.5'f32 + 2.5'f32) * c + pz)
    self.getLevel().broadcastEntityEvent(self, EntityEvent(0xe), 0)
  if self.unkd10 <= 0:
    self.unkd00 = self.getLevel().getRandom().nextFloat() * 360.0'f32
    self.unkd0c = cast[int32](self.getLevel().getRandom().genrand_int32() mod 60 + 20)
  true

proc updateServer(self: FishingHook) {.impl: "fishinghook_updateServer".} =
  if not self.serverNibble():
    self.fishSpeed = self.getServerFishSpeed()
    if not self.serverHooked():
      discard self.serverLured()

proc hitCheck(self: FishingHook): HitResult {.impl: "fishinghook_hitCheck".} =
  let start = self.getPos()
  let vel = self.getVelocity()
  var stop = Vec3(x: vel.x + start.x, y: vel.y + start.y, z: vel.z + start.z)
  let region = self.getRegion()
  result = region.clip(start, stop, false, true, 200, false)
  if (int32(result.kind) and not 1'i32) != 2:
    stop = result.pos
  let box = self.aabb.expanded(self.velocity).grow(Vec3(x: 1.0'f32, y: 1.0'f32, z: 1.0'f32))
  let found = region.getEntities(self, box)
  var best: Entity = nil
  if found[].len != 0:
    var bestDist = 0.0'f32
    var i = 0
    while true:
      let entity = found[][i]
      block check:
        if not entity.isPickable():
          break check
        if entity == self.getLevel().fetchEntity(self.getSourceUniqueID(), false) and self.unkd08 < 5:
          break check
        if not entity.isFishable():
          break check
        if self.getLevel().fetchEntity(self.getSourceUniqueID(), false) != nil and
            self.getLevel().fetchEntity(self.getSourceUniqueID(), false).isRiding() and
            self.getLevel().fetchEntity(self.getSourceUniqueID(), false).getRide() == entity:
          break check
        let grown = entity.aabb.grow(Vec3(x: 0.30000001192092896'f32, y: 0.30000001192092896'f32, z: 0.30000001192092896'f32))
        let hit = grown.clip(start, stop)
        if (int32(hit.kind) and not 1'i32) == 2:
          break check
        let dx = hit.pos.x - start.x
        let dy = hit.pos.y - start.y
        let dz = hit.pos.z - start.z
        let dist = dz * dz + dx * dx + dy * dy

        if not (dist >= bestDist) or not (bestDist < 0.0'f32 or bestDist > 0.0'f32):
          best = entity
          bestDist = dist
      inc i
      if not (i < found[].len):
        break
  if best != nil and best.isAlive():
    if not self.getLevel().isClientSide():
      self.setData(6, best.getUniqueID().id)
    result = initHitResult(best)
    if self.getLevel().fetchEntity(self.getSourceUniqueID(), false) != nil:
      let owner = self.getLevel().fetchEntity(self.getSourceUniqueID(), false)
      discard result.entity.hurt(newEntityDamageByChildEntitySource(self, owner, EntityDamageCause(3)), 0, true, false)
    else:
      discard result.entity.hurt(newEntityDamageByEntitySource(self, EntityDamageCause(3)), 0, true, false)
  if (int32(result.kind) and not 1'i32) != 2:
    self.unkcf0 = result.entity == nil

proc getWaterPercentage(self: FishingHook): float32 {.impl: "fishinghook_getWaterPercentage".} =
  var count = self.unkcec
  let region = self.getRegion()
  result = 0.0'f32
  if 0 < self.unkcec:
    let step = 1.0'f32 / float32(count)
    var i = 0'i32
    while true:
      let low = self.aabb.min.y
      let box = initAABB(self.aabb.min.x, float32(i) * step * (self.aabb.max.y - low) + low, self.aabb.min.z,
                         self.aabb.max.x, (float32(i) + 1.0'f32) * step * (self.aabb.max.y - low) + low, self.aabb.max.z)
      if region.containsMaterial(box, MaterialType(5)):
        result = result + step
      inc i
      if not (i < self.unkcec):
        break

proc updateGravity(self: FishingHook) {.impl: "fishinghook_updateGravity".} =
  var drag = 0.9200000166893005'f32
  if self.onGround or self.unkd8:
    drag = 0.5'f32
  self.unkd40 = self.unkd40 + 0.10000000149011612
  let region = self.getRegion()
  let spot = initBlockPos(self.getPos())
  let material = region.getMaterial(spot)
  let above = region.getMaterial(BlockPos(x: spot.x, y: spot.y +% 1, z: spot.z))
  var depth = 0.0'f32
  var bob = 0.0'f32
  if material.isType(MaterialType(5)):
    if above.isType(MaterialType(5)):
      if above.isType(MaterialType(5)):
        depth = 1.0099999904632568'f32
    else:
      depth = (1.0'f32 - self.pos.y) + float32(spot.y)
      bob = (1.0'f32 + float32(sin(self.unkd40))) * 0.03500000014901161'f32
  elif material.isType(MaterialType(6)):
    discard self.retrieve()
  var vy = self.getWaterPercentage() * 0.07999999821186066'f32 + -0.03999999910593033'f32 + self.velocity.y
  self.velocity.y = vy
  if depth < 0.0'f32 or depth > 0.0'f32:
    drag = drag * 0.8999999761581421'f32
    let pull = ((depth + -0.10000000149011612'f32) - bob) * 0.15000000596046448'f32
    let damped = vy * 0.800000011920929'f32 + 0.05000000074505806'f32
    vy = if not (pull >= damped): pull else: damped
    self.velocity.y = vy
  self.velocity.x = self.velocity.x * drag
  self.velocity.y = vy * drag
  self.velocity.z = drag * self.velocity.z

proc wrapDegrees(delta: float32): float32 =
  result = delta mod 360.0'f32
  if not (result < 180.0'f32):
    result = result + -360.0'f32
  if result < -180.0'f32:
    result = result + 360.0'f32

proc normalTick(self: FishingHook) {.impl: "fishinghook_normalTick".} =
  Entity_normalTick(self)
  self.updateGravity()
  if self.getLevel().isClientSide():
    let owner = self.getLevel().fetchEntity(self.getSourceUniqueID(), false)
    if owner != nil:
      owner.unk1d4 = self
  if not self.lerpServerPos():
    let hit = self.hitCheck()
    if (int32(hit.kind) and not 1'i32) == 2:
      self.move(self.velocity)
      let pitch = self.rot.x

      let pitchPrev = wrapDegrees(pitch - self.rotPrev.x)
      self.rotPrev.x = pitchPrev
      let yaw = self.rot.y
      let yawPrev = wrapDegrees(yaw - self.rotPrev.y)
      self.rotPrev.y = yawPrev
      self.rot.x = (pitch - pitchPrev) * 0.20000000298023224'f32 + pitchPrev
      self.rot.y = (yaw - yawPrev) * 0.20000000298023224'f32 + yawPrev
      self.updateGravity()
      if not self.getLevel().isClientSide():
        if self.getWaterPercentage() > 0.0'f32:
          if not self.serverNibble():
            self.fishSpeed = self.getServerFishSpeed()
            if not self.serverHooked():
              discard self.serverLured()
      self.setPos(self.pos)
  if self.getLevel().isClientSide():
    return
  let owner = self.getLevel().fetchEntity(self.getSourceUniqueID(), false)
  if owner == nil:
    self.remove()
    return
  if owner.hasCategory(EntityCategory(1)) and owner of Player:
    let held = Player(owner).getSelectedItem()
    if not owner.isAlive() or not held.valid or held.item == nil or held[].isNull() or
        held.item != Item.mFishingRod or
        self.distanceToSqr(Vec3(x: owner.pos.x, y: owner.aabb.min.y, z: owner.pos.z)) > 1024.0'f32:
      self.remove()
      owner.unk1d4 = nil
      return
  let target = self.getLevel().fetchEntity(EntityUniqueID(id: self.entityData.getInt64(6)), false)
  if target != nil and target.isAlive():
    self.pos.x = target.pos.x
    self.pos.y = target.height * 0.800000011920929'f32 + target.aabb.min.y
    self.pos.z = target.pos.z

proc getSourceUniqueID(self: FishingHook): EntityUniqueID {.impl: "fishinghook_getSourceUniqueID".} =
  EntityUniqueID(id: self.entityData.getInt64(5))

proc getShadowRadius(self: FishingHook): float32 {.impl: "fishinghook_getShadowRadius".} =
  0

proc getEntityTypeId(self: FishingHook): int32 {.impl: "fishinghook_getEntityTypeId".} =
  0x4d

proc readAdditionalSaveData(self: FishingHook, tag: CompoundTag) {.impl: "fishinghook_readAdditionalSaveData".} =
  discard

proc addAdditionalSaveData(self: FishingHook, tag: CompoundTag) {.impl: "fishinghook_addAdditionalSaveData".} =
  discard
