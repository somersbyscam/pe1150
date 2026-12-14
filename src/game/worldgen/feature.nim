import api

proc destruct(self: Feature) {.impl: "feature_destruct".} =
  discard

proc construct(self: Feature, placer: Entity) {.impl: "feature_construct".} =
  self.placer = placer

proc setManuallyPlaced(self: Feature, placer: Entity) {.impl: "feature_setManuallyPlaced".} =
  self.placer = placer

proc getManuallyPlaced(self: Feature): bool {.impl: "feature_getManuallyPlaced".} =
  self.placer != nil

proc placeBlock(self: Feature, region: BlockSource, pos: BlockPos, blk: FullBlock): bool {.impl: "feature_placeBlock".} =
  region.setBlockAndData(pos, blk, 3, self.placer)

proc setBlockAndData(self: Feature, region: BlockSource, pos: BlockPos, blk: FullBlock): bool {.impl: "feature_setBlockAndData".} =
  region.setBlockAndData(pos, blk, 3, self.placer)
