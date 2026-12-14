import api
import gfx/level/gfxleveltypes

const liquidCorners: array[8, seq[int8]] = [@[2'i8], @[3'i8], @[4'i8], @[5'i8], @[2'i8, 5], @[2'i8, 4], @[3'i8, 5], @[3'i8, 4]]

proc construct(self: var BlockOccluder, cache: var BlockTessellatorCache, blk: Block, pos: BlockPos, shape: AABB, faces: seq[int8], noOcclusion: bool) {.impl: "blockoccluder_construct".} =
  self.mask = 0
  self.cache = addr cache
  if not noOcclusion:
    self.mask = 0x3f
    for face in faces:
      self.updateRenderFace(blk, pos, shape, face)

proc updateRenderFace(self: var BlockOccluder, blk: Block, pos: BlockPos, shape: AABB, face: int8) {.impl: "blockoccluder_updateRenderFace".} =
  let bit = 1'u32 shl (uint32(face) and 0x1f)
  if face != 1 and pos.y < 0:
    self.mask = self.mask or bit
    return
  var occluded: bool
  if blk.hasProperty(BlockProperty(2)):
    occluded = self.shouldOccludeSlab(face, shape, pos)
  elif blk.hasProperty(BlockProperty(0x20)):
    occluded = self.shouldOccludeLeaves(face, shape, pos)
  elif blk.blockId.value == Block.mGlass.blockId.value:
    occluded = self.shouldOccludeGlass(face, shape, pos)
  elif blk.hasProperty(BlockProperty(0x40)):
    occluded = self.shouldOccludeThinFence(face, shape, pos)
  elif blk.hasProperty(BlockProperty(0x80)):
    if face == 0:
      if not self.shouldRenderFace(pos.relative(0, 1), 0, shape):
        self.mask = self.mask or 1
        return
    self.mask = self.mask and not bit
    return
  elif blk.getMaterial().isLiquid():
    occluded = self.shouldOccludeLiquid(face, shape, pos)
  elif blk.hasProperty(BlockProperty(0x800)):
    occluded = self.shouldOccludePortal(face, shape, pos)
  else:
    let other = pos.relative(face, 1)
    if blk.hasProperty(BlockProperty(0x40000)):
      if self.cache[].getBlock(other).isType(Block.mSlimeBlock) and not (1.0'f32 > shape.max.x):
        self.mask = self.mask or bit
        return
    occluded = not self.shouldRenderFace(other, face, shape)
  if occluded:
    self.mask = self.mask or bit
  else:
    self.mask = self.mask and not bit

proc occludes(self: BlockOccluder, face: int8): bool {.impl: "blockoccluder_occludes".} =
  ((self.mask shr (uint32(face) and 0x1f)) and 1) != 0

proc setOccluded(self: var BlockOccluder, face: int8, occluded: bool) {.impl: "blockoccluder_setOccluded".} =
  let bit = 1'u32 shl (uint32(face) and 0x1f)
  if occluded:
    self.mask = self.mask or bit
  else:
    self.mask = self.mask and not bit

proc shouldOccludeSlab(self: var BlockOccluder, face: int8, shape: AABB, pos: BlockPos): bool {.impl: "blockoccluder_shouldOccludeSlab".} =
  let other = pos.relative(face, 1)
  if cast[uint32](int32(face)) > 1 and not self.shouldRenderFace(other, face, shape):
    return true
  let bottom = SlabBlock.isBottomSlab(int32(self.cache[].getData(pos)))
  var check = true
  var checkFace: int8
  if not bottom:
    if face == 0: return false
    if face != 1: check = false
    checkFace = 1
  else:
    if face == 1: return false
    if face != 0: check = false
    checkFace = 0
  if check and self.shouldRenderFace(other, checkFace, shape):
    return false
  if self.cache[].getBlock(other).hasProperty(BlockProperty(2)):
    let otherBottom = SlabBlock.isBottomSlab(int32(self.cache[].getData(other)))
    if (not bottom) != otherBottom:
      return true
  false

proc shouldOccludeLeaves(self: var BlockOccluder, face: int8, shape: AABB, pos: BlockPos): bool {.impl: "blockoccluder_shouldOccludeLeaves".} =
  if int32(Block.mLeaves.getRenderLayer()) == 3:
    return not self.shouldRenderFace(pos.relative(face, 1), face, shape)
  let otherPos = pos.relative(face, 1)
  let other = self.cache[].getBlock(otherPos)
  let deep = self.isDeepLeafBlock(pos)
  let opaque = BlockGraphics.isFullAndOpaque(other)
  if deep:
    return opaque
  if other.isType(Block.mAir):
    return false
  if other.isType(Block.mInvisibleBedrock):
    return true
  if not other.hasProperty(BlockProperty(0x20)):
    if not other.isType(Block.mStoneSlab) and not other.isType(Block.mWoodenSlab):
      return opaque
    let top = not SlabBlock.isBottomSlab(int32(self.cache[].getData(otherPos)))
    if face == 1 and not top:
      return true
    return opaque or (face == 0 and top)
  if self.isDeepLeafBlock(otherPos):
    return true
  let f = cast[uint8](face - 1)
  if f < 4:
    ((0xb'u32 shr (uint32(f) and 0xf)) and 1) != 0
  else:
    false

proc shouldOccludeGlass(self: var BlockOccluder, face: int8, shape: AABB, pos: BlockPos): bool {.impl: "blockoccluder_shouldOccludeGlass".} =
  let other = self.cache[].getBlock(pos.relative(face, 1))
  let own = self.cache[].getBlock(pos)
  if not other.isType(Block.mAir):
    if own.blockId.value == other.blockId.value:
      return true
    if BlockGraphics.isFullAndOpaque(other):
      return true
  not self.shouldRenderFace(pos.relative(face, 1), face, shape)

proc shouldOccludeThinFence(self: var BlockOccluder, face: int8, shape: AABB, pos: BlockPos): bool {.impl: "blockoccluder_shouldOccludeThinFence".} =
  let other = self.cache[].getBlock(pos.relative(face, 1))
  let own = self.cache[].getBlock(pos)
  if not other.isType(Block.mAir) and own.blockId.value == other.blockId.value:
    return false
  not self.shouldRenderFace(pos.relative(face, 1), face, shape)

proc shouldOccludeFence(self: var BlockOccluder, face: int8, shape: AABB, pos: BlockPos): bool {.impl: "blockoccluder_shouldOccludeFence".} =
  if face == 0:
    not self.shouldRenderFace(pos.relative(0, 1), 0, shape)
  else:
    false

proc shouldOccludeLiquid(self: var BlockOccluder, face: int8, shape: AABB, pos: BlockPos): bool {.impl: "blockoccluder_shouldOccludeLiquid".} =
  let other = self.cache[].getBlock(pos.relative(face, 1))
  let own = self.cache[].getBlock(pos)
  if own.isType(Block.mAir):
    return false
  if not other.isType(Block.mAir):
    let otherMaterial = other.getMaterial()
    if otherMaterial.equals(own.getMaterial()):
      return true
    if otherMaterial.isType(MaterialType(0x12)):
      return true
  if face == 1:
    let above = pos.relative(1, 1)
    if not BlockGraphics.isFullAndOpaque(self.cache[].getBlock(above)):
      return false
    for steps in liquidCorners:
      var p = above
      for s in steps:
        p = p.relative(s, 1)
      let b = self.cache[].getBlock(p)
      if not BlockGraphics.isFullAndOpaque(b) and b.blockId.value != own.blockId.value and
          b.blockId.value != Block.mFlowingWater.blockId.value:
        return false
    true
  else:
    not self.shouldRenderFace(pos.relative(face, 1), face, shape)

proc shouldOccludePortal(self: var BlockOccluder, face: int8, shape: AABB, pos: BlockPos): bool {.impl: "blockoccluder_shouldOccludePortal".} =
  let other = self.cache[].getBlock(pos.relative(face, 1))
  if not other.isType(Block.mAir) and other.hasProperty(BlockProperty(0x800)):
    return true
  not self.shouldRenderFace(pos.relative(face, 1), face, shape)

proc shouldOccludeSlime(self: var BlockOccluder, face: int8, shape: AABB, pos: BlockPos): bool {.impl: "blockoccluder_shouldOccludeSlime".} =
  let otherPos = pos.relative(face, 1)
  if self.cache[].getBlock(otherPos).isType(Block.mSlimeBlock) and not (1.0'f32 > shape.max.x):
    return true
  not self.shouldRenderFace(otherPos, face, shape)

proc shouldOcclude(self: var BlockOccluder, face: int8, shape: AABB, pos: BlockPos): bool {.impl: "blockoccluder_shouldOcclude".} =
  not self.shouldRenderFace(pos.relative(face, 1), face, shape)

proc shouldRenderFace(self: var BlockOccluder, pos: BlockPos, face: int8, shape: AABB): bool {.impl: "blockoccluder_shouldRenderFace".} =
  var top = false
  var other: Block
  case face
  of 0:
    if not (0.0005'f32 >= shape.min.y): return true
  of 1:
    if 0.9995'f32 > shape.max.y: return true
    other = self.cache[].getBlock(pos)
    if other.isType(Block.mWoolCarpet):
      return false
    top = true
  of 2:
    if not (0.0005'f32 >= shape.min.z): return true
  of 3:
    if 0.9995'f32 > shape.max.z: return true
  of 4:
    if not (0.0005'f32 >= shape.min.x): return true
  of 5:
    if 0.9995'f32 > shape.max.x: return true
  else: discard
  if not top:
    other = self.cache[].getBlock(pos)
  let layer = cast[uint32](int32(other.getRenderLayer()))
  let form = int32(BlockGraphics.mBlocks[other.blockId.value].getBlockShape())
  if (layer or 4) != 7 or (cast[uint32](form - 0x43) >= 2 and (form != 0 or other.isSolid())):
    return not BlockGraphics.isFullAndOpaque(other)
  var buffer: AABB
  let s = other.getVisualShape(self.cache[].getData(pos), buffer, false)
  if 0.0'f32 >= s.min.x and not (1.0'f32 > s.max.x) and 0.0'f32 >= s.min.z and not (1.0'f32 > s.max.z):
    if top:
      return not (0.0'f32 >= s.min.y)
    if face == 0:
      return 1.0'f32 > s.max.y
    if not (shape.max.y > s.max.y) and not (0.0'f32 < s.min.y or 0.0'f32 > s.min.y):
      return false
  true

proc leafSolid(self: var BlockOccluder, pos: BlockPos, prop: int32): bool =
  let b = self.cache[].getBlock(pos)
  b.hasProperty(BlockProperty(prop)) or Block.mTranslucency[b.blockId.value] <= 0.0'f32

proc isDeepLeafBlock(self: var BlockOccluder, pos: BlockPos): bool {.impl: "blockoccluder_isDeepLeafBlock".} =
  if int32(Block.mLeaves.getRenderLayer()) == 3:
    return true
  self.leafSolid(BlockPos(x: pos.x, y: pos.y -% 1, z: pos.z), 0x20) and
    self.leafSolid(BlockPos(x: pos.x, y: pos.y, z: pos.z -% 1), 0x20) and
    self.leafSolid(BlockPos(x: pos.x, y: pos.y, z: pos.z +% 1), 0x20) and
    self.leafSolid(BlockPos(x: pos.x -% 1, y: pos.y, z: pos.z), 0x20) and
    self.leafSolid(BlockPos(x: pos.x +% 1, y: pos.y, z: pos.z), 0x20) and
    self.leafSolid(BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z), 0x28)

proc isHalfCubeOpaque(self: var BlockOccluder, blk: Block): bool {.impl: "blockoccluder_isHalfCubeOpaque".} =
  let layer = cast[uint32](int32(blk.getRenderLayer()))
  let form = int32(BlockGraphics.mBlocks[blk.blockId.value].getBlockShape())
  if (layer or 4) == 7:
    if cast[uint32](form - 0x43) < 2:
      true
    elif form == 0:
      not blk.isSolid()
    else:
      false
  else:
    false

proc isTransparent(self: var BlockOccluder, pos: BlockPos): bool {.impl: "blockoccluder_isTransparent".} =
  let b = self.cache[].getBlock(pos)
  if b.hasProperty(BlockProperty(0x20)):
    false
  else:
    not (0.0'f32 >= Block.mTranslucency[b.blockId.value])

proc anyVisible(self: BlockOccluder): bool {.impl: "blockoccluder_anyVisible".} =
  self.mask != 0x3f
