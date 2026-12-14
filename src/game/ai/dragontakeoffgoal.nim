import api
import aitypes

proc construct(self: DragonTakeoffGoal, dragon: EnderDragon) {.impl: "dragontakeoffgoal_construct".} =
  construct(Goal(self))
  self.path = nil
  self.dragon = dragon
  self.setRequiredControlFlags(1)

proc canUse(self: DragonTakeoffGoal): bool {.impl: "dragontakeoffgoal_canUse".} =
  if not self.dragon.isSitting():
    return false
  self.dragon.getTarget().isNil

proc canContinueToUse(self: DragonTakeoffGoal): bool {.impl: "dragontakeoffgoal_canContinueToUse".} =
  let podium = EndPodiumFeature.END_PODIUM_LOCATION
  let top = self.dragon.getRegion().getAboveTopSolidBlock(podium, false, false)
  not (self.dragon.distanceSqrToBlockPosCenter(BlockPos(x: podium.x, y: int32(top), z: podium.z)) > 100.0'f32)

proc start(self: DragonTakeoffGoal) {.impl: "dragontakeoffgoal_start".} =
  self.dragon.setTargetPos(Vec3(x: 0, y: 0, z: 0))
  self.path = nil
  self.dragon.setSitting(false)
  self.unk8 = true

proc stop(self: DragonTakeoffGoal) {.impl: "dragontakeoffgoal_stop".} =
  self.dragon.setTargetPos(Vec3(x: 0, y: 0, z: 0))
  self.path = nil

proc tick(self: DragonTakeoffGoal) {.impl: "dragontakeoffgoal_tick".} =
  if self.unk8:
    self.unk8 = false
    self.findNewTarget()

proc findNewTarget(self: DragonTakeoffGoal) {.impl: "dragontakeoffgoal_findNewTarget".} =
  let node = self.dragon.findClosestNode()
  let look = self.dragon.getHeadLookVector(1.0'f32)
  var endNode = self.dragon.findClosestNode(Vec3(x: look.x * -40.0'f32, y: 105.0'f32, z: -40.0'f32 * look.z))
  if self.dragon.getDragonFight() != nil and self.dragon.getDragonFight()[].getCrystalsAlive() > 0:
    endNode = endNode mod 12
    if endNode < 0:
      endNode = endNode + 12
  else:
    endNode = ((endNode + 4) and 7) + 12
  self.path = self.dragon.findPath(node, endNode, nil)
  if self.path != nil:
    self.path.next()
    self.navigateToNextPathNode()

proc appendDebugInfo(self: DragonTakeoffGoal, info: var string) {.impl: "dragontakeoffgoal_appendDebugInfo".} =
  info.add "DragonTakeoff"

proc navigateToNextPathNode(self: DragonTakeoffGoal) {.impl: "dragontakeoffgoal_navigateToNextPathNode".} =
  let v = initVec3(self.path.currentPos()[].pos)
  self.path.next()
  var y = 0.0'f32
  while true:
    y = nextFloat01(self.dragon.getLevel().getRandom()) * 20.0'f32 + v.y
    if y >= v.y:
      break
  self.dragon.setTargetPos(Vec3(x: v.x, y: y, z: v.z))

proc destruct(self: DragonTakeoffGoal) {.impl: "dragontakeoffgoal_destruct".} =
  self.path = nil
  Goal_destruct(self)
