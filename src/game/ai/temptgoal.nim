import api
import gameaiitems
import game/entity/entitytypes
import aitypes

proc construct(self: TemptGoal, mob: Mob, speed: float32, items: seq[int16], canGetScared: bool, within: float32) {.impl: "temptgoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.speed = speed
  self.player = initTempEPtr[Entity]()
  self.unk28 = default(Vec3)
  self.unk34 = 0
  self.unk38 = 0
  self.canGetScared = canGetScared
  self.calmDown = 0
  self.running = false
  self.unk45 = false
  self.unk48 = 0
  self.within = within
  self.items = items
  self.setRequiredControlFlags(3)
  if zfEq(self.within, 0.0):
    self.within = 16.0

proc canUse(self: TemptGoal): bool {.impl: "temptgoal_canUse".} =
  if self.calmDown > 0:
    dec self.calmDown
    return false
  let mob = self.mob
  if mob.getNavigation().isNil:
    return false
  let w = self.within
  var list = mob.getRegion().getEntities(nil, mob.aabb.grow(Vec3(x: w, y: w, z: w)))[]
  if list.len != 0:
    sortByDistance(list, mob)
    for e in list:
      if EntityClassTree.isTypeInstanceOf(EntityType(0x13f), EntityType(e.getEntityTypeId())):
        let item = Mob(e.get).getCarriedItem()
        if itemUsable(item):
          var found = false
          for id in self.items:
            if item[].getId() == int32(id):
              self.player.set(e)
              found = true
              break
          if found:
            break
  let player = Player(self.player.lock())
  if not player.isNil:
    let item = player.getSelectedItem()
    if itemUsable(item):
      for id in self.items:
        if item[].getId() == int32(id):
          mob.setPersistent()
          return true
  false

proc canContinueToUse(self: TemptGoal): bool {.impl: "temptgoal_canContinueToUse".} =
  if self.canGetScared:
    let p = self.player.lock()
    if p.isNil:
      return false
    let a = p.getPos()
    let b = self.mob.getPos()
    if 36.0'f32 <= (a.z - b.z) * (a.z - b.z) + (a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y):
      self.unk28 = p.getPos()
    else:
      let q = p.getPos()
      if 0.010000000000000002'f64 < float64((q.z - self.unk28.z) * (q.z - self.unk28.z) +
          (q.x - self.unk28.x) * (q.x - self.unk28.x) + (q.y - self.unk28.y) * (q.y - self.unk28.y)):
        return false
      let rot = p.getRotation()
      if 5.0'f32 < abs(rot.x - self.unk34):
        return false
      if 5.0'f32 < abs(rot.y - self.unk38):
        return false
    let rot = p.getRotation()
    self.unk34 = rot.x
    self.unk38 = rot.y
  self.canUse()

proc start(self: TemptGoal) {.impl: "temptgoal_start".} =
  let p = self.player.lock()
  self.unk28 = p.getPos()
  let rot = p.getRotation()
  self.unk34 = rot.x
  self.unk38 = rot.y
  self.running = true
  let nav = self.mob.getNavigation()
  self.unk45 = nav.getAvoidWater()
  nav.setAvoidWater(false)
  self.mob.setTempted(true)

proc stop(self: TemptGoal) {.impl: "temptgoal_stop".} =
  self.player.unset()
  let nav = self.mob.getNavigation()
  nav.stop()
  self.calmDown = 100
  self.running = false
  nav.setAvoidWater(self.unk45)
  self.mob.setTempted(false)

proc fastRandom(): uint32 =
  let x = Math.fastRandom
  let t = (x shl 11) xor x
  Math.fastRandom = Math.fastRandom2
  Math.fastRandom2 = Math.fastRandom3
  let w = Math.fastRandom4
  Math.fastRandom3 = w
  result = (w shr 19) xor (t xor w) xor (t shr 8)
  Math.fastRandom4 = result

proc tick(self: TemptGoal) {.impl: "temptgoal_tick".} =
  self.unk48 = self.unk48 - 1

  let player = self.player.lock()
  let look = self.mob.getLookControl()
  look.setLookAt(player, 30.0'f32, self.mob.getMaxHeadXRot())
  var box = player.aabb
  var ride = player.getRide()
  while ride != nil:
    box = box.merge(ride.aabb)
    ride = ride.getRide()
  let center = box.getCenter()
  let mobPos = self.mob.getPos()
  let dz = center.z - mobPos.z
  let dx = center.x - mobPos.x
  let nav = self.mob.getNavigation()
  let bounds = box.getBounds()
  let reach = (self.mob.width + bounds.x) * 0.5'f32 + 1.5'f32
  if not (dx * dx + dz * dz >= reach * reach):
    nav.stop()
  elif self.unk48 <= 0:
    discard nav.moveTo(player, self.speed)
    self.unk48 = cast[int32]((fastRandom() and 3) or 8)

proc isRunning(self: TemptGoal): bool {.impl: "temptgoal_isRunning".} =
  self.running

proc appendDebugInfo(self: TemptGoal, info: var string) {.impl: "temptgoal_appendDebugInfo".} =
  info.add "Tempt"

proc destruct(self: TemptGoal) {.impl: "temptgoal_destruct".} =
  self.items = @[]
  self.player.unset()
  Goal_destruct(self)
