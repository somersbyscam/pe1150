import api

proc construct(self: var PortalRecord, pos: BlockPos) {.impl: "portalrecord_construct".} =
  self.pos = pos
  self.span = 0
  self.xa = 0
  self.za = 0

proc construct(self: var PortalRecord, pos: BlockPos, span: int32, xa: int32, za: int32) {.impl: "portalrecord_constructV2".} =
  self.pos = pos
  self.span = cast[int8](uint8(span and 0xff))
  self.xa = cast[int8](uint8(xa and 0xff))
  self.za = cast[int8](uint8(za and 0xff))

proc closestBlockPosTo(self: PortalRecord, entity: Entity): BlockPos {.impl: "portalrecord_closestBlockPosTo".} =
  construct(result, entity.getPos())
  let count = int32(self.span)
  if count > 0:

    let stepX = int32(self.xa)
    let stepZ = int32(self.za)
    var x = self.pos.x
    let y = self.pos.y
    var z = self.pos.z
    let half = 0.5'f32
    let dy = (float32(y) + half) - entity.pos.y
    let dyy = dy * dy
    let zOffset = half - entity.pos.z
    var best = -1.0'f32
    var i = 0'i32
    while true:
      let dx = (float32(x) + half) - entity.pos.x
      let dz = float32(z) + zOffset
      let dist = dz * dz + (dx * dx + dyy)
      if not (best >= 0.0'f32) or not (dist >= best):
        result.x = x
        result.y = y
        result.z = z
        best = dist
      inc i
      x += stepX
      z += stepZ
      if not (i < count):
        break

proc `==`(self: PortalRecord, other: PortalRecord): bool {.impl: "portalrecord_operator".} =
  self.pos == other.pos
