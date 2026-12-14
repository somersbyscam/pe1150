import api
import aitypes

proc canUpdatePath(self: WaterBoundPathNavigation): bool {.impl: "waterboundpathnavigation_canUpdatePath".} =
  if self.unk54.isInLava(): true
  else: self.unk54.isInWater()

proc getTempMobPos(self: WaterBoundPathNavigation): Vec3 {.impl: "waterboundpathnavigation_getTempMobPos".} =
  let mob = self.unk54
  Vec3(x: mob.pos.x, y: mob.height * 0.5'f32 + mob.pos.y, z: mob.pos.z)

proc updatePath(self: WaterBoundPathNavigation) {.impl: "waterboundpathnavigation_updatePath".} =
  let mob = self.unk54
  let y = mob.height * 0.5'f32 + mob.pos.y
  let x = mob.pos.x
  let z = mob.pos.z
  let r = mob.width
  let pos = Vec3(x: x, y: y, z: z)
  var p = self.path.getPos(mob, self.path.getIndex())
  p.x = p.x - x
  p.y = p.y - y
  p.z = p.z - z
  if not (p.z * p.z + p.x * p.x + p.y * p.y >= r * r):
    self.path.next()
  let idx = self.path.getIndex()
  var last = self.path.getSize() -% 1
  if idx +% 6 <= last:
    last = idx +% 6
  while self.path.getIndex() < last:
    let q = self.path.getPos(self.unk54, last)
    if not ((z - q.z) * (z - q.z) + (x - q.x) * (x - q.x) + (y - q.y) * (y - q.y) > 36.0'f32):
      let region = self.unk54.getRegion()
      let dst = Vec3(x: q.x, y: self.unk54.height * 0.5'f32 + q.y, z: q.z)
      let hit = region.clip(pos, dst, false, true, 0, false)
      if hit.kind == hrtNoHit:
        self.path.setIndex(last)
        break
    last = last -% 1
  if self.tickCount -% self.unk10 > 0xf:
    if not ((self.unk14.z - z) * (self.unk14.z - z) + (self.unk14.x - x) * (self.unk14.x - x) +
        (self.unk14.y - y) * (self.unk14.y - y) >= 2.25'f32):
      self.stop()
    self.unk10 = self.tickCount
    self.unk14 = pos

proc canMoveDirectly(self: WaterBoundPathNavigation, a: Vec3, b: Vec3, sx: int32, sy: int32, sz: int32): bool {.impl: "waterboundpathnavigation_canMoveDirectly".} =
  let region = self.unk54.getRegion()
  let dst = Vec3(x: b.x, y: self.unk54.height * 0.5'f32 + b.y, z: b.z)
  region.clip(a, dst, false, true, 0, false).kind == hrtNoHit

proc tick(self: WaterBoundPathNavigation) {.impl: "waterboundpathnavigation_tick".} =
  self.tickCount = self.tickCount +% 1
  if self.isDone():
    return
  if self.unk54.getMoveControl().isNil:
    return
  if self.unk54.isInLava() or self.unk54.isInWater():
    self.updatePath()
  if not self.path.isNil:
    if self.path.getIndex() < self.path.getSize():
      let mob = self.unk54
      let mx = mob.pos.x
      let mz = mob.pos.z
      let half = mob.height * 0.5'f32
      let my = mob.pos.y
      let p = self.path.getPos(mob, self.path.getIndex())
      if p.y < half + my and not self.unk54.onGround and ifloor(mx) == ifloor(p.x) and ifloor(mz) == ifloor(p.z):
        self.path.setIndex(self.path.getIndex() +% 1)
  if not self.isDone():
    var v = self.path.currentPos(self.unk54)
    let bp = initBlockPos(v)
    v.y = v.y + 1.0'f32
    let blk = self.unk54.getRegion().getBlock(bp)
    if not blk.hasProperty(BlockProperty(0x400)) and not blk.isType(Block.mChest):
      var box = initAABB()
      if blk.getCollisionShape(box, self.unk54.getRegion(), bp, self.unk54):
        v.y = box.max.y
    self.unk54.getMoveControl().setWantedPosition(v, self.speed)

proc travel(self: WaterBoundPathNavigation, xa: var float32, za: var float32): bool {.impl: "waterboundpathnavigation_travel".} =
  let mob = self.unk54
  if self.isDone():
    if mob.getTarget().isNil:
      xa = 0.0'f32
      return true
    return false
  if not mob.isInWater():
    return true
  self.unk54.moveRelative(xa, za, 0.1'f32)
  self.unk54.move(self.unk54.velocity)
  self.unk54.velocity.x = self.unk54.velocity.x * 0.9'f32
  self.unk54.velocity.y = self.unk54.velocity.y * 0.9'f32
  self.unk54.velocity.z = 0.9'f32 * self.unk54.velocity.z
  if not self.unk54.isMoving() and self.unk54.getTarget().isNil:
    self.unk54.velocity.y = float32(float64(self.unk54.velocity.y) + -0.005'f64)
  false

proc destruct(self: WaterBoundPathNavigation) {.impl: "waterboundpathnavigation_destruct".} =
  PathNavigation_destruct(self)
