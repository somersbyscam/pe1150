import api

proc construct(self: AirBlock, name: string, id: int32, material: Material) {.impl: "airblock_construct".} =
  construct(Block(self), name, id, material)
  self.setSolid(false)
  self.thickness = 0.0
  self.renderLayer = BlockRenderLayer(3)
  self.canBuildOver = true
  self.properties = BlockProperty(0)
  self.canSlide = false
  self.canInstatick = false
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32
  self.explosionResistance = 0.0

proc getVisualShape(self: AirBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "airblock_getVisualShape".} =
  AABB.EMPTY

proc getVisualShape(self: AirBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "airblock_getVisualShapeV2".} =
  AABB.EMPTY

proc addCollisionShapes(self: AirBlock, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB], entity: Entity): bool {.impl: "airblock_addCollisionShapes".} =
  false

proc getCollisionShape(self: AirBlock, outAABB: var AABB, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "airblock_getCollisionShape".} =
  false

proc isObstructingChests(self: AirBlock, region: BlockSource, pos: BlockPos): bool {.impl: "airblock_isObstructingChests".} =
  false

proc shouldRenderFace(self: AirBlock, region: BlockSource, pos: BlockPos, face: int8, shape: AABB): bool {.impl: "airblock_shouldRenderFace".} =
  false

proc getAABB(self: AirBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "airblock_getAABB".} =
  AABB.EMPTY

proc addAABBs(self: AirBlock, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB]) {.impl: "airblock_addAABBs".} =
  discard

proc checkIsPathable(self: AirBlock, entity: Entity, lastPathPos: BlockPos, pathPos: BlockPos): bool {.impl: "airblock_checkIsPathable".} =
  true

proc mayPick(self: AirBlock): bool {.impl: "airblock_mayPick".} =
  false

proc mayPick(self: AirBlock, region: BlockSource, aux: int32, liquid: bool): bool {.impl: "airblock_mayPickV2".} =
  false

proc mayPlace(self: AirBlock, region: BlockSource, pos: BlockPos, face: int8): bool {.impl: "airblock_mayPlace".} =
  false

proc mayPlace(self: AirBlock, region: BlockSource, pos: BlockPos): bool {.impl: "airblock_mayPlaceV2".} =
  false

proc tryToPlace(self: AirBlock, region: BlockSource, pos: BlockPos, aux: uint8): bool {.impl: "airblock_tryToPlace".} =
  false

proc tick(self: AirBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "airblock_tick".} =
  discard

proc animateTick(self: AirBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "airblock_animateTick".} =
  discard

proc destroy(self: AirBlock, region: BlockSource, pos: BlockPos, aux: int32, entity: Entity) {.impl: "airblock_destroy".} =
  discard

proc playerWillDestroy(self: AirBlock, player: Player, pos: BlockPos, aux: int32): bool {.impl: "airblock_playerWillDestroy".} =
  false

proc entityInside(self: AirBlock, region: BlockSource, pos: BlockPos, entity: Entity) {.impl: "airblock_entityInside".} =
  discard

proc canHaveExtraData(self: AirBlock): bool {.impl: "airblock_canHaveExtraData".} =
  false

proc canBeSilkTouched(self: AirBlock): bool {.impl: "airblock_canBeSilkTouched".} =
  false

proc destruct(self: AirBlock) {.impl: "airblock_destruct".} =
  Block_destruct(self)

proc isWaterBlocking(self: AirBlock): bool {.impl: "airblock_isWaterBlocking".} =
  false
