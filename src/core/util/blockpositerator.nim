import api

func span(a, b: BlockPos): BlockPosIterator =
  result.min = BlockPos(x: min(a.x, b.x), y: min(a.y, b.y), z: min(a.z, b.z))
  result.max = BlockPos(x: max(a.x, b.x), y: max(a.y, b.y), z: max(a.z, b.z))
  result.current = result.min

proc construct(self: var BlockPosIterator, a: BlockPos, b: BlockPos) {.impl: "blockpositerator_construct".} =
  self = span(a, b)

proc `*`(self: var BlockPosIterator): BlockPos {.impl: "blockpositerator_operator".} =
  self.current

proc `!=`(self: BlockPosIterator, other: BlockPosIterator): bool {.impl: "blockpositerator_operatorV2".} =
  not (self.min.x == other.min.x and self.min.y == other.min.y and self.min.z == other.min.z and
    self.max.x == other.max.x and self.max.y == other.max.y and self.max.z == other.max.z and
    self.current.x == other.current.x and self.current.y == other.current.y and
    self.current.z == other.current.z and self.done == other.done)

proc incr(self: var BlockPosIterator) {.impl: "blockpositerator_incr".} =
  if self.current.z < self.max.z:
    inc self.current.z
  elif self.current.y < self.max.y:
    self.current.z = self.min.z
    inc self.current.y
  elif self.current.x < self.max.x:
    self.current.z = self.min.z
    self.current.y = self.min.y
    inc self.current.x
  else:
    self.done = true

proc begin(self: BlockPosIterator): BlockPosIterator {.impl: "blockpositerator_begin".} =
  span(self.min, self.max)

proc `end`(self: BlockPosIterator): BlockPosIterator {.impl: "blockpositerator_end".} =
  result = span(self.min, self.max)
  result.current = self.max
  result.done = true
