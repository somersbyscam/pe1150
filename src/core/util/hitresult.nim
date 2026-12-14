import api

proc construct(self: var HitResult, pos: Vec3) {.impl: "hitresult_construct".} =
  self = HitResult(kind: hrtNoHit, pos: pos)

proc construct(self: var HitResult) {.impl: "hitresult_constructV2".} =
  self = HitResult(kind: hrtNoHit)

proc construct(self: var HitResult, blockPos: BlockPos, face: int8, pos: Vec3) {.impl: "hitresult_constructV3".} =
  self = HitResult(kind: hrtTile, face: face, blockPos: blockPos, pos: pos)

proc construct(self: var HitResult, entity: Entity) {.impl: "hitresult_constructV4".} =
  self = HitResult(kind: hrtEntity, pos: entity.pos, entity: entity)

proc construct(self: var HitResult, other: HitResult) {.impl: "hitresult_constructV5".} =
  self = other

proc construct(self: var HitResult, entity: Entity, pos: Vec3) {.impl: "hitresult_constructV6".} =
  self = HitResult(kind: hrtEntity, pos: pos, entity: entity)

proc distanceTo(self: HitResult, entity: Entity): float32 {.impl: "hitresult_distanceTo".} =
  (self.pos.z - entity.pos.z) * (self.pos.z - entity.pos.z) +
    (self.pos.x - entity.pos.x) * (self.pos.x - entity.pos.x) +
    (self.pos.y - entity.pos.y) * (self.pos.y - entity.pos.y)

proc setOutOfRange(self: var HitResult) {.impl: "hitresult_setOutOfRange".} =
  self.kind = if self.entity != nil: hrtEntityOutOfRange else: hrtNoHit
