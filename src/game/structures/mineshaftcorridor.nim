import api, structurestypes

proc findCorridorSize(T: typedesc[MineshaftCorridor], pieces: var seq[StructurePiece], random: var Random, x: int32, y: int32, z: int32, direction: int32): BoundingBox {.impl: "mineshaftcorridor_findCorridorSize".} =
  var box = BoundingBox(x0: x, y0: y, z0: z, x1: x, y1: y + 2, z1: z)
  var n = int32(random.genrand_int32() mod 3'u32) + 2
  var collision: StructurePiece
  if direction == 0:
    while true:
      box.z1 = n * 5 + z - 1
      box.x1 = x + 2
      collision = StructurePiece.findCollisionPiece(pieces, box)
      n = n - 1 + (if collision == nil: 1'i32 else: 0'i32)
      if n < 1 or collision == nil: break
  elif direction == 2:
    while true:
      box.z0 = n * -5 + z + 1
      box.x1 = x + 2
      collision = StructurePiece.findCollisionPiece(pieces, box)
      n = n - 1 + (if collision == nil: 1'i32 else: 0'i32)
      if n < 1 or collision == nil: break
  else:
    while true:
      if direction == 3:
        box.x1 = n * 5 + x - 1
        box.z1 = z + 2
      elif direction == 1:
        box.x0 = x + 1 + n * -5
        box.z1 = z + 2
      collision = StructurePiece.findCollisionPiece(pieces, box)
      n = n - 1 + (if collision == nil: 1'i32 else: 0'i32)
      if not (n > 0 and collision != nil): break
  if n < 1:

    return BoundingBox(x0: 0x7fffffff, y0: 0x7fffffff, z0: 0x7fffffff, x1: -0x7fffffff, y1: -0x7fffffff, z1: -0x7fffffff)
  box

proc construct(self: MineshaftCorridor, data: var MineshaftData) {.impl: "mineshaftcorridor_construct".} =
  self.orientation = 0xff
  self.genDepth = 0
  self.data = data
  self.hasRails = false
  self.spiderCorridor = false
  self.hasPlacedSpider = false
  self.numSections = 0

proc construct(self: MineshaftCorridor, data: var MineshaftData, genDepth: int32, random: var Random, box: BoundingBox, direction: int32) {.impl: "mineshaftcorridor_constructV2".} =
  self.genDepth = genDepth
  self.data = data
  self.hasRails = false
  self.spiderCorridor = false
  self.hasPlacedSpider = false
  self.numSections = 0
  self.orientation = direction
  self.boundingBox = box
  self.hasRails = random.genrand_int32() mod 3'u32 == 0
  if self.hasRails:
    self.spiderCorridor = false
  else:
    self.spiderCorridor = random.genrand_int32() mod 0x17'u32 == 0
  let length = if (uint32(self.orientation) or 2) == 2: (box.z1 + 1) - box.z0 else: (box.x1 + 1) - box.x0
  self.numSections = length div 5

proc addChildren(self: MineshaftCorridor, start: StructurePiece, pieces: var seq[StructurePiece], random: var Random) {.impl: "mineshaftcorridor_addChildren".} =
  let depth = self.genDepth
  let b = self.boundingBox
  var r = random.genrand_int32()
  if uint32(self.orientation) < 4:
    r = r and 3
    var x, y, z, dir: int32
    case self.orientation
    of 0:
      if r > 1:
        y = b.y0 - 1 + int32(random.genrand_int32() mod 3'u32)
        z = b.z1 - 3
        if r == 2:
          x = b.x0 - 1
          dir = 1
        else:
          x = b.x1 + 1
          dir = 3
      else:
        x = b.x0
        y = b.y0 - 1 + int32(random.genrand_int32() mod 3'u32)
        z = b.z1 + 1
        dir = self.orientation
    of 1:
      if r < 2:
        x = b.x0 - 1
        y = b.y0 - 1 + int32(random.genrand_int32() mod 3'u32)
        z = b.z0
        dir = self.orientation
      else:
        x = b.x0
        y = b.y0 - 1 + int32(random.genrand_int32() mod 3'u32)
        if r == 2:
          z = b.z0 - 1
          dir = 2
        else:
          z = b.z1 + 1
          dir = 0
    of 2:
      if r > 1:
        y = b.y0 - 1 + int32(random.genrand_int32() mod 3'u32)
        z = b.z0
        if r == 2:
          x = b.x0 - 1
          dir = 1
        else:
          x = b.x1 + 1
          dir = 3
      else:
        x = b.x0
        y = b.y0 - 1 + int32(random.genrand_int32() mod 3'u32)
        z = b.z0 - 1
        dir = self.orientation
    else:
      if r < 2:
        x = b.x1 + 1
        y = b.y0 - 1 + int32(random.genrand_int32() mod 3'u32)
        z = b.z0
        dir = self.orientation
      else:
        x = b.x1 - 3
        y = b.y0 - 1 + int32(random.genrand_int32() mod 3'u32)
        if r == 2:
          z = b.z0 - 1
          dir = 2
        else:
          z = b.z1 + 1
          dir = 0
    discard self.generateAndAddPiece(start, pieces, random, x, y, z, dir, depth)
  if depth < 8:
    if (uint32(self.orientation) or 2) == 2:
      var z = b.z0 + 6
      while z <= b.z1:
        let c = random.genrand_int32() mod 5'u32
        if c == 1:
          discard self.generateAndAddPiece(start, pieces, random, b.x1 + 1, b.y0, z - 3, 3, depth + 1)
        elif c == 0:
          discard self.generateAndAddPiece(start, pieces, random, b.x0 - 1, b.y0, z - 3, 1, depth + 1)
        z += 5
    else:
      var x = b.x0 + 6
      while x <= b.x1:
        let c = random.genrand_int32() mod 5'u32
        if c == 1:
          discard self.generateAndAddPiece(start, pieces, random, x - 3, b.y0, b.z1 + 1, 0, depth + 1)
        elif c == 0:
          discard self.generateAndAddPiece(start, pieces, random, x - 3, b.y0, b.z0 - 1, 2, depth + 1)
        x += 5

proc placeCobWeb(self: MineshaftCorridor, region: BlockSource, box: BoundingBox, random: var Random, chance: float32, x: int32, y: int32, z: int32) {.impl: "mineshaftcorridor_placeCobWeb".} =
  if not self.isAboveGround(x, y, z, region):
    self.maybeGenerateBlock(region, box, random, chance, x, y, z - 1, bid(mWeb), 0)

proc placeSupport(self: MineshaftCorridor, region: BlockSource, box: BoundingBox, x0: int32, y0: int32, z: int32, y1: int32, x1: int32, random: var Random) {.impl: "mineshaftcorridor_placeSupport".} =
  if self.isSupportingBox(x0, x1, region, y1, z):
    let fence = FullBlock(id: self.data.fenceId, data: self.data.fenceData)
    let plank = FullBlock(id: self.data.plankId, data: self.data.plankData)
    self.generateBox(region, box, x0, y0, z, x0, y1 - 1, z, fence, airBlock, false)
    self.generateBox(region, box, x1, y0, z, x1, y1 - 1, z, fence, airBlock, false)
    if (random.genrand_int32() and 3'u32) == 0:
      self.generateBox(region, box, x0, y1, z, x0, y1, z, plank, airBlock, false)
      self.generateBox(region, box, x1, y1, z, x1, y1, z, plank, airBlock, false)
    else:
      self.generateBox(region, box, x0, y1, z, x1, y1, z, plank, airBlock, false)
      self.maybeGenerateBlock(region, box, random, 0.05000000074505806'f32, x0 + 1, y1, z - 1, bid(mTorch), uint8(self.getTorchData(2)))
      self.maybeGenerateBlock(region, box, random, 0.05000000074505806'f32, x0 + 1, y1, z + 1, bid(mTorch), uint8(self.getTorchData(0)))

proc postProcessMobsAt(self: MineshaftCorridor, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "mineshaftcorridor_postProcessMobsAt".} =
  var i = 0'i32
  var z = 1'i32
  while i < self.numSections:
    if random.genrand_int32() mod 100'u32 == 0:
      discard self.createChest(region, box, random, 2, 0, z, 1, "loot_tables/chests/abandoned_mineshaft.json")
    if random.genrand_int32() mod 100'u32 == 0:
      discard self.createChest(region, box, random, 0, 0, z + 2, 1, "loot_tables/chests/abandoned_mineshaft.json")
    inc i
    z += 5

proc postProcess(self: MineshaftCorridor, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "mineshaftcorridor_postProcess".} =
  if self.edgesLiquid(region, box):
    return false
  let n = self.numSections
  let len = n * 5 - 1
  self.generateBox(region, box, 0, 0, 0, 2, 1, len, airBlock, airBlock, false)
  self.generateMaybeBox(region, box, random, 0.800000011920929'f32, 0, 2, 0, 2, 2, len, bid(mAir), bid(mAir), false, false)
  if self.spiderCorridor:
    self.generateMaybeBox(region, box, random, 0.6000000238418579'f32, 0, 0, 0, 2, 1, len, bid(mWeb), bid(mAir), false, true)
  var i = 0'i32
  var z = 1'i32
  while i < n:
    self.placeSupport(region, box, 0, 0, z + 1, 2, 2, random)
    self.placeCobWeb(region, box, random, 0.10000000149011612'f32, 0, 2, z + 1)
    self.placeCobWeb(region, box, random, 0.10000000149011612'f32, 2, 2, z)
    self.placeCobWeb(region, box, random, 0.10000000149011612'f32, 0, 2, z + 2)
    self.placeCobWeb(region, box, random, 0.10000000149011612'f32, 2, 2, z + 2)
    self.placeCobWeb(region, box, random, 0.05000000074505806'f32, 0, 2, z - 1)
    self.placeCobWeb(region, box, random, 0.05000000074505806'f32, 2, 2, z - 1)
    self.placeCobWeb(region, box, random, 0.05000000074505806'f32, 0, 2, z + 3)
    self.placeCobWeb(region, box, random, 0.05000000074505806'f32, 2, 2, z + 3)
    if self.spiderCorridor and not self.hasPlacedSpider:
      let wy = self.getWorldY(0)
      let zz = int32(random.genrand_int32() mod 3'u32) + z
      let wx = self.getWorldX(1, zz)
      let wz = self.getWorldZ(1, zz)
      if box.isInside(wx, wy, wz):
        if not region.canSeeSky(wx, wy, wz):
          self.hasPlacedSpider = true
          discard region.setBlockAndData(wx, wy, wz, makeFullBlock(bid(mMobSpawner), 0), 4)
          let be = region.getBlockEntity(wx, wy, wz)
          if be != nil:
            MobSpawnerBlockEntity(be).getSpawner().setEntityId(EntityType(0x40b28))
    inc i
    z += 5
  let plank = FullBlock(id: self.data.plankId, data: self.data.plankData)
  let total = n * 5
  for x in 0'i32 .. 2'i32:
    for zz in 0'i32 ..< total:
      if self.getBlock(region, x, -1, zz, box).value == 0:
        if not self.isAboveGround(x, -1, zz, region):
          self.placeBlock(region, plank, x, -1, zz, box)
  if self.hasRails:
    for zz in 0'i32 ..< total:
      let id = self.getBlock(region, 1, -1, zz, box)
      if id.value != 0 and Block.mSolid[id.value]:
        let chance = if self.isAboveGround(1, -1, zz, region): 0.8999999761581421'f32 else: 0.699999988079071'f32
        self.maybeGenerateBlock(region, box, random, chance, 1, 0, zz, bid(mRail),
          uint8(self.getOrientationData(asBlock(Block.mRail), lo8(BaseRailBlock.DIR_FLAT_Z))))
  true

proc addAdditionalSaveData(self: MineshaftCorridor, tag: CompoundTag) {.impl: "mineshaftcorridor_addAdditionalSaveData".} =
  tag.putBoolean("hr", self.hasRails)
  tag.putBoolean("sc", self.spiderCorridor)
  tag.putBoolean("hps", self.hasPlacedSpider)
  tag.putInt("Num", self.numSections)

proc readAdditionalSaveData(self: MineshaftCorridor, tag: CompoundTag) {.impl: "mineshaftcorridor_readAdditionalSaveData".} =
  self.hasRails = tag.getBoolean("hr")
  self.spiderCorridor = tag.getBoolean("sc")
  self.hasPlacedSpider = tag.getBoolean("hps")
  self.numSections = tag.getInt("Num")

proc destruct(self: MineshaftCorridor) {.impl: "mineshaftcorridor_destruct".} =
  discard

proc getType(self: MineshaftCorridor): StructurePieceType {.impl: "mineshaftcorridor_getType".} =
  sptMineshaftCorridor
