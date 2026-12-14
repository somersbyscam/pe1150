import api
import game/blocks/blockstypes

proc construct(self: CommandBlock, name: string, id: int32, mode: CommandBlockMode) {.impl: "commandblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(4)))
  self.mode = mode
  self.blockEntityType = BlockEntityType(0x1a)
  if uint8(int32(mode) and 0xff) < 3:
    CommandBlock.mCBModeMap[int32(mode)] = id

proc isCmdEntity(be: BlockEntity): bool =
  be != nil and be.isType(BlockEntityType(0x1a))

proc updateBlock(self: CommandBlock, region: BlockSource, pos: BlockPos, mode: CommandBlockMode, conditional: bool) {.impl: "commandblock_updateBlock".} =
  let be = region.getBlockEntity(pos)
  if isCmdEntity(be):
    let full = region.getBlockAndData(pos)
    let newId = uint8(CommandBlock.mCBModeMap[int(uint8(int32(mode) and 0xff))] and 0xff)
    let data = stateWith(Block.mBlocks[newId], 6, full.data, uint32(conditional))
    if full.id.value != newId or full.data != data:
      discard region.setBlockAndData(pos, FullBlock(id: BlockID(value: newId), data: data), 3, nil)

proc getMode(self: CommandBlock): CommandBlockMode {.impl: "commandblock_getMode".} =
  self.mode

proc isCommandBlockType(self: CommandBlock, id: BlockID): bool {.impl: "commandblock_isCommandBlockType".} =
  id.value == Block.mCommandBlock.blockId.value or id.value == Block.mChainCommandBlock.blockId.value or
    id.value == Block.mRepeatingCommandBlock.blockId.value

proc use(self: CommandBlock, player: Player, pos: BlockPos): bool {.impl: "commandblock_use".} =
  if not player.getLevel().isClientSide():
    let be = player.getRegion().getBlockEntity(pos)
    if isCmdEntity(be):
      if player.canUseCommandBlocks():
        player.openCommandBlock(be.getPosition())
  true

proc isInteractiveBlock(self: CommandBlock): bool {.impl: "commandblock_isInteractiveBlock".} =
  true

proc onPlace(self: CommandBlock, region: BlockSource, pos: BlockPos) {.impl: "commandblock_onPlace".} =
  Block_onPlace(self, region, pos)
  self.installCircuit(region, pos, false)

proc installCircuit(self: CommandBlock, region: BlockSource, pos: BlockPos, loading: bool) {.impl: "commandblock_installCircuit".} =
  if not region.getLevel2().isClientSide():
    let data = region.getData(pos)
    let face = stateValue(self, 0xf, data)
    let system = region.getDimension2().getCircuitSystem()
    let c = createCircuit(system, pos, region, cast[int8](uint8(face)), ConsumerComponent, newConsumerComponent(), 0x43534343'u64)
    if c != nil:
      c.propagatePower = true

proc onLoaded(self: CommandBlock, region: BlockSource, pos: BlockPos) {.impl: "commandblock_onLoaded".} =
  self.installCircuit(region, pos, false)

proc getPlacementDataValue(self: CommandBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "commandblock_getPlacementDataValue".} =
  let ep = entity.getPos()
  if absw(ftoi(ep.x) -% pos.x) < 2 and absw(ftoi(ep.z) -% pos.z) < 2:
    let d = (float64(ep.y) + 1.82'f64) - float64(entity.heightOffset)
    if 2.0'f64 < d - float64(pos.y):
      return 1
    if 0.0'f64 < float64(pos.y) - d:
      return 0
  facingPlacementData(self, entity)

proc getMappedFace(self: CommandBlock, face: int8, aux: int32): int32 {.impl: "commandblock_getMappedFace".} =
  let a = uint8(aux and 0xff)
  let dir = stateValue(self, 0xf, a)
  let base = if stateValue(self, 6, a) == 0: 5'i32 else: 1'i32
  proc pick(f, front, back: int8): int32 =
    if face == front: 2
    elif face == back: 3
    else: base
  case dir
  of 0, 6: pick(face, 0, 1)
  of 1, 7: pick(face, 1, 0)
  of 2: pick(face, 2, 3)
  of 3: pick(face, 3, 2)
  of 4: pick(face, 4, 5)
  of 5: pick(face, 5, 4)
  else: base

proc getFacingDirection(self: CommandBlock, aux: uint8): int32 {.impl: "commandblock_getFacingDirection".} =
  int32(cast[int8](uint8(stateValue(self, 0xf, aux))))

proc getConditionalMode(self: CommandBlock, aux: int32): bool {.impl: "commandblock_getConditionalMode".} =
  stateValue(self, 6, uint8(aux and 0xff)) != 0

proc neighborChanged(self: CommandBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "commandblock_neighborChanged".} =
  if not self.canSurvive(region, pos):
    discard self.popResource(region, pos, self.asItemInstance(region, pos, int32(region.getData(pos))))
    discard region.removeBlock(pos)

proc tick(self: CommandBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "commandblock_tick".} =
  if region.getLevel2().isClientSide():
    return
  let be = region.getBlockEntity(pos)
  if not isCmdEntity(be):
    return
  let cb = CommandBlockEntity(be)
  let mode = self.mode
  let len = cb.getCommand().len
  var cond = true
  if cb.getConditionalMode(region):
    cond = self.isConditionMet(region, pos)
  let met = cb.getConditionMet()
  var success = false
  if len != 0 and int32(mode) != 2 and met:
    cb.performCommand(region)
    success = true
  if cb.getPowered() or cb.isAutomatic():
    if len != 0 and int32(mode) == 2 and cond:
      cb.performCommand(region)
      success = true
    if int32(mode) == 1:
      region.getTickQueue(pos)[].add(region, pos, self.blockId, 1, 0)
      if cond:
        self.triggerSequence(region, pos)
  if not success:
    cb.setSuccessCount(0)
  cb.setConditionMet(cond)

proc getEntity(self: CommandBlock, region: BlockSource, pos: BlockPos): BlockEntity {.impl: "commandblock_getEntity".} =
  let be = region.getBlockEntity(pos)
  if isCmdEntity(be):
    return be
  nil

proc isConditionMet(self: CommandBlock, region: BlockSource, pos: BlockPos): bool {.impl: "commandblock_isConditionMet".} =
  let full = region.getBlockAndData(pos)
  let dir = stateValue(self, 0xf, full.data)
  let n = pos.neighbor(Facing.OPPOSITE_FACING[int(dir and 7)])
  let nf = region.getBlockAndData(n)
  if nf.id.value == Block.mCommandBlock.blockId.value or nf.id.value == Block.mChainCommandBlock.blockId.value or
      nf.id.value == Block.mRepeatingCommandBlock.blockId.value:
    let be = region.getBlockEntity(n)
    if be == nil:
      return false
    if not be.isType(BlockEntityType(0x1a)):
      return false
    return 0 < CommandBlockEntity(be).getSuccessCount()
  false

proc getTickDelay(self: CommandBlock): int32 {.impl: "commandblock_getTickDelay".} =
  1

proc triggerSequence(self: CommandBlock, region: BlockSource, pos: BlockPos) {.impl: "commandblock_triggerSequence".} =
  var data = region.getBlockAndData(pos).data
  if uint8(self.mode) < 2:
    var n = pos.neighbor(cast[int8](uint8(stateValue(self, 0xf, data))))
    var be = region.getBlockEntity(n)
    if be != nil and be.isType(BlockEntityType(0x1a)):
      var order = 1'i32
      while true:
        let full = region.getBlockAndData(n)
        data = full.data
        if int32(CommandBlockEntity(be).getMode(region)) != 2:
          break
        if region.getTickQueue(n)[].hasTickNextTick(n, full.id):
          return
        region.getTickQueue(pos)[].add(region, n, region.getBlockID(n), 1, order)
        n = n.neighbor(cast[int8](uint8(stateValue(self, 0xf, data))))
        be = region.getBlockEntity(n)
        if be == nil:
          return
        let isCmd = be.isType(BlockEntityType(0x1a))
        inc order
        if not isCmd:
          return

proc getConditionalMode(self: CommandBlock, region: BlockSource, pos: BlockPos): bool {.impl: "commandblock_getConditionalModeV2".} =
  stateValue(self, 6, region.getBlockAndData(pos).data) != 0

proc asItemInstance(self: CommandBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "commandblock_asItemInstance".} =
  if uint8(self.mode) == 2:
    initItemInstance(Block.mChainCommandBlock)
  elif uint8(self.mode) == 1:
    initItemInstance(Block.mRepeatingCommandBlock)
  else:
    initItemInstance(Block.mCommandBlock)

proc canBeSilkTouched(self: CommandBlock): bool {.impl: "commandblock_canBeSilkTouched".} =
  false

proc getVariant(self: CommandBlock, aux: int32): int32 {.impl: "commandblock_getVariant".} =
  int32(stateValue(self, 6, uint8(aux and 0xff)) != 0)

proc onRedstoneUpdate(self: CommandBlock, region: BlockSource, pos: BlockPos, strength: int32, isFirstTime: bool) {.impl: "commandblock_onRedstoneUpdate".} =
  if not region.getLevel2().isClientSide():
    let be = region.getBlockEntity(pos)
    if isCmdEntity(be):
      let cb = CommandBlockEntity(be)
      let mode = self.mode
      let powered = cb.getPowered()
      let auto = cb.isAutomatic()
      if not powered and 0 < strength:
        cb.setPowered(true)
        if int32(mode) != 2 and not auto:
          let full = region.getBlockAndData(pos)
          var cond = true
          if stateValue(self, 6, full.data) != 0:
            cond = self.isConditionMet(region, pos)
          cb.setConditionMet(cond)
          region.getTickQueue(pos)[].add(region, pos, self.blockId, 1, 0)
          if cond:
            self.triggerSequence(region, pos)
      elif strength < 1 and powered:
        cb.setPowered(false)

proc hasComparatorSignal(self: CommandBlock): bool {.impl: "commandblock_hasComparatorSignal".} =
  true

proc getComparatorSignal(self: CommandBlock, region: BlockSource, pos: BlockPos, face: int8, aux: int32): int32 {.impl: "commandblock_getComparatorSignal".} =
  let be = region.getBlockEntity(pos)
  if not isCmdEntity(be):
    return Block_getComparatorSignal(self, region, pos, face, aux)
  CommandBlockEntity(be).getSuccessCount()

proc destruct(self: CommandBlock) {.impl: "commandblock_destruct".} =
  Block_destruct(self)
