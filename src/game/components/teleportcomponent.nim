import api
import gamemath

proc construct(self: var TeleportComponent, mob: Mob) {.impl: "teleportcomponent_construct".} =
  self.mob = mob
  self.randomTeleports = true
  self.minTime = 0
  self.maxTime = 400
  self.cube = Vec3()
  self.countdown = 0
  self.targetDistance = 16.0'f32

  self.lightTeleportChance = cast[float32](0x3d4ccccd'u32)
  self.darkTeleportChance = cast[float32](0x3d4ccccd'u32)

proc initFromDefinition(self: var TeleportComponent) {.impl: "teleportcomponent_initFromDefinition".} =
  let desc = self.mob.description.teleport
  self.randomTeleports = desc.randomTeleports
  self.minTime = ftoi(desc.minRandomTeleportTime * 20.0'f32)
  self.maxTime = ftoi(20.0'f32 * desc.maxRandomTeleportTime)
  self.cube = desc.randomTeleportCube
  self.targetDistance = desc.targetDistance
  self.targetTeleportChance = desc.targetTeleportChance
  self.lightTeleportChance = desc.lightTeleportChance
  self.darkTeleportChance = desc.darkTeleportChance

proc randUnit(random: var Random): float32 =
  float32(float64(random.genrand_int32()) * 2.3283064365386963e-10)

proc tick(self: var TeleportComponent) {.impl: "teleportcomponent_tick".} =
  let mob = self.mob
  var shouldRoll = false
  var chance = 0.0'f32
  if not (0.0'f32 >= self.lightTeleportChance) or not (0.0'f32 >= self.darkTeleportChance):
    let region = mob.getRegion()
    let brightness = mob.getBrightness(1.0'f32)
    var skip = false
    if brightness > 0.5'f32:
      var pos: BlockPos
      construct(pos, mob.pos)
      if region.canSeeSky(pos):
        chance = self.lightTeleportChance
      else:
        skip = true
    else:
      chance = self.darkTeleportChance
    if not skip and not (0.0'f32 >= chance):
      if not (mob.random.randUnit() >= chance):
        shouldRoll = true
  if not shouldRoll:
    let target = mob.getTarget()
    if target != nil:
      if not (target.distanceToSqr(mob) > self.targetDistance * self.targetDistance):
        return
      if mob.random.randUnit() >= self.targetTeleportChance:
        return
      discard self.teleportTowards(target)
      return
    if not self.randomTeleports:
      return
    let old = self.countdown
    self.countdown = old -% 1
    if old > 1:
      return

    let span = cast[uint32](self.maxTime -% self.minTime)
    var roll = 0'u32
    if span != 0:
      roll = mob.random.genrand_int32() mod span
    self.countdown = cast[int32](roll + cast[uint32](self.minTime))
  let fx = (mob.random.randUnit() + -0.5'f32) * self.cube.x
  let fy = (mob.random.randUnit() + -0.5'f32) * self.cube.y
  let fz = (mob.random.randUnit() + -0.5'f32) * self.cube.z
  let here = mob.pos
  discard self.teleport(Vec3(x: fx + here.x, y: fy + here.y, z: fz + here.z))

proc randomTeleport(self: var TeleportComponent): bool {.impl: "teleportcomponent_randomTeleport".} =
  let mob = self.mob
  let fx = (mob.random.randUnit() + -0.5'f32) * self.cube.x
  let fy = (mob.random.randUnit() + -0.5'f32) * self.cube.y
  let fz = (mob.random.randUnit() + -0.5'f32) * self.cube.z
  let here = mob.pos
  self.teleport(Vec3(x: fx + here.x, y: fy + here.y, z: fz + here.z))

proc teleportTowards(self: var TeleportComponent, target: Entity): bool {.impl: "teleportcomponent_teleportTowards".} =
  let mob = self.mob
  let dx = mob.pos.x - target.pos.x
  var dy = mob.height * 0.5'f32 + mob.aabb.min.y - target.pos.y
  dy = dy + target.getHeadHeight()
  var dz = mob.pos.z - target.pos.z
  let length = sqrt(dz * dz + dx * dx + dy * dy)
  var nx, ny, nz: float32
  if length >= cast[float32](0x38d1b717'u32):
    let inv = 1.0'f32 / length
    nx = dx * inv
    ny = dy * inv
    nz = dz * inv
  else:
    nx = Vec3.ZERO.x
    ny = Vec3.ZERO.y
    nz = Vec3.ZERO.z
  let ax = (mob.random.randUnit() + -0.5'f32) * 8.0'f32
  let ay = float32(int32(mob.random.genrand_int32() and 0xf'u32) - 8)
  let az = (mob.random.randUnit() + -0.5'f32) * 8.0'f32
  let k = -16.0'f32
  let px = nx * k + ax + mob.pos.x
  let py = ny * k + ay + mob.pos.y
  let pz = nz * k + mob.pos.z + az
  self.teleport(Vec3(x: px, y: py, z: pz))

proc teleport(self: var TeleportComponent, pos: Vec3): bool {.impl: "teleportcomponent_teleport".} =
  let mob = self.mob
  let oldPos = mob.pos
  var target: BlockPos
  construct(target, pos)
  if mob.getRegion().hasChunksAt(target, 0) and target.y > 0:
    var found = false
    while true:
      let probe = BlockPos(x: target.x, y: target.y - 1, z: target.z)
      let id = mob.getRegion().getBlockID(probe)
      if Block.mSolid[int(id.value)]:
        found = true
      else:
        dec target.y
      if not (target.y > 0 and not found):
        break
    if found:
      mob.teleportTo(Vec3(x: pos.x, y: float32(target.y), z: pos.z), 0, 1)
      let region = mob.getRegion()
      if region.fetchAABBs(mob.aabb, true)[].len == 0:
        if not mob.getRegion().containsAnyLiquid(mob.aabb):
          let level = mob.getLevel()
          let spread = cast[float32](0x3c010204'u32)
          for i in 0'i32 ..< 128'i32:
            let t = float32(i) * spread
            let vx = (mob.random.randUnit() + -0.5'f32) * 0.2'f32
            let vy = (mob.random.randUnit() + -0.5'f32) * 0.2'f32
            let vz = (mob.random.randUnit() + -0.5'f32) * 0.2'f32
            let dxt = (float32(target.x) - oldPos.x) * t
            var px = mob.random.randUnit() + -0.5'f32
            px = px + px
            px = px * mob.width + oldPos.x + dxt
            let dyt = (float32(target.y) - oldPos.y) * t
            let py = mob.random.randUnit() * mob.height + oldPos.y + dyt
            let dzt = (float32(target.z) - oldPos.z) * t
            var pz = mob.random.randUnit() + -0.5'f32
            pz = pz + pz
            pz = pz * mob.width + oldPos.z + dzt
            discard mob.getLevel().addParticle(ParticleType(0x14), Vec3(x: px, y: py, z: pz), Vec3(x: vx, y: vy, z: vz), 0)
          mob.getLevel().broadcastDimensionEvent(mob.getRegion(), LevelEvent(0x3fa), oldPos, 0, nil)
          if not mob.isSilent():
            mob.getLevel().broadcastDimensionEvent(mob.getRegion(), LevelEvent(0x3fa), mob.getPos(), 0, nil)
          return true
  mob.setPos(oldPos)
  false
