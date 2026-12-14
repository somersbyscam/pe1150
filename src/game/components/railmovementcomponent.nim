import api
import gamemath

proc construct(self: var RailMovementComponent, entity: Entity) {.impl: "railmovementcomponent_construct".} =
  self.entity = entity
  self.maxSpeed = 0.4

proc initFromDefinition(self: var RailMovementComponent) {.impl: "railmovementcomponent_initFromDefinition".} =
  self.maxSpeed = self.entity.description.railMovement.maxSpeed

func truncf(f: float32): int32 {.inline.} =
  if f != f or f >= 2147483648.0'f32 or f < -2147483648.0'f32: low(int32) else: ftoi(f)

func floorf(f: float32): int32 {.inline.} =
  let t = truncf(f)
  if float32(t) > f: t -% 1 else: t

func fallSteps(vy: float32): int32 {.inline.} =
  result = 1
  if 0'f32 > vy:
    let down = -vy
    let t = truncf(down)
    result = t +% (if zfNe(float32(t), down): 1'i32 else: 0'i32)

proc canSnapOnRail(self: var RailMovementComponent, pos: var BlockPos): bool {.impl: "railmovementcomponent_canSnapOnRail".} =
  let steps = fallSteps(self.entity.velocity.y)
  if steps < 0:
    return false
  var id = self.entity.getRegion().getBlockID(pos)
  if BaseRailBlock.isRail(int32(id.value)):
    return true
  var i = -1'i32
  while true:
    if Block.mSolid[id.value]:
      return false
    pos.y = pos.y -% 1
    i = i + 1
    if i >= steps:
      return false
    id = self.entity.getRegion().getBlockID(pos)
    if BaseRailBlock.isRail(int32(id.value)):
      return true

proc tick(self: var RailMovementComponent) {.impl: "railmovementcomponent_tick".} =
  let maxSpeed = self.maxSpeed
  var pos = initBlockPos(self.entity.pos)
  let steps = fallSteps(self.entity.velocity.y)
  var onRail = false
  if steps >= 0:
    var id = self.entity.getRegion().getBlockID(pos)
    onRail = BaseRailBlock.isRail(int32(id.value))
    if not onRail:
      var i = -1'i32
      while true:
        if Block.mSolid[id.value]:
          break
        pos.y = pos.y -% 1
        i = i + 1
        if i >= steps:
          break
        id = self.entity.getRegion().getBlockID(pos)
        if BaseRailBlock.isRail(int32(id.value)):
          onRail = true
          break
  if onRail:
    let fb = self.entity.getRegion().getBlockAndData(pos)
    self.moveAlongTrack(pos, maxSpeed, 0.0078125'f32, int32(fb.id.value), int32(fb.data))
  else:
    self.comeOffTrack(maxSpeed)

proc moveAlongTrack(self: var RailMovementComponent, pos: BlockPos, a1: float32, a2: float32, a3: int32, a4: int32) {.impl: "railmovementcomponent_moveAlongTrack".} =
  let maxSpeed = a1
  let slope = a2
  let blockId = a3
  let data = a4
  self.entity.fallDistance = 0
  let e = self.entity
  var oldPos = Vec3(x: 0, y: 0, z: 0)
  let hadOld = RailMovement.getPos(e, oldPos, e.pos)
  e.pos.y = float32(pos.y)
  var notBoosting = true
  var braking = false
  if int32(Block.mGoldenRail.blockId.value) == blockId:
    notBoosting = (data and 8) == 0
    braking = (data and 8) == 0
  var dir = data
  if BaseRailBlock(Block.mBlocks[blockId]).isUsesDataBit():
    dir = data and 7
  if dir >= 2 and dir <= 5:
    e.pos.y = float32(pos.y) + 1'f32
  case dir
  of 2: e.velocity.x = e.velocity.x - slope
  of 3: e.velocity.x = slope + e.velocity.x
  of 4: e.velocity.z = slope + e.velocity.z
  of 5: e.velocity.z = e.velocity.z - slope
  else: discard
  let exits = RailMovement.EXITS[dir]
  let x0 = exits[0][0]
  let z0 = exits[0][2]
  let x1 = exits[1][0]
  let z1 = exits[1][2]
  block:
    var dx = float32(x1 -% x0)
    let dz = float32(z1 -% z0)
    let vx = e.velocity.x
    let vz = e.velocity.z
    let dot = vz * dz + vx * dx
    let dzSigned = if dot < 0'f32: -dz else: dz
    let len = sqrt(dz * dz + dx * dx)
    if not (dot >= 0'f32):
      dx = -dx
    var speed = sqrt(vz * vz + vx * vx)
    speed = if speed < 2'f32: speed else: 2'f32
    let inv = 1'f32 / len
    e.velocity.x = dx * inv * speed
    e.velocity.z = speed * dzSigned * inv
  for rider in self.entity.riders:
    if rider.hasCategory(EntityCategory(2)):
      let yya = Mob(rider.get).getYya()
      if yya > 0'f32:
        let vx = e.velocity.x
        let vz = e.velocity.z
        if not (vz * vz + vx * vx >= 0.01'f32):
          let angle = rider.rot.y * Math.DEGRAD * Math.mSinScale
          let si = truncf(angle) and 0xffff
          let ci = truncf(angle + 16384'f32) and 0xffff
          e.velocity.x = vx - Math.mSin[si] * 0.1'f32
          e.velocity.z = vz + Math.mSin[ci] * 0.1'f32
          braking = false
  if braking:
    let vx = e.velocity.x
    let vz = e.velocity.z
    let speed = sqrt(vz * vz + vx * vx)
    if not (speed >= 0.03'f32):
      e.velocity = Vec3(x: 0, y: 0, z: 0)
    else:
      e.velocity.x = vx * 0.5'f32
      e.velocity.y = 0
      e.velocity.z = vz * 0.5'f32
  block:
    let px = float32(pos.x)
    let cx = px + 0.5'f32
    var bx = float32(x0)
    var ddx = float32(x1) - bx
    bx = bx * 0.5'f32
    let pz = float32(pos.z)
    let cz = pz + 0.5'f32
    var bz = float32(z0)
    var ddz = float32(z1) - bz
    bz = bz * 0.5'f32
    ddx = ddx * 0.5'f32
    ddz = ddz * 0.5'f32
    bx = bx + cx
    bz = bz + cz
    var t: float32
    if zfEq(ddx, 0'f32) or ddx != ddx:
      e.pos.x = cx
      t = e.pos.z - pz
    elif zfEq(ddz, 0'f32) or ddz != ddz:
      e.pos.z = cz
      t = e.pos.x - px
    else:
      let a = (e.pos.x - bx) * ddx
      var b = (e.pos.z - bz) * ddz
      b = b + a
      t = b + b
    let nx = ddx * t + bx
    e.pos.x = nx
    let nz = ddz * t + bz
    e.pos.z = nz
    let owner = self.entity
    owner.setPos(Vec3(x: nx, y: e.pos.y + 9.999999747378752e-06'f32 + owner.heightOffset, z: nz))
  block:
    var vx = e.velocity.x
    var vz = e.velocity.z
    if self.entity.isRide():
      vx = vx * 0.75'f32
      vz = vz * 0.75'f32
    let neg = -maxSpeed
    var mx = if vx > neg: vx else: neg
    mx = if mx < maxSpeed: mx else: maxSpeed
    var mz = if neg > vz: neg else: vz
    mz = if mz < maxSpeed: mz else: maxSpeed
    self.entity.move(Vec3(x: mx, y: 0, z: mz))
  block snap:
    let y0 = exits[0][1]
    if y0 != 0:
      let fx = e.pos.x
      if floorf(fx) -% pos.x == x0:
        let fz = e.pos.z
        if floorf(fz) -% pos.z == z0:
          self.entity.setPos(Vec3(x: fx, y: float32(y0) + e.pos.y, z: fz))
          break snap
    let y1 = exits[1][1]
    if y1 != 0:
      let fx = e.pos.x
      if floorf(fx) -% pos.x == x1:
        let fz = e.pos.z
        if floorf(fz) -% pos.z == z1:
          self.entity.setPos(Vec3(x: fx, y: float32(y1) + e.pos.y, z: fz))
  var newPos = Vec3(x: 0, y: 0, z: 0)
  let hasNew = RailMovement.getPos(self.entity, newPos, e.pos)
  if hadOld and hasNew:
    let vx = e.velocity.x
    let vz = e.velocity.z
    let speed = sqrt(vz * vz + vx * vx)
    if speed > 0'f32:
      var gain = (oldPos.y - newPos.y) * 0.05'f32
      let inv = 1'f32 / speed
      gain = gain + speed
      e.velocity.x = vx * inv * gain
      e.velocity.z = vz * inv * gain
    self.entity.setPos(Vec3(x: e.pos.x, y: newPos.y, z: e.pos.z))
  block:
    let cellX = floorf(e.pos.x)
    let cellZ = floorf(e.pos.z)
    let stepX = cellX -% pos.x
    if stepX != 0 or cellZ != pos.z:
      let vx = e.velocity.x
      let vz = e.velocity.z
      let speed = sqrt(vz * vz + vx * vx)
      e.velocity.x = float32(stepX) * speed
      e.velocity.z = float32(cellZ -% pos.z) * speed
  if notBoosting or braking:
    return
  let vx = e.velocity.x
  let vz = e.velocity.z
  let speed = sqrt(vz * vz + vx * vx)
  if speed > 0.01'f32:
    let inv = 1'f32 / speed
    e.velocity.x = vx * inv * 0.05999999865889549'f32 + vx
    e.velocity.z = inv * vz * 0.05999999865889549'f32 + vz
  elif dir == int32(BaseRailBlock.DIR_FLAT_X):
    let before = self.entity.getRegion().getBlock(BlockPos(x: pos.x -% 1, y: pos.y, z: pos.z))
    let after = self.entity.getRegion().getBlock(BlockPos(x: pos.x +% 1, y: pos.y, z: pos.z))
    if before.isSolidBlockingBlock() and not before.isSignalSource():
      e.velocity.x = 0.019999999552965164'f32
    elif after.isSolidBlockingBlock() and not after.isSignalSource():
      e.velocity.x = -0.019999999552965164'f32
  elif dir == int32(BaseRailBlock.DIR_FLAT_Z):
    let before = self.entity.getRegion().getBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z -% 1))
    let after = self.entity.getRegion().getBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z +% 1))
    if before.isSolidBlockingBlock() and not before.isSignalSource():
      e.velocity.z = 0.019999999552965164'f32
    elif after.isSolidBlockingBlock() and not after.isSignalSource():
      e.velocity.z = -0.019999999552965164'f32

proc comeOffTrack(self: var RailMovementComponent, maxSpeed: float32) {.impl: "railmovementcomponent_comeOffTrack".} =
  let neg = -maxSpeed
  var v = self.entity.velocity.x
  if neg > v:
    self.entity.velocity.x = neg
    v = self.entity.velocity.x
  if v > maxSpeed:
    self.entity.velocity.x = maxSpeed
  v = self.entity.velocity.z
  if neg > v:
    self.entity.velocity.z = neg
    v = self.entity.velocity.z
  if v > maxSpeed:
    self.entity.velocity.z = maxSpeed
  if self.entity.onGround:
    self.entity.velocity.x = self.entity.velocity.x * 0.5'f32
    self.entity.velocity.z = 0.5'f32 * self.entity.velocity.z
  let entity = self.entity
  entity.move(entity.velocity)
