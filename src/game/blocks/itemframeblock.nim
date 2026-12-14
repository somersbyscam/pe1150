import api
import game/blocks/blockstypes

proc construct(self: ItemFrameBlock, name: string, id: int32) {.impl: "itemframeblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(0xf)))
  self.setSolid(false)
  self.blockEntityType = BlockEntityType(0x11)
  self.properties = BlockProperty(0x2000000)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc getDirection(T: typedesc[ItemFrameBlock], aux: int32): int32 {.impl: "itemframeblock_getDirection".} =
  int32(stateValue(Block.mItemFrame, 0xc, uint8(aux and 0xff)))

proc getPlacementDataValue(self: ItemFrameBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "itemframeblock_getPlacementDataValue".} =
  var v = 0'i32
  case int(face)
  of 2: v = 3
  of 3: v = 2
  of 4: v = 1
  else: v = 0
  let st = self.getBlockState(BlockStateBlockStates(0xc))
  if int(face) in 2 .. 4:
    return (v shl int32((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff
  0

proc mayPlace(self: ItemFrameBlock, region: BlockSource, pos: BlockPos, face: int8): bool {.impl: "itemframeblock_mayPlace".} =
  if cast[uint8](face) < 2:
    return false
  let opp = int(Facing.OPPOSITE_FACING[int(face)])
  region.getMaterial(BlockPos(x: Facing.STEP_X[opp] + pos.x, y: pos.y, z: Facing.STEP_Z[opp] + pos.z)).isSolid()

proc getShape(self: ItemFrameBlock, direction: int32, outAABB: var AABB) {.impl: "itemframeblock_getShape".} =
  outAABB.set(0'f32, 0.125'f32, 0.125'f32, 0.0625'f32, 0.875'f32, 0.875'f32)
  if direction == 3:
    outAABB.set(0.125'f32, 0.125'f32, 0.9375'f32, 0.875'f32, 0.875'f32, 1'f32)
  elif direction == 2:
    outAABB.set(0.125'f32, 0.125'f32, 0'f32, 0.875'f32, 0.875'f32, 0.0625'f32)
  elif direction == 1:
    outAABB.set(0.9375'f32, 0.125'f32, 0.125'f32, 1'f32, 0.875'f32, 0.875'f32)

proc getVisualShape(self: ItemFrameBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "itemframeblock_getVisualShape".} =
  let d = region.getData(pos)
  bufferAABB.set(0'f32, 0.125'f32, 0.125'f32, 0.0625'f32, 0.875'f32, 0.875'f32)
  if d == 3:
    bufferAABB.set(0.125'f32, 0.125'f32, 0.9375'f32, 0.875'f32, 0.875'f32, 1'f32)
  elif d == 2:
    bufferAABB.set(0.125'f32, 0.125'f32, 0'f32, 0.875'f32, 0.875'f32, 0.0625'f32)
  elif d == 1:
    bufferAABB.set(0.9375'f32, 0.125'f32, 0.125'f32, 1'f32, 0.875'f32, 0.875'f32)
  bufferAABB

proc getAABB(self: ItemFrameBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "itemframeblock_getAABB".} =
  if not isClipping:
    return AABB.EMPTY
  let d = stateValue(self, 0xc, region.getData(pos))
  bufferAABB.set(0'f32, 0.125'f32, 0.125'f32, 0.0625'f32, 0.875'f32, 0.875'f32)
  if d == 3:
    bufferAABB.set(0.125'f32, 0.125'f32, 0.9375'f32, 0.875'f32, 0.875'f32, 1'f32)
  elif d == 2:
    bufferAABB.set(0.125'f32, 0.125'f32, 0'f32, 0.875'f32, 0.875'f32, 0.0625'f32)
  elif d == 1:
    bufferAABB.set(0.9375'f32, 0.125'f32, 0.125'f32, 1'f32, 0.875'f32, 0.875'f32)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc isInteractiveBlock(self: ItemFrameBlock): bool {.impl: "itemframeblock_isInteractiveBlock".} =
  true

proc spawnResources(self: ItemFrameBlock, region: BlockSource, pos: BlockPos, aux: int32, chance: float32, bonusLevel: int32) {.impl: "itemframeblock_spawnResources".} =
  let be = region.getBlockEntity(pos)
  if be != nil and be.isType(BlockEntityType(0x11)):
    ItemFrameBlockEntity(be).dropFramedItem(region, true)
  Block_spawnResources(self, region, pos, aux, 1.0'f32, bonusLevel)

proc getItemFrame(self: ItemFrameBlock, region: BlockSource, pos: BlockPos): ItemFrameBlockEntity {.impl: "itemframeblock_getItemFrame".} =
  let be = region.getBlockEntity(pos)
  if be != nil and be.isType(BlockEntityType(0x11)):
    return ItemFrameBlockEntity(be)
  nil

proc getResource(self: ItemFrameBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "itemframeblock_getResource".} =
  int32(Item.mItemFrame.id)

proc asItemInstance(self: ItemFrameBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "itemframeblock_asItemInstance".} =
  let be = region.getBlockEntity(pos)
  if be != nil and be.isType(BlockEntityType(0x11)):
    let framed = ItemFrameBlockEntity(be).getFramedItem()
    if not framed.isNull():
      return initItemInstance(framed)
  initItemInstance(Item.mItemFrame, 1, aux)

proc canBeSilkTouched(self: ItemFrameBlock): bool {.impl: "itemframeblock_canBeSilkTouched".} =
  false

proc playerWillDestroy(self: ItemFrameBlock, player: Player, pos: BlockPos, aux: int32): bool {.impl: "itemframeblock_playerWillDestroy".} =
  let region = player.getRegion()
  let be = region.getBlockEntity(pos)
  if be != nil and be.isType(BlockEntityType(0x11)):
    let framed = ItemFrameBlockEntity(be).getFramedItem()
    if not framed.isNull():
      ItemFrameBlockEntity(be).dropFramedItem(region, player.isSurvival())
      region.getLevel2().broadcastLevelEvent(LevelEvent(0x413), initVec3(pos), 0, nil)
      return true
  Block_playerWillDestroy(self, player, pos, aux)

proc attack(self: ItemFrameBlock, player: Player, pos: BlockPos): bool {.impl: "itemframeblock_attack".} =
  let region = player.getRegion()
  let be = region.getBlockEntity(pos)
  if be != nil and be.isType(BlockEntityType(0x11)):
    let framed = ItemFrameBlockEntity(be).getFramedItem()
    if not framed.isNull():
      ItemFrameBlockEntity(be).dropFramedItem(region, true)
      region.getLevel2().broadcastLevelEvent(LevelEvent(0x413), initVec3(pos), 0, nil)
      return false
  Block_attack(self, player, pos)

proc getIgnoresDestroyPermissions(self: ItemFrameBlock, entity: Entity, pos: BlockPos): bool {.impl: "itemframeblock_getIgnoresDestroyPermissions".} =
  let be = entity.getRegion().getBlockEntity(pos)
  if be != nil and be.isType(BlockEntityType(0x11)):
    if not ItemFrameBlockEntity(be).getFramedItem().isNull():
      return true
  false

proc onPlace(self: ItemFrameBlock, region: BlockSource, pos: BlockPos) {.impl: "itemframeblock_onPlace".} =
  Block_onPlace(self, region, pos)

proc onRemove(self: ItemFrameBlock, region: BlockSource, pos: BlockPos) {.impl: "itemframeblock_onRemove".} =
  Block_onRemove(self, region, pos)

proc neighborChanged(self: ItemFrameBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "itemframeblock_neighborChanged".} =
  let data = region.getData(pos)
  let first = stateValue(self, 0xc, data)
  let v = (uint32(uint8(first and 0xff)) shr ((1'u32 - self.getBlockState(BlockStateBlockStates(0xc)).numBits + self.getBlockState(BlockStateBlockStates(0xc)).endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - self.getBlockState(BlockStateBlockStates(0xc)).numBits) and 0x1f))
  var f = 0'i32
  if v < 4:
    f = 5 - int32(v)
  let opp = int(Facing.OPPOSITE_FACING[f])
  let p = BlockPos(x: Facing.STEP_X[opp] + pos.x, y: pos.y, z: Facing.STEP_Z[opp] + pos.z)
  if not region.getMaterial(p).isSolid():
    self.spawnResources(region, pos, int32(region.getData(pos)), 1.0'f32, 0)
    discard region.setBlock(pos, BlockID.AIR, 3)
    region.getLevel2().broadcastLevelEvent(LevelEvent(0x7d1), initVec3(pos), int32(self.blockId.value), nil)

proc getFacingID(self: ItemFrameBlock, aux: int32): int32 {.impl: "itemframeblock_getFacingID".} =
  let v = stateValue(self, 0xc, uint8(aux and 0xff))
  if v < 4: 5 - int32(v) else: 0

proc hasComparatorSignal(self: ItemFrameBlock): bool {.impl: "itemframeblock_hasComparatorSignal".} =
  true

proc getComparatorSignal(self: ItemFrameBlock, region: BlockSource, pos: BlockPos, face: int8, aux: int32): int32 {.impl: "itemframeblock_getComparatorSignal".} =
  let st = self.getBlockState(BlockStateBlockStates(0xc))
  let v = (uint32(uint8(stateValue(self, 0xc, uint8(aux and 0xff)) and 0xff)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))
  var f = 0'i32
  if v < 4:
    f = 5 - int32(v)
  if f == int32(face):
    let be = region.getBlockEntity(pos)
    if be != nil and be.isType(BlockEntityType(0x11)):
      let framed = ItemFrameBlockEntity(be).getFramedItem()
      if not framed.isNull():
        let s = int32(uint32(ItemFrameBlockEntity(be).getRotation()) and 0xff) + 1
        if Redstone.SIGNAL_MAX < s:
          return Redstone.SIGNAL_MAX
        return s
  Block_getComparatorSignal(self, region, pos, face, aux)

proc use(self: ItemFrameBlock, player: Player, pos: BlockPos): bool {.impl: "itemframeblock_use".} =
  let region = player.getRegion()
  let be = region.getBlockEntity(pos)
  if be != nil and be.isType(BlockEntityType(0x11)):
    let frame = ItemFrameBlockEntity(be)
    if not frame.getFramedItem().isNull():
      if not region.getLevel2().isClientSide():
        frame.rotateFramedItem()
        region.getLevel2().broadcastLevelEvent(LevelEvent(0x414), initVec3(pos), 0, nil)
    else:
      var item = initItemInstance(player.getSelectedItem()[])
      if item.valid and item.item != nil:
        if not item.isNull():
          if not region.getLevel2().isClientSide():
            frame.setItem(region, item)
            region.getLevel2().broadcastLevelEvent(LevelEvent(0x410), initVec3(pos), 0, nil)
            self.checkAchievements(player, pos)
          if not player.abilities.getBool(Abilities.INSTABUILD):
            item.remove(1)
            player.setSelectedItem(item)
  true

proc checkAchievements(self: ItemFrameBlock, player: Player, pos: BlockPos) {.impl: "itemframeblock_checkAchievements".} =
  let be = player.getRegion().getBlockEntity(pos)
  if be != nil and be.isType(BlockEntityType(0x11)):
    let framed = initItemInstance(ItemFrameBlockEntity(be).getFramedItem())
    if framed.item == Item.mFilledMap:
      var maps = newSeq[MapItemSavedData](25)
      let found = self.addMapCollection(maps, pos, player.getRegion())
      if 8 < found:
        for i in 0 ..< maps.len:
          if maps[i] != nil and not maps[i].isFullyExplored():
            maps[i] = nil
        var row = 0
        while row < 3:
          var run = 0'i32
          var col = 0
          while col < 5:
            let base = row * 5 + col
            var chain = 0'i32
            let cur = maps[base]
            if cur != nil and (1 < run or 3 < col or (maps[base + 1] != nil and cur.isAdjacent(maps[base + 1], 5))):
              let below = maps[base + 5]
              var count = 0'u32
              if below != nil:
                let adj = cur.isAdjacent(below, 3)
                count = uint32(adj)
                if adj and maps[base + 10] != nil:
                  let adj2 = maps[base + 5].isAdjacent(maps[base + 10], 3)
                  chain = run
                  if not adj:
                    chain = 0
                  if not adj2:
                    chain = 0
                  count = count + uint32(adj2)
              chain = int32(1 < count) + chain
              if 2 < chain:
                player.sendEventPacket(newEventPacket(player, MinecraftEventingAchievementIds(0x32), true))
                return
            run = chain
            inc col
          inc row

proc addMapCollection(self: ItemFrameBlock, maps: var seq[MapItemSavedData], pos: BlockPos, region: BlockSource): int32 {.impl: "itemframeblock_addMapCollection".} =
  let st = self.getBlockState(BlockStateBlockStates(0xc))
  let first = stateValue(self, 0xc, region.getData(pos))
  let v = (uint32(uint8(first and 0xff)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))
  var u = 0xfffffffe'u32
  if v < 4:
    u = 3'u32 - v
  var dx = 0'i32
  var dz = 0'i32
  if u < 4:
    const tx = [0'i32, 0, 1, -1]
    const tz = [-1'i32, 1, 0, 0]
    dx = tx[int(u)]
    dz = tz[int(u)]
  var index = 0
  var count = 0'i32
  template visit(p: BlockPos) =
    let be = region.getBlockEntity(p)
    if be != nil and be.isType(BlockEntityType(0x11)):
      let framed = initItemInstance(ItemFrameBlockEntity(be).getFramedItem())
      if framed.item == Item.mFilledMap:
        maps[index] = MapItem.getSavedData(MapItem.getMapId(framed), region.getLevel())
        inc count
    inc index
  var y = 2'i32
  while true:
    visit(BlockPos(x: pos.x + dz * -2, y: pos.y + y, z: pos.z + dx * -2))
    visit(BlockPos(x: pos.x - dz, y: pos.y + y, z: pos.z - dx))
    visit(BlockPos(x: pos.x, y: pos.y + y, z: pos.z))
    visit(BlockPos(x: pos.x + dz, y: pos.y + y, z: pos.z + dx))
    visit(BlockPos(x: pos.x + dz * 2, y: pos.y + y, z: pos.z + dx * 2))
    dec y
    if y < -2:
      return count

proc destruct(self: ItemFrameBlock) {.impl: "itemframeblock_destruct".} =
  Block_destruct(self)
