import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc getPlacementDataValue(self: StairBlock, a0: Entity, a1: BlockPos, a2: int8, a3: Vec3, a4: int32): int32 {.impl: "stairblock_getPlacementDataValue".} =
  var upside = self.getBlockState(BlockStateBlockStates(0x28)).getBool(uint8(a4 and 0xff))
  if a2 == 0 or (a2 != 1 and not (0.5'f32 >= a3.y)):
    upside = true
  let up = self.getBlockState(BlockStateBlockStates(0x28))
  var r = uint32(upside) shl ((up.endBit + 1 - up.numBits) and 0x1f)
  let dirState = self.getBlockState(BlockStateBlockStates(0xc))
  let shift = (dirState.endBit + 1 - dirState.numBits) and 0x1f
  let f = a0.getRotation().y * 0.011111111'f32 + 0.5'f32
  var t = ftoi(f)
  if float32(t) > f:
    t = t -% 1
  let quadrant = t and 3
  if quadrant == 3:
    r = (dirState.getMask() xor 0xff'u32) and r
  else:
    let dir = if quadrant == 1: 1'u32 elif quadrant == 2: 3'u32 else: 2'u32
    r = (r and not dirState.getMask() and 0xff'u32) or (dir shl shift)
  int32(r and 0xff)

proc isUpsideDown(self: StairBlock, a0: uint8): bool {.impl: "stairblock_isUpsideDown".} =
  self.getBlockState(BlockStateBlockStates(0x28)).getBool(a0)

proc construct(self: StairBlock, name: string, id: int32, a2: Block, a3: int32) {.impl: "stairblock_construct".} =
  construct(Block(self), name, id, a2.material)
  self.base = a2
  discard Block_setDestroyTime(self, a2.getDestroySpeed())
  discard self.setExplodeable(a2.getExplosionResistance(nil) * 0.33333334'f32)
  discard self.setLightBlock(Brightness.MAX)
  self.setSolid(false)
  self.setPushesOutItems(true)
  self.renderLayer = a2.getRenderLayer()
  self.properties = BlockProperty(1)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc clip(self: StairBlock, region: BlockSource, pos: BlockPos, a: Vec3, b: Vec3, isClipping: bool, clipData: int32): HitResult {.impl: "stairblock_clip".} =
  var hits: array[8, HitResult]
  let data = region.getData(pos)
  let variant = int(stateGet(self.getBlockState(BlockStateBlockStates(0xc)), data)) + int(self.getBlockState(BlockStateBlockStates(0x28)).getBool(data)) * 4
  for i in 0 ..< 8:
    hits[i] = Block_clip(self, region, pos, a, b, true, int32(i))
  let dead = StairBlock.DEAD_SPACES[variant]
  hits[dead[0]] = initHitResult(b)
  hits[dead[1]] = initHitResult(b)
  var best = -1
  var farthest = 0'f32
  for i in 0 ..< 8:
    if (int32(hits[i].kind) and not 1'i32) != 2:
      let dx = b.x - hits[i].pos.x
      let dy = b.y - hits[i].pos.y
      let dz = b.z - hits[i].pos.z
      let d = dz * dz + dx * dx + dy * dy
      if farthest < d:
        best = i
      if not (farthest > d):
        farthest = d
  if best < 0:
    return initHitResult(b)
  initHitResult(hits[best])

proc getDirection(self: StairBlock, a0: uint8): uint32 {.impl: "stairblock_getDirection".} =
  stateGet(self.getBlockState(BlockStateBlockStates(0xc)), a0)

proc getAABB(self: StairBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "stairblock_getAABB".} =
  var x0, y0, z0, x1, y1, z1: float32
  if isClipping:
    let c = clipData
    let c2 = c + int32((uint32(c shr 31) shr 30))
    x0 = float32(c mod 2) * 0.5'f32
    let half = c div 2
    y0 = float32(half - ((half - ((c - (c shr 31)) shr 31)) and not 1'i32)) * 0.5'f32
    let q = c2 shr 2
    z0 = float32(q - ((q - (c2 shr 31)) and not 1'i32)) * 0.5'f32
    x1 = x0 + 0.5'f32
    y1 = y0 + 0.5'f32
    z1 = 0.5'f32 + z0
  else:
    x0 = 0'f32
    y0 = 0'f32
    z0 = 0'f32
    x1 = 1'f32
    y1 = 1'f32
    z1 = 1'f32
  bufferAABB.set(x0, y0, z0, x1, y1, z1)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc setBaseShape(self: StairBlock, region: BlockSource, pos: BlockPos, shape: var AABB, a3: bool) {.impl: "stairblock_setBaseShape".} =
  let data = region.getData(pos)
  var y0 = 0'f32
  var y1 = 0.5'f32
  if self.getBlockState(BlockStateBlockStates(0x28)).getBool(data):
    y0 = 0.5'f32
    y1 = 1'f32
  shape.set(0'f32, y0, 0'f32, 1'f32, y1, 1'f32)
  if a3:
    let s = StairBlock.SIZE_OFFSET
    shape = shape.shrink(Vec3(x: s, y: s, z: s))
    shape.expand(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))

proc shapeZFightShrink(self: StairBlock, shape: var AABB) {.impl: "stairblock_shapeZFightShrink".} =
  let s = StairBlock.SIZE_OFFSET
  shape = shape.shrink(Vec3(x: s, y: s, z: s))
  shape.expand(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))

proc isStairs(T: typedesc[StairBlock], a0: int32): bool {.impl: "stairblock_isStairs".} =
  if a0 < 1:
    return false
  Block.mBlocks[a0].isStairBlock()

proc isStairBlock(self: StairBlock): bool {.impl: "stairblock_isStairBlock".} =
  true

proc setStepShape(self: StairBlock, region: BlockSource, pos: BlockPos, shape: var AABB, a3: bool): bool {.impl: "stairblock_setStepShape".} =
  let data = region.getData(pos)
  let dir = stateGet(self.getBlockState(BlockStateBlockStates(0xc)), data)
  let upside = self.getBlockState(BlockStateBlockStates(0x28)).getBool(data)
  let y1 = if upside: 0.5'f32 else: 1'f32
  let y0 = if upside: 0'f32 else: 0.5'f32
  var x0 = 0'f32
  var z0 = 0'f32
  var x1 = 1'f32
  var z1 = 1'f32
  var res = true
  var front: BlockPos
  if dir == 2:
    front = BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)
    z0 = 0.5'f32
  elif dir == 1:
    front = BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)
    x1 = 0.5'f32
  elif dir != 0:
    front = BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)
    z1 = 0.5'f32
  else:
    front = BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)
    x0 = 0.5'f32
  let n = region.getBlockAndData(front)
  if n.id.value != 0 and Block.mBlocks[n.id.value].isStairBlock() and
      upside == self.getBlockState(BlockStateBlockStates(0x28)).getBool(n.data):
    let ndir = stateGet(self.getBlockState(BlockStateBlockStates(0xc)), n.data)
    if dir == 2 or (dir != 1 and dir != 0):
      if ndir == 0:
        res = self.isLockAttached(region, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z), int32(data))
        x0 = if res: 0'f32 else: 0.5'f32
      elif ndir == 1:
        res = self.isLockAttached(region, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), int32(data))
        x1 = if res: 1'f32 else: 0.5'f32
    else:
      if ndir == 2:
        res = self.isLockAttached(region, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1), int32(data))
        z0 = if res: 0'f32 else: 0.5'f32
      elif ndir == 3:
        res = self.isLockAttached(region, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), int32(data))
        z1 = if res: 1'f32 else: 0.5'f32
  shape.set(x0, y0, z0, x1, y1, z1)
  if a3:
    let s = StairBlock.SIZE_OFFSET
    shape = shape.shrink(Vec3(x: s, y: s, z: s))
    shape.expand(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
  res

proc isLockAttached(self: StairBlock, region: BlockSource, pos: BlockPos, a2: int32): bool {.impl: "stairblock_isLockAttached".} =
  let fb = region.getBlockAndData(pos)
  if int32(fb.data) == a2:
    if fb.id.value == 0:
      return false
    return Block.mBlocks[fb.id.value].isStairBlock()
  false

proc setInnerPieceShape(self: StairBlock, region: BlockSource, pos: BlockPos, shape: var AABB, a3: bool): bool {.impl: "stairblock_setInnerPieceShape".} =
  let data = region.getData(pos)
  let dir = stateGet(self.getBlockState(BlockStateBlockStates(0xc)), data)
  let upside = self.getBlockState(BlockStateBlockStates(0x28)).getBool(data)
  let y1 = if upside: 0.5'f32 else: 1'f32
  let y0 = if upside: 0'f32 else: 0.5'f32
  var back: BlockPos
  case dir
  of 0: back = BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)
  of 1: back = BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)
  of 2: back = BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)
  of 3: back = BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)
  else: return false
  let n = region.getBlockAndData(back)
  if n.id.value == 0:
    return false
  if not Block.mBlocks[n.id.value].isStairBlock():
    return false
  if upside != self.getBlockState(BlockStateBlockStates(0x28)).getBool(n.data):
    return false
  let ndir = stateGet(self.getBlockState(BlockStateBlockStates(0xc)), n.data)
  var x0, z0, x1, z1: float32
  if dir == 0 or dir == 1:
    if ndir == 3:
      if self.isLockAttached(region, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1), int32(data)):
        return false
      z0 = 0'f32
      z1 = 0.5'f32
    elif ndir == 2:
      if self.isLockAttached(region, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), int32(data)):
        return false
      z0 = 0.5'f32
      z1 = 1'f32
    else:
      return false
    if dir == 0:
      x0 = 0'f32
      x1 = 0.5'f32
    else:
      x0 = 0.5'f32
      x1 = 1'f32
  else:
    if ndir == 1:
      if self.isLockAttached(region, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z), int32(data)):
        return false
      x0 = 0'f32
      x1 = 0.5'f32
    elif ndir == 0:
      if self.isLockAttached(region, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), int32(data)):
        return false
      x0 = 0.5'f32
      x1 = 1'f32
    else:
      return false
    if dir == 2:
      z0 = 0'f32
      z1 = 0.5'f32
    else:
      z0 = 0.5'f32
      z1 = 1'f32
  shape.set(x0, y0, z0, x1, y1, z1)
  if a3:
    let s = StairBlock.SIZE_OFFSET
    shape = shape.shrink(Vec3(x: s, y: s, z: s))
    shape.expand(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
  true

proc addAABBs(self: StairBlock, a0: BlockSource, a1: BlockPos, a2: ptr AABB, a3: var seq[AABB]) {.impl: "stairblock_addAABBs".} =
  let v = initVec3(a1)
  var box = initAABB()
  let data = a0.getData(initBlockPos(v))
  var y0 = 0'f32
  var y1 = 0.5'f32
  if self.getBlockState(BlockStateBlockStates(0x28)).getBool(data):
    y0 = 0.5'f32
    y1 = 1'f32
  box.set(0'f32, y0, 0'f32, 1'f32, y1, 1'f32)
  box.move(v.x, v.y, v.z)
  discard self.addAABB(box, a2, a3)
  let step = self.setStepShape(a0, initBlockPos(v), box, false)
  box.move(v.x, v.y, v.z)
  discard self.addAABB(box, a2, a3)
  if step:
    if self.setInnerPieceShape(a0, initBlockPos(v), box, false):
      box.move(v.x, v.y, v.z)
      discard self.addAABB(box, a2, a3)

proc addCollisionShapes(self: StairBlock, a0: BlockSource, a1: BlockPos, a2: ptr AABB, a3: var seq[AABB], a4: Entity): bool {.impl: "stairblock_addCollisionShapes".} =
  self.addAABBs(a0, a1, a2, a3)
  true

proc tick(self: StairBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "stairblock_tick".} =
  self.base.tick(a0, a1, a2)

proc animateTick(self: StairBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "stairblock_animateTick".} =
  self.base.animateTick(a0, a1, a2)

proc attack(self: StairBlock, player: Player, pos: BlockPos): bool {.impl: "stairblock_attack".} =
  self.base.attack(player, pos)

proc destroy(self: StairBlock, a0: BlockSource, a1: BlockPos, a2: int32, a3: Entity) {.impl: "stairblock_destroy".} =
  self.base.destroy(a0, a1, a2, a3)

proc getResourceCount(self: StairBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "stairblock_getResourceCount".} =
  self.base.getResourceCount(a0, a1, a2)

proc handleEntityInside(self: StairBlock, a0: BlockSource, a1: BlockPos, a2: Entity, a3: var Vec3) {.impl: "stairblock_handleEntityInside".} =
  self.base.handleEntityInside(a0, a1, a2, a3)

proc mayPick(self: StairBlock): bool {.impl: "stairblock_mayPick".} =
  self.base.mayPick()

proc mayPick(self: StairBlock, a0: BlockSource, a1: int32, a2: bool): bool {.impl: "stairblock_mayPickV2".} =
  self.base.mayPick(a0, a1, a2)

proc mayPlace(self: StairBlock, a0: BlockSource, a1: BlockPos, a2: int8): bool {.impl: "stairblock_mayPlace".} =
  self.base.mayPlace(a0, a1)

proc onPlace(self: StairBlock, a0: BlockSource, a1: BlockPos) {.impl: "stairblock_onPlace".} =
  self.neighborChanged(a0, a1, a1)
  self.base.onPlace(a0, a1)

proc getRedstoneProperty(self: StairBlock, region: BlockSource, pos: BlockPos): BlockProperty {.impl: "stairblock_getRedstoneProperty".} =
  BlockProperty(int32((uint32(region.getData(pos)) and 4'u32) shl 21))

proc onRemove(self: StairBlock, a0: BlockSource, a1: BlockPos) {.impl: "stairblock_onRemove".} =
  self.base.onRemove(a0, a1)

proc onStepOn(self: StairBlock, a0: Entity, a1: BlockPos) {.impl: "stairblock_onStepOn".} =
  self.base.onStepOn(a0, a1)

proc use(self: StairBlock, player: Player, pos: BlockPos): bool {.impl: "stairblock_use".} =
  self.base.use(player, pos)

proc onExploded(self: StairBlock, a0: BlockSource, a1: BlockPos, a2: Entity) {.impl: "stairblock_onExploded".} =
  self.base.onExploded(a0, a1, a2)

proc canBeSilkTouched(self: StairBlock): bool {.impl: "stairblock_canBeSilkTouched".} =
  false

proc getVariant(self: StairBlock, a0: int32): int32 {.impl: "stairblock_getVariant".} =
  0

proc destruct(self: StairBlock) {.impl: "stairblock_destruct".} =
  Block_destruct(self)
