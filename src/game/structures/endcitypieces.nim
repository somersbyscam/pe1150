import api
import game/entity/entitytypes

proc init(T: typedesc[EndCityPieces]) {.impl: "endcitypieces_init".} =
  EndCityPieces.mOverwriteSettings.setIgnoreEntities(true)
  EndCityPieces.mInsertSettings.setIgnoreEntities(true)
  EndCityPieces.mInsertSettings.setIgnoreBlock(Block.mAir)

proc addPiece(manager: var StructureManager, pieces: var seq[StructurePiece], parent: EndCityPiecesEndCityPiece, offset: BlockPos, name: string, rotation: Rotation, overwrite: bool): EndCityPiecesEndCityPiece =
  EndCityPieces.addHelper(pieces, EndCityPieces.createPiece(manager, parent, offset, name, rotation, overwrite))

proc startHouseTower(T: typedesc[EndCityPieces], manager: var StructureManager, pos: BlockPos, rotation: Rotation, pieces: var seq[StructurePiece], random: var Random) {.impl: "endcitypieces_startHouseTower".} =
  var generators: seq[EndCityPiecesSectionGenerator]
  generators.add EndCityPiecesTowerGenerator()
  generators.add EndCityPiecesFatTowerGenerator()
  let bridge = EndCityPiecesTowerBridgeGenerator()
  bridge.construct()
  generators.add bridge
  generators.add EndCityPiecesHouseTowerGenerator()
  let base = EndCityPiecesEndCityPiece()
  base.construct(manager, "base_floor", pos, rotation, true)
  var piece = EndCityPieces.addHelper(pieces, base)
  piece = addPiece(manager, pieces, piece, BlockPos(x: -1, y: 0, z: -1), "second_floor", rotation, false)
  piece = addPiece(manager, pieces, piece, BlockPos(x: -1, y: 4, z: -1), "third_floor", rotation, false)
  piece = addPiece(manager, pieces, piece, BlockPos(x: -1, y: 8, z: -1), "third_roof", rotation, true)
  discard EndCityPieces.recursiveChildren(manager, generators, EndCityPiecesSectionType(0), 1, piece, BlockPos.ZERO, pieces, random)

proc addHelper(T: typedesc[EndCityPieces], pieces: var seq[StructurePiece], piece: EndCityPiecesEndCityPiece): EndCityPiecesEndCityPiece {.impl: "endcitypieces_addHelper".} =
  pieces.add piece
  piece

proc createPiece(T: typedesc[EndCityPieces], manager: var StructureManager, parent: EndCityPiecesEndCityPiece, offset: BlockPos, name: string, rotation: Rotation, overwrite: bool): EndCityPiecesEndCityPiece {.impl: "endcitypieces_createPiece".} =
  result = EndCityPiecesEndCityPiece()
  result.construct(manager, name, parent.templatePosition, rotation, overwrite)
  let move = parent.tmpl.calculateConnectedPosition(parent.settings, offset, result.settings, BlockPos.ZERO)
  result.moveBoundingBox(move.x, move.y, move.z)

proc recursiveChildren(T: typedesc[EndCityPieces], a0: var StructureManager, a1: seq[EndCityPiecesSectionGenerator], a2: EndCityPiecesSectionType, a3: int32, a4: EndCityPiecesEndCityPiece, pos: BlockPos, pieces: var seq[StructurePiece], random: var Random): int32 {.impl: "endcitypieces_recursiveChildren".} =
  if a3 >= 9:
    return 0
  var made: seq[StructurePiece]
  if not a1[int32(a2)].generate(a0, a1, a3, a4, pos, made, random):
    return 0
  let depth = cast[int32](random.genrand_int32() shr 1)
  for i in 0 ..< made.len:
    made[i].genDepth = depth
    let hit = StructurePiece.findCollisionPiece(pieces, made[i].boundingBox)
    if hit != nil and hit.genDepth != a4.genDepth:
      return 0
  for i in 0 ..< made.len:
    pieces.add made[i]
  1

proc generate(self: EndCityPiecesTowerGenerator, manager: var StructureManager, generators: seq[EndCityPiecesSectionGenerator], depth: int32, parent: EndCityPiecesEndCityPiece, offset: BlockPos, pieces: var seq[StructurePiece], random: var Random): bool {.impl: "endcitypieces_generate".} =
  let rotation = parent.settings.getRotation()
  let rx = random.genrand_int32()
  let rz = random.genrand_int32()
  let start = BlockPos(x: cast[int32](rx and 1) + 3, y: -3, z: cast[int32](rz and 1) + 3)
  var piece = addPiece(manager, pieces, parent, start, "tower_base", rotation, true)
  piece = addPiece(manager, pieces, piece, BlockPos(x: 0, y: 7, z: 0), "tower_piece", rotation, true)
  var bridgeFloor: EndCityPiecesEndCityPiece = nil
  if random.genrand_int32() mod 3 == 0:
    bridgeFloor = piece
  let floors = cast[int32](random.genrand_int32() mod 3)
  var i = -1'i32
  while true:
    piece = addPiece(manager, pieces, piece, BlockPos(x: 0, y: 4, z: 0), "tower_piece", rotation, true)
    inc i
    if floors <= i:
      break
    if (random.genrand_int32() and 0x8000000'u32) != 0:
      bridgeFloor = piece
  if bridgeFloor == nil:
    if depth == 7:
      discard addPiece(manager, pieces, piece, BlockPos(x: -1, y: 4, z: -1), "tower_top", rotation, true)
      return true
    return EndCityPieces.recursiveChildren(manager, generators, EndCityPiecesSectionType(1), depth + 1, piece, BlockPos.ZERO, pieces, random) != 0
  for i in 0 ..< EndCityPieces.towerBridges.len:
    if (random.genrand_int32() and 0x8000000'u32) != 0:
      let entry = EndCityPieces.towerBridges[i]
      let bridge = addPiece(manager, pieces, bridgeFloor, entry[1], "bridge_end", RotationUtil.getRotated(rotation, entry[0]), true)
      discard EndCityPieces.recursiveChildren(manager, generators, EndCityPiecesSectionType(2), depth + 1, bridge, BlockPos.ZERO, pieces, random)
  discard addPiece(manager, pieces, piece, BlockPos(x: -1, y: 4, z: -1), "tower_top", rotation, true)
  true

proc generate(self: EndCityPiecesFatTowerGenerator, manager: var StructureManager, generators: seq[EndCityPiecesSectionGenerator], depth: int32, parent: EndCityPiecesEndCityPiece, offset: BlockPos, pieces: var seq[StructurePiece], random: var Random): bool {.impl: "endcitypieces_generateV2".} =
  let rotation = parent.settings.getRotation()
  var piece = addPiece(manager, pieces, parent, BlockPos(x: -3, y: 4, z: -3), "fat_tower_base", rotation, true)
  piece = addPiece(manager, pieces, piece, BlockPos(x: 0, y: 4, z: 0), "fat_tower_middle", rotation, true)
  var floor = 0'i32
  while true:
    if random.genrand_int32() mod 3 == 0:
      break
    piece = addPiece(manager, pieces, piece, BlockPos(x: 0, y: 8, z: 0), "fat_tower_middle", rotation, true)
    for i in 0 ..< EndCityPieces.fatTowerBridges.len:
      if (random.genrand_int32() and 0x8000000'u32) != 0:
        let entry = EndCityPieces.fatTowerBridges[i]
        let bridge = addPiece(manager, pieces, piece, entry[1], "bridge_end", RotationUtil.getRotated(rotation, entry[0]), true)
        discard EndCityPieces.recursiveChildren(manager, generators, EndCityPiecesSectionType(2), depth + 1, bridge, BlockPos.ZERO, pieces, random)
    inc floor
    if floor >= 2:
      break
  discard addPiece(manager, pieces, piece, BlockPos(x: -2, y: 8, z: -2), "fat_tower_top", rotation, true)
  true

proc construct(self: EndCityPiecesTowerBridgeGenerator) {.impl: "endcitypieces_construct".} =
  self.shipCreated = false

proc generate(self: EndCityPiecesTowerBridgeGenerator, manager: var StructureManager, generators: seq[EndCityPiecesSectionGenerator], depth: int32, parent: EndCityPiecesEndCityPiece, offset: BlockPos, pieces: var seq[StructurePiece], random: var Random): bool {.impl: "endcitypieces_generateV3".} =
  let rotation = parent.settings.getRotation()
  let count = cast[int32](random.genrand_int32() and 3)
  var piece = addPiece(manager, pieces, parent, BlockPos(x: 0, y: 0, z: -4), "bridge_piece", rotation, true)
  piece.genDepth = -1
  var y = 0'i32
  var i = -1'i32
  while true:
    if (random.genrand_int32() and 0x8000000'u32) != 0:
      piece = addPiece(manager, pieces, piece, BlockPos(x: 0, y: y, z: -4), "bridge_piece", rotation, true)
      y = 0
    else:
      if (random.genrand_int32() and 0x8000000'u32) != 0:
        piece = addPiece(manager, pieces, piece, BlockPos(x: 0, y: y, z: -4), "bridge_steep_stairs", rotation, true)
      else:
        piece = addPiece(manager, pieces, piece, BlockPos(x: 0, y: y, z: -8), "bridge_gentle_stairs", rotation, true)
      y = 4
    inc i
    if i >= count:
      break
  var ship = false
  if not self.shipCreated:
    let n = cast[uint32](10'i32 -% depth)
    ship = n == 0 or random.genrand_int32() mod n == 0
  if ship:
    let rx = random.genrand_int32()
    let rz = random.genrand_int32()
    let at = BlockPos(x: cast[int32](rx or 0xfffffff8'u32), y: y, z: cast[int32](rz mod 10) - 70)
    discard addPiece(manager, pieces, piece, at, "ship", rotation, true)
    self.shipCreated = true
  else:
    if EndCityPieces.recursiveChildren(manager, generators, EndCityPiecesSectionType(3), depth + 1, piece, BlockPos(x: -3, y: y or 1, z: -11), pieces, random) == 0:
      return false
  piece = addPiece(manager, pieces, piece, BlockPos(x: 4, y: y, z: 0), "bridge_end", RotationUtil.getRotated(rotation, rot180), true)
  piece.genDepth = -1
  true

proc generate(self: EndCityPiecesHouseTowerGenerator, manager: var StructureManager, generators: seq[EndCityPiecesSectionGenerator], depth: int32, parent: EndCityPiecesEndCityPiece, offset: BlockPos, pieces: var seq[StructurePiece], random: var Random): bool {.impl: "endcitypieces_generateV4".} =
  if depth > 8:
    return false
  let rotation = parent.settings.getRotation()
  var piece = addPiece(manager, pieces, parent, offset, "base_floor", rotation, true)
  case random.genrand_int32() mod 3
  of 0:
    discard addPiece(manager, pieces, piece, BlockPos(x: -1, y: 4, z: -1), "base_roof", rotation, true)
    return true
  of 1:
    piece = addPiece(manager, pieces, piece, BlockPos(x: -1, y: 0, z: -1), "second_floor_2", rotation, false)
    piece = addPiece(manager, pieces, piece, BlockPos(x: -1, y: 8, z: -1), "second_roof", rotation, false)
  else:
    piece = addPiece(manager, pieces, piece, BlockPos(x: -1, y: 0, z: -1), "second_floor_2", rotation, false)
    piece = addPiece(manager, pieces, piece, BlockPos(x: -1, y: 4, z: -1), "third_floor_c", rotation, false)
    piece = addPiece(manager, pieces, piece, BlockPos(x: -1, y: 8, z: -1), "third_roof", rotation, true)
  discard EndCityPieces.recursiveChildren(manager, generators, EndCityPiecesSectionType(0), depth + 1, piece, BlockPos.ZERO, pieces, random)
  true

proc construct(self: EndCityPiecesEndCityPiece, manager: var StructureManager) {.impl: "endcitypieces_constructV2".} =
  construct(TemplateStructurePiece(self), 0)
  self.manager = addr manager

proc construct(self: EndCityPiecesEndCityPiece, manager: var StructureManager, name: string, pos: BlockPos, rotation: Rotation, overwrite: bool) {.impl: "endcitypieces_constructV3".} =
  construct(TemplateStructurePiece(self), 0)
  self.manager = addr manager
  self.templateName = name
  self.rotation = rotation
  self.overwrite = overwrite
  self.sentries = @[]
  self.loadAndSetup(pos)

proc loadAndSetup(self: EndCityPiecesEndCityPiece, pos: BlockPos) {.impl: "endcitypieces_loadAndSetup".} =
  let tmpl = self.manager[].getOrCreate("endcity/" & self.templateName)
  var settings = if self.overwrite: EndCityPieces.mOverwriteSettings else: EndCityPieces.mInsertSettings
  settings.setRotation(self.rotation)
  self.setup(tmpl, settings, pos)

proc addAdditionalSaveData(self: EndCityPiecesEndCityPiece, tag: CompoundTag) {.impl: "endcitypieces_addAdditionalSaveData".} =
  TemplateStructurePiece_addAdditionalSaveData(self, tag)
  tag.putString("Template", self.templateName)
  tag.putInt("Rotation", int32(self.rotation))
  tag.putBoolean("Overwrite", self.overwrite)

proc readAdditionalSaveData(self: EndCityPiecesEndCityPiece, tag: CompoundTag) {.impl: "endcitypieces_readAdditionalSaveData".} =
  TemplateStructurePiece_readAdditionalSaveData(self, tag)
  self.templateName = tag.getString("Template")
  self.rotation = cast[Rotation](cast[int16](tag.getInt("Rotation") and 0xffff))
  self.overwrite = tag.getBoolean("Overwrite")
  self.loadAndSetup(self.templatePosition)

proc postProcessMobsAt(self: EndCityPiecesEndCityPiece, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "endcitypieces_postProcessMobsAt".} =
  let level = region.getLevel2()
  var remaining: seq[BlockPos]
  for i in 0 ..< self.sentries.len:
    let at = self.sentries[i]
    if at.x < box.x0 or box.x1 < at.x or at.z < box.z0 or box.z1 < at.z or at.y < box.y0 or box.y1 < at.y:
      remaining.add at
    else:
      let spawner = level.getSpawner()
      var id: EntityDefinitionIdentifier
      id.construct(GlobalScope.entityTypeToString(EntityType(0xb36), EntityTypeNamespaceRules(1)))
      var where: Vec3
      where.construct(at)
      let mob = spawner[].spawnMob(region, id, nil, where, false, true, false)
      if not mob.isNil:
        Shulker(mob).setAttachPos(at)
        mob.setPersistent()
  self.sentries = remaining

proc handleDataMarker(self: EndCityPiecesEndCityPiece, marker: string, pos: BlockPos, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "endcitypieces_handleDataMarker".} =
  if Util.startsWith(marker, "Chest"):
    let below = BlockPos(x: pos.x, y: pos.y -% 1, z: pos.z)
    if box.x0 <= below.x and below.x <= box.x1 and box.z0 <= below.z and below.z <= box.z1 and box.y0 < pos.y and below.y <= box.y1:
      let be = region.getBlockEntity(below)
      if be != nil and be.isType(betChest):
        UtilLootTableUtils.fillChest(region.getLevel2(), ChestBlockEntity(be).container, random, "loot_tables/chests/end_city_treasure.json")
  elif Util.startsWith(marker, "Sentry"):
    if box.x0 <= pos.x and pos.x <= box.x1 and box.z0 <= pos.z and pos.z <= box.z1 and box.y0 <= pos.y and pos.y <= box.y1:
      self.sentries.add pos
  elif Util.startsWith(marker, "Elytra"):
    var data = 2'u32
    let turn = cast[uint16](self.rotation)
    if uint16(turn - 1'u16) < 3'u16:
      data = 0x301'u32 shr ((uint32(turn) - 1'u32) * 8'u32)
    if box.x0 <= pos.x and pos.x <= box.x1 and box.z0 <= pos.z and pos.z <= box.z1 and box.y0 <= pos.y and pos.y <= box.y1:
      if region.setBlockAndData(pos, Block.mItemFrame.blockId, cast[uint8](data and 0xff), 3, nil):
        let be = region.getBlockEntity(pos)
        if be != nil and be.isType(betItemFrame):
          var item: ItemInstance
          item.construct(Item.mElytra, 1)
          ItemFrameBlockEntity(be).setItem(region, item)

proc destruct(self: EndCityPiecesTowerGenerator) {.impl: "endcitypieces_destruct".} =
  discard

proc destruct(self: EndCityPiecesFatTowerGenerator) {.impl: "endcitypieces_destructV2".} =
  discard

proc destruct(self: EndCityPiecesTowerBridgeGenerator) {.impl: "endcitypieces_destructV3".} =
  discard

proc destruct(self: EndCityPiecesHouseTowerGenerator) {.impl: "endcitypieces_destructV4".} =
  discard

proc destruct(self: EndCityPiecesEndCityPiece) {.impl: "endcitypieces_destructV5".} =
  discard

proc getType(self: EndCityPiecesEndCityPiece): StructurePieceType {.impl: "endcitypieces_getType".} =
  sptEndCityPiecesEndCityPiece

proc destruct(self: EndCityPiecesSectionGenerator) {.impl: "endcitypieces_destructV6".} =
  discard
