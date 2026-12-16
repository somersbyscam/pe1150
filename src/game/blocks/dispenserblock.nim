import api
import game/blocks/blockstypes

proc construct(self: DispenserBlock, name: string, id: int32) {.impl: "dispenserblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(3)))
  self.blockEntityType = BlockEntityType(0xd)

proc getVariant(self: DispenserBlock, aux: int32): int32 {.impl: "dispenserblock_getVariant".} =
  int32((stateValue(self, 0xf, uint8(aux and 0xff)) or 1) == 1)

proc getMappedFace(self: DispenserBlock, face: int8, aux: int32): int32 {.impl: "dispenserblock_getMappedFace".} =
  let v = stateValue(self, 0xf, uint8(aux and 0xff))
  let v3 = v or 1
  if int32(face) == int32(v):
    if v3 != 1: 3 else: 5
  else:
    if 1 < cast[uint8](face): int32(v3 != 1) + 1 else: 1

proc getPlacementDataValue(self: DispenserBlock, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3, itemValue: int32): int32 {.impl: "dispenserblock_getPlacementDataValue".} =
  int32(Block.getPlacementFacingAll(entity, pos, 0.0'f32))

proc onPlace(self: DispenserBlock, region: BlockSource, pos: BlockPos) {.impl: "dispenserblock_onPlace".} =
  Block_onPlace(self, region, pos)
  self.onLoaded(region, pos)

proc onLoaded(self: DispenserBlock, region: BlockSource, pos: BlockPos) {.impl: "dispenserblock_onLoaded".} =
  if not region.getLevel2().isClientSide():
    let system = region.getDimension2().getCircuitSystem()
    let c = createCircuit(system, pos, region, 0'i8, ConsumerComponent, newConsumerComponent(), 0x43534343'u64)
    if c != nil:
      c.propagatePower = true
      c.acceptHalfPulse = true

proc onRemove(self: DispenserBlock, region: BlockSource, pos: BlockPos) {.impl: "dispenserblock_onRemove".} =
  if not region.getLevel2().isClientSide():
    let be = region.getBlockEntity(pos)
    if be != nil:
      let container = DispenserBlockEntity(be).container
      let random = addr region.getLevel2().getRandom()
      let size = container.getContainerSize()
      if 0 < size:
        var i = 0'i32
        while true:
          var item = initItemInstance(container.getItem(i))
          if item.valid and item.item != nil and not item.isNull():
            let u1 = random[].genrand_int32()
            let u2 = random[].genrand_int32()
            let u3 = random[].genrand_int32()
            if item.count != 0:
              while true:
                var n = random[].genrand_int32() mod 21'u32 + 10'u32
                if uint32(item.count) < n:
                  n = uint32(item.count)
                var drop = initItemInstance(item)
                let mx = uint32(drop.getMaxStackSize())
                drop.count = uint8(mx)
                if (n and 0xff) <= mx:
                  drop.count = uint8(n and 0xff)
                let rest = (uint32(item.count) - n) and 0xff
                let mx2 = uint32(item.getMaxStackSize())
                item.count = uint8(mx2)
                if rest <= mx2:
                  item.count = uint8(rest)
                let base = initVec3(pos)
                let at = Vec3(x: base.x + (float32(float64(u1) * 2.3283064365386963e-10) * 0.8'f32 + 0.1'f32),
                  y: base.y + (float32(float64(u2) * 2.3283064365386963e-10) * 0.8'f32 + 0.1'f32),
                  z: base.z + (float32(float64(u3) * 2.3283064365386963e-10) * 0.8'f32 + 0.1'f32))
                let ent = region.getLevel2().getSpawner()[].spawnItem(region, drop, nil, at, 10)
                if ent == nil: break
                let g = random[].nextGaussianVec3()
                ent.velocity.x = g.x * 0.05'f32
                ent.velocity.y = g.y * 0.05'f32 + 0.2'f32
                ent.velocity.z = g.z * 0.05'f32
                if item.count == 0:
                  break
          inc i
          if not (i < container.getContainerSize()):
            break
    region.getDimension2().getCircuitSystem()[].removeComponents(pos)
  Block_onRemove(self, region, pos)

proc use(self: DispenserBlock, player: Player, pos: BlockPos): bool {.impl: "dispenserblock_use".} =
  if not player.getLevel().isClientSide():
    let be = player.getRegion().getBlockEntity(pos)
    if be != nil:
      if int32(self.blockEntityType) == int32(be.getType()):
        player.openDispenser(pos, int32(self.blockEntityType) == 0xd)
      else:
        discard be.getType()
        discard player.getRegion().removeBlock(pos)
  true

proc isInteractiveBlock(self: DispenserBlock): bool {.impl: "dispenserblock_isInteractiveBlock".} =
  true

proc getResource(self: DispenserBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "dispenserblock_getResource".} =
  int32(Block.mDispenser.blockId.value)

proc getSpawnResourcesAuxValue(self: DispenserBlock, aux: uint8): uint8 {.impl: "dispenserblock_getSpawnResourcesAuxValue".} =
  3

proc asItemInstance(self: DispenserBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "dispenserblock_asItemInstance".} =
  initItemInstance(Block.mDispenser, 1, 3)

proc getSilkTouchItemInstance(self: DispenserBlock, aux: uint8): ItemInstance {.impl: "dispenserblock_getSilkTouchItemInstance".} =
  initItemInstance(Block.mDispenser, 1, 3)

proc onRedstoneUpdate(self: DispenserBlock, region: BlockSource, pos: BlockPos, strength: int32, isFirstTime: bool) {.impl: "dispenserblock_onRedstoneUpdate".} =
  if not region.getLevel2().isClientSide():
    let full = region.getBlockAndData(pos)
    let none = Redstone.SIGNAL_NONE
    let triggered = stateBool(self, 0x26, full.data)
    if not triggered and none < strength:
      region.getTickQueue(pos)[].add(region, pos, self.blockId, self.getTickDelay(), 0)
      let st = self.getBlockState(BlockStateBlockStates(0x26))
      let d = uint8(not st.getMask() and uint32(full.data) and 0xff) or blockStateShift(st, 1)
      discard region.setBlockAndDataNoUpdate(pos.x, pos.y, pos.z, FullBlock(id: full.id, data: d))
    elif strength <= none and triggered:
      let st = self.getBlockState(BlockStateBlockStates(0x26))
      discard region.setBlockAndData(pos, FullBlock(id: full.id, data: uint8(not st.getMask() and uint32(full.data) and 0xff)), 4, nil)

proc hasComparatorSignal(self: DispenserBlock): bool {.impl: "dispenserblock_hasComparatorSignal".} =
  true

proc getComparatorSignal(self: DispenserBlock, region: BlockSource, pos: BlockPos, face: int8, aux: int32): int32 {.impl: "dispenserblock_getComparatorSignal".} =
  let be = region.getBlockEntity(pos)
  if be == nil:
    return Block_getComparatorSignal(self, region, pos, face, aux)
  DispenserBlockEntity(be).container.getRedstoneSignalFromContainer()

proc tick(self: DispenserBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "dispenserblock_tick".} =
  if not region.getLevel2().isClientSide():
    self.dispenseFrom(region, pos)

proc getTickDelay(self: DispenserBlock): int32 {.impl: "dispenserblock_getTickDelay".} =
  4

proc tryEjectFromSlot*(region: BlockSource, pos: Vec3, face: int8, item: ItemInstance,
    container: Container, slot: int32): bool {.raises: [].}

proc dispenseFrom(self: DispenserBlock, region: BlockSource, pos: BlockPos) {.impl: "dispenserblock_dispenseFrom".} =
  let be = region.getBlockEntity(pos)
  if be != nil:
    let dbe = DispenserBlockEntity(be)
    let slot = dbe.getRandomSlot()
    if slot < 0:
      region.getLevel2().broadcastLevelEvent(LevelEvent(0x3e9), initVec3(pos), 0x4b0, nil)
    else:
      let item = dbe.getItem(slot)
      if item.valid and item.item != nil and not item.isNull():
        let at = self.getDispensePosition(region, initVec3(pos))
        let dir = int32(Facing.DIRECTIONS[int(stateValue(self, 0xf, region.getData(pos)) mod 6)])
        var handled: bool
        if item.blockObj == nil:
          handled = item.item.dispense(region, dbe.container, slot, at, int8(dir))
        else:
          handled = item.blockObj.dispense(region, dbe.container, slot, at, int8(dir))
        if not handled and not tryEjectFromSlot(region, at, int8(dir), item, dbe.container, slot):
          return
        region.getLevel2().broadcastLevelEvent(LevelEvent(2000), at, Facing.STEP_X[dir] + 4 + Facing.STEP_Z[dir] * 3, nil)
        dbe.setChanged()
        dbe.container.setContainerChanged(slot)

proc getDispensePosition(self: DispenserBlock, region: BlockSource, pos: Vec3): Vec3 {.impl: "dispenserblock_getDispensePosition".} =
  let dir = Facing.DIRECTIONS[int(stateValue(self, 0xf, region.getData(initBlockPos(pos))) mod 6)]
  let k = 0.7'f32
  let fx = if dir != 4: (if dir == 5: 1'f32 else: 0'f32) * k else: -0.7'f32
  let fy = if dir != 0: (if dir == 1: 1'f32 else: 0'f32) * k else: -0.7'f32
  let fz = if dir != 2: (if dir == 3: 1'f32 else: 0'f32) * k else: -0.7'f32
  let ny = pos.y + 0.3'f32
  let nz = 0.5'f32 + pos.z
  Vec3(x: pos.x + 0.5'f32 + fx, y: ny + fy, z: nz + fz)

proc getFacing(self: DispenserBlock, aux: int32): int32 {.impl: "dispenserblock_getFacing".} =
  int32(Facing.DIRECTIONS[int(stateValue(self, 0xf, uint8(aux and 0xff)) mod 6)])

proc tryEjectItem(region: BlockSource, pos: Vec3, face: int8, item: ItemInstance): bool =
  let f = int(cast[uint8](face))
  let offY = if uint32(int32(face)) < 2: -0.125'f32 else: -0.15625'f32
  var copy = initItemInstance(item)
  copy.count = uint8(copy.getMaxStackSize() != 0)
  let level = region.getLevel2()
  let at = Vec3(x: 0'f32 + pos.x, y: (offY + 0'f32) + pos.y, z: 0'f32 + pos.z)
  let ent = level.getSpawner()[].spawnItem(region, copy, nil, at, 0)
  if ent == nil: return false
  let r = randUnit(level.getRandom())
  let speed = r * 0.1'f32 + 0.2'f32
  let vx = float32(Facing.STEP_X[f]) * speed
  let vz = speed * float32(Facing.STEP_Z[f])
  let g = level.getRandom().nextGaussianVec3()
  ent.velocity.x = g.x * 0.044999998'f32 + vx
  ent.velocity.y = g.y * 0.044999998'f32 + 0.2'f32
  ent.velocity.z = g.z * 0.044999998'f32 + vz
  result = true

proc tryEjectFromSlot*(region: BlockSource, pos: Vec3, face: int8, item: ItemInstance,
    container: Container, slot: int32): bool =
  if not tryEjectItem(region, pos, face, item): return false
  container.removeItem(slot, 1)
  region.getLevel2().broadcastLevelEvent(LevelEvent(1000), pos, 1000, nil)
  result = true

proc ejectItem(self: DispenserBlock, region: BlockSource, pos: Vec3, face: int8, item: ItemInstance, container: Container, slot: int32) {.impl: "dispenserblock_ejectItem".} =
  discard tryEjectFromSlot(region, pos, face, item, container, slot)

proc ejectItem(T: typedesc[DispenserBlock], region: BlockSource, pos: Vec3, face: int8, item: ItemInstance) {.impl: "dispenserblock_ejectItemV2".} =
  discard tryEjectItem(region, pos, face, item)

proc recalcLockDir(self: DispenserBlock, region: BlockSource, pos: BlockPos) {.impl: "dispenserblock_recalcLockDir".} =
  if not region.getLevel2().isClientSide():
    let full = region.getBlockAndData(pos)
    let c3 = region.isSolidBlockingBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1))
    let c4 = region.isSolidBlockingBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1))
    let c5 = region.isSolidBlockingBlock(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z))
    let c6 = region.isSolidBlockingBlock(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z))
    var v9 = 3'u32
    if not c3:
      v9 = uint32(full.data)
    if c4:
      v9 = uint32(full.data)
    var v8 = 2'u32
    if not c5:
      v8 = uint32(c6) * 3 + 2
    var v10 = 4'u32
    if not c5:
      v10 = v8
    if c6:
      v10 = v8
    let first = v10
    var w8 = v9
    if not c5:
      w8 = v10
    if not c6:
      w8 = v9
    var w9 = w8
    if not c3:
      w9 = v10
    if not c4:
      w9 = w8
    if c6:
      v10 = w9
    if not c5:
      v10 = w9
    discard first
    let st = self.getBlockState(BlockStateBlockStates(0xf))
    let d = uint8(not st.getMask() and uint32(full.data) and 0xff) or uint8((v10 shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff)
    discard region.setBlockAndData(pos, FullBlock(id: full.id, data: d), 2, nil)

proc destruct(self: DispenserBlock) {.impl: "dispenserblock_destruct".} =
  Block_destruct(self)
