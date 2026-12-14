import api, structurestypes

proc construct(self: ScatteredFeaturePiece, x: int32, y: int32, z: int32, width: int32, height: int32, depth: int32) {.impl: "scatteredfeaturepiece_construct".} =
  self.heightPosition = -1
  self.width = width
  self.height = height
  self.depth = depth
  self.orientation = 0
  self.genDepth = 0
  self.boundingBox = BoundingBox(x0: x, y0: y, z0: z, x1: x - 1 + width, y1: y - 1 + height, z1: z - 1 + depth)

proc addAdditionalSaveData(self: ScatteredFeaturePiece, tag: CompoundTag) {.impl: "scatteredfeaturepiece_addAdditionalSaveData".} =
  tag.putInt("Width", self.width)
  tag.putInt("Height", self.height)
  tag.putInt("Depth", self.depth)
  tag.putInt("HPos", self.heightPosition)

proc readAdditionalSaveData(self: ScatteredFeaturePiece, tag: CompoundTag) {.impl: "scatteredfeaturepiece_readAdditionalSaveData".} =
  self.width = tag.getInt("Width")
  self.height = tag.getInt("Height")
  self.depth = tag.getInt("Depth")
  self.heightPosition = tag.getInt("HPos")

proc updateAverageGroundHeight(self: ScatteredFeaturePiece, region: BlockSource, box: BoundingBox, yOffset: int32): bool {.impl: "scatteredfeaturepiece_updateAverageGroundHeight".} =
  if self.heightPosition >= 0:
    return true
  var total = 0'i32
  var count = 0'i32
  for z in self.boundingBox.z0 .. self.boundingBox.z1:
    for x in self.boundingBox.x0 .. self.boundingBox.x1:
      let top = int32(region.maxHeight)
      if box.x0 <= x and x <= box.x1 and box.z0 <= z and z <= box.z1 and
          box.y0 < top and top - 1 <= box.y1:
        let h = int32(region.getAboveTopSolidBlock(BlockPos(x: x, y: top - 1, z: z), true, false))
        let spawnY = region.getDimension2().getSpawnYPosition()
        total += max(h, spawnY)
        inc count
  if count == 0:
    return false
  self.heightPosition = total div count
  let y0 = yOffset + total div count
  self.boundingBox.y1 += y0 - self.boundingBox.y0
  self.boundingBox.y0 = y0
  true

proc destruct(self: ScatteredFeaturePiece) {.impl: "scatteredfeaturepiece_destruct".} =
  discard
