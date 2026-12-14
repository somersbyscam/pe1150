import api
import game/entity/entitydatautil
import aitypes

proc construct(self: EndermanTakeBlockGoal, enderman: EnderMan) {.impl: "endermantakeblockgoal_construct".} =
  construct(Goal(self))
  self.enderman = enderman

proc canUse(self: EndermanTakeBlockGoal): bool {.impl: "endermantakeblockgoal_canUse".} =
  if (self.enderman.entityData.getShort(0x17) and 0xff) != 0:
    return false
  if not self.enderman.getLevel().getGameRules().getBool(GameRules.MOB_GRIEFING):
    return false
  self.enderman.random.genrand_int32() mod 20'u32 == 0

proc tick(self: EndermanTakeBlockGoal) {.impl: "endermantakeblockgoal_tick".} =
  let region = self.enderman.getRegion()
  let mob = self.enderman
  let px = mob.pos.x + -2.0'f32
  var r = nextFloat01(mob.random)
  let x = ifloor(r * 4.0'f32 + px)
  let py = mob.pos.y
  r = nextFloat01(mob.random)
  let y = ifloor(r * 3.0'f32 + py)
  let pz = -2.0'f32 + mob.pos.z
  r = nextFloat01(mob.random)
  let z = ifloor(r * 4.0'f32 + pz)
  let id = region.getBlockID(x, y, z)
  if not EnderMan.mMayTake[id.value]:
    return
  let data = region.getData(x, y, z)
  mob.entityData.setShort(0x17, int16(id.value))
  mob.entityData.setShort(0x18, int16(data))
  discard region.setBlock(x, y, z, BlockID.AIR, 3)

proc appendDebugInfo(self: EndermanTakeBlockGoal, info: var string) {.impl: "endermantakeblockgoal_appendDebugInfo".} =
  info.add "EndermanTakeBlock"

proc destruct(self: EndermanTakeBlockGoal) {.impl: "endermantakeblockgoal_destruct".} =
  Goal_destruct(self)
