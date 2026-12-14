import api

proc canSee(self: var Sensing, entity: Entity): bool {.impl: "sensing_canSee".} =
  let id = entity.getUniqueID()
  if id in self.seen:
    return true
  if id in self.unseen:
    return false
  if self.mob.canSee(entity):
    self.seen.incl id
    true
  else:
    self.unseen.incl id
    false

proc construct(self: var Sensing, mob: Mob) {.impl: "sensing_construct".} =
  self.mob = mob
