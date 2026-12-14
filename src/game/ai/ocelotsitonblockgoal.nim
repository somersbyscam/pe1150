import api

proc construct(self: OcelotSitOnBlockGoal, mob: Mob, speed: float32) {.impl: "ocelotsitonblockgoal_construct".} =
  construct(MoveToBlockGoal(self), mob, speed, 8, 0.75)
  self.ocelot = mob

proc destruct(self: OcelotSitOnBlockGoal) {.impl: "ocelotsitonblockgoal_destruct".} =
  Goal_destruct(self)

proc canUse(self: OcelotSitOnBlockGoal): bool {.impl: "ocelotsitonblockgoal_canUse".} =
  if not self.ocelot.isTame():
    return false
  if self.ocelot.isSitting():
    return false
  MoveToBlockGoal_canUse(self)

proc start(self: OcelotSitOnBlockGoal) {.impl: "ocelotsitonblockgoal_start".} =
  MoveToBlockGoal_start(self)

proc stop(self: OcelotSitOnBlockGoal) {.impl: "ocelotsitonblockgoal_stop".} =
  Goal_stop(self)

proc tick(self: OcelotSitOnBlockGoal) {.impl: "ocelotsitonblockgoal_tick".} =
  MoveToBlockGoal_tick(self)
  if self.isReachedTarget():
    self.ocelot.setSitting(true)
    self.ocelot.setPos(Vec3(x: float32(self.blockPos.x) + 0.5'f32, y: float32(self.blockPos.y + 1),
      z: float32(self.blockPos.z) + 0.5'f32))

proc isValidTarget(self: OcelotSitOnBlockGoal, region: BlockSource, pos: BlockPos): bool {.impl: "ocelotsitonblockgoal_isValidTarget".} =
  let r = self.ocelot.getRegion()
  if r.getBlockID(pos.x, pos.y + 1, pos.z).value != BlockID.AIR.value:
    return false
  let blk = self.ocelot.getRegion().getBlock(pos)
  if blk.isType(Block.mChest):
    let be = self.ocelot.getRegion().getBlockEntity(pos)
    if be.isNil:
      return false
    return ChestBlockEntity(be).getOpenCount() < 1
  if blk.isType(Block.mLitFurnace):
    return true
  if blk.isType(Block.mBed):
    return not BedBlock.isHeadPiece(int32(self.ocelot.getRegion().getData(pos)))
  false

proc appendDebugInfo(self: OcelotSitOnBlockGoal, info: var string) {.impl: "ocelotsitonblockgoal_appendDebugInfo".} =
  info.add "SitOnBlock"
