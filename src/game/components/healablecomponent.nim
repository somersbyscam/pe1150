import api

proc construct(self: var HealableComponent, mob: Mob) {.impl: "healablecomponent_construct".} = self.mob = mob

proc initFromDefinition(T: typedesc[HealableComponent]) {.impl: "healablecomponent_initFromDefinition".} = discard

proc getInteraction(self: var HealableComponent, player: Player, interaction: var EntityInteraction): bool {.impl: "healablecomponent_getInteraction".} =
  let item = player.getSelectedItem()
  if item.valid and item.item != nil and not item[].isNull():
    if self.mob.getHealth() != self.mob.getMaxHealth():
      let healable = self.mob.description.healable

      for feed in healable.items:
        if feed.item == item.item:
          if interaction.shouldCapture():
            let component = addr self
            let value = feed.value
            interaction.capture(proc () {.closure, raises: [].} =
              var used = initItemInstance(player.getSelectedItem()[])
              component.mob.feed(used.getId())
              let slot = player.getSupplies().getSelectedSlot()
              player.useItem(used)
              player.setSelectedItem(used)
              player.sendInventorySlot(slot.slot)
              component.mob.heal(ftoi(value))
            )
          interaction.setInteractText("action.interact.feed")
          return true
  false
