import api

proc construct(self: MoveIndoorsGoal, villager: Villager, speed: float32) {.impl: "moveindoorsgoal_construct".} =
  construct(Goal(self))
  self.insidePos = BlockPos(x: -1, y: -1, z: -1)
  self.speed = speed
  self.villager = villager
  self.setRequiredControlFlags(1)

proc canUse(self: MoveIndoorsGoal): bool {.impl: "moveindoorsgoal_canUse".} =
  let mob = self.villager
  if mob.getNavigation().isNil:
    return false
  if mob.hasCategory(EntityCategory(0x1000)) and mob.isInLove():
    return false
  let pos = initBlockPos(mob.pos)
  let region = mob.getRegion()
  let dim = region.getDimension2()
  if dim.hasCeiling():
    return false
  let raining = dim.getWeather().isRaining() and region.getBiome(pos).rain
  let day = dim.isDay()
  if not raining and day:
    return false
  if region.getLevel2().getRandom().genrand_int32() mod 50'u32 != 0:
    return false
  let village = region.getLevel2().getVillages().fetchClosestVillage(pos, 14)
  if village.isNil:
    return false
  let door = village.getBestDoorInfo(pos)
  if door.isNil:
    return false
  self.insidePos = door.getIndoor()
  self.startPathfinding()
  mob.getNavigation().hasDestination()

proc startPathfinding(self: MoveIndoorsGoal) {.impl: "moveindoorsgoal_startPathfinding".} =
  let mob = self.villager
  let pos = initBlockPos(mob.pos)
  let region = mob.getRegion()
  if region.canSeeSky(pos):
    let top = region.getTopRainBlockPos(pos)
    if top.y <= pos.y:
      let nav = mob.getNavigation()
      if not (mob.distanceToSqr(initVec3(self.insidePos)) > 256.0'f32):
        let at = Vec3(x: float32(self.insidePos.x) + 0.5'f32, y: float32(self.insidePos.y),
          z: float32(self.insidePos.z) + 0.5'f32)
        discard nav.moveTo(at, self.speed)
      else:
        var found = Vec3()
        let towards = Vec3(x: float32(self.insidePos.x) + 0.5'f32, y: float32(self.insidePos.y),
          z: float32(self.insidePos.z) + 0.5'f32)
        if not RandomPos.getPosTowards(found, mob, 14, 3, towards):
          return
        discard mob.getNavigation().moveTo(found, self.speed)
      return
  if mob.random.genrand_int32() mod 50'u32 == 0:
    var i = 8
    while i > 0:
      var found = Vec3()
      if RandomPos.getPos(found, mob, 8, 1):
        let hm = mob.getRegion().getHeightmap(initBlockPos(found))
        if found.y < float32(int32(hm)):
          discard mob.getNavigation().moveTo(found, self.speed)
      dec i

proc canContinueToUse(self: MoveIndoorsGoal): bool {.impl: "moveindoorsgoal_canContinueToUse".} =
  let region = self.villager.getRegion()
  let dim = region.getDimension2()
  let pos = initBlockPos(self.villager.pos)
  let done = self.villager.getNavigation().isDone()
  let raining = dim.getWeather().isRaining() and region.getBiome(pos).rain
  let day = dim.isDay()
  not done or not day or raining

proc start(self: MoveIndoorsGoal) {.impl: "moveindoorsgoal_start".} =
  discard

proc stop(self: MoveIndoorsGoal) {.impl: "moveindoorsgoal_stop".} =
  self.villager.getNavigation().stop()

proc tick(self: MoveIndoorsGoal) {.impl: "moveindoorsgoal_tick".} =
  if self.villager.getNavigation().isDone():
    self.startPathfinding()

proc isInside(self: MoveIndoorsGoal, pos: BlockPos): bool {.impl: "moveindoorsgoal_isInside".} =
  let region = self.villager.getRegion()
  if not region.canSeeSky(pos):
    return true
  pos.y < region.getTopRainBlockPos(pos).y

proc appendDebugInfo(self: MoveIndoorsGoal, info: var string) {.impl: "moveindoorsgoal_appendDebugInfo".} =
  info.add "MoveIndoors"

proc destruct(self: MoveIndoorsGoal) {.impl: "moveindoorsgoal_destruct".} =
  Goal_destruct(self)
