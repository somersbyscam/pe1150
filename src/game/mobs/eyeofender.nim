import gamemath
import api
import game/mobs/gamemobsutil

proc construct(self: EyeOfEnder, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "eyeofender_construct".} =
  construct(Entity(self), definitions, identifier)
  self.unkce4 = [0'f32, 0, 0]
  self.unkcf8 = [0'f32, 0, 0]
  self.unkf4 = 0x47
  self.enableAutoSendPosRot(true)

proc reloadHardcoded(self: EyeOfEnder, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "eyeofender_reloadHardcoded".} =
  self.setSize(0.25'f32, 0.25'f32)

proc signalTo(self: EyeOfEnder, player: Player, target: var BlockPos) {.impl: "eyeofender_signalTo".} =
  var start = player.getPos()
  let head = player.getHeadHeight()
  start.y = start.y + head
  self.setPos(start)
  let dx = float32(target.x) - self.pos.x
  let dz = float32(target.z) - self.pos.z
  var dist = sqrt(dz * dz + dx * dx)
  if not (dist > 12.0'f32):
    let aim = initVec3(target)
    self.unkcf8 = [aim.x, aim.y, aim.z]
  else:
    dist = 1.0'f32 / dist
    self.unkcf8[0] = dx * dist * 12.0'f32 + self.pos.x
    self.unkcf8[2] = self.pos.z + dz * dist * 12.0'f32
    self.unkcf8[1] = self.pos.y + 8.0'f32
  self.unkcf4 = 0
  self.unkcf0 = player.getLevelConst().getRandom().genrand_int32() mod 5 != 0

proc lerpMotion(self: EyeOfEnder, motion: Vec3) {.impl: "eyeofender_lerpMotion".} =
  self.velocity = motion

  if not (self.rotPrev.x < 0.0'f32 or self.rotPrev.x > 0.0'f32) and
      not (self.rotPrev.y < 0.0'f32 or self.rotPrev.y > 0.0'f32):
    let x = motion.x
    let z = motion.z
    let yaw = arctan2(x, z) * Math.RADDEG
    self.rot.y = yaw
    self.rotPrev.y = yaw
    let pitch = Math.RADDEG * arctan2(motion.y, sqrt(z * z + x * x))
    self.rot.x = pitch
    self.rotPrev.x = pitch
    self.moveTo(self.pos, self.rot)
    self.rotPrev = self.rot

proc normalTick(self: EyeOfEnder) {.impl: "eyeofender_normalTick".} =
  let level = self.getLevel()
  self.posOld = self.pos
  self.setPos(Vec3(x: self.pos.x + self.velocity.x, y: self.pos.y + self.velocity.y, z: self.pos.z + self.velocity.z))
  let vx = self.velocity.x
  let vz = self.velocity.z
  let raddeg = Math.RADDEG
  let yaw = float32(arctan2(float64(vx), float64(vz))) * raddeg
  self.rot.y = yaw

  let pitch = raddeg * float32(arctan2(float64(self.velocity.y), float64(vz)))
  self.rot.x = pitch
  var prevPitch = self.rotPrev.x
  if not (pitch - prevPitch >= -180.0'f32):
    while true:
      prevPitch = prevPitch + -360.0'f32
      if pitch - prevPitch >= -180.0'f32:
        break
    self.rotPrev.x = prevPitch
  if pitch - prevPitch >= 180.0'f32:
    while true:
      prevPitch = prevPitch + 360.0'f32
      if not (pitch - prevPitch >= 180.0'f32):
        break
    self.rotPrev.x = prevPitch
  var prevYaw = self.rotPrev.y
  if not (yaw - prevYaw >= -180.0'f32):
    while true:
      prevYaw = prevYaw + -360.0'f32
      if yaw - prevYaw >= -180.0'f32:
        break
    self.rotPrev.y = prevYaw
  if yaw - prevYaw >= 180.0'f32:
    while true:
      prevYaw = prevYaw + 360.0'f32
      if not (yaw - prevYaw >= 180.0'f32):
        break
    self.rotPrev.y = prevYaw
  self.rot.x = (pitch - prevPitch) * 0.20000000298023224'f32 + prevPitch
  self.rot.y = (yaw - prevYaw) * 0.20000000298023224'f32 + prevYaw
  if not level.isClientSide():
    let oldSpeed = sqrt(vz * vz + vx * vx)
    let dx = self.unkcf8[0] - self.pos.x
    self.velocity.x = dx
    let dz = self.unkcf8[2] - self.pos.z
    self.velocity.z = dz
    let dist = sqrt(dz * dz + dx * dx)
    let angle = float32(arctan2(float64(dz), float64(dx)))
    var speed = (dist - oldSpeed) * 0.0024999999441206455'f32 + oldSpeed
    var vy: float32
    if dist >= 1.0'f32:
      vy = self.velocity.y
    else:
      speed = speed * 0.800000011920929'f32
      vy = 0.800000011920929'f32 * self.velocity.y
      self.velocity.y = vy
    let turns = angle * Math.mSinScale
    let sinIndex = ftoi(turns)
    let cosIndex = ftoi(turns + 16384.0'f32)
    self.velocity.x = Math.mSin[cosIndex and 0xffff] * speed
    self.velocity.z = speed * Math.mSin[sinIndex and 0xffff]
    let dir = if self.pos.y >= self.unkcf8[1]: -1.0'f32 else: 1.0'f32
    self.velocity.y = (dir - vy) * 0.014999999664723873'f32 + vy
  if self.isInWater():
    for i in 0 ..< 4:
      let at = Vec3(x: self.pos.x - self.velocity.x * 0.25'f32, y: self.pos.y - self.velocity.y * 0.25'f32,
        z: self.pos.z - self.velocity.z * 0.25'f32)
      discard level.addParticle(ParticleType(1), at, self.velocity, 0)
  else:
    let px = (level.getRandom().nextFloat() * 0.6000000238418579'f32 + self.velocity.x * -0.25'f32) +
      (self.pos.x + -0.30000001192092896'f32)
    let py = (self.pos.y + -0.5'f32) + self.velocity.y * -0.25'f32
    let backZ = -0.25'f32 * self.velocity.z
    let baseZ = -0.30000001192092896'f32 + self.pos.z
    let pz = (level.getRandom().nextFloat() * 0.6000000238418579'f32 + backZ) + baseZ
    discard level.addParticle(ParticleType(0x14), Vec3(x: px, y: py, z: pz), self.velocity, 0)
  if not level.isClientSide():
    self.setPos(self.getPos())
    let life = self.unkcf4
    self.unkcf4 = life +% 1
    if life >= 0x50:
      self.remove()
      if self.unkcf0:
        discard level.getSpawner()[].spawnItem(self.getRegion(), initItemInstance(Item.mEnderEye, 1), self,
          self.getPos(), 0)
      else:
        level.broadcastLevelEvent(LevelEvent(0x7d3), self.getPos(), 10, nil)
        level.broadcastLevelEvent(LevelEvent(0x411), self.getPos(), 0, nil)
  Entity_normalTick(self)

proc getShadowRadius(self: EyeOfEnder): float32 {.impl: "eyeofender_getShadowRadius".} =
  0

proc getEntityTypeId(self: EyeOfEnder): int32 {.impl: "eyeofender_getEntityTypeId".} =
  0x46

proc destruct(self: EyeOfEnder) {.impl: "eyeofender_destruct".} =
  Entity_destruct(self)
