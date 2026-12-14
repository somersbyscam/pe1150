import api

proc construct(self: DaylightDetectorBlockEntity, pos: BlockPos) {.impl: "daylightdetectorblockentity_construct".} =
  construct(BlockEntity(self), betDaylightDetector, pos, "daylightdetector")

proc tick(self: DaylightDetectorBlockEntity, region: BlockSource) {.impl: "daylightdetectorblockentity_tick".} =
  self.blk = region.getBlock(self.position)
  BlockEntity_tick(self, region)
  if not region.getLevel2().isClientSide():
    let time = region.getLevel2().getTime()
    if time == (time div 20) * 20:
      if self.blk == Block.mDaylightDetector or self.blk == Block.mDaylightDetectorInverted:
        DaylightDetectorBlock(self.blk).updateSignalStrength(region, self.position)

proc destruct(self: DaylightDetectorBlockEntity) {.impl: "daylightdetectorblockentity_destruct".} =
  BlockEntity_destruct(self)
