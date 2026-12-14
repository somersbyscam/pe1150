import api

proc construct(self: SitComponent, entity: Entity) {.impl: "sitcomponent_construct".} = self.entity = entity

proc destruct(self: SitComponent) {.impl: "sitcomponent_destruct".} = discard

proc initFromDefinition(T: typedesc[SitComponent]) {.impl: "sitcomponent_initFromDefinition".} = discard

proc getInteraction(self: SitComponent, player: Player, interaction: var EntityInteraction): bool {.impl: "sitcomponent_getInteraction".} =
  if self.entity.getOwnerId() == player.getUniqueID():
    if not player.getLevel().isClientSide():
      if interaction.shouldCapture():
        let component {.cursor.} = self
        interaction.capture(proc () {.closure, raises: [].} =
          let sitting = not component.entity.isSitting()
          component.entity.setSitting(sitting)
          component.sitEvent(sitting)
        )
    if not self.entity.isSitting():
      interaction.setInteractText("action.interact.sit")
    else:
      interaction.setInteractText("action.interact.stand")
    true
  else:
    false

proc sitEvent(self: SitComponent, sitting: bool) {.impl: "sitcomponent_sitEvent".} =
  let description = self.entity.description
  var params: VariantParameterList
  self.entity.initParams(params)
  if sitting:
    discard description[].executeTrigger(self.entity, description.sittable.sitEvent, params)
  else:
    discard description[].executeTrigger(self.entity, description.sittable.standEvent, params)
