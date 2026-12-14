import api
import game/entity/entitydatautil
import aitypes

proc construct(self: EndermanLeaveBlockGoal, enderman: EnderMan) {.impl: "endermanleaveblockgoal_construct".} =
  construct(Goal(self))
  self.enderman = enderman

proc canUse(self: EndermanLeaveBlockGoal): bool {.impl: "endermanleaveblockgoal_canUse".} =
  if (self.enderman.entityData.getShort(0x17) and 0xff) == 0:
    return false
  if not self.enderman.getLevel().getGameRules().getBool(GameRules.MOB_GRIEFING):
    return false
  self.enderman.random.genrand_int32() mod 2000'u32 == 0

proc tick(self: EndermanLeaveBlockGoal) {.impl: "endermanleaveblockgoal_tick".} =
  let region = self.enderman.getRegion()
  let mob = self.enderman
  var r = nextFloat01(mob.random)
  let x = ifloor(mob.pos.x + -1.0'f32 + r + r)
  let py = mob.pos.y
  r = nextFloat01(mob.random)
  let y = ifloor(py + r + r)
  r = nextFloat01(mob.random)
  let z = ifloor(-1.0'f32 + mob.pos.z + r + r)
  let at = region.getBlockID(x, y, z).value
  let below = region.getBlockID(x, y - 1, z).value
  if at != BlockID.AIR.value or below == at or not Block.mSolid[below]:
    return
  let carried = FullBlock(id: BlockID(value: uint8(mob.entityData.getShort(0x17) and 0xff)),
    data: uint8(mob.entityData.getShort(0x18) and 0xff))
  discard region.setBlockAndData(x, y, z, carried, 3)
  mob.entityData.setShort(0x17, int16(FullBlock.AIR.id.value))
  mob.entityData.setShort(0x18, int16(FullBlock.AIR.data))

proc appendDebugInfo(self: EndermanLeaveBlockGoal, info: var string) {.impl: "endermanleaveblockgoal_appendDebugInfo".} =
  info.add "EndermanLeaveBlock"

proc destruct(self: EndermanLeaveBlockGoal) {.impl: "endermanleaveblockgoal_destruct".} =
  Goal_destruct(self)
