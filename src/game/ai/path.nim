import api

proc destruct(self: Path) {.impl: "path_destruct".} =
  self.nodes = @[]

proc construct(self: Path, nodes: seq[ptr Node]) {.impl: "path_construct".} =
  self.nodes = newSeqOfCap[Node](nodes.len)
  self.index = 0
  for n in nodes:
    self.nodes.add initNode(n[])

proc next(self: Path) {.impl: "path_next".} =
  inc self.index

proc isDone(self: Path): bool {.impl: "path_isDone".} =
  self.nodes.len.int32 <= self.index

proc last(self: Path): ptr Node {.impl: "path_last".} =
  if self.nodes.len == 0: nil
  else: addr self.nodes[^1]

proc get(self: Path, i: int32): ptr Node {.impl: "path_get".} =
  addr self.nodes[i]

proc getSize(self: Path): int32 {.impl: "path_getSize".} =
  self.nodes.len.int32

proc setSize(self: Path, size: int32) {.impl: "path_setSize".} =
  let old = self.nodes.len
  let want = max(size, 0)
  if want > old:

    for i in 0 ..< old:
      self.nodes[i] = initNode(self.nodes[i])
  self.nodes.setLen(want)
  for i in old ..< self.nodes.len:
    self.nodes[i].heapIdx = -1

proc getIndex(self: Path): int32 {.impl: "path_getIndex".} =
  self.index

proc setIndex(self: Path, index: int32) {.impl: "path_setIndex".} =
  self.index = index

proc getPos(self: Path, entity: Entity, i: int32): Vec3 {.impl: "path_getPos".} =
  result = initVec3(self.nodes[i].pos)
  let f = float32(ftoi(entity.width + 1.0'f32)) * 0.5'f32
  result.x = result.x + f
  result.z = f + result.z

proc currentPos(self: Path, entity: Entity): Vec3 {.impl: "path_currentPos".} =
  result = initVec3(self.nodes[self.index].pos)
  let f = float32(ftoi(entity.width + 1.0'f32)) * 0.5'f32
  result.x = result.x + f
  result.z = f + result.z

proc currentPos(self: Path): ptr Node {.impl: "path_currentPosV2".} =
  addr self.nodes[self.index]

proc getEndPos(self: Path): Vec3 {.impl: "path_getEndPos".} =
  initVec3(self.nodes[^1].pos)

proc sameAs(self: Path, other: Path): bool {.impl: "path_sameAs".} =
  if other.isNil or other.nodes.len != self.nodes.len:
    return false
  for i in 0 ..< self.nodes.len:
    let a = self.nodes[i].pos
    let b = other.nodes[i].pos
    if a.x != b.x or a.y != b.y or a.z != b.z:
      return false
  true

proc endsInXZ(self: Path, pos: Vec3): bool {.impl: "path_endsInXZ".} =
  if self.nodes.len == 0:
    return false
  let bp = initBlockPos(pos)
  self.nodes[^1].pos.x == bp.x and self.nodes[^1].pos.z == bp.z
