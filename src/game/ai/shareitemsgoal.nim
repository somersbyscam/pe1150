import api
import game/ai/aitypes
from game/entity/entity import tryDropTowards

const shareTimeout = -0x14

proc construct(self: ShareItemsGoal, mob: Mob, types: seq[MobDescriptor], speed: float32, a3: int32, goalDist: float32) {.impl: "shareitemsgoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.throwCountdown = 0
  self.searchRange = a3
  self.speed = speed
  self.goalDistSq = goalDist * goalDist
  self.repathTicks = 0
  self.types = types
  self.item = initItemInstance()
  self.path = nil
  self.setRequiredControlFlags(3)

proc selectEntityToShareWith(self: ShareItemsGoal, items: seq[(int32, ItemInstance)]): (int32, ItemInstance) {.impl: "shareitemsgoal_selectEntityToShareWith".} =
  let reach = float32(self.searchRange)
  var near = self.mob.getRegion().getEntities(self.mob,
    self.mob.aabb.grow(Vec3(x: reach, y: reach, z: reach)))[]
  if near.len != 0:
    sortByDistance(near, self.mob)
  for kind in 0 ..< self.types.len:
    for other in near:
      if other.description.typeFamily != nil and other.hasCategory(EntityCategory(2)):
        var params: VariantParameterList
        self.mob.initParams(params)
        params.setParameter("other", other)
        if self.types[kind].filter.evaluate(self.mob, params):
          if self.mob.getSensing()[].canSee(other) and other.getShareableComponent() != nil:
            for entry in items:
              let wanted = other.getShareableComponent()[].wantsMore(entry[1])
              let held = initItemInstance(Mob(other.get).getCarriedItem()[])
              var count = 0'i32
              if held.valid and held.item != nil and not held.isNull():
                count = int32(held.count)
              if count < wanted:
                self.mob.setTarget(other)
                return (entry[0], initItemInstance(entry[1]))
  (-2'i32, initItemInstance(initItemInstance()))

proc canUse(self: ShareItemsGoal): bool {.impl: "shareitemsgoal_canUse".} =
  if self.mob.getShareableComponent() == nil:
    return false
  if self.mob.getContainerComponent() == nil:
    return false
  if self.mob.getNavigation() == nil:
    return false
  var offers: seq[(int32, ItemInstance)] = @[]
  let carried = self.mob.getCarriedItem()
  let shareable = self.mob.getShareableComponent()
  let container = self.mob.getContainerComponent().container
  if not carried[].isNull():
    if shareable[].hasSurplus(carried[], true) != 0:
      offers.add((-1'i32, initItemInstance(carried[])))
  else:
    let size = container.getContainerSize()
    if size != 0:
      var slot = 0'i32
      while true:
        block next:
          let stack = addr container.getItem(slot)
          if stack[].isNull():
            break next
          for entry in offers:
            let id = stack[].getId()
            let aux = stack[].getAuxValue()
            var plain = true
            if entry[1].isStackedByData():
              plain = entry[1].isDamageableItem()
            let entryId = entry[1].getId()
            var same: bool
            if not plain and entryId == id:
              same = entry[1].getAuxValue() == aux
            else:
              same = entryId == id
            if same:
              break next
          var surplus = initItemInstance()
          if shareable[].hasSurplus(stack[], surplus, false) != 0:
            offers.add((slot, initItemInstance(surplus)))
        slot = slot +% 1
        if slot == size:
          break
  if offers.len == 0:
    return false
  let choice = self.selectEntityToShareWith(offers)
  if choice[0] < 0:
    if choice[0] == -1:
      discard self.item.assign(self.mob.getCarriedItem()[])
      return true
    return false
  let taken = initItemInstance(container.getItem(choice[0]))
  discard self.item.assign(choice[1])
  if taken.getId() == self.item.getId():
    self.mob.getContainerComponent().removeItemsOfType(taken, int32(self.item.count))
  else:
    let recipe = Recipes.getInstance().getRecipeFor(self.item)
    if recipe != nil and not recipe.isMultiRecipe():
      let perItem = recipe.countQuantityOfIngredient(taken)
      let made = int32(self.item.count)
      self.mob.getContainerComponent().removeItemsOfType(taken, made *% perItem)
  true

proc canContinueToUse(self: ShareItemsGoal): bool {.impl: "shareitemsgoal_canContinueToUse".} =
  if self.mob.getShareableComponent() == nil:
    return false
  if self.throwCountdown < shareTimeout:
    return false
  let target = self.mob.getTarget()
  if target == nil:
    return false
  if not target.isAlive():
    return false
  not (target.distanceToSqr(self.mob) > 16.0'f32)

proc start(self: ShareItemsGoal) {.impl: "shareitemsgoal_start".} =
  self.mob.setCarriedItem(self.item)
  self.throwCountdown = 0x14
  let navigation = self.mob.getNavigation()
  self.path = navigation.createPath(self.mob.getTarget())
  if self.path != nil:
    let path = self.path
    self.path = nil
    discard self.mob.getNavigation().moveTo(path, self.speed)
    self.repathTicks = 10

proc stop(self: ShareItemsGoal) {.impl: "shareitemsgoal_stop".} =
  if not self.item.isNull():
    self.mob.getContainerComponent().container.addItem(self.item)
  self.mob.getNavigation().stop()
  self.item = initItemInstance()
  self.mob.setCarriedItem(self.item)
  self.throwCountdown = 0

proc tick(self: ShareItemsGoal) {.impl: "shareitemsgoal_tick".} =
  let target = self.mob.getTarget()
  if target == nil:
    return
  self.mob.getLookControl().setLookAt(target, 30.0'f32, 30.0'f32)
  let distSqr = self.mob.distanceToSqr(Vec3(x: target.pos.x, y: target.aabb.min.y, z: target.pos.z))
  dec self.repathTicks
  if not self.item.isNull():

    if target.distanceToSqr(self.mob.getTarget().getPos()) >= self.goalDistSq:
      if self.repathTicks > 0:
        return
      self.repathTicks = nextRepath(self.mob.getLevel().getRandom().genrand_int32(), distSqr)
      if not self.mob.getNavigation().moveTo(target, self.speed):
        self.repathTicks = self.repathTicks + 0xf
      return
  let before = self.throwCountdown
  self.throwCountdown = before - 1
  var drop = false
  if before <= 0 and not self.item.isNull():
    self.throwCountdown = 0
    drop = true
  elif self.throwCountdown == 0:
    drop = true
  if drop:
    if self.mob.tryDropTowards(self.item, target.getPos()):
      self.item = initItemInstance()
    else:
      # let the next stop restore the reserved item
      self.throwCountdown = shareTimeout - 1

proc appendDebugInfo(self: ShareItemsGoal, info: var string) {.impl: "shareitemsgoal_appendDebugInfo".} =
  info.add "ShareItems"

proc destruct(self: ShareItemsGoal) {.impl: "shareitemsgoal_destruct".} =
  self.path = nil
  self.item = initItemInstance()
  self.types = @[]
  Goal_destruct(self)
