import gamemath
import api
import game/achievements/progress
import game/entity/entitytypes
import game/mobs/gamemobsutil
import game/ai/aitypes

proc awardSpawnWitherAchievement(self: WitherBoss) {.impl: "witherboss_awardSpawnWitherAchievement".} =
  let box = initAABB(self.pos.x + -50.5'f32, -50.5'f32 + self.pos.y, -51.75'f32 + self.pos.z,
    self.pos.x + 50.5'f32, self.pos.y + 50.5'f32, self.pos.z + 51.75'f32)
  self.getLevelConst().forEachPlayerConst(proc (player: Player): bool {.closure, raises: [].} =
    if box.contains(player.getPos()):
      player.sendEventPacket(newEventPacket(player, MinecraftEventingAchievementIds(0x3e), true))
      achievementsGrant(player, achSpawnWither)
    true)

proc canDestroy(T: typedesc[WitherBoss], blk: Block): bool {.impl: "witherboss_canDestroy".} =
  for forbidden in [Block.mBedrock, Block.mEndPortal, Block.mEndPortalFrame, Block.mCommandBlock,
                    Block.mRepeatingCommandBlock, Block.mChainCommandBlock, Block.mInvisibleBedrock, Block.mBorder,
                    Block.mAllow, Block.mDeny, Block.mChalkboard, Block.mCameraBlock]:
    if blk.isType(forbidden):
      return false
  true

proc construct(self: WitherBoss, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "witherboss_construct".} =
  construct(Monster(self), definitions, identifier)
  self.unkfa0 = 0x28
  for i in 0 ..< 3:
    self.headRots[i] = Vec2(x: 0'f32, y: 0'f32)
    self.oldHeadRots[i] = Vec2(x: 0'f32, y: 0'f32)
  self.phase = 1
  self.unk1004 = false
  self.unk1005 = false
  self.unk1008 = 0
  self.unk100c = 0
  self.unk1010 = 0
  self.unk1014 = 0
  self.unk1018 = 0
  self.unk101c = 0
  self.unk1020 = 0
  self.unk1024 = 0xf
  self.unk1028 = 3
  self.unk102c = 0x14
  self.unk1030 = 10'f32
  self.overlayAlpha = 1'f32
  self.unk1038 = 0
  self.unk103c = 0
  self.wantsMove = false
  self.isPathing = false
  self.skeletonCount = 0
  self.unk104c = 3
  self.deathTicks = 0
  self.unk1054 = 0x28
  self.unk1058 = -1
  self.unk105c = -1
  self.shotDelay = 0
  self.unk1064 = 0
  self.unk1068 = 30'f32
  self.unk106c = false
  self.swell = 0
  self.oldSwell = 0
  self.unk1078 = 0x14
  self.deathSource = newEntityDamageSource(EntityDamageCause(0xc))
  self.unkf4 = 0x41
  self.categories = self.categories or 0x4004
  self.defineData(0x31, 0'i32)
  self.defineData(0x32, -1'i64)
  self.defineData(0x33, -1'i64)
  self.defineData(0x34, -1'i64)
  self.defineData(0x35, 0'i16)
  self.unkff8 = 5
  self.setPersistent()

proc reloadHardcoded(self: WitherBoss, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "witherboss_reloadHardcoded".} =
  if not self.initialized:
    var component: ref BossComponent
    new(component)
    construct(component[], Mob(self), true)
    self.bossComponent = component
  if int32(initMethod) == 2 and not self.initialized:
    self.setSize(1.0'f32, 3.5'f32)
    self.unkd21 = false
    self.setData(0x35, 1'i16)
    self.unkfa4[0] = 0x78
    self.unk1020 = 200
    self.getMutableAttribute(SharedAttributes.MOVEMENT_SPEED).setDefaultValue(0.6000000238418579'f32, 2)
    self.getMutableAttribute(SharedAttributes.FOLLOW_RANGE).setDefaultValue(70.0'f32, 2)
    self.invulnerableTime = 200
    self.setData(0x31, 200'i32)
    let difficulty = int32(self.getLevel().getDifficulty())
    if difficulty == 1 or difficulty == 2:
      let factor = if difficulty == 1: 0.5'f32 else: 0.75'f32
      self.getMutableAttribute(SharedAttributes.HEALTH).setMaxValue(float32(self.getMaxHealth()) * factor)
      self.unkfa0 = ftoi(float32(self.unkfa0) * factor)
    self.unk1044 = self.getMaxHealth()
    self.getMutableAttribute(SharedAttributes.HEALTH).setDefaultValue(1.0'f32, 2)
    self.unk105c = self.getMaxHealth()
  self.getDimension().addWither(self.getUniqueID())
  self.unkffc = self.getMaxHealth() div 2
  self.unk1058 = self.getMaxHealth() div 6

proc setAerialAttack(self: WitherBoss, aerial: bool) {.impl: "witherboss_setAerialAttack".} =
  self.setData(0x35, int16(aerial))

proc makeInvulnerable(self: WitherBoss) {.impl: "witherboss_makeInvulnerable".} =
  self.invulnerableTime = 200
  self.setData(0x31, 200'i32)

proc reloadHardcodedClient(self: WitherBoss, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "witherboss_reloadHardcodedClient".} =
  self.getDimension().addWither(self.getUniqueID())

func clampTurn(v: float32, limit: float32): float32 =
  let lower = maxss(v, -limit)
  if limit < v: limit else: lower

proc aiStep(self: WitherBoss) {.impl: "witherboss_aiStep".} =
  if self.shotDelay > 0:
    dec self.shotDelay
  let stun = self.unk1038
  self.unk1038 = stun -% 1
  if stun > 1:
    return
  let health = self.getHealth()
  self.velocity.y = self.velocity.y * 0.6000000238418579'f32
  dec self.unkfa4[0]
  if self.deathTicks > 0:
    self.deathTime = -1
    dec self.deathTicks
    if self.deathTicks == 0 and not self.getLevel().isClientSide():
      let level = self.getLevel()
      let region = self.getRegion()
      let eye = self.getEyePos()
      level.explode(region, self, eye, 7.0'f32, false,
        self.getLevel().getGameRules().getBool(GameRules.MOB_GRIEFING), 3.4028234663852886e+38'f32)
      Mob_die(self, self.deathSource)
      ExperienceOrb.spawnOrbs(self.getRegion(), self.getPos(), self.getExperienceReward(),
        ExperienceOrbDropType(2), nil)
      self.remove()
      return
    if self.deathTicks mod self.unk1024 == 0:
      self.setData(0x35, int16(self.entityData.getShort(0x35) == 0))
      self.playSynchronizedSound(LevelSoundEvent(0xd), self.getAttachPos(EntityLocation(3)), -1, false)
      if self.unk1024 >= 2:
        dec self.unk1024
    self.setData(0x31, self.deathTicks)
    self.overlayAlpha = self.overlayAlpha + 0.004999999888241291'f32
    self.oldSwell = self.swell
    self.swell = self.swell + 1.0'f32
    return
  if health > 0 and self.unk1020 > 0:
    dec self.unk1020
    if self.unk1020 == 0:
      self.setData(0x35, 1'i16)
      self.unkfa4[2] = self.unkfa0
      let level = self.getLevel()
      let region = self.getRegion()
      let eye = self.getEyePos()
      level.explode(region, self, eye, 7.0'f32, false,
        self.getLevel().getGameRules().getBool(GameRules.MOB_GRIEFING), 3.4028234663852886e+38'f32)
      self.playSynchronizedSound(LevelSoundEvent(0x32), self.getAttachPos(EntityLocation(0)), -1, true)
    if not (0.0'f32 >= self.overlayAlpha):
      self.overlayAlpha = self.overlayAlpha + -0.007499999832361937'f32
    self.setData(0x31, self.unk1020)
    self.heal(ftoi(ceil(float32(self.getMaxHealth()) * 0.004999999888241291'f32)))
    var spin = self.unk1030 + 0.20000000298023224'f32
    self.unk1030 = spin
    var body = self.yBodyRot
    if ftoi(body) mod 0x168 > ftoi(body - spin) mod 0x168:
      self.playSynchronizedSound(LevelSoundEvent(0x32), self.getAttachPos(EntityLocation(0)), -1, false)
      body = self.yBodyRot
      spin = self.unk1030
    let turned = wrapDegrees(body - spin)
    self.yBodyRot = turned
    self.yHeadRot = turned
    self.headRots[0].y = wrapDegrees(self.headRots[0].y + spin)
    self.headRots[1].y = wrapDegrees(self.headRots[1].y + spin)
    self.headRots[2].y = wrapDegrees(spin + self.headRots[2].y)
    Monster_aiStep(self)
    return
  block hover:
    if self.getLevel().isClientSide():
      break hover
    if self.entityData.getInt64(0x32) == -1:
      break hover
    let target = self.getLevel().fetchEntity(EntityUniqueID(id: self.entityData.getInt64(0x32)), false)
    if target == nil or self.isPathing:
      break hover
    var rise = false
    if not (self.pos.y >= target.pos.y) and not self.unk1004:
      rise = true
    elif self.entityData.getShort(0x35) != 0 and target.pos.y + 5.0'f32 > self.pos.y:
      rise = true
    if rise:
      var vy = self.velocity.y
      if 0.0'f32 > vy:
        self.velocity.y = 0
        vy = 0.0'f32
      self.velocity.y = (0.5'f32 - vy) * 0.6000000238418579'f32 + vy
    elif self.unk1004:
      self.velocity.y = self.velocity.y + -1.0'f32
  var vx, vz: float32
  if self.unk1014 > 0:
    vx = self.unk1008 + self.unk1008
    self.velocity.x = vx
    vz = self.unk1010 + self.unk1010
    self.velocity.z = vz
    dec self.unk1014
    if self.unk1014 == 0:
      self.unk1005 = false
      self.shotDelay = 0x14
      self.unk1008 = 0
      self.velocity.x = 0
      self.velocity.z = 0
      vz = 0.0'f32
      vx = 0.0'f32
  else:
    vx = self.velocity.x
    vz = self.velocity.z
  let raddeg = Math.RADDEG
  if vz * vz + vx * vx > 0.05000000074505806'f32:
    self.rot.y = float32(arctan2(float64(vz), float64(vx))) * raddeg + -90.0'f32
  let aim = self.getTarget()
  if aim != nil:
    let dx = aim.pos.x - self.pos.x
    let dz = aim.pos.z - self.pos.z
    discard aim.getEyeHeight()
    let head = self.yHeadRot
    let heading = float32(arctan2(float64(dz), float64(dx))) * raddeg
    let turned = clampTurn(wrapDegrees((-90.0'f32 - head) + heading), 10.0'f32) + head
    self.yHeadRot = turned
    self.yBodyRot = turned
  Monster_aiStep(self)
  let degrad = Math.DEGRAD
  let sinScale = Math.mSinScale
  for i in 0 ..< 2:
    self.oldHeadRots[i] = self.headRots[i]
    var other: Entity = nil
    let id = self.entityData.getInt64(uint16(0x33 + i))
    if id != -1:
      other = self.getLevel().fetchEntity(EntityUniqueID(id: id), false)
    if other != nil:
      let angle = ((float32(i * 0xb4) + self.yBodyRot) * degrad) * sinScale
      let hx = Math.mSin[ftoi(angle + 16384.0'f32) and 0xffff] * 1.2999999523162842'f32 + self.pos.x
      let hz = Math.mSin[ftoi(angle) and 0xffff] * 1.2999999523162842'f32 + self.pos.z
      let dx = other.pos.x - hx
      let dz = other.pos.z - hz
      let dy = ((-2.200000047683716'f32 - self.pos.y) + other.pos.y) + other.getEyeHeight()
      let pitch = -(float32(arctan2(float64(dy), float64(sqrt(dz * dz + dx * dx)))) * raddeg)
      let yaw = float32(arctan2(float64(dz), float64(dx))) * raddeg + -90.0'f32
      let oldPitch = self.headRots[i].x
      self.headRots[i].x = clampTurn(wrapDegrees(pitch - oldPitch), 40.0'f32) + oldPitch
      let oldYaw = self.headRots[i].y
      self.headRots[i].y = clampTurn(wrapDegrees(yaw - oldYaw), 10.0'f32) + oldYaw
    else:
      let oldYaw = self.headRots[i].y
      self.headRots[i].y = clampTurn(wrapDegrees(self.yBodyRot - oldYaw), 10.0'f32) + oldYaw
  let powered = self.entityData.getShort(0x35)
  let invulnerable = self.entityData.getInt(0x31)
  for head in 0 ..< 3:
    var hx, hy, hz: float32
    let baseY = self.pos.y
    if head < 1:
      hx = self.pos.x
      hy = baseY + 3.0'f32
      hz = self.pos.z
    else:
      let angle = ((float32((head - 1) * 0xb4) + self.yBodyRot) * degrad) * sinScale
      hx = Math.mSin[ftoi(angle + 16384.0'f32) and 0xffff] * 1.2999999523162842'f32 + self.pos.x
      hy = baseY + 2.200000047683716'f32
      hz = Math.mSin[ftoi(angle) and 0xffff] * 1.2999999523162842'f32 + self.pos.z
    block:
      let level = self.getLevel()
      let g = self.random.nextGaussianVec3()
      discard level.addParticle(ParticleType(4),
        Vec3(x: g.x * 0.30000001192092896'f32 + hx, y: g.y * 0.30000001192092896'f32 + hy,
          z: g.z * 0.30000001192092896'f32 + hz), Vec3.ZERO, 0)
    if powered == 0:
      let level = self.getLevel()
      let g = self.random.nextGaussianVec3()
      discard level.addParticle(ParticleType(0x1a),
        Vec3(x: g.x * 0.30000001192092896'f32 + hx, y: g.y * 0.30000001192092896'f32 + hy,
          z: g.z * 0.30000001192092896'f32 + hz),
        Vec3(x: 0.699999988079071'f32, y: 0.699999988079071'f32, z: 0.5'f32), 0)
    if invulnerable != 0:
      let level = self.getLevel()
      let g = self.random.nextGaussianVec3()
      let spread = (g.y * 3.299999952316284'f32 + g.x) + g.z
      discard level.addParticle(ParticleType(0x1a), Vec3(x: hx + spread, y: hy + spread, z: spread + hz),
        Vec3(x: 0.699999988079071'f32, y: 0.699999988079071'f32, z: 0.5'f32), 0)
  if self.unk103c == 0 and not self.wantsMove and not self.unk1005 and self.unk1018 == 0 and
      self.shotDelay <= 0 and self.getTarget() != nil:
    let waited = self.unk1064
    self.unk1064 = waited + 1
    if waited >= 0x64:
      self.unk103c = 1
      self.unk1064 = 0

  if self.getLevel().isClientSide():
    Monster_aiStep(self)

proc getAerialAttack(self: WitherBoss): bool {.impl: "witherboss_getAerialAttack".} =
  self.entityData.getShort(0x35) != 0

proc setInvulnerableTicks(self: WitherBoss, ticks: int32) {.impl: "witherboss_setInvulnerableTicks".} =
  self.setData(0x31, ticks)

proc getAlternativeTarget(self: WitherBoss, head: int32): EntityUniqueID {.impl: "witherboss_getAlternativeTarget".} =
  var id: uint16
  if head == 2:
    id = 0x34
  elif head == 1:
    id = 0x33
  elif head == 0:
    id = 0x32
  else:
    return EntityUniqueID(id: -1)
  EntityUniqueID(id: self.entityData.getInt64(id))

proc isPowered(self: WitherBoss): bool {.impl: "witherboss_isPowered".} =
  self.entityData.getShort(0x35) == 0

proc getHeadPos(self: WitherBoss, head: int32): Vec3 {.impl: "witherboss_getHeadPos".} =
  let y = self.pos.y
  if head < 1:
    return Vec3(x: self.pos.x, y: y + 3.0'f32, z: self.pos.z)
  let angle = (float32(head * 0xb4 - 0xb4) + self.yBodyRot) * Math.DEGRAD * Math.mSinScale
  let side = 1.2999999523162842'f32 * Math.mSin[ftoi(angle) and 0xffff]
  result.x = Math.mSin[ftoi(angle + 16384.0'f32) and 0xffff] * 1.2999999523162842'f32 + self.pos.x
  result.z = side + self.pos.z
  result.y = y + 2.200000047683716'f32

proc rotlerp(self: WitherBoss, a: float32, b: float32, max: float32): float32 {.impl: "witherboss_rotlerp".} =
  var delta = (b - a) mod 360.0'f32
  if not (delta < 180.0'f32):
    delta = -360.0'f32 + delta
  if delta < -180.0'f32:
    delta = 360.0'f32 + delta
  let low = maxss(-max, delta)
  (if max < delta: max else: low) + a

proc getInvulnerableTicks(self: WitherBoss): int32 {.impl: "witherboss_getInvulnerableTicks".} =
  self.entityData.getInt(0x31)

proc canShoot(self: WitherBoss): bool {.impl: "witherboss_canShoot".} =
  if self.unk103c != 0 or self.wantsMove or self.unk1005:
    return false
  if self.unk1018 == 0:
    return self.shotDelay < 1
  false

proc canShootNow(self: WitherBoss): bool {.inline.} =
  self.unk103c == 0 and not self.wantsMove and not self.unk1005 and self.unk1018 == 0 and self.shotDelay < 1

proc newServerAiStep(self: WitherBoss) {.impl: "witherboss_newServerAiStep".} =
  let region = self.getRegion()
  if self.unk1020 > 0:
    return
  if (self.onGround or self.isInWater()) and self.unk1004:
    let level = self.getLevel()
    let blastRegion = self.getRegion()
    let center = self.getHeadPos(self.phase)
    level.explode(blastRegion, self, center, 7.0'f32, false,
      self.getLevel().getGameRules().getBool(GameRules.MOB_GRIEFING), 3.4028234663852886e+38'f32)
    self.unk1004 = false
    self.unk1038 = 0x50
    if int32(self.getLevel().getDifficulty()) != 1:
      for i in 0 ..< 3:
        let spawned = region.getLevel2().getSpawner()[].spawnMob(region,
          initEntityDefinitionIdentifier(EntityType(0x110b30)), self, self.getPos(), false, true, false)
        if spawned != nil:
          Skeleton(spawned).setWitherParent(self)
          spawned.invulnerableTime = 0x3c
  Mob_newServerAiStep(self)
  if self.unk1018 != 0 or self.unk1005:
    self.rot.x = 90.0'f32
  if self.unk1028 > 0:
    dec self.unk1028
  if self.getTarget() != nil:
    if self.entityData.getInt64(0x32) != self.getTarget().getUniqueID().id:
      self.setAlternativeTarget(0, self.getTarget().getUniqueID())
  if self.unk1078 > 0:
    dec self.unk1078
    if self.unk1078 == 0:
      if self.canShootNow() and self.getTarget() != nil:
        if self.getNavigation() != nil:
          self.getNavigation().stop()
        let target = self.getTarget()
        self.unk1064 = 0
        let shots = self.unk101c +% 1
        self.unk101c = shots

        self.performRangedAttack(0, target.getPos(), (self.unk101c and 3) == 0)
        if (shots and 3) == 0:
          self.unk103c = self.unk1054
          if self.entityData.getShort(0x35) == 0:
            let flip = self.unk106c
            self.unk106c = not flip
            if flip:
              self.unk103c = 0
              self.shotDelay = 0x3c
      self.unk1078 = self.unk102c
  for head in 1'i32 .. 2'i32:
    block scan:
      let tick = self.tickCount
      if not (self.unkfe0[head - 1] <= tick and self.canShootNow()):
        break scan
      self.unk1028 = self.unk102c
      self.unkfe0[head - 1] = tick +% 10 +% cast[int32](self.random.genrand_int32() mod 10)
      let difficulty = int32(self.getLevel().getDifficulty())
      if (difficulty or 1) == 3:
        let idle = self.unkfe0[head + 2]
        self.unkfe0[head + 2] = idle +% 1
        if idle > 0xf:
          let x0 = self.pos.x
          let rx = self.random.nextFloat()
          let y0 = self.pos.y
          let ry = self.random.nextFloat()
          let z0 = self.pos.z
          let rz = self.random.nextFloat()
          if head == 1:
            let at = Vec3(x: (x0 + -10.0'f32) + rx * 20.0'f32, y: (y0 + -5.0'f32) + ry * 10.0'f32,
              z: (z0 + -10.0'f32) + rz * 20.0'f32)

            self.performRangedAttack(head, at, true)
          self.unkfe0[head + 2] = 0
      let altId = self.entityData.getInt64(uint16(0x32 + head))
      if altId != -1:
        let other = self.getLevel().fetchEntity(EntityUniqueID(id: altId), false)
        var drop = true
        if other != nil and other.isAlive() and
            not (self.unk1068 * self.unk1068 < self.distanceToSqr(other)) and self.canSee(other):
          if not (other.hasCategory(EntityCategory(1)) and
              Player(other).abilities.getBool(Abilities.INVULNERABLE)):
            drop = false
            if (difficulty or 1) == 3:
              self.performRangedAttack(head, other)
              self.unkfe0[head - 1] = self.tickCount +% 0x28 +% cast[int32](self.random.genrand_int32() mod 0x14)
              self.unkfe0[head + 2] = 0
        if drop:
          self.setAlternativeTarget(head, EntityUniqueID(id: -1))
      else:
        var players = region.getEntities2(EntityType(0x13f),
          self.aabb.grow(Vec3(x: self.unk1068, y: 8.0'f32, z: self.unk1068)), false)[]
        for attempt in 0 ..< 10:
          if players.len == 0:
            break
          let count = uint32(players.len)
          let pick = self.random.genrand_int32() mod count
          let other = players[int(pick)]
          if other.hasCategory(EntityCategory(1)) and
              not Player(other.get).abilities.getBool(Abilities.INVULNERABLE) and self.getTarget() != other:
            self.setAlternativeTarget(head, other.getUniqueID())
            break
          var kept = newSeqOfCap[Unowned[Entity]](players.len)
          for candidate in players:
            if candidate != other:
              kept.add unowned(candidate)
          players = kept
    let target = self.getTarget()
    var id = EntityUniqueID(id: -1)
    if target != nil:
      id = target.getUniqueID()
    self.setAlternativeTarget(0, id)
    if self.unkff8 > 0:
      dec self.unkff8
      if self.unkff8 == 0:
        GlobalScope.destroyBlocks(self.getLevel(), self.aabb, region, 1)
  if self.unk103c > 0:
    dec self.unk103c
    if self.unk103c == 0:
      if self.entityData.getShort(0x35) == 0:
        self.unk1018 = 0x14
        let target = self.getTarget()
        if target != nil:
          let there = target.getPos()
          let here = self.getPos()
          var dx = there.x - here.x
          var dy = there.y - here.y
          var dz = there.z - here.z
          let length = sqrt((dz * dz + dx * dx) + dy * dy)
          if length >= 9.999999747378752e-05'f32:
            let inv = 1.0'f32 / length
            dx = dx * inv
            dy = dy * inv
            dz = dz * inv
          else:
            dx = Vec3.ZERO.x
            dy = Vec3.ZERO.y
            dz = Vec3.ZERO.z
          self.unk1008 = dx
          self.unk100c = dy
          self.unk1010 = dz
      else:
        self.wantsMove = true
  if self.unk1005:
    GlobalScope.destroyBlocks(self.getLevel(), self.aabb, region, 2)
    let near = region.getEntities2(EntityType(0x100),
      self.aabb.grow(Vec3(x: 1.0'f32, y: 4.0'f32, z: 1.0'f32)), false)
    var i = 0
    while i < near[].len:
      let other = near[][i]
      if other != Entity(self):
        discard other.hurt(newEntityDamageByEntitySource(self, EntityDamageCause(2)), 0xf, true, false)
      inc i
  if self.unk1018 > 0:
    dec self.unk1018
    if self.unk1018 == 0:
      if self.getTarget() != nil:
        self.unk1014 = 10
        self.unk1005 = true
  if self.tickCount mod 0x14 == 0:
    if region.getEntities2(EntityType(0x13f),
        self.aabb.grow(Vec3(x: 50.0'f32, y: 50.0'f32, z: 50.0'f32)), false)[].len == 0:
      self.heal(1)
  if self.bossComponent != nil:
    let health = self.getHealth()
    let maxHealth = self.getMaxHealth()
    self.bossComponent[].setPercent(float32(health) / float32(maxHealth))

proc setAlternativeTarget(self: WitherBoss, head: int32, target: EntityUniqueID) {.impl: "witherboss_setAlternativeTarget".} =
  if head != 0:
    if target.id != -1:
      if self.entityData.getInt64(0x32) == target.id:
        return
      if self.entityData.getInt64(0x33) == target.id:
        return
      if self.entityData.getInt64(0x34) == target.id:
        return
    if head == 1:
      self.setData(0x33, target.id)
    elif head == 2:
      self.setData(0x34, target.id)
    return
  if target.id != -1:
    if self.entityData.getInt64(0x33) == target.id:
      self.setAlternativeTarget(1, EntityUniqueID(id: -1))
    elif self.entityData.getInt64(0x33) == target.id:
      self.setAlternativeTarget(2, EntityUniqueID(id: -1))
  self.setData(0x32, target.id)

proc performRangedAttack(self: WitherBoss, head: int32, target: Entity) {.impl: "witherboss_performRangedAttack".} =
  if head == 0:
    self.unk1064 = 0
    let shots = self.unk101c
    self.unk101c = shots +% 1
    self.performRangedAttack(head, target.getPos(), (self.unk101c and 3) == 0)
    if ((shots +% 1) and 3) == 0:
      self.unk103c = self.unk1054
      if self.entityData.getShort(0x35) == 0:
        let flip = self.unk106c
        self.unk106c = not flip
        if flip:
          self.unk103c = 0
          self.shotDelay = 0x3c
  else:
    self.performRangedAttack(head, target.getPos(), false)

proc performRangedAttack(self: WitherBoss, head: int32, pos: Vec3, dangerous: bool) {.impl: "witherboss_performRangedAttackV2".} =
  self.playSynchronizedSound(LevelSoundEvent(0x33), self.pos, -1, false)
  let tx = pos.x
  let tz = pos.z
  let ty = pos.y + -0.5'f32
  let factory = self.getLevel().getProjectileFactory()
  let entityType = if dangerous: 0x5b'i32 else: 0x400059'i32
  let name = GlobalScope.entityTypeToString(EntityType(entityType), EntityTypeNamespaceRules(1))
  let own = self.getPos()
  discard factory[].shootProjectileFromDefinition(name, self, Vec3(x: tx - own.x, y: ty - own.y, z: tz - own.z))

proc performRangedAttack(self: WitherBoss, target: Mob, power: float32) {.impl: "witherboss_performRangedAttackV3".} =
  if self.unk103c == 0 and not self.wantsMove and not self.unk1005 and self.unk1018 == 0 and self.shotDelay < 1:
    self.unk1064 = 0
    let shots = self.unk101c +% 1
    self.unk101c = shots
    self.performRangedAttack(0, target.getPos(), (self.unk101c and 3) == 0)
    if (shots and 3) == 0:
      self.unk103c = self.unk1054
      if self.entityData.getShort(0x35) == 0:
        let flip = self.unk106c
        self.unk106c = not flip
        if flip:
          self.unk103c = 0
          self.shotDelay = 0x3c

proc canBeAffected(self: WitherBoss, effect: MobEffectInstance): bool {.impl: "witherboss_canBeAffected".} =
  effect.getId() == MobEffect.HARM.getId() or effect.getId() == MobEffect.HEAL.getId()

proc canBeAffectedByArrow(self: WitherBoss, effect: MobEffectInstance): bool {.impl: "witherboss_canBeAffectedByArrow".} =
  if self.entityData.getShort(0x35) == 0:
    return false
  self.canBeAffected(effect)

proc changePhase(self: WitherBoss) {.impl: "witherboss_changePhase".} =
  self.phase = self.phase -% 1
  self.unk1044 = self.unk1044 +% (self.unkffc -% self.getMaxHealth())
  self.getMutableAttribute(SharedAttributes.HEALTH).setDefaultValue(float32(self.unk1044), 2)
  discard self.getMutableAttribute(SharedAttributes.HEALTH).removeModifier(WitherBoss.MAX_HEALTH_CAP_UUID)
  self.getMutableAttribute(SharedAttributes.HEALTH).addModifier(
    newAttributeModifier(WitherBoss.MAX_HEALTH_CAP_UUID, "PhaseHealthCap", float32(self.unk1044), 3, 2, false))
  self.setData(0x35, 0'i16)
  self.unk1004 = true
  self.wantsMove = false
  self.unk102c = 0x14
  self.unk1054 = self.unk1054 shl 1

proc hurtImpl(self: WitherBoss, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "witherboss_hurtImpl".} =
  let cause = int32(source.getCause())
  let attacker = source.getEntity()
  let damaging = source.getDamagingEntity()
  if cause == 5 or cause == 9:
    return false
  if attacker != nil:
    if EntityClassTree.isInstanceOf(attacker, EntityType(0x10b34)):
      return false
    if cause == 2 and 0 < self.unk1020 and EntityClassTree.isInstanceOf(attacker, EntityType(0x100)):
      let dx = self.pos.x - attacker.getPos().x
      let dy = self.pos.y - attacker.getPos().y
      Mob(attacker).knockback(self, damage, dx, dy, 1.0'f32)
  if cause != 0xc and self.entityData.getInt(0x31) >= 1:
    return false
  let powered = self.entityData.getShort(0x35)
  if cause == 3 and powered == 0 and EntityClassTree.isInstanceOf(damaging, EntityType(0x400050)):
    return false
  if attacker != nil:
    if EntityClassTree.isInstanceOf(attacker, EntityType(0x10b00)):
      return false
    if self.bossComponent != nil and EntityClassTree.isInstanceOf(attacker, EntityType(0x13f)):
      self.bossComponent[].addPlayerToParty(Player(attacker).uuid, damage)
  if damaging != nil and EntityClassTree.isInstanceOf(damaging, EntityType(0x400059)):
    self.unk1038 = 0x50
  if self.unkff8 < 1:
    self.unkff8 = 0x14
  self.unkfe0[3] = self.unkfe0[3] +% 3
  self.unkfe0[4] = self.unkfe0[4] +% 3
  self.unkfe0[5] = self.unkfe0[5] +% 3
  result = Monster_hurtImpl(self, source, damage, knock, ignite)
  if attacker != nil and result:
    let seen = self.getSensing()[].canSee(attacker)
    let own = self.getPos()
    let other = attacker.getPos()
    if attacker == self.getTarget() and (not seen or not (self.unk1068 * self.unk1068 >=
        (own.z - other.z) * (own.z - other.z) + (own.x - other.x) * (own.x - other.x) +
        (own.y - other.y) * (own.y - other.y))):
      self.unk103c = 1
    result = true

proc hurtEffects(self: WitherBoss, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "witherboss_hurtEffects".} =
  let cause = int32(source.getCause())
  if cause != 0xc and self.entityData.getInt(0x31) >= 1:
    return false
  if not Mob_hurtEffects(self, source, damage, knock, ignite):
    return false
  let health = self.getHealth()
  if int32(self.getLevel().getDifficulty()) != 1 and health < self.unk105c -% self.unk1058:
    self.unk102c = ftoi(float32(self.unk102c) * 0.5'f32)
    self.unk105c = self.unk105c -% self.unk1058
  if health <= self.unkffc and 0 < self.phase:
    self.changePhase()
  let attacker = source.getEntity()
  if attacker != nil:
    let seen = self.getSensing()[].canSee(attacker)
    let own = self.getPos()
    let other = attacker.getPos()
    if attacker == self.getTarget() and (not seen or not (self.unk1068 * self.unk1068 >=
        (own.z - other.z) * (own.z - other.z) + (own.x - other.x) * (own.x - other.x) +
        (own.y - other.y) * (own.y - other.y))):
      self.unk103c = 1
    if self.bossComponent != nil:
      if EntityClassTree.isInstanceOf(attacker, EntityType(0x13f)):
        self.bossComponent[].addPlayerToParty(Player(attacker).uuid, damage)
  true

proc heal(self: WitherBoss, amount: int32) {.impl: "witherboss_heal".} =
  if self.getHealth() > 0:
    if not self.getRegion().getLevel2().isClientSide():
      var buff: InstantaneousAttributeBuff
      new(buff)
      construct(buff, float32(0'i32 -% amount), AttributeBuffType(4))
      self.getMutableAttribute(SharedAttributes.HEALTH).addBuff(buff)

proc addAdditionalSaveData(self: WitherBoss, tag: CompoundTag) {.impl: "witherboss_addAdditionalSaveData".} =
  Monster_addAdditionalSaveData(self, tag)
  tag.putInt("Invul", self.entityData.getInt(0x31))
  tag.putBoolean("AirAttack", self.entityData.getShort(0x35) != 0)
  tag.putInt("ShieldHealth", self.unkfa4[2])
  tag.putInt("Phase", self.phase)
  tag.putInt("SpawningFrames", self.unk1020)
  tag.putInt("maxHealth", self.unk1044)
  tag.putInt("lastHealthInterval", self.unk105c)
  tag.putInt("dyingFrames", self.deathTicks)
  tag.putFloat("overlayAlpha", self.overlayAlpha)
  tag.putFloat("swellAmount", self.swell)
  tag.putFloat("oldSwellAmount", self.oldSwell)
  tag.putInt("firerate", self.unk102c)

proc readAdditionalSaveData(self: WitherBoss, tag: CompoundTag) {.impl: "witherboss_readAdditionalSaveData".} =
  Monster_readAdditionalSaveData(self, tag)
  self.setData(0x31, tag.getInt("Invul"))
  self.setData(0x35, int16(tag.getBoolean("AirAttack")))
  self.unkfa4[2] = tag.getInt("ShieldHealth")
  self.phase = tag.getInt("Phase")
  self.unk1020 = tag.getInt("SpawningFrames")
  self.unk1044 = tag.getInt("maxHealth")
  self.unkcf4 = tag.getInt("lastHealthInterval")
  self.deathTicks = tag.getInt("dyingFrames")
  self.overlayAlpha = tag.getFloat("overlayAlpha")
  self.swell = tag.getFloat("swellAmount")
  self.oldSwell = tag.getFloat("oldSwellAmount")
  self.unk102c = tag.getInt("firerate")

proc getHeadRot(self: WitherBoss, head: int32): Vec2 {.impl: "witherboss_getHeadRot".} =
  self.headRots[head]

proc makeStuckInWeb(self: WitherBoss) {.impl: "witherboss_makeStuckInWeb".} =
  discard

proc causeFallDamage(self: WitherBoss, distance: float32) {.impl: "witherboss_causeFallDamage".} =
  discard

proc startSeenByPlayer(self: WitherBoss, player: Player) {.impl: "witherboss_startSeenByPlayer".} =
  Entity_startSeenByPlayer(self, player)

proc stopSeenByPlayer(self: WitherBoss, player: Player) {.impl: "witherboss_stopSeenByPlayer".} =
  Entity_stopSeenByPlayer(self, player)

proc getArmorValue(self: WitherBoss): int32 {.impl: "witherboss_getArmorValue".} =
  min(Mob_getArmorValue(self) +% 4, 20)

proc getEntityTypeId(self: WitherBoss): int32 {.impl: "witherboss_getEntityTypeId".} =
  0x10b34

proc wantsToMove(self: WitherBoss): bool {.impl: "witherboss_wantsToMove".} =
  self.wantsMove

proc setWantsToMove(self: WitherBoss, value: bool) {.impl: "witherboss_setWantsToMove".} =
  self.wantsMove = value

proc getPhase(self: WitherBoss): int32 {.impl: "witherboss_getPhase".} =
  self.phase

proc canSummonSkeleton(self: WitherBoss): bool {.impl: "witherboss_canSummonSkeleton".} =
  false

proc addSkeleton(self: WitherBoss) {.impl: "witherboss_addSkeleton".} =
  inc self.skeletonCount

proc removeSkeleton(self: WitherBoss) {.impl: "witherboss_removeSkeleton".} =
  dec self.skeletonCount

proc getOverlayAlpha(self: WitherBoss): float32 {.impl: "witherboss_getOverlayAlpha".} =
  self.overlayAlpha

proc getSwellAmount(self: WitherBoss, a: float32): float32 {.impl: "witherboss_getSwellAmount".} =
  ((self.swell - self.oldSwell) * a + self.oldSwell) * 0.035714287'f32

proc setIsPathing(self: WitherBoss, value: bool) {.impl: "witherboss_setIsPathing".} =
  self.isPathing = value

proc getPlayerParty(self: WitherBoss): lent HashMap[MceUUID, int32] {.impl: "witherboss_getPlayerParty".} =
  self.bossComponent[].getPlayerParty()

proc remove(self: WitherBoss) {.impl: "witherboss_remove".} =
  let dimension = self.getLevel().getDimension(self.getDimensionId())
  if dimension != nil:
    dimension.removeWither(self.getUniqueID())
  Entity_remove(self)

proc die(self: WitherBoss, source: EntityDamageSource) {.impl: "witherboss_die".} =
  self.deathTicks = 200
  self.deathSource.cause = source.cause
  self.unk1005 = false
  self.unk1038 = 0
  self.unk1018 = 0
  if not self.getLevel().isClientSide():
    self.bossComponent[].sendDeathTelemetry()

proc handleEntityEvent(self: WitherBoss, event: EntityEvent, data: int32) {.impl: "witherboss_handleEntityEvent".} =
  if int32(event) == 3:
    self.deathTicks = 200
  else:
    Mob_handleEntityEvent(self, event, data)

proc getExperienceReward(self: WitherBoss): int32 {.impl: "witherboss_getExperienceReward".} =
  0x32

proc setShotDelay(self: WitherBoss, delay: int32) {.impl: "witherboss_setShotDelay".} =
  self.shotDelay = delay

proc destruct(self: WitherBoss) {.impl: "witherboss_destruct".} =
  Mob_destruct(self)

proc startRiding(self: WitherBoss, ride: Entity): bool {.impl: "witherboss_startRiding".} =
  false
