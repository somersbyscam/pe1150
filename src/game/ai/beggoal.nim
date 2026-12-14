import api
import gameaiitems
import game/entity/entitytypes
import aitypes

proc construct(self: BegGoal, mob: Mob, items: seq[int16], lookDistance: float32, minLookTime: int32, maxLookTime: int32) {.impl: "beggoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.lookDistance = lookDistance
  self.lookTime = 0
  self.minLookTime = minLookTime
  self.maxLookTime = maxLookTime
  self.player = initTempEPtr[Entity]()
  self.items = items

proc canUse(self: BegGoal): bool {.impl: "beggoal_canUse".} =
  let player = self.mob.getDimension().getNearestPlayer(self.mob, self.lookDistance)
  if not player.isNil:
    let item = player.getSelectedItem()
    if itemIdIn(item, self.items):
      self.player.set(player)
      return true
  false

proc playerHoldingInteresting(self: BegGoal, player: Player): bool {.impl: "beggoal_playerHoldingInteresting".} =
  itemIdIn(player.getSelectedItem(), self.items)

proc canContinueToUse(self: BegGoal): bool {.impl: "beggoal_canContinueToUse".} =
  let p = self.player.lock()
  if p.isNil:
    return false
  if not p.isAlive():
    return false
  if self.mob.distanceToSqr(p) > self.lookDistance * self.lookDistance:
    return false
  if not (0 < self.lookTime):
    return false
  itemIdIn(Player(p).getSelectedItem(), self.items)

proc start(self: BegGoal) {.impl: "beggoal_start".} =
  self.mob.setStatusFlag(EntityFlags(0x19), true)
  let span = uint32(self.maxLookTime - self.minLookTime)
  var r = 0'u32
  if span != 0:
    r = self.mob.random.genrand_int32() mod span
  self.lookTime = int32(r) + self.minLookTime

proc stop(self: BegGoal) {.impl: "beggoal_stop".} =
  self.mob.setStatusFlag(EntityFlags(0x19), false)
  self.player.unset()

proc tick(self: BegGoal) {.impl: "beggoal_tick".} =
  let p = self.player.lock()
  if not p.isNil:
    let look = self.mob.getLookControl()
    let x = p.pos.x
    let y = p.pos.y
    let hh = p.getHeadHeight()
    look.setLookAt(Vec3(x: x, y: y + hh, z: p.pos.z), 10.0'f32, self.mob.getMaxHeadXRot())
    dec self.lookTime

proc appendDebugInfo(self: BegGoal, info: var string) {.impl: "beggoal_appendDebugInfo".} =
  info.add "Beg"

proc destruct(self: BegGoal) {.impl: "beggoal_destruct".} =
  self.items = @[]
  self.player.unset()
  Goal_destruct(self)
