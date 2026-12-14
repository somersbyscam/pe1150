import api
import game/components/componentstypes

proc construct(self: NameableComponent, entity: Entity) {.impl: "nameablecomponent_construct".} =
  self.entity = entity
  self.allowNameTagRenaming = true

proc destruct(self: NameableComponent) {.impl: "nameablecomponent_destruct".} = discard

proc initFromDefinition(self: NameableComponent) {.impl: "nameablecomponent_initFromDefinition".} =
  self.allowNameTagRenaming = self.entity.description.nameable.allowNameTagRenaming

proc getInteraction(self: NameableComponent, player: Player, interaction: var EntityInteraction): bool {.impl: "nameablecomponent_getInteraction".} =
  if not self.allowNameTagRenaming:
    return false
  let selected = player.getSelectedItem()
  if not selected.valid:
    return false
  if selected.item == nil:
    return false
  if selected[].isNull():
    return false
  if selected.item != Item.mNameTag:
    return false
  if not selected[].hasCustomHoverName():
    return false
  if interaction.shouldCapture():
    let who = player
    let component {.cursor.} = self
    interaction.capture(proc () {.closure, raises: [].} =
      var item = initItemInstance(who.getSelectedItem()[])
      component.nameEntity(item.getName())
      let slot = who.getSupplies().getSelectedSlot()
      who.useItem(item)
      who.setSelectedItem(item)
      who.sendInventorySlot(slot.slot))
  interaction.setInteractText("action.interact.name")
  true

proc nameEntity(self: NameableComponent, name: string) {.impl: "nameablecomponent_nameEntity".} =
  self.entity.setNameTag(name)
  self.entity.setNameTagVisible(true)
  self.entity.setPersistent()
  var params: VariantParameterList
  self.entity.initParams(params)
  let descriptor = self.entity.description
  let nameable = descriptor.nameable
  for action in nameable.nameActions:
    for filterName in action.names:
      if filterName == name:
        let trigger = DefinitionTrigger(event: action.unkc, target: action.unk10, filter: action.filter)
        discard descriptor[].executeTrigger(self.entity, trigger, params)
        return
  discard descriptor[].executeTrigger(self.entity, nameable.defaultTrigger, params)
