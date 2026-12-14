import api
import aitypes

proc createPath(self: WallClimberPathNavigation, entity: Entity): Path {.impl: "wallclimberpathnavigation_createPath".} =
  self.hasDest = true
  self.unk2c = initBlockPos(entity.getPos())
  PathNavigation_createPath(self, entity)

proc createPath(self: WallClimberPathNavigation, pos: Vec3): Path {.impl: "wallclimberpathnavigation_createPathV2".} =
  self.hasDest = true
  self.unk2c = initBlockPos(pos)
  PathNavigation_createPath(self, pos)

proc moveTo(self: WallClimberPathNavigation, entity: Entity, speed: float32): bool {.impl: "wallclimberpathnavigation_moveTo".} =
  let p = self.createPath(entity)
  if p.isNil:
    self.unk2c = BlockPos(x: ifloor(entity.pos.x), y: ifloor(entity.pos.y), z: ifloor(entity.pos.z))
    self.hasDest = true
    self.speed = speed
    return true
  PathNavigation_moveTo(self, p, speed)

proc tick(self: WallClimberPathNavigation) {.impl: "wallclimberpathnavigation_tick".} =
  if self.mob.getMoveControl().isNil:
    return
  var mob = self.mob
  var climbing = false
  if mob.unkd8:
    if not mob.isInsideBorderBlock(1.2'f32):
      climbing = self.hasDest
  mob.setClimbing(climbing)
  if not self.isDone() or not self.hasDest:
    PathNavigation_tick(self)
    return
  var r = self.mob.width
  r = r * r * 0.75'f32
  if not (self.mob.distanceSqrToBlockPosCenter(self.unk2c) >= r):
    self.hasDest = false
    return
  mob = self.mob
  let my = mob.pos.y
  if not (float32(self.unk2c.y) >= my):
    let p = BlockPos(x: self.unk2c.x, y: ifloor(my), z: self.unk2c.z)
    if not (mob.distanceSqrToBlockPosCenter(p) >= r):
      self.hasDest = false
      return
    mob = self.mob
  let v = Vec3(x: float32(self.unk2c.x) + 0.5'f32, y: float32(self.unk2c.y), z: float32(self.unk2c.z) + 0.5'f32)
  mob.getMoveControl().setWantedPosition(v, self.speed)

proc destruct(self: WallClimberPathNavigation) {.impl: "wallclimberpathnavigation_destruct".} =
  PathNavigation_destruct(self)
