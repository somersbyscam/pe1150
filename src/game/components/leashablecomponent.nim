import api
import gamemath

proc construct(self: LeashableComponent, mob: Mob) {.impl: "leashablecomponent_construct".} = self.mob = mob

proc destruct(self: LeashableComponent) {.impl: "leashablecomponent_destruct".} = discard

proc tick(self: LeashableComponent) {.impl: "leashablecomponent_tick".} =
  let mob = self.mob
  if not mob.isLeashed():
    return
  let holder = mob.getLevel().fetchEntity(mob.getLeashHolder(), false)
  if holder == nil or holder.isRemoved():
    mob.dropLeash(true, false)
    return
  let desc = mob.description.leashable
  let soft = desc.softDistance
  let hard = desc.hardDistance
  let maxSq = desc.maxDistance * desc.maxDistance
  let holderPos = holder.getPos()
  let distSq = mob.distanceToSqr(holderPos)
  if distSq > maxSq:
    mob.dropLeash(true, true)
    return
  if mob.isSitting():
    return
  let softSq = soft * soft
  let hardSq = hard * hard
  let here = mob.getPos()
  if distSq > softSq and mob.getNavigation() != nil:
    discard mob.getNavigation().moveTo(holderPos, 1.0'f32)
  if not (distSq > hardSq):
    return
  let inv = 1.0'f32 / sqrt(distSq)
  let dx = (holderPos.x - here.x) * inv
  let dy = (holderPos.y - here.y) * inv
  let dz = (holderPos.z - here.z) * inv
  mob.velocity.x = abs(dx) * 0.20000000298023224'f32 * dx + mob.velocity.x
  mob.velocity.y = abs(dy) * 0.20000000298023224'f32 * dy + mob.velocity.y
  mob.velocity.z = abs(dz) * 0.20000000298023224'f32 * dz + mob.velocity.z

proc initFromDefinition(T: typedesc[LeashableComponent]) {.impl: "leashablecomponent_initFromDefinition".} = discard

proc getInteraction(self: LeashableComponent, player: Player, interaction: var EntityInteraction): bool {.impl: "leashablecomponent_getInteraction".} =
  let self {.cursor.} = self
  if not self.mob.isLeashed():
    let held = player.getSelectedItem()
    if not held.valid:
      return false
    if held.item == nil:
      return false
    if held[].isNull():
      return false
    if held.item != Item.mLead:
      return false
    if interaction.shouldCapture():
      interaction.capture(proc () {.closure, raises: [].} =
        var used: ItemInstance
        construct(used, player.getSelectedItem()[])
        let slot = player.getSupplies().getSelectedSlot()
        player.useItem(used)
        player.setSelectedItem(used)
        player.sendInventorySlot(slot.slot)
        self.leash(player))
    interaction.setInteractText("action.interact.leash")
  else:
    let holder = self.mob.getLeashHolder()
    if player.getUniqueID().id != holder.id:
      return false
    if interaction.shouldCapture():
      interaction.capture(proc () {.closure, raises: [].} =
        self.unleash())
    interaction.setInteractText("action.interact.unleash")
  true

proc leash(self: LeashableComponent, player: Player) {.impl: "leashablecomponent_leash".} =
  self.mob.setLeashHolder(player.getUniqueID())
  var params: VariantParameterList
  self.mob.initParams(params)
  params.setParameter("other", player)
  let descriptor = self.mob.description
  discard descriptor[].executeTrigger(self.mob, descriptor.leashable.onLeash, params)

proc unleash(self: LeashableComponent) {.impl: "leashablecomponent_unleash".} =
  var params: VariantParameterList
  self.mob.initParams(params)
  let descriptor = self.mob.description
  discard descriptor[].executeTrigger(self.mob, descriptor.leashable.onUnleash, params)
  self.mob.dropLeash(true, false)
