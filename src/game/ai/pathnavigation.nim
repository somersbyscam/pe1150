import api
import aitypes
import gamemath

proc construct(self: PathNavigation, mob: Mob) {.impl: "pathnavigation_construct".} =
  self.mob = mob
  self.path = nil
  self.tickCount = 0
  self.unk10 = 0
  self.unk14 = default(Vec3)
  self.speed = 0
  self.hasDest = false
  self.avoidSun = false
  self.passDoors = true
  self.openDoors = false
  self.avoidWater = false
  self.canFloat = false
  self.avoidPortals = false

proc destruct(self: PathNavigation) {.impl: "pathnavigation_destruct".} =
  self.path = nil

proc setAvoidWater(self: PathNavigation, v: bool) {.impl: "pathnavigation_setAvoidWater".} =
  self.avoidWater = v

proc getAvoidWater(self: PathNavigation): bool {.impl: "pathnavigation_getAvoidWater".} =
  self.avoidWater

proc setCanOpenDoors(self: PathNavigation, v: bool) {.impl: "pathnavigation_setCanOpenDoors".} =
  self.openDoors = v

proc canPassDoors(self: PathNavigation): bool {.impl: "pathnavigation_canPassDoors".} =
  self.passDoors

proc setCanPassDoors(self: PathNavigation, v: bool) {.impl: "pathnavigation_setCanPassDoors".} =
  self.passDoors = v

proc canOpenDoors(self: PathNavigation): bool {.impl: "pathnavigation_canOpenDoors".} =
  self.openDoors

proc setAvoidSun(self: PathNavigation, v: bool) {.impl: "pathnavigation_setAvoidSun".} =
  self.avoidSun = v

proc setSpeed(self: PathNavigation, speed: float32) {.impl: "pathnavigation_setSpeed".} =
  self.speed = speed

proc setCanFloat(self: PathNavigation, v: bool) {.impl: "pathnavigation_setCanFloat".} =
  self.canFloat = v

proc setAvoidPortals(self: PathNavigation, v: bool) {.impl: "pathnavigation_setAvoidPortals".} =
  self.avoidPortals = v

proc getAvoidPortals(self: PathNavigation): bool {.impl: "pathnavigation_getAvoidPortals".} =
  self.avoidPortals

proc getMaxDistance(self: PathNavigation): float32 {.impl: "pathnavigation_getMaxDistance".} =
  self.mob.getAttribute(SharedAttributes.FOLLOW_RANGE).getCurrentValue()

proc createPath(self: PathNavigation, pos: Vec3): Path {.impl: "pathnavigation_createPath".} =
  if not self.canUpdatePath():
    return nil
  let level = self.mob.getLevel()
  level.findPath(self.mob, ifloor(pos.x), ftoi(pos.y), ifloor(pos.z), self.getMaxDistance(),
    self.passDoors, self.openDoors, self.avoidWater, self.canFloat, self.avoidPortals)

proc canUpdatePath(self: PathNavigation): bool {.impl: "pathnavigation_canUpdatePath".} =
  let mob = self.mob
  if mob.onGround:
    return true
  if self.canFloat:
    if mob.isInWater():
      return true
    if mob.isInLava():
      return true
  mob.getEntityTypeId() == 0x10b34

proc moveTo(self: PathNavigation, pos: Vec3, speed: float32): bool {.impl: "pathnavigation_moveTo".} =
  self.moveTo(self.createPath(pos), speed)

proc createPath(self: PathNavigation, entity: Entity): Path {.impl: "pathnavigation_createPathV2".} =
  if not self.canUpdatePath():
    return nil
  let level = self.mob.getLevel()
  level.findPath(self.mob, entity, self.getMaxDistance(),
    self.passDoors, self.openDoors, self.avoidWater, self.canFloat, self.avoidPortals)

proc moveTo(self: PathNavigation, entity: Entity, speed: float32): bool {.impl: "pathnavigation_moveToV2".} =
  self.moveTo(self.createPath(entity), speed)

proc moveTo(self: PathNavigation, path: Path, speed: float32): bool {.impl: "pathnavigation_moveToV3".} =
  if path.isNil:
    return false
  if not path.sameAs(self.path):
    self.path = path
  if self.avoidSun:
    self.trimPathFromSun()
  if self.path.getSize() == 0:
    return false
  self.speed = speed
  self.unk10 = self.tickCount
  let x = self.mob.pos.x
  let y = self.getSurfaceY()
  let z = self.mob.pos.z
  self.unk14 = Vec3(x: x, y: float32(y), z: z)
  true

proc trimPathFromSun(self: PathNavigation) {.impl: "pathnavigation_trimPathFromSun".} =
  let mob = self.mob
  if mob.getRegion().canSeeSky(ifloor(mob.pos.x), ftoi(mob.aabb.min.y + 0.05'f32), ifloor(mob.pos.z)):
    return
  var i = 0'i32
  while i < self.path.getSize():
    let n = self.path.get(i)
    if self.mob.getRegion().canSeeSky(n.pos):
      if i == 0:
        self.path.setSize(0)
        return
      self.path.setSize(i - 1)
      return
    inc i

proc getTempMobPos(self: PathNavigation): Vec3 {.impl: "pathnavigation_getTempMobPos".} =
  let x = self.mob.pos.x
  let y = self.getSurfaceY()
  Vec3(x: x, y: float32(y), z: self.mob.pos.z)

proc getPath(self: PathNavigation): Path {.impl: "pathnavigation_getPath".} =
  self.path

proc tick(self: PathNavigation) {.impl: "pathnavigation_tick".} =
  inc self.tickCount
  if self.isDone():
    return
  if self.mob.getMoveControl().isNil:
    return
  if self.canUpdatePath():
    self.updatePath()
  if not self.isDone():
    var v = self.path.currentPos(self.mob)
    var bp = initBlockPos(v)
    var id = self.mob.getRegion().getBlockID(bp)
    if id.value == 0:
      if not self.mob.canFly():
        v.y = v.y + -0.5'f32
        bp.y = bp.y - 1
        id = self.mob.getRegion().getBlockID(bp)
    let blk = Block.mBlocks[id.value]
    if not blk.hasProperty(BlockProperty(0x400)) and not blk.isType(Block.mChest):
      var box = initAABB()
      if blk.getCollisionShape(box, self.mob.getRegion(), bp, self.mob):
        v.y = box.max.y
    self.mob.getMoveControl().setWantedPosition(v, self.speed)

proc updatePath(self: PathNavigation) {.impl: "pathnavigation_updatePath".} =
  let x = self.mob.pos.x
  let y = float32(self.getSurfaceY())
  let z = self.mob.pos.z
  let pos = Vec3(x: x, y: y, z: z)
  let size = self.path.getSize()
  var last = size
  if not self.path.isNil and not self.mob.canFly():
    var i = self.path.getIndex()
    while i < self.path.getSize():
      last = i
      if self.path.get(i).pos.y != ftoi(y):
        break
      inc i
      last = size
  var r = self.mob.width
  var idx = self.path.getIndex()
  if idx < last:
    r = maxss(r, 0.6'f32)
    while true:
      let p = self.path.getPos(self.mob, idx)
      if not ((p.z - z) * (p.z - z) + (p.x - x) * (p.x - x) + (p.y - y) * (p.y - y) >= r * r):
        self.path.setIndex(idx + 1)
      inc idx
      if idx == last: break
  let w = ceil(self.mob.width)
  let h = self.mob.height
  idx = self.path.getIndex()
  while true:
    if idx == last:
      break
    dec last
    let p = self.path.getPos(self.mob, last)
    if self.canMoveDirectly(pos, p, ftoi(w), ftoi(h) + 1, ftoi(w)):
      self.path.setIndex(last)
      break
  if self.tickCount - self.unk10 > 100:
    if not ((self.unk14.z - z) * (self.unk14.z - z) + (self.unk14.x - x) * (self.unk14.x - x) +
        (self.unk14.y - y) * (self.unk14.y - y) >= 2.25'f32):
      self.stop()
    self.unk10 = self.tickCount
    self.unk14 = pos

proc canMoveDirectly(self: PathNavigation, a: Vec3, b: Vec3, sx: int32, sy: int32, sz: int32): bool {.impl: "pathnavigation_canMoveDirectly".} =
  var dx = b.x - a.x
  var dz = b.z - a.z
  let d = dz * dz + dx * dx
  if not (d >= 1.0e-6'f32):
    return false
  var x = ifloor(a.x)
  var z = ifloor(a.z)
  let inv = float32(1.0'f64 / sqrt(float64(d)))
  dx = dx * inv
  dz = dz * inv
  if not self.canWalkOn(x, ftoi(a.y), z, sx + 2, sy, sz + 2, a, dx, dz):
    return false
  var tx = float32(x) - a.x
  var tz = float32(z) - a.z
  if 0.0'f32 <= dx:
    tx = tx + 1.0'f32
  let stepXi: int32 = if not (0.0'f32 <= dx): -1 else: 1
  if 0.0'f32 <= dz:
    tz = tz + 1.0'f32
  let stepZi: int32 = if not (0.0'f32 <= dz): -1 else: 1
  let ex = ifloor(b.x)
  let ez = ifloor(b.z)
  let stepX = 1.0'f32 / abs(dx)
  let stepZ = 1.0'f32 / abs(dz)
  tx = tx / dx
  tz = tz / dz
  var remX = ex - x
  var remZ = ez - z
  while true:
    if remX * stepXi < 1 and remZ * stepZi < 1:
      return true
    if tz <= tx:
      tz = tz + stepZ
      z = z + stepZi
      remZ = ez - z
    else:
      tx = tx + stepX
      x = x + stepXi
      remX = ex - x
    if not self.canWalkOn(x, ftoi(a.y), z, sx, sy, sz, a, dx, dz):
      return false

proc isDone(self: PathNavigation): bool {.impl: "pathnavigation_isDone".} =
  if self.path != nil: self.path.isDone()
  else: true

proc stop(self: PathNavigation) {.impl: "pathnavigation_stop".} =
  self.path = nil

proc initializeFromDefinition(self: PathNavigation, desc: NavigationDescription) {.impl: "pathnavigation_initializeFromDefinition".} =
  self.avoidSun = desc.avoidSun
  self.passDoors = desc.canPassDoors
  self.openDoors = desc.canOpenDoors
  self.avoidWater = desc.avoidWater
  self.canFloat = desc.canFloat
  self.avoidPortals = desc.avoidPortals

proc travel(self: PathNavigation, xa: var float32, za: var float32): bool {.impl: "pathnavigation_travel".} =
  true

proc hasDestination(self: PathNavigation): bool {.impl: "pathnavigation_hasDestination".} =
  self.hasDest

proc getSurfaceY(self: PathNavigation): int32 {.impl: "pathnavigation_getSurfaceY".} =
  if not self.mob.isInWater() or not self.canFloat:
    return ftoi(self.mob.aabb.min.y + 0.1'f32)
  let mob = self.mob
  let y = ftoi(mob.aabb.min.y)
  let x = ifloor(mob.pos.x)
  let z = ifloor(mob.pos.z)
  let region = mob.getRegion()
  var mat = region.getMaterial(x, y, z)
  var i = 0'i32
  while true:
    if not mat.isType(MaterialType(5)):
      return y + i
    mat = region.getMaterial(x, y + 1 + i, z)
    let more = i < 0x10
    inc i
    if not more: break
  ftoi(self.mob.aabb.min.y)

proc isInLiquid(self: PathNavigation): bool {.impl: "pathnavigation_isInLiquid".} =
  if self.mob.isInWater(): true
  else: self.mob.isInLava()

proc canWalkOn(self: PathNavigation, x: int32, y: int32, z: int32, sx: int32, sy: int32, sz: int32, start: Vec3, dx: float32, dz: float32): bool {.impl: "pathnavigation_canWalkOn".} =
  let x0 = x - sx div 2
  let z0 = z - sz div 2
  if not self.canWalkAbove(x0, y, z0, sx, sy, sz, start, dx, dz):
    return false
  if self.mob.canFly():
    return true
  let region = self.mob.getRegion()
  if sx > 0 and sz > 0:
    var xx = x0
    while true:
      var zz = z0
      while true:
        if 0.0'f32 <= ((float32(zz) + 0.5'f32) - start.z) * dz + ((float32(xx) + 0.5'f32) - start.x) * dx:
          let blk = region.getBlock(xx, y - 1, zz)
          if blk.blockId.value == 0:
            return false
          if not self.mob.isFireImmune():
            if blk.isType(Block.mMagmaBlock):
              return false
          let mat = blk.getMaterial()
          let inWater = self.mob.isInWater()
          if (not inWater and mat.isType(MaterialType(5))) or mat.isType(MaterialType(6)):
            return false
        inc zz
        if not (zz < sz + z0): break
      inc xx
      if not (xx < x0 + sx): break
  true

proc canWalkAbove(self: PathNavigation, x: int32, y: int32, z: int32, sx: int32, sy: int32, sz: int32, start: Vec3, dx: float32, dz: float32): bool {.impl: "pathnavigation_canWalkAbove".} =
  let origin = BlockPos(x: x, y: y, z: z)
  let region = self.mob.getRegion()
  if sx > 0:
    var xx = x
    while true:
      if sy > 0 and sz > 0:
        var yy = y
        var zz = z
        while true:
          if 0.0'f32 <= ((float32(zz) + 0.5'f32) - start.z) * dz + ((float32(xx) + 0.5'f32) - start.x) * dx:
            let p = BlockPos(x: xx, y: yy, z: zz)
            let id = region.getBlockID(p)
            if id.value > 0 and not Block.mBlocks[id.value].checkIsPathable(self.mob, origin, p):
              return false
          inc zz
          if zz < sz + z:
            continue
          inc yy
          zz = z
          if not (yy < sy + y): break
      inc xx
      if not (xx < sx + x): break
  true

proc isStableDestination(self: PathNavigation, pos: BlockPos): bool {.impl: "pathnavigation_isStableDestination".} =
  not self.mob.getRegion().getBlock(pos).getMaterial().isSolid()
