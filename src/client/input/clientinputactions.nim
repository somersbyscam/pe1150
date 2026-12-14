import api

const remappingActionNames: array[34, string] = [
  "key.attack", "key.pickItem", "key.use", "key.drop",
  "key.hotbar.1", "key.hotbar.2", "key.hotbar.3", "key.hotbar.4", "key.hotbar.5",
  "key.hotbar.6", "key.hotbar.7", "key.hotbar.8", "key.hotbar.9",
  "key.cyclefixedinventory", "key.inventory", "key.togglePerspective", "key.jump",
  "key.sneak", "key.sprint", "key.left", "key.right", "key.back", "key.forward",
  "key.chat", "container.crafting", "key.cycleItemLeft", "key.cycleItemRight",
  "key.pause", "key.flyUpSlow", "key.flyDownSlow", "key.mobEffects",
  "key.toggleLivingroom", "key.interactwithtoast", "key.command"]

func hasRemappingAction*(action: int32): bool =
  action >= 0 and action < int32(remappingActionNames.len)

func remappingActionName*(action: int32): string =
  if hasRemappingAction(action): remappingActionNames[action]
  else: ""
