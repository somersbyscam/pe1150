import api

proc construct(self: var PatternEntry, blockId: BlockID, predicate: proc (a0: BlockSource, a1: BlockPos, a2: BlockID): bool {.closure, raises: [].}) {.impl: "patternentry_construct".} =
  self.blockId = blockId
  self.predicate = predicate
