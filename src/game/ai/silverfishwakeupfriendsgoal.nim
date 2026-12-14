import api

proc construct(self: SilverfishWakeUpFriendsGoal, silverfish: Silverfish) {.impl: "silverfishwakeupfriendsgoal_construct".} =
  construct(Goal(self))
  self.silverfish = silverfish
  self.lookForFriends = 0

proc canUse(self: SilverfishWakeUpFriendsGoal): bool {.impl: "silverfishwakeupfriendsgoal_canUse".} =
  if self.silverfish.getNavigation().isNil:
    return false
  let attacker = self.silverfish.getLastHurtByMob()
  if not attacker.isNil and self.lookForFriends < 1:
    self.lookForFriends = 0x14
  0 < self.lookForFriends

func nextSpiral(v: int32): int32 {.inline.} =
  (if v <= 0: 1'i32 else: 0'i32) - v

proc tick(self: SilverfishWakeUpFriendsGoal) {.impl: "silverfishwakeupfriendsgoal_tick".} =
  let n = self.lookForFriends
  self.lookForFriends = n - 1
  if n > 1:
    return
  let region = self.silverfish.getRegion()
  let level = self.silverfish.getLevel()
  let mob = self.silverfish
  let base = initBlockPos(mob.pos)
  var found = false
  var dy = 0'i32
  while true:
    var dx = 0'i32
    while not found:
      var dz = 0'i32
      while not found:
        let p = BlockPos(x: base.x + dx, y: base.y + dy, z: base.z + dz)
        let fb = region.getBlockAndData(p)
        if fb.id.value == Block.mMonsterStoneEgg.blockId.value:
          if level.getGameRules().getBool(GameRules.MOB_GRIEFING):
            discard level.destroyBlock(region, p, true)
          else:

            let id = Block.mMonsterStoneEgg.blockId
            let data = MonsterEggBlock.getDataForHostBlock(int32(fb.id.value), int32(fb.data))
            discard region.setBlockAndData(p, id, uint8(data and 0xff), 3, self.silverfish)
          if (mob.random.genrand_int32() and 0x8000000'u32) != 0:
            found = true
        if found:
          break
        dz = nextSpiral(dz)
        if cast[uint32](dz + 10) >= 21'u32:
          break
      if found:
        break
      dx = nextSpiral(dx)
      if cast[uint32](dx + 10) >= 21'u32:
        break
    if found:
      break
    dy = nextSpiral(dy)
    if cast[uint32](dy + 5) >= 11'u32:
      break

proc appendDebugInfo(self: SilverfishWakeUpFriendsGoal, info: var string) {.impl: "silverfishwakeupfriendsgoal_appendDebugInfo".} =
  info.add "SilverfishWakeUpFriends"

proc destruct(self: SilverfishWakeUpFriendsGoal) {.impl: "silverfishwakeupfriendsgoal_destruct".} =
  Goal_destruct(self)
