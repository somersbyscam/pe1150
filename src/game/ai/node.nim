import gamemath
import api

proc construct(self: var Node, pos: BlockPos) {.impl: "node_construct".} =
  self.pos = pos
  self.heapIdx = -1
  self.unk1c = nil
  self.closed = false

proc construct(self: var Node, other: Node) {.impl: "node_constructV2".} =
  self.pos = other.pos
  self.heapIdx = -1
  self.unk1c = nil
  self.closed = false

proc distanceTo(self: var Node, other: ptr Node): float32 {.impl: "node_distanceTo".} =
  let a = initVec3(self.pos)
  let b = initVec3(other.pos)
  let d: float32 = (b.z - a.z) * (b.z - a.z) + (b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y)
  sqrt(d)

proc distanceToSqr(self: var Node, other: ptr Node): float32 {.impl: "node_distanceToSqr".} =
  let a = initVec3(self.pos)
  let b = initVec3(other.pos)
  (b.z - a.z) * (b.z - a.z) + (b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y)

proc equals(self: var Node, other: ptr Node): bool {.impl: "node_equals".} =
  self.pos.x == other.pos.x and self.pos.y == other.pos.y and self.pos.z == other.pos.z

proc hashCode(self: var Node): int32 {.impl: "node_hashCode".} =
  self.pos.y *% 0xef88b'i32 +% self.pos.x *% 0x88f9fa'i32 +% self.pos.z

proc inOpenSet(self: var Node): bool {.impl: "node_inOpenSet".} = self.heapIdx >= 0
