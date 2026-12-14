import api

proc construct(self: var TickNextTickData, pos: BlockPos, blockId: BlockID, tick: Tick, priorityOffset: int32) {.impl: "ticknexttickdata_construct".} =
  self.pos = pos
  self.blockId = blockId
  self.tick = tick
  self.priorityOffset = priorityOffset

proc `==`(self: TickNextTickData, other: TickNextTickData): bool {.impl: "ticknexttickdata_operator".} =
  self.pos.x == other.pos.x and self.pos.y == other.pos.y and self.pos.z == other.pos.z and
    self.blockId.value == other.blockId.value

proc `<`(self: TickNextTickData, other: TickNextTickData): bool {.impl: "ticknexttickdata_operatorV2".} =
  if self.tick.t == other.tick.t:
    self.priorityOffset < other.priorityOffset
  else:
    self.tick.t < other.tick.t

proc `>`(self: TickNextTickData, other: TickNextTickData): bool {.impl: "ticknexttickdata_operatorV3".} =
  if self.tick.t == other.tick.t:
    other.priorityOffset < self.priorityOffset
  else:
    other.tick.t < self.tick.t
