import gamemath
import api
import game/mobs/gamemobsutil

from core/libm import exp2

func wrapDegrees(v: float32): float32 =
  let t = if v < 180.0'f32: v else: -360.0'f32 + v
  if t < -180.0'f32: t + 360.0'f32 else: t

proc construct(self: EnderDragon, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "enderdragon_construct".} =
  construct(Monster(self), definitions, identifier)
  self.oFlapTime = 0
  self.flapTime = 0
  self.path = nil
  self.posPointer = -1
  self.inWall = false
  self.growlTime = 100
  self.sittingDamageReceived = 0
  self.turnSpeed = 0.7'f32
  self.targetPos = Vec3(x: 0, y: 0, z: 0)
  self.flameCount = 0
  self.dying = false
  self.nodes = @[]
  self.nodeAdjacency = @[]
  construct(self.openSet)
  self.nearestCrystal = EntityUniqueID(id: -1)
  self.dragonFight = nil
  self.path = nil
  self.setPersistent()
  for i in 0 ..< 64:
    self.positions[i] = [0'f32, 0'f32, 0'f32]
  self.nodeAdjacency = newSeq[int32](24)
  self.nodes = @[]
  self.openSet = initBinaryHeap()
  self.flightSpeed = 0.6'f32
  self.unkf4 = 0xc
  if self.subBBs.len < 8:
    var boxes = newSeqOfCap[AABB](8)
    for box in self.subBBs:
      boxes.add box
    self.subBBs = boxes
  self.subBBs.add initAABB(0.0'f32, 0.0'f32, 0.0'f32, 1.0'f32, 1.0'f32, 1.0'f32)
  self.parts[0] = addr self.subBBs[0]
  self.subBBs.add initAABB(0.0'f32, 0.0'f32, 0.0'f32, 3.0'f32, 3.0'f32, 3.0'f32)
  self.parts[1] = addr self.subBBs[1]
  self.subBBs.add initAABB(0.0'f32, 0.0'f32, 0.0'f32, 5.0'f32, 3.0'f32, 5.0'f32)
  self.parts[2] = addr self.subBBs[2]
  self.subBBs.add initAABB(0.0'f32, 0.0'f32, 0.0'f32, 2.0'f32, 2.0'f32, 2.0'f32)
  self.parts[3] = addr self.subBBs[3]
  self.subBBs.add initAABB(0.0'f32, 0.0'f32, 0.0'f32, 2.0'f32, 2.0'f32, 2.0'f32)
  self.parts[4] = addr self.subBBs[4]
  self.subBBs.add initAABB(0.0'f32, 0.0'f32, 0.0'f32, 2.0'f32, 2.0'f32, 2.0'f32)
  self.parts[5] = addr self.subBBs[5]
  self.subBBs.add initAABB(0.0'f32, 0.0'f32, 0.0'f32, 4.0'f32, 3.0'f32, 4.0'f32)
  self.parts[6] = addr self.subBBs[6]
  self.subBBs.add initAABB(0.0'f32, 0.0'f32, 0.0'f32, 4.0'f32, 3.0'f32, 4.0'f32)
  self.parts[7] = addr self.subBBs[7]
  self.serializationSetHealth(self.getMaxHealth())
  self.setSize(16.0'f32, 8.0'f32)
  self.unkd4 = true
  self.unkd5 = true
  self.setGlobal(true)
  self.setAutonomous(true)

proc getEntityTypeId(self: EnderDragon): int32 {.impl: "enderdragon_getEntityTypeId".} =
  0xb35

proc reloadHardcoded(self: EnderDragon, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "enderdragon_reloadHardcoded".} =
  if not self.initialized:
    var boss: ref BossComponent
    new(boss)
    construct(boss[], self, false)
    self.bossComponent = boss
    self.bossComponent[].setRangeSqr(15000)

proc aiStep(self: EnderDragon) {.impl: "enderdragon_aiStep".} =
  Monster_aiStep(self)
  if self.getHealth() <= 0:
    let dx = (self.getLevel().getRandom().nextFloat() + -0.5'f32) * 8.0'f32
    let dy = (self.getLevel().getRandom().nextFloat() + -0.5'f32) * 4.0'f32 + 2.0'f32
    let dz = (self.getLevel().getRandom().nextFloat() + -0.5'f32) * 8.0'f32
    let level = self.getLevel()
    let at = Vec3(x: dx + self.pos.x, y: dy + self.pos.y, z: dz + self.pos.z)
    discard level.addParticle(ParticleType(0xe), at, Vec3(x: 0, y: 0, z: 0), 0)
  if self.dying:
    inc self.deathTime
    return
  if not self.isSilent():
    let pi = Math.PI
    let a = cos((pi + pi) * self.flapTime)
    let b = cos((self.oFlapTime + self.oFlapTime) * pi)
    if a >= -0.30000001192092896'f32 and not (b > -0.30000001192092896'f32):
      self.playSynchronizedSound(LevelSoundEvent(0x1b), self.getAttachPos(EntityLocation(1)), -1, false)
    if not self.isSitting():
      let t = self.growlTime
      self.growlTime = t -% 1
      if t <= 0:
        self.playSynchronizedSound(LevelSoundEvent(0x12), self.getAttachPos(EntityLocation(3)), -1, false)
        let lo = EnderDragon.GROWL_INTERVAL_MIN
        let range = EnderDragon.GROWL_INTERVAL_MAX -% EnderDragon.GROWL_INTERVAL_MIN
        var r = 0'u32
        if range != 0:
          r = self.getLevel().getRandom().genrand_int32() mod cast[uint32](range)
        self.growlTime = cast[int32](r) +% lo
  self.checkCrystals()
  self.oFlapTime = self.flapTime
  block:
    let mx = self.posOld.x - self.pos.x
    let my = self.posOld.y - self.pos.y
    let mz = self.posOld.z - self.pos.z
    var f = 0.20000000298023224'f32 / (sqrt(mz * mz + mx * mx) * 10.0'f32 + 1.0'f32)
    f = f * float32(exp2(float64(my)))
    if self.isSitting():
      self.flapTime = self.flapTime + 0.10000000149011612'f32
    else:
      if self.inWall:
        f = f * 0.5'f32
      self.flapTime = f + self.flapTime
  self.rot.y = wrapDegrees(self.rot.y mod 360.0'f32)
  if self.posPointer < 0:
    for i in 0 ..< 64:
      self.positions[i][0] = self.rot.y
      self.positions[i][1] = self.pos.y
      self.positions[i][2] = 0
  inc self.posPointer
  if self.posPointer == 0x40:
    self.posPointer = 0
  self.positions[self.posPointer][0] = self.rot.y
  self.positions[self.posPointer][1] = self.pos.y
  if not (zfEq(self.targetPos.x, 0.0'f32) and zfEq(self.targetPos.y, 0.0'f32) and zfEq(self.targetPos.z, 0.0'f32)):
    let dx = self.targetPos.x - self.pos.x
    let dy = self.targetPos.y - self.pos.y
    let dz = self.targetPos.z - self.pos.z
    let dx2 = dx * dx
    let dz2 = dz * dz
    let speed = self.flightSpeed
    let hsq = dz2 + dx2
    let q = dy / sqrt(hsq)
    let lower = if -speed > q: -speed else: q
    let climb = if speed < q: speed else: lower
    let dy2 = dy * dy
    let vy = climb * 0.10000000149011612'f32 + self.velocity.y
    self.velocity.y = vy
    let yaw = wrapDegrees(self.rot.y mod 360.0'f32)
    self.rot.y = yaw
    let heading = float32(arctan2(float64(dx), float64(dz))) * Math.RADDEG
    var turn = wrapDegrees(((180.0'f32 - heading) - yaw) mod 360.0'f32)
    let over = 50.0'f32 < turn
    turn = if turn > -50.0'f32: turn else: -50.0'f32
    if over:
      turn = 50.0'f32
    let dist = sqrt(hsq + dy2)
    var nx, ny, nz: float32
    if dist >= 9.999999747378752e-05'f32:
      let inv = 1.0'f32 / dist
      nx = dx * inv
      ny = dy * inv
      nz = dz * inv
    else:
      nx = Vec3.ZERO.x
      ny = Vec3.ZERO.y
      nz = Vec3.ZERO.z
    let yawRad = Math.DEGRAD * yaw
    let s = sin(yawRad)
    let c = cos(yawRad)
    let flen = sqrt(c * c + s * s + vy * vy)
    var fx, fy, fz: float32
    if flen >= 9.999999747378752e-05'f32:
      let inv = 1.0'f32 / flen
      fx = s * inv
      fy = vy * inv
      fz = inv * -c
    else:
      fx = Vec3.ZERO.x
      fy = Vec3.ZERO.y
      fz = Vec3.ZERO.z
    var dot = (nz * fz + ny * fy) + (nx * fx + 0.5'f32)
    dot = dot * 0.6666666865348816'f32
    dot = if dot > 0.0'f32: dot else: 0.0'f32
    var rotA = self.yRotA * 0.800000011920929'f32
    self.yRotA = rotA
    let hs = sqrt(self.velocity.z * self.velocity.z + self.velocity.x * self.velocity.x) + 1.0'f32
    let hsc = if hs < 40.0'f32: hs else: 40.0'f32
    var rate: float32
    if zfEq(self.turnSpeed, 0.0'f32):
      rate = hsc / hs
    else:
      rate = self.turnSpeed / (hsc * hs)
    rotA = rotA + rate * turn
    self.yRotA = rotA
    self.rot.y = yaw + rotA * 0.10000000149011612'f32
    let g = 2.0'f32 / (((dx2 + 1.0'f32) + dy2) + dz2)
    self.moveRelative(0.0'f32, -1.0'f32, ((1.0'f32 - g) + dot * g) * 0.05999999865889549'f32)
    if self.inWall:
      self.move(Vec3(x: self.velocity.x * 0.800000011920929'f32, y: self.velocity.y * 0.800000011920929'f32,
        z: 0.800000011920929'f32 * self.velocity.z))
    else:
      self.move(self.velocity)
    let vx = self.velocity.x
    let vyNow = self.velocity.y
    let vz = self.velocity.z
    let vlen = sqrt(vz * vz + vx * vx + vyNow * vyNow)
    var mx, my, mz: float32
    if vlen >= 9.999999747378752e-05'f32:
      let inv = 1.0'f32 / vlen
      mx = vx * inv
      my = vyNow * inv
      mz = inv * vz
    else:
      mx = Vec3.ZERO.x
      my = Vec3.ZERO.y
      mz = Vec3.ZERO.z
    let k = ((mz * fz + my * fy) + (mx * fx + 1.0'f32)) * 0.07500000298023224'f32 + 0.800000011920929'f32
    self.velocity.x = vx * k
    self.velocity.z = k * vz
    self.velocity.y = vyNow * 0.9100000262260437'f32
  self.yBodyRot = self.rot.y
  let degrad = Math.DEGRAD
  var tilt: float32
  block:
    let p5 = self.getLatencyPos(5, 1.0'f32)
    let p10 = self.getLatencyPos(10, 1.0'f32)
    tilt = ((p5[1] - p10[1]) * 10.0'f32) * degrad
  let cosTilt = cos(tilt)
  let sinTilt = sin(tilt)
  let yawRad = self.rot.y * degrad
  var sinYaw = sin(yawRad)
  var cosYaw = cos(yawRad)
  let halfHeight = (self.aabb.max.y - self.aabb.min.y) * 0.5'f32
  self.parts[2][].centerAt(Vec3(x: sinYaw * 0.5'f32 + self.pos.x, y: self.pos.y + halfHeight,
    z: self.pos.z - 0.5'f32 * cosYaw))
  let wingX = cosYaw * 4.5'f32
  let wingY = 2.0'f32 + halfHeight
  let wingZ = 4.5'f32 * sinYaw
  self.parts[6][].centerAt(Vec3(x: self.pos.x + wingX, y: self.pos.y + wingY, z: self.pos.z + wingZ))
  self.parts[7][].centerAt(Vec3(x: self.pos.x - wingX, y: wingY + self.pos.y, z: self.pos.z - wingZ))
  if not self.getLevel().isClientSide() and self.hurtTime == 0 and not self.isSitting():
    var box = self.parts[6][].grow(Vec3(x: 4.0'f32, y: 2.0'f32, z: 4.0'f32))
    box.move(0.0'f32, -2.0'f32, 0.0'f32)
    self.knockBack(self.region.getEntities(self, box)[])
    box = self.parts[7][].grow(Vec3(x: 4.0'f32, y: 2.0'f32, z: 4.0'f32))
    box.move(0.0'f32, -2.0'f32, 0.0'f32)
    self.knockBack(self.region.getEntities(self, box)[])
    self.hurtEntities(self.region.getEntities(self, self.parts[0][].grow(Vec3(x: 1.0'f32, y: 1.0'f32, z: 1.0'f32)))[])
    self.hurtEntities(self.region.getEntities(self, self.parts[1][].grow(Vec3(x: 1.0'f32, y: 1.0'f32, z: 1.0'f32)))[])
  let p5 = self.getLatencyPos(5, 1.0'f32)
  let headRad = self.yRotA * -0.009999999776482582'f32 + self.rot.y * degrad
  let sinHead = sin(headRad)
  let cosHead = cos(headRad)

  let headY = halfHeight + self.getHeadYOffset(0.0'f32)
  block:
    let reach = cosTilt * 6.5'f32
    self.parts[0][].centerAt(Vec3(x: reach * sinHead + self.pos.x,
      y: (6.5'f32 * sinTilt + headY) + self.pos.y, z: self.pos.z - reach * cosHead))
  block:
    let reach = cosTilt * 5.5'f32
    self.parts[1][].centerAt(Vec3(x: sinHead * reach + self.pos.x,
      y: (headY + 5.5'f32 * sinTilt) + self.pos.y, z: self.pos.z - reach * cosHead))
  sinYaw = sinYaw * 1.5'f32
  cosYaw = cosYaw * 1.5'f32
  for i in 0 ..< 3:
    let part = self.parts[3 + i]
    let tp = self.getLatencyPos(int32(4 + i * 2), 1.0'f32)
    let d = (tp[0] - p5[0]) mod 360.0'f32
    let a = (wrapDegrees(d) + self.rot.y) * degrad
    let k = float32(i + 1) + float32(i + 1)
    let c = cos(a)
    let s = sin(a)
    part[].centerAt(Vec3(x: self.pos.x - (s * k + sinYaw) * cosTilt,
      y: (((1.5'f32 - (k + 1.5'f32) * sinTilt) + self.pos.y) + tp[1]) - p5[1],
      z: (k * c + cosYaw) * cosTilt + self.pos.z))
  if not self.getLevel().isClientSide():
    let a = self.checkWalls(self.parts[0][])
    let b = self.checkWalls(self.parts[1][])
    let c = self.checkWalls(self.parts[2][])
    self.inWall = a or b or c
    if self.bossComponent != nil:
      if self.deathTime != 0:
        self.bossComponent[].setPercent(0.0'f32)
      else:
        let health = self.getHealth()
        let maxHealth = self.getMaxHealth()
        self.bossComponent[].setPercent(float32(health) / float32(maxHealth))

proc checkCrystals(self: EnderDragon) {.impl: "enderdragon_checkCrystals".} =
  if self.level.fetchEntity(self.nearestCrystal, false) != nil and self.tickCount mod 10 == 0:
    if self.getHealth() < self.getMaxHealth():
      self.serializationSetHealth(self.getHealth() + 1)
  if self.getLevel().getRandom().genrand_int32() mod 10 == 0:
    let found = self.region.getEntities(EntityType(0x47),
      self.aabb.grow(Vec3(x: 32.0'f32, y: 32.0'f32, z: 32.0'f32)), nil)[]
    var id = EntityUniqueID(id: -1)
    if found.len != 0:
      var best = EnderCrystal.HEAL_DISTANCE * EnderCrystal.HEAL_DISTANCE
      var nearest: Entity = nil
      for other in found:
        let d = other.distanceToSqr(self)
        if not (d >= best):
          nearest = other
        best = minss(best, d)
      if nearest != nil:
        id = nearest.getUniqueID()
    self.nearestCrystal = id

proc getLatencyPos(self: EnderDragon, step: int32, a: float32): seq[float32] {.impl: "enderdragon_getLatencyPos".} =
  var f = 1.0'f32
  if 0 < self.getHealth():
    f = 1.0'f32 - a
  let current = (self.posPointer + 0x3f - step) and 0x3f
  let previous = (self.posPointer - step) and 0x3f
  result = newSeq[float32](3)
  let yaw = self.positions[previous][0]
  var delta = (self.positions[current][0] - yaw) mod 360.0'f32
  if not (delta < 180.0'f32):
    delta = -360.0'f32 + delta
  if delta < -180.0'f32:
    delta = 360.0'f32 + delta
  result[0] = delta * f + yaw
  let y = self.positions[previous][1]
  result[1] = (self.positions[current][1] - y) * f + y
  let z = self.positions[previous][2]
  result[2] = (self.positions[current][2] - z) * f + z

proc knockBack(self: EnderDragon, entities: seq[Unowned[Entity]]) {.impl: "enderdragon_knockBack".} =
  if entities.len != 0:
    let part = self.parts[2]
    let centerX = (part.max.x + part.min.x) * 0.5'f32
    let centerZ = (part.max.z + part.min.z) * 0.5'f32
    for other in entities:
      if other.getEntityTypeId() == 0x100 or other.getEntityTypeId() == 0x13f:
        let dx = other.pos.x - centerX
        let dz = other.pos.z - centerZ
        let k = (1.0'f32 / (dz * dz + dx * dx)) * 4.0'f32
        other.push(Vec3(x: dx * k, y: 0.20000000298023224'f32, z: k * dz))
        if not self.isSitting():
          if Mob(other.get).getLastHurtByMobTimestamp() < other.tickCount -% 2:
            discard other.hurt(newEntityDamageByEntitySource(self, EntityDamageCause(2)), 5, true, false)

proc hurtEntities(self: EnderDragon, entities: seq[Unowned[Entity]]) {.impl: "enderdragon_hurtEntities".} =
  for other in entities:
    if other.getEntityTypeId() == 0x100 or other.getEntityTypeId() == 0x13f:
      discard other.hurt(newEntityDamageByEntitySource(self, EntityDamageCause(2)), 10, true, false)

proc getHeadYOffset(self: EnderDragon, a: float32): float32 {.impl: "enderdragon_getHeadYOffset".} =
  if self.isSitting():
    return -1.0'f32
  let p5 = self.getLatencyPos(5, 1.0'f32)
  let p0 = self.getLatencyPos(0, 1.0'f32)
  p5[1] - p0[1]

proc checkWalls(self: EnderDragon, box: AABB): bool {.impl: "enderdragon_checkWalls".} =
  let x0 = floorToInt(box.min.x)
  let y0 = floorToInt(box.min.y)
  let z0 = floorToInt(box.min.z)
  let x1 = floorToInt(box.max.x)
  let y1 = floorToInt(box.max.y)
  let z1 = floorToInt(box.max.z)
  if x0 > x1:
    return false
  var hit = false
  var destroyed = false
  let skip = y0 > y1 or z0 > z1
  var x = x0
  while true:
    if not skip:
      var y = y0
      while true:
        var z = z0 - 1
        while true:
          inc z
          let pos = BlockPos(x: x, y: y, z: z)
          let blk = self.region.getBlock(pos)
          let material = blk.getMaterial()
          if not material.isType(MaterialType(0)) and not material.isType(MaterialType(0xd)):
            if not self.getLevel().getGameRules().getBool(GameRules.MOB_GRIEFING) or
                blk.isType(Block.mObsidian) or blk.isType(Block.mEndStone) or
                blk.isType(Block.mEndPortalFrame) or blk.isType(Block.mEndPortal) or
                blk.isType(Block.mBedrock) or blk.isType(Block.mCommandBlock) or
                blk.isType(Block.mRepeatingCommandBlock) or blk.isType(Block.mChainCommandBlock) or
                blk.isType(Block.mIronFence) or blk.isType(Block.mEndGateway):
              hit = true
            else:
              let removed = self.region.removeBlock(pos)
              destroyed = destroyed or removed
          if not (z < z1):
            break
        let more = y < y1
        inc y
        if not more:
          break
    let more = x < x1
    inc x
    if not more:
      break
  if destroyed:
    let sx = box.max.x - box.min.x
    let px = self.getLevel().getRandom().nextFloat() * sx + box.min.x
    let sy = box.max.y - box.min.y
    let py = self.getLevel().getRandom().nextFloat() * sy + box.min.y
    let sz = box.max.z - box.min.z
    let pz = self.getLevel().getRandom().nextFloat() * sz + box.min.z
    self.getLevel().broadcastLevelEvent(LevelEvent(0x7d9), Vec3(x: px, y: py, z: pz), 0xe, nil)
  hit

proc getExperienceReward(self: EnderDragon): int32 {.impl: "enderdragon_getExperienceReward".} =
  0

proc getNearestCrystal(self: EnderDragon): EnderCrystal {.impl: "enderdragon_getNearestCrystal".} =
  EnderCrystal(self.level.fetchEntity(self.nearestCrystal, false))

proc getShadowRadius(self: EnderDragon): float32 {.impl: "enderdragon_getShadowRadius".} =
  Entity_getShadowRadius(self) * 0.30000001192092896'f32

proc hurt(self: EnderDragon, part: ptr AABB, source: EntityDamageSource, damage: float32): bool {.impl: "enderdragon_hurt".} =
  var amount = damage
  if self.isSitting() and int32(source.getCause()) == 3:
    if source.getDamagingEntity().hasType(EntityType(0x400050)):
      source.getDamagingEntity().setOnFire(5)
      amount = 0.0'f32
  if self.parts[0] != part and self.parts[1] != part:
    let quarter = 0.25'f32 * amount
    amount = minss(amount, 1.0'f32) + quarter
  if not (amount >= 0.009999999776482582'f32):
    return false
  if int32(source.getCause()) == 4:
    return false
  if self.deathTime > 0:
    return false
  let attacker = source.getEntity()
  if (attacker != nil and attacker.getEntityTypeId() == 0x13f) or int32(source.getCause()) == 10:
    let before = self.getHealth()
    let dealt = ftoi(amount)
    discard Monster_hurtImpl(self, source, dealt, false, false)
    if attacker != nil and self.bossComponent != nil and attacker.getEntityTypeId() == 0x13f:
      self.bossComponent[].addPlayerToParty(Player(attacker).uuid, dealt)
    if self.getHealth() <= 0:
      self.serializationSetHealth(1)
      self.deathTime = 1
      if self.description != nil and self.description.onDeath != nil:
        var params: VariantParameterList
        discard self.description[].executeTrigger(self, self.description.onDeath.trigger, params)
      if self.bossComponent != nil:
        self.bossComponent[].sendDeathTelemetry()
    if self.isSitting():
      let received = (before - self.getHealth()) + self.sittingDamageReceived
      self.sittingDamageReceived = received
      let allowed = EnderDragon.SITTING_ALLOWED_DAMAGE_PERCENTAGE
      if float32(self.getMaxHealth()) * allowed < float32(received):
        self.sittingDamageReceived = 0
        if self.description != nil and self.description.onStartTakeoff != nil:
          var params: VariantParameterList
          discard self.description[].executeTrigger(self, self.description.onStartTakeoff.trigger, params)
  else:
    if int32(source.getCause()) != 0xd:
      return true
    self.remove()
  true

proc reallyHurt(self: EnderDragon, source: EntityDamageSource, damage: float32): bool {.impl: "enderdragon_reallyHurt".} =
  Monster_hurtImpl(self, source, ftoi(damage), false, false)

proc hurtImpl(self: EnderDragon, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "enderdragon_hurtImpl".} =
  self.hurt(self.lastHitBB, source, float32(damage))

proc remove(self: EnderDragon) {.impl: "enderdragon_remove".} =
  Entity_remove(self)
  self.flameCount = 0
  if self.bossComponent != nil:
    self.bossComponent[].setHealthBarVisible(false)
    self.bossComponent[].setPercent(0.0'f32)
  if self.dragonFight != nil:
    if not self.getLevel().isClientSide():
      self.dragonFight[].setDragonKilled(self)

proc resetFlameCount(self: EnderDragon) {.impl: "enderdragon_resetFlameCount".} =
  self.flameCount = 0

proc closestNodeTo(self: EnderDragon, at: BlockPos): int32 =
  var probe = initNode(at)
  var start = 0
  if self.dragonFight == nil or self.dragonFight[].getCrystalsAlive() == 0:
    start = 0xc
  var best = 10000.0'f32
  result = 0
  var i = start
  while i < self.nodes.len:
    let d = self.nodes[i].distanceToSqr(addr probe)
    if not (d >= best):
      result = int32(i)
    best = if best < d: best else: d
    inc i

proc findClosestNode(self: EnderDragon): int32 {.impl: "enderdragon_findClosestNode".} =
  if self.nodes.len == 0:
    let pi = Math.PI
    for i in 0 ..< 24:
      var x, z: float32
      var lift: int32
      if i < 12:
        let a = ((float32(i) * 0.0833333358168602'f32) * pi - pi) + ((float32(i) * 0.0833333358168602'f32) * pi - pi)
        x = cos(a) * 60.0'f32
        z = sin(a) * 60.0'f32
        lift = 5
      elif i < 20:
        let a = ((float32(i - 12) * 0.125'f32) * pi - pi) + ((float32(i - 12) * 0.125'f32) * pi - pi)
        x = cos(a) * 40.0'f32
        z = sin(a) * 40.0'f32
        lift = 0xf
      else:
        let a = ((float32(i - 20) * 0.25'f32) * pi - pi) + ((float32(i - 20) * 0.25'f32) * pi - pi)
        x = cos(a) * 20.0'f32
        z = sin(a) * 20.0'f32
        lift = 5
      let nz = ftoi(z)
      let nx = ftoi(x)
      let floorY = int32(self.getDimension().height) + 10
      var y = int32(self.region.getAboveTopSolidBlock(BlockPos(x: nx, y: 0, z: nz), false, false)) + lift
      if floorY >= y:
        y = floorY
      if y > 0x80:
        y = 0x80
      self.nodes.add initNode(BlockPos(x: nx, y: y, z: nz))
    self.nodeAdjacency[0] = 0x1802
    self.nodeAdjacency[1] = 0x2005
    self.nodeAdjacency[2] = 0x200a
    self.nodeAdjacency[3] = 0x4014
    self.nodeAdjacency[4] = 0x8028
    self.nodeAdjacency[5] = 0x8050
    self.nodeAdjacency[6] = 0x100a0
    self.nodeAdjacency[7] = 0x20140
    self.nodeAdjacency[8] = 0x20280
    self.nodeAdjacency[9] = 0x40500
    self.nodeAdjacency[10] = 0x80a00
    self.nodeAdjacency[11] = 0x80401
    self.nodeAdjacency[12] = 0x182001
    self.nodeAdjacency[13] = 0x305006
    self.nodeAdjacency[14] = 0x20a008
    self.nodeAdjacency[15] = 0x614030
    self.nodeAdjacency[16] = 0x428040
    self.nodeAdjacency[17] = 0xc50180
    self.nodeAdjacency[18] = 0x8a0200
    self.nodeAdjacency[19] = 0x941c00
    self.nodeAdjacency[20] = 0xe83000
    self.nodeAdjacency[21] = 0xd0e000
    self.nodeAdjacency[22] = 0xb38000
    self.nodeAdjacency[23] = 0x7e0000
  self.closestNodeTo(BlockPos(x: floorToInt(self.pos.x), y: floorToInt(self.pos.y), z: floorToInt(self.pos.z)))

proc findClosestNode(self: EnderDragon, pos: Vec3): int32 {.impl: "enderdragon_findClosestNodeV2".} =
  self.closestNodeTo(BlockPos(x: floorToInt(pos.x), y: floorToInt(pos.y), z: floorToInt(pos.z)))

proc getHeadPos(self: EnderDragon): BlockPos {.impl: "enderdragon_getHeadPos".} =
  initBlockPos(self.parts[0][].getCenter())

proc getFlameCount(self: EnderDragon): int32 {.impl: "enderdragon_getFlameCount".} =
  self.flameCount

proc incrementFlameCount(self: EnderDragon) {.impl: "enderdragon_incrementFlameCount".} =
  inc self.flameCount

proc getDragonFight(self: EnderDragon): ptr EndDragonFight {.impl: "enderdragon_getDragonFight".} =
  self.dragonFight

proc shouldDespawn(self: EnderDragon): bool {.impl: "enderdragon_shouldDespawn".} =
  false

proc canBeAffected(self: EnderDragon, effect: MobEffectInstance): bool {.impl: "enderdragon_canBeAffected".} =
  false

proc canExistInPeaceful(self: EnderDragon): bool {.impl: "enderdragon_canExistInPeaceful".} =
  true

proc setSitting(self: EnderDragon, sitting: bool) {.impl: "enderdragon_setSitting".} =
  Entity_setSitting(self, sitting)
  self.velocity = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)

proc getHeadPartYOffset(self: EnderDragon, part: int32, a: seq[float32], b: seq[float32]): float32 {.impl: "enderdragon_getHeadPartYOffset".} =
  if self.isSitting():
    return float32(part)
  if part != 6:
    return b[1] - a[1]
  0.0'f32

proc getHeadLookVector(self: EnderDragon, a: float32): Vec3 {.impl: "enderdragon_getHeadLookVector".} =
  if not self.isSitting():
    return self.getViewVector(a)
  let saved = self.rot.x
  self.rot.x = -45.0'f32
  result = self.getViewVector(a)
  self.rot.x = saved

proc onCrystalDestroyed(self: EnderDragon, crystal: EnderCrystal, pos: BlockPos, source: EntityDamageSource) {.impl: "enderdragon_onCrystalDestroyed".} =
  var attacker: Entity
  if source.getEntity() != nil and source.getEntity().hasType(EntityType(0x13f)):
    attacker = source.getEntity()
  else:
    attacker = self.getDimension().getNearestAttackablePlayer(pos, 64.0'f32, nil)
  if self.level.fetchEntity(self.nearestCrystal, false) != nil and
      self.nearestCrystal.id == crystal.getUniqueID().id:
    if attacker == nil:
      discard self.hurt(self.parts[0], newEntityDamageSource(EntityDamageCause(10)), 10.0'f32)
      return
    discard self.hurt(self.parts[0], newEntityDamageByEntitySource(attacker, EntityDamageCause(10)), 10.0'f32)
  elif attacker == nil:
    return
  if not self.isSitting():
    self.setTarget(attacker)
    if self.description != nil and self.description.onStartTakeoff != nil:
      var params: VariantParameterList
      discard self.description[].executeTrigger(self, self.description.onStartTakeoff.trigger, params)

proc handleEntityEvent(self: EnderDragon, event: EntityEvent, data: int32) {.impl: "enderdragon_handleEntityEvent".} =
  if int32(event) == 3:
    self.deathTime = 1
  elif int32(event) == 0x25:
    self.dying = true
    self.serializationSetHealth(0)
  else:
    Mob_handleEntityEvent(self, event, data)

proc tickDeath(self: EnderDragon) {.impl: "enderdragon_tickDeath".} =
  self.dying = true
  if self.bossComponent != nil:
    self.bossComponent[].setPercent(0.0'f32)
  if cast[uint32](self.deathTime -% 0xb4) < 0x15'u32:
    let dx = (self.getLevel().getRandom().nextFloat() + -0.5'f32) * 8.0'f32
    let dy = (self.getLevel().getRandom().nextFloat() + -0.5'f32) * 4.0'f32 + 2.0'f32
    let dz = (self.getLevel().getRandom().nextFloat() + -0.5'f32) * 8.0'f32
    let level = self.getLevel()
    let at = Vec3(x: dx + self.pos.x, y: dy + self.pos.y, z: dz + self.pos.z)
    discard level.addParticle(ParticleType(0xf), at, Vec3(x: 0, y: 0, z: 0), 0)
  var xp = 500.0'f32
  if self.dragonFight != nil:
    if not self.dragonFight[].hasPreviouslyKilledDragon():
      xp = 12000.0'f32
  if not self.getLevel().isClientSide():
    var t = self.deathTime
    if t > 0x96 and t mod 5 == 0:
      ExperienceOrb.spawnOrbs(self.region, self.pos, floorToInt(0.07999999821186066'f32 * xp),
        ExperienceOrbDropType(2), nil)
      t = self.deathTime
    if t == 2:
      self.playSynchronizedSound(LevelSoundEvent(0xd), self.getAttachPos(EntityLocation(1)), -1, false)
  self.velocity = Vec3(x: 0, y: 0, z: 0)
  self.move(Vec3(x: 0.0'f32, y: 0.10000000149011612'f32, z: 0.0'f32))
  let yaw = self.rot.y + 20.0'f32
  self.rot.y = yaw
  self.yBodyRot = yaw
  if self.deathTime > 199:
    if not self.getLevel().isClientSide():
      ExperienceOrb.spawnOrbs(self.region, self.pos, floorToInt(xp * 0.20000000298023224'f32),
        ExperienceOrbDropType(2), nil)
      self.remove()

proc findPath(self: EnderDragon, fromNode: int32, toNode: int32, extra: ptr Node): Path {.impl: "enderdragon_findPath".} =
  for i in 0 ..< self.nodes.len:
    self.nodes[i].unk14 = 0
    self.nodes[i].unk10 = 0
    self.nodes[i].unk1c = nil
    self.nodes[i].unk18 = 0
    self.nodes[i].closed = false
    self.nodes[i].heapIdx = -1
  let start = addr self.nodes[fromNode]
  let goal = addr self.nodes[toNode]
  start.unk10 = 0
  let first = start[].distanceTo(goal)
  start.unk14 = first
  start.unk18 = first
  self.openSet.clear()
  self.openSet.insert(start)
  var lowest = 0
  if self.dragonFight == nil or self.dragonFight[].getCrystalsAlive() == 0:
    lowest = 0xc
  if self.openSet.isEmpty():
    return nil
  var closest = start
  while true:
    let cur = self.openSet.pop()
    if cur[].equals(goal):
      var last = goal
      if extra != nil:
        extra.unk1c = goal
        last = extra

      return self.reconstructPath(start[], last[])
    if not (cur[].distanceTo(goal) >= closest[].distanceTo(goal)):
      closest = cur
    cur.closed = true
    var index = 0
    for i in 0 ..< self.nodes.len:
      if self.nodes[i].pos.x == cur.pos.x and self.nodes[i].pos.y == cur.pos.y and
          self.nodes[i].pos.z == cur.pos.z:
        index = i
        break
    var j = lowest
    while j < self.nodes.len:
      if (self.nodeAdjacency[index] and (1'i32 shl (j and 0x1f))) > 0 and not self.nodes[j].closed:
        let nb = addr self.nodes[j]
        let g = cur.unk10 + cur[].distanceTo(nb)
        if not nb[].inOpenSet() or not (g >= nb.unk10):
          nb.unk1c = cur
          nb.unk10 = g
          nb.unk14 = nb[].distanceTo(goal)
          let f = nb.unk14 + nb.unk10
          if nb[].inOpenSet():
            self.openSet.changeCost(nb, f)
          else:
            nb.unk18 = f
            self.openSet.insert(nb)
      inc j
    if self.openSet.isEmpty():
      break
  if closest == start:
    return nil
  var last = closest
  if extra != nil:
    extra.unk1c = closest
    last = extra
  self.reconstructPath(start[], last[])

proc reconstructPath(self: EnderDragon, fromNode: var Node, toNode: var Node): Path {.impl: "enderdragon_reconstructPath".} =
  var count = 0
  var node = addr toNode
  while true:
    node = node.unk1c
    inc count
    if node == nil:
      break
  var chain = newSeq[ptr Node](count)
  node = addr toNode
  var i = count - 1
  while node != nil:
    chain[i] = node
    node = node.unk1c
    dec i
  self.path = newPath(chain)
  newPath(chain)

proc isPushable(self: EnderDragon): bool {.impl: "enderdragon_isPushable".} =
  false

proc isFishable(self: EnderDragon): bool {.impl: "enderdragon_isFishable".} =
  false

proc isImmobile(self: EnderDragon): bool {.impl: "enderdragon_isImmobile".} =
  if not self.immobile:
    return self.getStatusFlag(EntityFlags(0x10))
  true

proc push(self: EnderDragon, delta: Vec3) {.impl: "enderdragon_push".} =
  discard

proc getTargetPos(self: EnderDragon): Vec3 {.impl: "enderdragon_getTargetPos".} =
  self.targetPos

proc setTargetPos(self: EnderDragon, pos: Vec3) {.impl: "enderdragon_setTargetPos".} =
  self.targetPos = pos

proc setTurnSpeed(self: EnderDragon, speed: float32) {.impl: "enderdragon_setTurnSpeed".} =
  self.turnSpeed = speed

proc setDragonFight(self: EnderDragon, fight: ptr EndDragonFight) {.impl: "enderdragon_setDragonFight".} =
  self.dragonFight = fight

proc destruct(self: EnderDragon) {.impl: "enderdragon_destruct".} =
  destruct(self.openSet)
  self.path = nil
  Mob_destruct(self)
