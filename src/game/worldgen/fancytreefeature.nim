import gamemath
import api
import game/worldgen/worldgentypes

proc maxAxis(dx, dy, dz: int32): int32 =
  let ax = abs(dx)
  let ay = abs(dy)
  let az = abs(dz)
  let m = if ax <= ay: ay else: ax
  result = m
  if ay < az: result = az
  if az <= ax: result = m

proc logFacing(ox, oz: int32): uint8 =
  let ax = abs(ox)
  let az = abs(oz)
  let mm = if ax < az: az else: ax
  var facing = 0'u32
  if 0 < mm:
    facing = 1
    if ax != mm:
      facing = if az == mm: 2 else: 0
  let state = Block.mLog.getBlockState(BlockStateBlockStates(0xc))
  discard state.getMask()
  cast[uint8]((facing shl ((state.endBit + 1 - state.numBits) and 0x1f)) and 0xff)

proc construct(self: var FancyTreeFeatureFoliageCoords, pos: BlockPos, branchBase: int32) {.impl: "fancytreefeature_construct".} =
  self.pos = pos
  self.branchBase = branchBase

proc getBranchBase(self: FancyTreeFeatureFoliageCoords): int32 {.impl: "fancytreefeature_getBranchBase".} =
  self.branchBase

proc construct(self: FancyTreeFeature, placer: Entity) {.impl: "fancytreefeature_constructV2".} =
  construct(TreeFeature(self), placer, 0, 0, false)
  self.heightLimit = 12
  self.heightAttenuation = 0.618
  self.branchSlope = 0.381
  self.scaleWidth = 1.0
  self.leafDensity = 1.0
  self.trunkWidth = 1
  self.foliageHeight = 4
  self.unk30 = 6

proc place(self: FancyTreeFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "fancytreefeature_place".} =
  let hl = cast[uint32](self.heightLimit)
  var r = 0'u32
  if hl != 0:
    r = random.genrand_int32() mod hl
  let ground = region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).value
  if not (ground == Block.mDirt.blockId.value or ground == Block.mGrass.blockId.value or
      ground == Block.mFarmland.blockId.value):
    return false
  var h = self.checkLine(region, pos, BlockPos(x: pos.x, y: cast[int32](r) + 4 + pos.y, z: pos.z))
  if h == -1:
    h = cast[int32](r) + 5
  elif h < self.unk30:
    return false
  let fh = float32(h)
  var trunkH = h - 1
  if ftoi(self.heightAttenuation * fh) < h:
    trunkH = ftoi(self.heightAttenuation * fh)
  let t = 0.07692307978868484'f32 * fh * self.leafDensity
  var perLayer = ftoi(t * t + 1.3819999694824219'f32)
  if not (0 < perLayer):
    perLayer = 1
  var yRel = h - self.foliageHeight
  let trunkTop = trunkH + pos.y
  var coords: seq[FancyTreeFeatureFoliageCoords]
  coords.add FancyTreeFeatureFoliageCoords(pos: BlockPos(x: pos.x, y: pos.y + yRel, z: pos.z), branchBase: trunkTop)
  if -1 < yRel:
    let lim = 0.30000001192092896'f32 * fh
    let half = 0.5'f32 * fh
    while true:
      block layer:
        if lim <= float32(yRel):
          let d = half - float32(yRel)
          var shape = half
          if zfEq(d, 0.0'f32):
            shape = shape * 0.5'f32
            if not (shape >= 0.0'f32): break layer
          else:
            shape = 0.0'f32
            if not (abs(d) >= half):
              shape = sqrt(half * half - d * d) * 0.5'f32
              if not (shape >= 0.0'f32): break layer
          for k in 0 ..< perLayer:
            let dist = (random.nextFloat() + 0.328000009059906'f32) * (self.scaleWidth * shape)
            let ang = random.nextFloat() * ((Math.mSinScale + Math.mSinScale) * Math.PI)
            let bx = ftoi(Math.mSin[int(cast[uint32](ftoi(ang)) and 0xffff'u32)] * dist + 0.5'f32) + pos.x
            let by = pos.y + yRel - 1
            let bz = ftoi(dist * Math.mSin[int(cast[uint32](ftoi(ang + 16384.0'f32)) and 0xffff'u32)] + 0.5'f32) + pos.z
            let p1 = BlockPos(x: bx, y: by, z: bz)
            if self.checkLine(region, p1, BlockPos(x: bx, y: by + self.foliageHeight, z: bz)) == -1:
              let dx = pos.x - bx
              let dz = pos.z - bz
              let fb = float32(by) - sqrt(float32(dz * dz + dx * dx)) * self.branchSlope
              var base = ftoi(fb)
              if float32(trunkTop) < fb:
                base = trunkTop
              if self.checkLine(region, BlockPos(x: pos.x, y: base, z: pos.z), p1) == -1:
                coords.add FancyTreeFeatureFoliageCoords(pos: p1, branchBase: base)
      let more = 0 < yRel
      yRel = yRel - 1
      if not more: break
  self.makeFoliage(region, coords)
  self.makeTrunk(region, pos, trunkH)
  self.makeBranches(region, coords, pos, h)
  true

proc checkLocation(self: FancyTreeFeature, region: BlockSource, pos: BlockPos, a2: var int32): bool {.impl: "fancytreefeature_checkLocation".} =
  let ground = region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).value
  if not (ground == Block.mDirt.blockId.value or ground == Block.mGrass.blockId.value or
      ground == Block.mFarmland.blockId.value):
    return false
  let h = self.checkLine(region, pos, BlockPos(x: pos.x, y: a2 - 1 + pos.y, z: pos.z))
  if h == -1:
    return true
  if h < self.unk30:
    return false
  a2 = h
  true

proc getTreeShape(self: FancyTreeFeature, height: int32, y: int32): float32 {.impl: "fancytreefeature_getTreeShape".} =
  if 0.30000001192092896'f32 * float32(height) <= float32(y):
    var half = float32(height) * 0.5'f32
    let d = half - float32(y)
    if zfNe(d, 0.0'f32):
      if half <= abs(d):
        return 0.0'f32
      half = sqrt(half * half - d * d)
    return half * 0.5'f32
  -1.0'f32

proc checkLine(self: FancyTreeFeature, region: BlockSource, pos: BlockPos, pos2: BlockPos): int32 {.impl: "fancytreefeature_checkLine".} =
  let dx = pos2.x - pos.x
  let dy = pos2.y - pos.y
  let dz = pos2.z - pos.z
  let m = maxAxis(dx, dy, dz)
  if m == -1:
    return -1
  if m == 0:

    return -1
  let inv = 1.0'f32 / float32(m)
  var i = 0'i32
  while true:
    let f = float32(i)
    let p = BlockPos(x: ftoi(f * (float32(dx) * inv) + 0.5'f32) + pos.x,
      y: ftoi(f * (float32(dy) * inv) + 0.5'f32) + pos.y,
      z: ftoi(f * (float32(dz) * inv) + 0.5'f32) + pos.z)
    if not self.isFree(region.getBlockID(p)):
      return i
    if m == i:
      return -1
    i = i + 1

proc makeFoliage(self: FancyTreeFeature, region: BlockSource, a1: seq[FancyTreeFeatureFoliageCoords]) {.impl: "fancytreefeature_makeFoliage".} =
  for c in a1:
    self.foliageCluster(region, c)

proc makeTrunk(self: FancyTreeFeature, region: BlockSource, pos: BlockPos, a2: int32) {.impl: "fancytreefeature_makeTrunk".} =
  let log = Block.mLog.blockId
  self.limb(region, pos, BlockPos(x: pos.x, y: pos.y + a2, z: pos.z), log)
  if self.trunkWidth == 2:
    self.limb(region, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), BlockPos(x: pos.x + 1, y: pos.y + a2, z: pos.z), log)
    self.limb(region, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z + 1), BlockPos(x: pos.x + 1, y: pos.y + a2, z: pos.z + 1), log)
    self.limb(region, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), BlockPos(x: pos.x, y: pos.y + a2, z: pos.z + 1), log)

proc makeBranches(self: FancyTreeFeature, region: BlockSource, a1: seq[FancyTreeFeatureFoliageCoords], pos: BlockPos, a3: int32) {.impl: "fancytreefeature_makeBranches".} =
  let thr = float32(a3) * 0.20000000298023224'f32
  for c in a1:
    if thr <= float32(c.branchBase - pos.y):
      self.limb(region, BlockPos(x: pos.x, y: c.branchBase, z: pos.z), c.pos, Block.mLog.blockId)

proc getSteps(self: FancyTreeFeature, delta: BlockPos): int32 {.impl: "fancytreefeature_getSteps".} =
  maxAxis(delta.x, delta.y, delta.z)

proc foliageCluster(self: FancyTreeFeature, region: BlockSource, a1: FancyTreeFeatureFoliageCoords) {.impl: "fancytreefeature_foliageCluster".} =
  let n = self.foliageHeight
  for i in 0'i32 ..< n:
    self.crossection(region, BlockPos(x: a1.pos.x, y: a1.pos.y + i, z: a1.pos.z), self.getFoliageShape(i),
      Block.mLeaves.blockId)

proc crossection(self: FancyTreeFeature, region: BlockSource, pos: BlockPos, f: float32, blockId: BlockID) {.impl: "fancytreefeature_crossection".} =
  let r = ftoi(0.6179999709129333'f32 + f)
  let last = r +% 1
  var dx = 0'i32 -% r

  while dx != last:
    let fx = float32(absw(dx)) + 0.5'f32
    var dz = 0'i32 -% r
    var left = r +% r +% 1
    while true:
      let fz = float32(absw(dz)) + 0.5'f32
      if not (float64(fz) * float64(fz) + float64(fx) * float64(fx) > float64(f * f)):
        let p = BlockPos(x: pos.x +% dx, y: pos.y, z: pos.z +% dz)
        if self.isFree(region.getMaterial(p)):
          discard self.setBlockAndData(region, p, FullBlock(id: blockId, data: 0))
      dz = dz +% 1
      left = left -% 1
      if left == 0:
        break
    dx = dx +% 1

proc getFoliageShape(self: FancyTreeFeature, y: int32): float32 {.impl: "fancytreefeature_getFoliageShape".} =
  if y < 0 or self.foliageHeight <= y:
    return -1.0'f32
  if y == 0:
    return 2.0'f32
  (if self.foliageHeight - 1 == y: 2.0'f32 else: 3.0'f32)

proc limb(self: FancyTreeFeature, region: BlockSource, pos: BlockPos, pos2: BlockPos, blockId: BlockID) {.impl: "fancytreefeature_limb".} =
  let dx = pos2.x - pos.x
  let dy = pos2.y - pos.y
  let dz = pos2.z - pos.z
  let m = maxAxis(dx, dy, dz)
  if m == -1 or m == 0:

    return
  let inv = 1.0'f32 / float32(m)
  for i in 0'i32 .. m:
    let f = float32(i)
    let ox = ftoi(f * (float32(dx) * inv) + 0.5'f32)
    let oz = ftoi(f * (float32(dz) * inv) + 0.5'f32)
    let p = BlockPos(x: pos.x + ox, y: ftoi(f * (float32(dy) * inv) + 0.5'f32) + pos.y, z: pos.z + oz)
    discard self.setBlockAndData(region, p, FullBlock(id: blockId, data: logFacing(ox, oz)))

proc getLogFacingData(self: FancyTreeFeature, a: BlockPos, b: BlockPos): int32 {.impl: "fancytreefeature_getLogFacingData".} =
  int32(logFacing(b.x - a.x, b.z - a.z))

proc trimBranches(self: FancyTreeFeature, height: int32, y: int32): bool {.impl: "fancytreefeature_trimBranches".} =
  float32(y) >= float32(height) * 0.2'f32

proc destruct(self: FancyTreeFeature) {.impl: "fancytreefeature_destruct".} =
  discard
