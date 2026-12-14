import gamemath
import api
import aitypes

proc construct(self: DragonLandingGoal, dragon: EnderDragon) {.impl: "dragonlandinggoal_construct".} =
  construct(Goal(self))
  self.dragon = dragon
  self.path = nil
  self.setRequiredControlFlags(1)

proc canUse(self: DragonLandingGoal): bool {.impl: "dragonlandinggoal_canUse".} =
  not self.dragon.isSitting()

proc canContinueToUse(self: DragonLandingGoal): bool {.impl: "dragonlandinggoal_canContinueToUse".} =
  if self.unk10:
    let q = self.dragon.getTargetPos()
    let dz = self.dragon.pos.z - q.z
    let dx = self.dragon.pos.x - q.x
    let dy = self.dragon.pos.y - q.y
    if not (dz * dz + dx * dx + dy * dy >= 1.0'f32):
      self.dragon.resetFlameCount()
      self.dragon.setSitting(true)
      return false
  true

proc start(self: DragonLandingGoal) {.impl: "dragonlandinggoal_start".} =
  self.dragon.setTargetPos(Vec3(x: 0, y: 0, z: 0))
  self.path = nil
  self.dragon.setFlightSpeed(0.6'f32)
  self.dragon.setTurnSpeed(0.7'f32)
  self.unk10 = false

proc stop(self: DragonLandingGoal) {.impl: "dragonlandinggoal_stop".} =
  self.dragon.setTargetPos(Vec3(x: 0, y: 0, z: 0))
  self.dragon.setFlightSpeed(0.6'f32)
  self.dragon.setTurnSpeed(0.7'f32)
  self.unk10 = false

proc tick(self: DragonLandingGoal) {.impl: "dragonlandinggoal_tick".} =
  if self.unk10:
    return
  let p = self.dragon.getTargetPos()
  if zfNe(p.x, 0.0'f32) or zfNe(p.y, 0.0'f32) or zfNe(p.z, 0.0'f32):
    let q = self.dragon.getTargetPos()
    let dx = self.dragon.pos.x - q.x
    let dy = self.dragon.pos.y - q.y
    let dz = self.dragon.pos.z - q.z
    let d = dz * dz + dx * dx + dy * dy
    if 100.0'f32 <= d and not (d > 22500.0'f32) and not self.dragon.unkd8 and not self.dragon.unkd9:
      return
  self.findNewTarget()

proc findNewTarget(self: DragonLandingGoal) {.impl: "dragonlandinggoal_findNewTarget".} =
  if self.path == nil or self.path.isDone():
    let node = self.dragon.findClosestNode()
    let podium = EndPodiumFeature.END_PODIUM_LOCATION
    let top = int32(self.dragon.getRegion().getAboveTopSolidBlock(podium, false, false))
    let center = BlockPos(x: podium.x, y: top, z: podium.z)
    let player = self.dragon.getDimension().getNearestAttackablePlayer(center, 128.0'f32, nil)
    var endNode: int32
    if player != nil:
      var x = player.pos.x
      var z = player.pos.z
      let length = sqrt(z * z + x * x)
      if length >= 9.999999747378752e-05'f32:
        let inv = 1.0'f32 / length
        x = x * inv
        z = z * inv
      else:
        x = Vec3.ZERO.x
        z = Vec3.ZERO.z
      endNode = self.dragon.findClosestNode(Vec3(x: x * -40.0'f32, y: 105.0'f32, z: z * -40.0'f32))
    else:
      endNode = self.dragon.findClosestNode(Vec3(x: 40.0'f32, y: float32(top), z: 0.0'f32))
    var extra = initNode(center)
    self.path = self.dragon.findPath(node, endNode, addr extra)
    if self.path != nil:
      self.path.next()
  self.navigateToNextPathNode()
  if self.path != nil and self.path.isDone():
    self.unk10 = true
    let dragon = self.dragon
    let podium = EndPodiumFeature.END_PODIUM_LOCATION
    let x = float32(podium.x)
    let y = float32(int32(dragon.getRegion().getAboveTopSolidBlock(podium, false, false)))
    dragon.setTargetPos(Vec3(x: x, y: y, z: float32(podium.z)))
    self.dragon.setFlightSpeed(1.5'f32)
    self.dragon.setTurnSpeed(0.0'f32)

proc navigateToNextPathNode(self: DragonLandingGoal) {.impl: "dragonlandinggoal_navigateToNextPathNode".} =
  if self.path != nil and not self.path.isDone():
    let v = initVec3(self.path.currentPos()[].pos)
    self.path.next()
    var y = 0.0'f32
    while true:
      y = nextFloat01(self.dragon.getLevel().getRandom()) * 20.0'f32 + v.y
      if y >= v.y:
        break
    self.dragon.setTargetPos(Vec3(x: v.x, y: y, z: v.z))

proc appendDebugInfo(self: DragonLandingGoal, info: var string) {.impl: "dragonlandinggoal_appendDebugInfo".} =
  info.add "DragonLanding"

proc destruct(self: DragonLandingGoal) {.impl: "dragonlandinggoal_destruct".} =
  self.path = nil
  Goal_destruct(self)
