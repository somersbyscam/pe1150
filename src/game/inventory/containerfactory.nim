import api

proc createController(T: typedesc[ContainerFactory], model: ContainerModel): ContainerController {.impl: "containerfactory_createController".} =
  case ord(model.getContainerEnumName())
  of 0, 1, 9: newContainerController(model, true)
  of 2: newAnvilResultContainerController(model)
  of 3: newArmorContainerController(model)
  of 4, 8, 0xb .. 0xf, 0x16 .. 0x19: newContainerController(model, false)
  of 5: newBeaconPaymentContainerController(model)
  of 6: newBrewingStandInputContainerController(model)
  of 7: newBrewingStandResultContainerController(model)
  of 10: newCraftingOutputContainerController(model)
  of 0x10: newEnchantingInputContainerController(model)
  of 0x11: newEnchantingMaterialContainerController(model)
  of 0x12: newFurnaceFuelContainerController(model)
  of 0x13: newFurnaceInputContainerController(model)
  of 0x14: newFurnaceResultContainerController(model)
  of 0x15: newHorseEquipContainerController(model)
  of 0x1a: newShulkerBoxContainerController(model)
  of 0x1b, 0x1c: newTradeIngredientContainerController(model)
  of 0x1d: newTradeResultContainerController(model)
  of 0x1e: newOffhandContainerController(model)
  else: nil
