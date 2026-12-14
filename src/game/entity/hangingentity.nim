import api

proc construct(self: HangingEntity, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "hangingentity_construct".} =
  construct(Entity(self), definitions, identifier)
  self.blockPos = BlockPos()
  self.heightOffset = 0
  self.width = 0.5'f32
  self.height = 0.5'f32
  self.dir = 0
  self.unkce8 = 0

proc init(self: HangingEntity) {.impl: "hangingentity_init".} =
  self.heightOffset = 0
  self.width = 0.5'f32
  self.height = 0.5'f32
  self.dir = 0
  self.unkce8 = 0

proc construct(self: HangingEntity, region: BlockSource, name: string) {.impl: "hangingentity_constructV2".} =
  construct(Entity(self), region, name)
  self.blockPos = BlockPos()
  self.heightOffset = 0
  self.width = 0.5'f32
  self.height = 0.5'f32
  self.dir = 0
  self.unkce8 = 0

proc construct(self: HangingEntity, region: BlockSource, name: string, pos: BlockPos, dir: int32) {.impl: "hangingentity_constructV3".} =
  construct(Entity(self), region, name)
  self.blockPos = pos
  self.heightOffset = 0
  self.width = 0.5'f32
  self.height = 0.5'f32
  self.dir = 0
  self.unkce8 = 0

proc reloadHardcoded(self: HangingEntity, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "hangingentity_reloadHardcoded".} =
  self.setDir(self.dir)

proc reloadHardcodedClient(self: HangingEntity, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "hangingentity_reloadHardcodedClient".} =
  self.setDir(self.dir)

proc setPosition(self: HangingEntity, pos: BlockPos) {.impl: "hangingentity_setPosition".} =
  self.blockPos = pos

proc hangingOffset(size: int32): float32 =
  if size == 0x20 or size == 0x40: 0.5'f32 else: 0.0'f32

proc setDir(self: HangingEntity, dir: int32) {.impl: "hangingentity_setDir".} =
  self.dir = dir
  self.rot.y = float32(dir * 0x5a)
  self.rotPrev.y = float32(dir * 0x5a)
  let w = self.getWidth()
  let h = self.getHeight()
  let w2 = self.getWidth()
  var sizeX: float32
  var sizeZ: float32
  if (dir or 2) == 2:
    let turn = float32(int32(uint8(Direction.DIRECTION_OPPOSITE[dir])) * 0x5a)
    self.rotPrev.y = turn
    self.rot.y = turn
    sizeX = float32(w) * 0.03125'f32
    sizeZ = 0.0625'f32
  else:
    sizeZ = float32(w2) * 0.03125'f32
    sizeX = 0.0625'f32
  let bx = float32(self.blockPos.x)
  var x = bx + 0.5'f32
  let y0 = float32(self.blockPos.y) + 0.5'f32
  let bz = float32(self.blockPos.z)
  var z = bz + 0.5'f32
  var flagX = false
  var flagZ = false
  if dir == 2:
    z = bz + -0.03125'f32
  elif dir == 1:
    x = bx + -0.03125'f32
    flagX = true
  if dir == 0:
    z = z + 0.53125'f32
  elif dir == 3:
    x = x + 0.53125'f32
    flagZ = true
  if dir == 2:
    x = x - hangingOffset(self.getWidth())
  if flagX:
    z = z + hangingOffset(self.getWidth())
  var px = x
  if dir == 0:
    px = x + hangingOffset(self.getWidth())
  var pz = z
  if flagZ:
    pz = z - hangingOffset(self.getWidth())
  let sizeY = float32(h) * 0.03125'f32
  let py = y0 + hangingOffset(self.getHeight())
  self.setPos(Vec3(x: px, y: py, z: pz))
  let lo = Vec3(x: (0.03125'f32 - sizeX) + px, y: (0.03125'f32 - sizeY) + py, z: (0.03125'f32 - sizeZ) + pz)
  let hi = Vec3(x: (sizeX + -0.03125'f32) + px, y: (sizeY + -0.03125'f32) + py, z: (sizeZ + -0.03125'f32) + pz)
  self.aabb.set(lo, hi)

proc offs(self: HangingEntity, size: int32): float32 {.impl: "hangingentity_offs".} =
  if size == 32 or size == 64: 0.5 else: 0

proc normalTick(self: HangingEntity) {.impl: "hangingentity_normalTick".} =
  let t = self.unkce8
  self.unkce8 = t +% 1
  if t == 100:
    if not self.getLevel().isClientSide():
      self.unkce8 = 0
      if not self.isRemoved():
        if not self.wouldSurvive(self.getRegion()):
          self.remove()
          self.dropItem()
  self.posOld = self.pos

proc placeHangingEntity(self: HangingEntity, region: BlockSource, dir: int32): bool {.impl: "hangingentity_placeHangingEntity".} =
  self.blockPos = initBlockPos(self.pos)
  self.setDir(dir)
  true

proc floorOf(v: float32): int32 =
  let t = ftoi(v)
  if float32(t) > v: t -% 1 else: t

proc wouldSurvive(self: HangingEntity, region: BlockSource): bool {.impl: "hangingentity_wouldSurvive".} =
  if region.fetchAABBs(self.aabb, true)[].len != 0:
    return false
  let iw = max(self.getWidth() div 16, 1'i32)
  let ih = max(self.getHeight() div 16, 1'i32)
  var z0 = self.blockPos.z
  var ix = self.blockPos.x
  if self.dir == 2:
    ix = floorOf(float32(self.getWidth()) * -0.03125'f32 + self.pos.x)
  if self.dir == 1:
    z0 = floorOf(float32(self.getWidth()) * -0.03125'f32 + self.pos.z)
  if self.dir == 0:
    ix = floorOf(float32(self.getWidth()) * -0.03125'f32 + self.pos.x)
  if self.dir == 3:
    z0 = floorOf(float32(self.getWidth()) * -0.03125'f32 + self.pos.z)
  let fy = self.pos.y
  let tall = self.getHeight()
  if iw > 0:
    let fy2 = fy + float32(tall) * -0.03125'f32
    let base = floorOf(fy2)
    for i in 0'i32 ..< iw:
      for j in 0'i32 ..< ih:
        let mat = if (self.dir or 2) == 2: region.getMaterial(ix +% i, base +% j, self.blockPos.z)
          else: region.getMaterial(self.blockPos.x, base +% j, z0 +% i)
        if not mat.isSolid():
          return false
      let others = region.getEntities(self, self.aabb)
      for other in others[]:
        if EntityClassTree.isHangingEntity(other):
          return false
  true

proc isPickable(self: HangingEntity): bool {.impl: "hangingentity_isPickable".} =
  true

proc move(self: HangingEntity, a0: Vec3) {.impl: "hangingentity_move".} =
  if not self.getLevel().isClientSide():
    if not self.isRemoved() and 0.0'f32 < a0.z * a0.z + a0.x * a0.x + a0.y * a0.y:
      self.dropItem()
      self.remove()

proc push(self: HangingEntity, a0: Vec3) {.impl: "hangingentity_push".} =
  if not self.getLevel().isClientSide():
    if not self.isRemoved() and 0.0'f32 < a0.z * a0.z + a0.x * a0.x + a0.y * a0.y:
      self.dropItem()
      self.remove()

proc addAdditionalSaveData(self: HangingEntity, a0: CompoundTag) {.impl: "hangingentity_addAdditionalSaveData".} =
  a0.putByte("Direction", uint8(self.dir and 0xff))
  a0.putInt("TileX", self.blockPos.x)
  a0.putInt("TileY", self.blockPos.y)
  a0.putInt("TileZ", self.blockPos.z)
  case self.dir
  of 0: a0.putByte("Dir", 2)
  of 1: a0.putByte("Dir", 1)
  of 2: a0.putByte("Dir", 0)
  of 3: a0.putByte("Dir", 3)
  else: discard

proc readAdditionalSaveData(self: HangingEntity, a0: CompoundTag) {.impl: "hangingentity_readAdditionalSaveData".} =
  if not a0.contains("Direction"):
    case int32(a0.getByte("Dir"))
    of 0: self.dir = 2
    of 1: self.dir = 1
    of 2: self.dir = 0
    of 3: self.dir = 3
    else: discard
  else:
    self.dir = int32(a0.getByte("Direction"))
  self.blockPos.x = a0.getInt("TileX")
  self.blockPos.y = a0.getInt("TileY")
  self.blockPos.z = a0.getInt("TileZ")
  self.setDir(self.dir)

proc dropItemImpl(self: HangingEntity) {.impl: "hangingentity_dropItemImpl".} =
  discard

proc getBrightness(self: HangingEntity, alpha: float32): float32 {.impl: "hangingentity_getBrightness".} =
  self.getRegion().getBrightness(initBlockPos(self.pos))

proc hurtImpl(self: HangingEntity, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "hangingentity_hurtImpl".} =
  if not self.isRemoved():
    if not self.getLevel().isClientSide():
      self.remove()
      self.markHurt()
      if source.isEntitySource():
        let attacker = source.getEntity()
        if attacker.hasCategory(EntityCategory(1)) and Player(attacker).abilities.getBool("instabuild"):
          return true
      self.dropItem()
  true

proc getBlockPos(self: HangingEntity): BlockPos {.impl: "hangingentity_getBlockPos".} =
  self.blockPos

proc setSize(self: HangingEntity, a0: float32, a1: float32) {.impl: "hangingentity_setSize".} =
  discard

proc destruct(self: HangingEntity) {.impl: "hangingentity_destruct".} =
  Entity_destruct(self)
