import api
import gamemath as stdmath
from gfx/models/gfxmodelstypes import glmRotate

proc nextFloat(r: var Random): float32 {.inline, raises: [].} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

template mSinAt(idx: int32): float32 =
  Math.mSin[idx and 0xffff]

proc getWaterHeights(self: Squid, top: var int16, a1: var float32, a2: var float32) {.impl: "squid_getWaterHeights".} =
  var pos = initBlockPos(self.getPos())
  let region = self.getRegion()
  top = region.getAboveTopSolidBlock(pos, false, false)
  while true:
    if int32(self.getRegion().maxHeight) <= pos.y:
      break
    if not region.getBlock(pos).getMaterial().isType(MaterialType(5)):
      break
    pos.y = pos.y + 1
  a2 = -1.5'f32 + float32(pos.y)
  var v = float32(pos.y) + -5.0'f32
  a1 = v
  let t = float32(int32(top))
  if a2 < t:
    a2 = 0.5'f32 + t
    v = a1
  if not (v >= t):
    a1 = t + 0.5'f32

proc getTy(self: Squid): float32 {.impl: "squid_getTy".} =
  self.ty

proc setTx(self: Squid, value: float32) {.impl: "squid_setTx".} =
  self.tx = value

proc setTy(self: Squid, value: float32) {.impl: "squid_setTy".} =
  self.ty = value

proc setTz(self: Squid, value: float32) {.impl: "squid_setTz".} =
  self.tz = value

proc checkForSteeringCollision(self: Squid, dir: Vec3, distance: float32, outDir: var Vec3): bool {.impl: "squid_checkForSteeringCollision".} =
  let pos = self.getPos()
  let x0 = dir.x
  let y0 = dir.y
  let z0 = dir.z
  outDir = Vec3(x: x0, y: y0, z: z0)
  let length = sqrt(z0 * z0 + x0 * x0 + y0 * y0)
  if not (length > 0.0'f32):
    return false
  let inv = 1.0'f32 / length
  let nx = x0 * inv
  let ny = y0 * inv
  let nz = inv * z0
  let region = self.getRegion()
  let ahead = Vec3(x: nx * distance + pos.x, y: ny * distance + pos.y, z: nz * distance + pos.z)
  let hit = region.clip(pos, ahead, false, true, 200, false)
  if (int32(hit.kind) and not 1'i32) == 2:
    outDir = Vec3(x: nx, y: ny, z: nz)
    return false
  var left = Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
  var right = left
  let axis = Vec3.UNIT_Y
  glmRotate(left, 30.0'f32, axis.x, axis.y, axis.z)
  glmRotate(right, -30.0'f32, axis.x, axis.y, axis.z)

  let lx = left.m[8] * nz + left.m[0] * nx
  let ly = left.m[9] * nz + left.m[1] * nx
  let lz = left.m[10] * nz + left.m[2] * nx
  let lw = left.m[11] * nz + left.m[3] * nx
  let rx = right.m[12] * lw + right.m[0] * nx + right.m[8] * nz
  let ry = right.m[13] * lw + right.m[1] * nx + right.m[9] * nz
  let rz = right.m[14] * lw + nx * right.m[2] + right.m[10] * nz
  let endLeft = Vec3(x: lx * distance + pos.x, y: ly * distance + pos.y, z: lz * distance + pos.z)
  let hitLeft = region.clip(pos, endLeft, false, true, 200, false)
  let endRight = Vec3(x: rx * distance + pos.x, y: ry * distance + pos.y, z: distance * rz + pos.z)
  let hitRight = region.clip(pos, endRight, false, true, 200, false)
  let freeLeft = (int32(hitLeft.kind) and not 1'i32) == 2
  let freeRight = (int32(hitRight.kind) and not 1'i32) == 2
  if freeLeft:
    if freeRight and (self.random.genrand_int32() and 0x8000000'u32) == 0:
      outDir = Vec3(x: rx, y: ry, z: rz)
    else:
      outDir = Vec3(x: lx, y: ly, z: lz)
    return false
  if freeRight:
    outDir = Vec3(x: rx, y: ry, z: rz)
    return false
  let distLeft = hitLeft.distanceTo(self)
  let distRight = hitRight.distanceTo(self)
  if distLeft >= distRight:
    outDir = Vec3(x: lx, y: ly, z: lz)
  else:
    outDir = Vec3(x: rx, y: ry, z: rz)
  true

proc chooseRandomDirection(self: Squid, outDir: var Vec3) {.impl: "squid_chooseRandomDirection".} =
  let f = self.random.nextFloat()
  let ang = (f + f) * Math.PI * Math.mSinScale
  outDir.x = mSinAt(ftoi(16384.0'f32 + ang)) * 0.20000000298023224'f32
  outDir.y = self.random.nextFloat() * 0.20000000298023224'f32 + -0.10000000149011612'f32
  outDir.z = 0.20000000298023224'f32 * mSinAt(ftoi(ang))

proc construct(self: Squid, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "squid_construct".} =
  construct(Mob(self), definitions, identifier)
  self.squidSpeed = 0
  self.unkf98 = 0
  self.xBodyRot = 0
  self.unkfa0 = 0
  self.zBodyRot = 0
  self.xBodyRotO = 0
  self.tx = 0
  self.zBodyRotO = 0
  self.tz = 0
  self.ty = 0
  self.unkfc4 = 0
  self.unkfc0 = 0
  self.oldTentacleAngle = 0
  self.tentacleAngle = 0
  self.unkf4 = 0x28
  self.squidSpeed = 0.20000000298023224'f32 / (self.random.nextFloat() + 1.0'f32)
  self.unke78 = 1.2'f32

proc getEntityTypeId(self: Squid): int32 {.impl: "squid_getEntityTypeId".} =
  0x2311

proc hurtImpl(self: Squid, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "squid_hurtImpl".} =
  result = Mob_hurtImpl(self, source, damage, knock, ignite)
  if not source.isEntitySource():
    if self.getJumpControl() != nil:
      self.getJumpControl().jump()
  else:
    self.spawnInkParticles()
    self.getLevel().broadcastEntityEvent(self, EntityEvent(0xf), 0)

proc scaled(v: Vec3, k: float32): Vec3 {.inline.} =
  Vec3(x: v.x * k, y: v.y * k, z: v.z * k)

proc spawnInkParticles(self: Squid) {.impl: "squid_spawnInkParticles".} =
  let baby = self.isBaby()
  let data = if baby: 300'i32 else: 500'i32
  var count = if baby: 8'i32 else: 0xf'i32
  let region = self.getRegion()
  while true:
    let level = region.getLevel2()
    let p = self.getPos()
    let d = self.randomInkDir()
    discard level.addParticle(ParticleType(0x1d), p, scaled(d, 0.10000000149011612'f32), data)
    dec count
    if count == 0:
      break
  for i in 0 ..< 5:
    let level = region.getLevel2()
    let p = self.getPos()
    discard level.addParticle(ParticleType(1), p, self.randomInkDir(), 500)

proc handleEntityEvent(self: Squid, event: EntityEvent, data: int32) {.impl: "squid_handleEntityEvent".} =
  if int32(event) == 0xf:
    self.spawnInkParticles()
  else:
    Mob_handleEntityEvent(self, event, data)

proc aiStep(self: Squid) {.impl: "squid_aiStep".} =
  self.xxa = 0
  self.yya = 0
  Mob_aiStep(self)
  self.xBodyRotO = self.xBodyRot
  self.zBodyRotO = self.zBodyRot
  self.unkfc4 = self.unkfc0
  self.oldTentacleAngle = self.tentacleAngle
  var air = 0.0'f32
  let airSupply = float32(self.getAirSupply())
  air = maxss(0.0'f32, airSupply)
  let total = self.getTotalAirSupply()
  let k = (air / float32(total)) * (if self.isBaby(): 1.75'f32 else: 1.0'f32)
  var m = self.squidSpeed * k + self.unkfc0
  self.unkfc0 = m
  let pi = Math.PI
  if pi + pi < m:
    self.unkfc0 = m - (pi + pi)
    if self.random.genrand_int32() mod 10 == 0:
      self.squidSpeed = 0.20000000298023224'f32 / (self.random.nextFloat() + 1.0'f32)
  let region = self.getRegion()
  let inWater = self.isInWater()
  m = self.unkfc0
  if not inWater:
    self.tentacleAngle = 0.25'f32 * pi * abs(mSinAt(ftoi(m * Math.mSinScale)))
    self.unkfa0 = k
    self.velocity.x = 0
    self.velocity.z = 0
    self.ty = 0
    if not region.getLevel2().isClientSide():
      self.velocity.y = (self.velocity.y + -0.07999999821186066'f32) * 0.9800000190734863'f32
  else:
    if pi <= m:
      self.tentacleAngle = 0
      self.unkf98 = self.unkf98 * 0.8999999761581421'f32
      self.unkfa0 = self.unkfa0 * 0.9900000095367432'f32
    else:
      let q = m / pi
      self.tentacleAngle = 0.25'f32 * pi * mSinAt(ftoi(q * q * pi * Math.mSinScale))
      if not (q > 0.75'f32):
        self.unkfa0 = self.unkfa0 * 0.800000011920929'f32
      else:
        self.unkf98 = 1.0'f32
        self.unkfa0 = 1.0'f32
    if not region.getLevel2().isClientSide():
      self.velocity.x = (self.tx - self.velocity.x) * 0.2199999988079071'f32 + self.velocity.x
      self.velocity.y = (self.ty - self.velocity.y) * 0.2199999988079071'f32 + self.velocity.y
      self.velocity.z = (self.tz - self.velocity.z) * 0.2199999988079071'f32 + self.velocity.z
  let client = self.getLevel().isClientSide()
  let inWater2 = self.isInWater()
  if not client:
    if not inWater2:
      let a = self.tx
      let b = self.tz
      let yaw = float32(stdmath.arctan2(float64(a), float64(b)))
      let inv = 1.0'f32 / pi
      let body = (yaw * -180.0'f32 * inv - self.yBodyRot) * 0.10000000149011612'f32 + self.yBodyRot
      self.yBodyRot = body
      self.rot.y = body
      let pitch = float32(stdmath.arctan2(float64(stdmath.sqrt(b * b + a * a)), float64(self.ty)))
      let xr = (-180.0'f32 * pitch * inv - self.xBodyRot) * 0.10000000149011612'f32 + self.xBodyRot
      self.xBodyRot = xr
      self.rot.x = xr
    else:
      let a = self.velocity.x
      let b = self.velocity.z
      let h = stdmath.sqrt(b * b + a * a)
      let yaw = float32(stdmath.arctan2(float64(a), float64(b)))
      let inv = 1.0'f32 / pi
      let body = (yaw * -180.0'f32 * inv - self.yBodyRot) * 0.10000000149011612'f32 + self.yBodyRot
      self.yBodyRot = body
      self.rot.y = body
      self.zBodyRot = pi * 1.5'f32 * self.unkfa0 + self.zBodyRot
      let pitch = float32(stdmath.arctan2(float64(h), float64(self.velocity.y)))
      let xr = (-180.0'f32 * pitch * inv - self.xBodyRot) * 0.10000000149011612'f32 + self.xBodyRot
      self.xBodyRot = xr
      self.rot.x = xr
      if not (self.random.nextFloat() >= h):
        let level = region.getLevel2()
        let p = self.getPos()
        let d = self.randomInkDir()
        discard level.addParticle(ParticleType(1), p, scaled(d, 0.10000000149011612'f32), 500)
  else:
    if inWater2:
      self.zBodyRot = pi * 1.5'f32 * self.unkfa0 + self.zBodyRot
    self.yBodyRot = self.rot.y
    self.xBodyRot = self.rot.x

proc randomInkDir(self: Squid): Vec3 {.impl: "squid_randomInkDir".} =
  let view = self.getViewVector(0.0'f32)
  let vx = view.x * 0.25'f32
  let vy = view.y * 0.25'f32
  let vz = 0.25'f32 * view.z
  var f = self.random.nextFloat()
  let x = ((f + f) * self.width - vx) - self.width
  let y0 = 0.5'f32 - vy
  let y = self.random.nextFloat() * self.height + y0
  f = self.random.nextFloat()
  let z = ((f + f) * self.width - vz) - self.width
  let len = stdmath.sqrt(z * z + x * x + y * y)
  if len >= 9.999999747378752e-05'f32:
    let inv = 1.0'f32 / len
    return Vec3(x: x * inv, y: y * inv, z: z * inv)
  Vec3.ZERO

proc travel(self: Squid, strafe: float32, forward: float32) {.impl: "squid_travel".} =
  self.move(self.velocity)

proc checkSpawnRules(self: Squid, fromSpawner: bool): bool {.impl: "squid_checkSpawnRules".} =
  self.getRegion().isUnobstructedByEntities(self.aabb, nil)

proc getJumpPower(self: Squid): float32 {.impl: "squid_getJumpPower".} =
  0.2'f32

proc getExperienceReward(self: Squid): int32 {.impl: "squid_getExperienceReward".} =
  if self.unkd04 > 0 and not self.isBaby():
    return int32(self.getLevelConst().getRandom().genrand_int32() and 1) + 1
  0
proc getAmbientSoundPostponeTicks(self: Squid): int32 {.impl: "squid_getAmbientSoundPostponeTicks".} =
  0x78

proc getXBodyRot(self: Squid): float32 {.impl: "squid_getXBodyRot".} =
  self.xBodyRot

proc setXBodyRot(self: Squid, value: var float32) {.impl: "squid_setXBodyRot".} =
  self.xBodyRot = value

proc getXBodyRotO(self: Squid): float32 {.impl: "squid_getXBodyRotO".} =
  self.xBodyRotO

proc setXBodyRotO(self: Squid, value: var float32) {.impl: "squid_setXBodyRotO".} =
  self.xBodyRotO = value

proc getZBodyRot(self: Squid): float32 {.impl: "squid_getZBodyRot".} =
  self.zBodyRot

proc setZBodyRot(self: Squid, value: var float32) {.impl: "squid_setZBodyRot".} =
  self.zBodyRot = value

proc getZBodyRotO(self: Squid): float32 {.impl: "squid_getZBodyRotO".} =
  self.zBodyRotO

proc setZBodyRotO(self: Squid, value: var float32) {.impl: "squid_setZBodyRotO".} =
  self.zBodyRotO = value

proc getTentacleAngle(self: Squid): float32 {.impl: "squid_getTentacleAngle".} =
  self.tentacleAngle

proc getOldTentacleAngle(self: Squid): float32 {.impl: "squid_getOldTentacleAngle".} =
  self.oldTentacleAngle

proc destruct(self: Squid) {.impl: "squid_destruct".} =
  Mob_destruct(self)

proc checkSpawnObstruction(self: Squid): bool {.impl: "squid_checkSpawnObstruction".} =
  true
