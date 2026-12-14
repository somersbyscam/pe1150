import api

proc createBlockEntity(T: typedesc[BlockEntityFactory], `type`: BlockEntityType, pos: BlockPos, blockId: BlockID): BlockEntity {.impl: "blockentityfactory_createBlockEntity".} =
  case `type`
  of betFurnace: result = newFurnaceBlockEntity(pos)
  of betChest: result = newChestBlockEntity(betChest, "Chest", BlockEntityRendererId(1), pos, false)
  of betNetherReactor: result = newNetherReactorBlockEntity(pos)
  of betSign: result = newSignBlockEntity(pos)
  of betMobSpawner: result = newMobSpawnerBlockEntity(pos)
  of betSkull: result = newSkullBlockEntity(pos)
  of betFlowerPot: result = newFlowerPotBlockEntity(pos)
  of betBrewingStand: result = newBrewingStandBlockEntity(pos)
  of betEnchantTable: result = newEnchantingTableEntity(pos)
  of betDaylightDetector: result = newDaylightDetectorBlockEntity(pos)
  of betMusic: result = newMusicBlockEntity(pos)
  of betComparator: result = newComparatorBlockEntity(pos)
  of betDispenser: result = newDispenserBlockEntity(pos)
  of betDropper: result = newDropperBlockEntity(pos)
  of betHopper: result = newHopperBlockEntity(pos)
  of betCauldron: result = newCauldronBlockEntity(pos)
  of betItemFrame: result = newItemFrameBlockEntity(pos)
  of betPistonArm:
    result = newPistonBlockEntity(pos, blockId.value == Block.mStickyPiston.blockId.value)
  of betMovingBlock: result = newMovingBlockEntity(pos)
  of betChalkboard: result = newChalkboardBlockEntity(pos)
  of betBeacon: result = newBeaconBlockEntity(pos)
  of betEndPortal: result = newEndPortalBlockEntity(pos)
  of betEnderChest: result = newEnderChestBlockEntity(betEnderChest, "EnderChest", BlockEntityRendererId(12), pos)
  of betEndGateway: result = newEndGatewayBlockEntity(pos)
  of betShulkerBox: result = newShulkerBoxBlockEntity(betShulkerBox, "ShulkerBox", BlockEntityRendererId(14), pos)
  of betCommandBlock:
    var mode = 0'i32
    if blockId.value == Block.mChainCommandBlock.blockId.value:
      mode = 2
    if blockId.value == Block.mRepeatingCommandBlock.blockId.value:
      mode = 1
    result = newCommandBlockEntity(pos, CommandBlockMode(mode))
  of betBed: result = newBedBlockEntity(pos)
  of betStructureBlock: result = newStructureBlockEntity(pos)
  else: result = nil
