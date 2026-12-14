import api

proc containerOwner*(c: Container): BlockEntity =
  if c of BlockEntityContainer:
    return BlockEntityContainer(c).owner
  if c of BlockEntityFillingContainer:
    return BlockEntityFillingContainer(c).owner
  nil
proc isOwnedContainerType*(t: BlockEntityType): bool =
  t in {betFurnace, betChest, betBrewingStand, betDispenser, betDropper, betHopper, betShulkerBox}

proc containerOfEntity*(be: BlockEntity): Container =
  case be.getType()
  of betFurnace: FurnaceBlockEntity(be).container
  of betChest, betShulkerBox: ChestBlockEntity(be).container
  of betBrewingStand: BrewingStandBlockEntity(be).container
  of betDispenser, betDropper: DispenserBlockEntity(be).container
  of betHopper: HopperBlockEntity(be).container
  of betCauldron: CauldronBlockEntity(be).container
  of betBeacon: BeaconBlockEntity(be).container
  else: nil

proc updatePacket*(pos: BlockPos, tag: CompoundTag): Packet =
  BlockEntityDataPacket(unk4: 2, unk8: 1, pos: pos, data: newCompoundTag(tag))

func blockStateValue*(st: BlockState, data: uint8): int32 =
  int32((uint32(data) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f)))

proc armOffset*(face: int32): BlockPos =
  PistonBlock.ARM_DIRECTION_OFFSETS[face]

proc pistonFacing*(region: BlockSource, pos: BlockPos): int32 =
  int32(int8(blockStateValue(Block.mPiston.getBlockState(BlockStateBlockStates(0xf)), region.getData(pos))))

proc sortAttachedBlocksBy*(blocks: var seq[BlockPos], offset: BlockPos, newState: int8) =
  var dir: Vec3
  construct(dir, offset)
  if newState == 3 or newState == 0:
    dir = Vec3(x: -dir.x, y: -dir.y, z: -dir.z)
  let d = dir
  stdSort(blocks, proc (a, b: BlockPos): bool =
    var v: Vec3
    construct(v, BlockPos(x: a.x -% b.x, y: a.y -% b.y, z: a.z -% b.z))
    (v.z * d.z + v.x * d.x) + v.y * d.y > 0'f32)

method getItem*(self: BlockEntityContainer, slot: int32): var ItemInstance =
  case self.owner.getType()
  of betFurnace: return FurnaceBlockEntity(self.owner).getItem(slot)
  of betBrewingStand: return BrewingStandBlockEntity(self.owner).getItem(slot)
  of betDispenser, betDropper: return DispenserBlockEntity(self.owner).getItem(slot)
  of betHopper: return HopperBlockEntity(self.owner).getItem(slot)
  of betCauldron: return CauldronBlockEntity(self.owner).getItem(slot)
  of betBeacon: return BeaconBlockEntity(self.owner).getItem(slot)
  else: return ItemInstance.EMPTY_ITEM

method setItem*(self: BlockEntityContainer, slot: int32, item: ItemInstance) =
  let o = self.owner
  case o.getType()
  of betFurnace: FurnaceBlockEntity(o).setItem(slot, item)
  of betBrewingStand: BrewingStandBlockEntity(o).setItem(slot, item)
  of betDispenser, betDropper: DispenserBlockEntity(o).setItem(slot, item)
  of betHopper: HopperBlockEntity(o).setItem(slot, item)
  of betCauldron: CauldronBlockEntity(o).setItem(slot, item)
  of betBeacon: BeaconBlockEntity(o).setItem(slot, item)
  else: discard

method removeItem*(self: BlockEntityContainer, slot: int32, count: int32) =
  let o = self.owner
  case o.getType()
  of betFurnace: FurnaceBlockEntity(o).removeItem(slot, count)
  of betBrewingStand: BrewingStandBlockEntity(o).removeItem(slot, count)
  of betDispenser, betDropper: DispenserBlockEntity(o).removeItem(slot, count)
  of betHopper: HopperBlockEntity(o).removeItem(slot, count)
  of betCauldron: CauldronBlockEntity(o).removeItem(slot, count)
  of betBeacon: BeaconBlockEntity(o).removeItem(slot, count)
  else: discard

method getContainerSize*(self: BlockEntityContainer): int32 =
  let o = self.owner
  case o.getType()
  of betFurnace: FurnaceBlockEntity(o).getContainerSize()
  of betBrewingStand: BrewingStandBlockEntity(o).getContainerSize()
  of betDispenser, betDropper: DispenserBlockEntity(o).getContainerSize()
  of betHopper: HopperBlockEntity(o).getContainerSize()
  of betCauldron: CauldronBlockEntity(o).getContainerSize()
  of betBeacon: BeaconBlockEntity(o).getContainerSize()
  else: 0

method getMaxStackSize*(self: BlockEntityContainer): int32 =
  let o = self.owner
  case o.getType()
  of betFurnace: FurnaceBlockEntity(o).getMaxStackSize()
  of betBrewingStand: BrewingStandBlockEntity(o).getMaxStackSize()
  of betDispenser, betDropper: DispenserBlockEntity(o).getMaxStackSize()
  of betHopper: HopperBlockEntity(o).getMaxStackSize()
  of betCauldron: CauldronBlockEntity(o).getMaxStackSize()
  of betBeacon: BeaconBlockEntity(o).getMaxStackSize()
  else: 0

method startOpen*(self: BlockEntityContainer, player: Player) =
  let o = self.owner
  case o.getType()
  of betFurnace: FurnaceBlockEntity(o).startOpen(player)
  of betBrewingStand: BrewingStandBlockEntity(o).startOpen(player)
  of betDispenser, betDropper: DispenserBlockEntity(o).startOpen(player)
  of betHopper: HopperBlockEntity(o).startOpen(player)
  of betCauldron: CauldronBlockEntity(o).startOpen(player)
  of betBeacon: BeaconBlockEntity(o).startOpen(player)
  else: discard

method stopOpen*(self: BlockEntityContainer, player: Player) =
  let o = self.owner
  case o.getType()
  of betFurnace: FurnaceBlockEntity(o).stopOpen(player)
  of betBrewingStand: BrewingStandBlockEntity(o).stopOpen(player)
  of betDispenser, betDropper: DispenserBlockEntity(o).stopOpen(player)
  of betHopper: HopperBlockEntity(o).stopOpen(player)
  of betCauldron: CauldronBlockEntity(o).stopOpen(player)
  of betBeacon: BeaconBlockEntity(o).stopOpen(player)
  else: discard

method canPushInItem*(self: BlockEntityContainer, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool =
  let o = self.owner
  case o.getType()
  of betFurnace: FurnaceBlockEntity(o).canPushInItem(region, slot, face, item)
  of betBrewingStand: BrewingStandBlockEntity(o).canPushInItem(region, slot, face, item)
  else: Container_canPushInItem(self, region, slot, face, item)

method canPullOutItem*(self: BlockEntityContainer, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool =
  let o = self.owner
  case o.getType()
  of betFurnace: FurnaceBlockEntity(o).canPullOutItem(region, slot, face, item)
  of betBrewingStand: BrewingStandBlockEntity(o).canPullOutItem(region, slot, face, item)
  else: Container_canPullOutItem(self, region, slot, face, item)

method getItem*(self: BlockEntityFillingContainer, slot: int32): var ItemInstance =
  return ChestBlockEntity(self.owner).getItem(slot)

method setItem*(self: BlockEntityFillingContainer, slot: int32, item: ItemInstance) =
  ChestBlockEntity(self.owner).setItem(slot, item)

method getContainerSize*(self: BlockEntityFillingContainer): int32 =
  ChestBlockEntity(self.owner).getContainerSize()

method getMaxStackSize*(self: BlockEntityFillingContainer): int32 =
  ChestBlockEntity(self.owner).getMaxStackSize()

method startOpen*(self: BlockEntityFillingContainer, player: Player) =
  ChestBlockEntity(self.owner).startOpen(player)

method stopOpen*(self: BlockEntityFillingContainer, player: Player) =
  ChestBlockEntity(self.owner).stopOpen(player)

method canPushInItem*(self: BlockEntityFillingContainer, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool =
  ChestBlockEntity(self.owner).canPushInItem(region, slot, face, item)

method canPullOutItem*(self: BlockEntityFillingContainer, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool =
  ChestBlockEntity(self.owner).canPullOutItem(region, slot, face, item)

method setContainerChanged*(self: BlockEntityFillingContainer, slot: int32) =
  ChestBlockEntity(self.owner).setContainerChanged(slot)

method addContentChangeListener*(self: BlockEntityFillingContainer, listener: ptr ContainerContentChangeListener) =
  ChestBlockEntity(self.owner).addContentChangeListener(listener)

method removeContentChangeListener*(self: BlockEntityFillingContainer, listener: ptr ContainerContentChangeListener) =
  ChestBlockEntity(self.owner).removeContentChangeListener(listener)
