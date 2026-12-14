import api, structurestypes
import game/entity/entitytypes

type
  Grid = WoodlandMansionPiecesSimpleGrid
  Placer = WoodlandMansionPiecesMansionPiecePlacer
  Rooms = WoodlandMansionPiecesFloorRoomCollection
  Piece = WoodlandMansionPiecesWoodlandMansionPiece
  Placement = WoodlandMansionPiecesPlacementData

proc stepX(face: int8): int32 {.inline.} =
  if face == 4: -1'i32 elif face == 5: 1'i32 else: 0'i32

proc stepZ(face: int8): int32 {.inline.} =
  if face == 2: -1'i32 elif face == 3: 1'i32 else: 0'i32

proc turned(rotation: Rotation, face: int8): int8 {.inline.} =
  RotationUtil.rotate(rotation, face)

proc plus(rotation: Rotation, quarters: int): Rotation {.inline.} =
  RotationUtil.getRotated(rotation, Rotation(quarters))

proc house(grid: Grid, x: int32, z: int32): bool {.inline.} =
  cast[uint32](grid.get(x, z) - 1) < 4'u32

proc init(T: typedesc[WoodlandMansionPieces]) {.impl: "woodlandmansionpieces_init".} =
  discard

proc startMansion(T: typedesc[WoodlandMansionPieces], manager: var StructureManager, pos: BlockPos, rotation: Rotation, pieces: var seq[StructurePiece], random: var Random) {.impl: "woodlandmansionpieces_startMansion".} =
  discard

proc generateMansion(T: typedesc[WoodlandMansionPieces], manager: var StructureManager, pos: BlockPos, rotation: Rotation, pieces: var seq[StructurePiece], random: var Random) {.impl: "woodlandmansionpieces_generateMansion".} =
  var grid = initWoodlandMansionPiecesMansionGrid(random)
  var placer: WoodlandMansionPiecesMansionPiecePlacer
  placer.manager = addr manager
  placer.random = addr random
  placer.createMansion(pos, rotation, pieces, grid)

proc createMansion(self: var WoodlandMansionPiecesMansionPiecePlacer, pos: BlockPos, rotation: Rotation, pieces: var seq[StructurePiece], a3: var WoodlandMansionPiecesMansionGrid) {.impl: "woodlandmansionpieces_createMansion".} =
  var lower = Placement(rotation: rotation, position: pos, wallType: "wall_flat")
  var upper: Placement
  self.entrance(pieces, lower)
  upper.position = BlockPos(x: lower.position.x, y: lower.position.y + 8, z: lower.position.z)
  upper.rotation = lower.rotation
  upper.wallType = "wall_window"
  let base = a3.baseGrid
  let third = a3.thirdFloorGrid
  let ex = a3.entranceX + 1
  self.startX = ex
  let ey = a3.entranceY
  self.startY = ey + 1
  self.traverseOuterWalls(pieces, lower, base, 3, ex, ey + 1, ex, ey)
  self.traverseOuterWalls(pieces, upper, base, 3, self.startX, self.startY, ex, ey)
  var top = Placement(rotation: lower.rotation,
    position: BlockPos(x: lower.position.x, y: lower.position.y + 19, z: lower.position.z), wallType: "wall_window")
  block search:
    var k = 0'i32
    while k < third.height:
      var l = third.width - 1
      while l >= 0:
        if house(third, l, k):
          top.position = top.position.relative(turned(rotation, 3), (k - self.startY) * 8 + 8)
          top.position = top.position.relative(turned(rotation, 5), (l - self.startX) * 8)
          self.traverseWallPiece(pieces, top)
          self.traverseOuterWalls(pieces, top, third, 3, l, k, l, k)
          break search
        dec l
      inc k
  self.createRoof(pieces, BlockPos(x: pos.x, y: pos.y + 16, z: pos.z), rotation, base, third)
  self.createRoof(pieces, BlockPos(x: pos.x, y: pos.y + 27, z: pos.z), rotation, third, nil)
  let collections = [Rooms(WoodlandMansionPiecesFirstFloorRoomCollection()),
    WoodlandMansionPiecesSecondFloorRoomCollection(), WoodlandMansionPiecesThirdFloorRoomCollection()]
  var doors: seq[int8]
  for floor in 0'i32 .. 2'i32:
    let origin = BlockPos(x: pos.x, y: (if floor == 2: 3'i32 else: 0'i32) + floor * 8 + pos.y, z: pos.z)
    let grid = if floor == 2: third else: base
    let rooms = a3.floorRooms[floor]
    let corridor = if floor == 0: "corridor_floor" else: "corridor_floor_2"
    let carpetWest = if floor == 0: "carpet_west" else: "carpet_west_2"
    let carpetSouth = if floor == 0: "carpet_south" else: "carpet_south_2"
    var z = 0'i32
    while z < grid.height:
      var x = 0'i32
      while x < grid.width:
        if grid.get(x, z) == 1:
          var at = origin.relative(turned(rotation, 3), (z - self.startY) * 8 + 8)
          at = at.relative(turned(rotation, 5), (x - self.startX) * 8)
          pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], corridor, at, rotation))
          if grid.get(x, z - 1) == 1 or (rooms.get(x, z - 1) and 0x800000) != 0:
            let p = at.relative(turned(rotation, 5), 1)
            pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], "carpet_north",
              BlockPos(x: p.x, y: p.y + 1, z: p.z), rotation))
          if grid.get(x + 1, z) == 1 or (rooms.get(x + 1, z) and 0x800000) != 0:
            let p = at.relative(turned(rotation, 3), 1).relative(turned(rotation, 5), 5)
            pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], "carpet_east",
              BlockPos(x: p.x, y: p.y + 1, z: p.z), rotation))
          if grid.get(x, z + 1) == 1 or (rooms.get(x, z + 1) and 0x800000) != 0:
            let p = at.relative(turned(rotation, 3), 5).relative(turned(rotation, 4), 1)
            pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], carpetSouth, p, rotation))
          if grid.get(x - 1, z) == 1 or (rooms.get(x - 1, z) and 0x800000) != 0:
            let p = at.relative(turned(rotation, 4), 1).relative(turned(rotation, 2), 1)
            pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], carpetWest, p, rotation))
        inc x
      inc z
    let wall = if floor == 0: "indoors_wall" else: "indoors_wall_2"
    let door = if floor == 0: "indoors_door" else: "indoors_door_2"
    z = 0
    while z < grid.height:
      var x = 0'i32
      while x < grid.width:
        let topRoom = floor == 2 and grid.get(x, z) == 3
        if grid.get(x, z) == 2 or topRoom:
          let cell = rooms.get(x, z)
          doors.setLen(0)
          if (cell and 0x200000) != 0:
            for face in FacingPlane.HORIZONTAL:
              if grid.get(x + stepX(face), z + stepZ(face)) == 1:
                doors.add(face)
          var entry: int8
          if doors.len == 0:
            entry = if (cell and 0x100000) != 0: 1'i8 else: 6'i8
          else:
            entry = doors[int(self.random[].genrand_int32() mod uint32(doors.len))]
          var at = origin.relative(turned(rotation, 3), (z - self.startY) * 8 + 8)
          at = at.relative(turned(rotation, 5), (x - self.startX) * 8 - 1)
          let roomId = cell and 0xffff
          if house(grid, x - 1, z) and not a3.isRoomId(grid, x - 1, z, floor, roomId):
            pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[],
              (if entry == 4: door else: wall), at, rotation))
          let stairsEnd = topRoom and (cell and 0x800000) != 0
          if grid.get(x + 1, z) == 1 and not stairsEnd:
            let p = at.relative(turned(rotation, 5), 8)
            pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[],
              (if entry == 5: door else: wall), p, rotation))
          if house(grid, x, z + 1) and not a3.isRoomId(grid, x, z + 1, floor, roomId):
            let p = at.relative(turned(rotation, 3), 7).relative(turned(rotation, 5), 7)
            pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[],
              (if entry == 3: door else: wall), p, plus(rotation, 1)))
          if not stairsEnd and grid.get(x, z - 1) == 1:
            let p = at.relative(turned(rotation, 2), 1).relative(turned(rotation, 5), 7)
            pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[],
              (if entry == 2: door else: wall), p, plus(rotation, 1)))
          let kind = cell and 0xf0000
          if kind == 0x20000:
            if entry != 6:
              let along = cast[int8](a3.get1x2RoomDirection(grid, x, z, floor, roomId))
              self.addRoom1x2(pieces, at, rotation, along, entry, collections[floor], (cell and 0x400000) != 0)
          elif kind == 0x10000:
            self.addRoom1x1(pieces, at, rotation, entry, collections[floor])
          elif kind == 0x40000:
            if entry == 1:
              self.addRoom2x2Secret(pieces, at, rotation, collections[floor])
            elif entry != 6:
              var side = Facing.getClockWise(entry)
              if not a3.isRoomId(grid, x + stepX(side), z + stepZ(side), floor, roomId):
                side = Facing.OPPOSITE_FACING[side]
              self.addRoom2x2(pieces, at, rotation, side, entry, collections[floor])
        inc x
      inc z

proc construct(self: WoodlandMansionPiecesWoodlandMansionPiece, manager: var StructureManager, name: string, pos: BlockPos, rotation: Rotation) {.impl: "woodlandmansionpieces_construct".} =
  construct(self, manager, name, pos, rotation, Mirror(0))

proc construct(self: WoodlandMansionPiecesWoodlandMansionPiece, manager: var StructureManager, name: string, pos: BlockPos, rotation: Rotation, mirror: Mirror) {.impl: "woodlandmansionpieces_constructV2".} =
  construct(TemplateStructurePiece(self), 0)
  self.manager = addr manager
  self.templateName = name
  self.rotation = rotation
  self.mirror = mirror
  self.position = pos
  self.warriors = @[]
  self.mages = @[]
  self.loadTemplate()

proc loadTemplate(self: WoodlandMansionPiecesWoodlandMansionPiece) {.impl: "woodlandmansionpieces_loadTemplate".} =
  let tmpl = self.manager[].getOrCreate("mansion/" & self.templateName)
  var settings: StructureSettings
  construct(settings)
  settings.setRotation(self.rotation)
  settings.setIgnoreEntities(true)
  settings.setMirror(self.mirror)
  self.setup(tmpl, settings, self.position)

proc construct(self: WoodlandMansionPiecesWoodlandMansionPiece, manager: var StructureManager) {.impl: "woodlandmansionpieces_constructV3".} =
  construct(TemplateStructurePiece(self), 0)
  self.manager = addr manager

proc addAdditionalSaveData(self: WoodlandMansionPiecesWoodlandMansionPiece, tag: CompoundTag) {.impl: "woodlandmansionpieces_addAdditionalSaveData".} =
  TemplateStructurePiece_addAdditionalSaveData(self, tag)
  tag.putString("Template", self.templateName)
  tag.putInt("Rotation", int32(self.rotation))
  tag.putInt("Mirror", int32(self.mirror))

proc readAdditionalSaveData(self: WoodlandMansionPiecesWoodlandMansionPiece, tag: CompoundTag) {.impl: "woodlandmansionpieces_readAdditionalSaveData".} =
  TemplateStructurePiece_readAdditionalSaveData(self, tag)
  self.templateName = tag.getString("Template")
  self.rotation = cast[Rotation](cast[int16](tag.getInt("Rotation") and 0xffff))
  self.mirror = cast[Mirror](tag.getInt("Mirror"))
  self.loadTemplate()

proc handleDataMarker(self: WoodlandMansionPiecesWoodlandMansionPiece, marker: string, pos: BlockPos, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "woodlandmansionpieces_handleDataMarker".} =
  if Util.startsWith(marker, "Chest"):
    self.addChest(marker, pos, region, random, box)
  elif marker == "Mage":
    self.mages.add(pos)
  elif marker == "Warrior":
    self.warriors.add(pos)

proc addChest(self: WoodlandMansionPiecesWoodlandMansionPiece, lootTable: string, pos: BlockPos, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "woodlandmansionpieces_addChest".} =
  let rotation = uint32(cast[uint16](self.settings.getRotation()))
  let mirror = self.settings.getMirror()
  var side = if lootTable == "ChestWest": 3'u32 elif lootTable == "ChestEast": 1'u32 elif lootTable == "ChestSouth": 2'u32 else: 0'u32
  if mirror == Mirror(2) and (side or 2) == 3:
    side += 2
  if mirror == Mirror(1) and (side or 2) == 2:
    side += 2
  const facing = [2'u8, 5, 3, 4]
  let data = facing[int((rotation + side) mod 4)]
  if box.x0 <= pos.x and pos.x <= box.x1 and box.z0 <= pos.z and pos.z <= box.z1 and box.y0 <= pos.y and pos.y <= box.y1:
    let chest = bid(mChest)
    if region.getBlockID(pos) != chest:
      discard region.setBlockAndData(pos, chest, data, 4, nil)
      let be = region.getBlockEntity(pos)
      if be != nil:
        UtilLootTableUtils.fillChest(region.getLevel2(), ChestBlockEntity(be).container, random, "loot_tables/chests/woodland_mansion.json")

proc postProcessMobsAt(self: WoodlandMansionPiecesWoodlandMansionPiece, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "woodlandmansionpieces_postProcessMobsAt".} =
  var waiting: seq[BlockPos]
  for p in self.mages:
    if p.x < box.x0 or box.x1 < p.x or p.z < box.z0 or box.z1 < p.z or p.y < box.y0 or box.y1 < p.y:
      waiting.add(p)
    else:
      let ident = initEntityDefinitionIdentifier("minecraft",
        GlobalScope.entityTypeToString(EntityType(0xb68), EntityTypeNamespaceRules(0)), "minecraft:evocation_illager")
      let made = EntityFactory.createSpawnedEntity(ident, nil, initVec3(p), Vec2.ZERO)
      discard region.getLevel2().addEntity(region, made)
  self.mages = waiting
  waiting = @[]
  for p in self.warriors:
    if p.x < box.x0 or box.x1 < p.x or p.z < box.z0 or box.z1 < p.z or p.y < box.y0 or box.y1 < p.y:
      waiting.add(p)
    else:
      let ident = initEntityDefinitionIdentifier("minecraft",
        GlobalScope.entityTypeToString(EntityType(0xb39), EntityTypeNamespaceRules(0)), "minecraft:vindicator")
      let made = EntityFactory.createSpawnedEntity(ident, nil, initVec3(p), Vec2.ZERO)
      made.setPersistent()
      discard region.getLevel2().addEntity(region, made)
  self.warriors = waiting

proc construct(self: var WoodlandMansionPiecesMansionPiecePlacer, manager: var StructureManager, random: var Random) {.impl: "woodlandmansionpieces_constructV4".} =
  self.manager = addr manager
  self.random = addr random

proc entrance(self: var WoodlandMansionPiecesMansionPiecePlacer, pieces: var seq[StructurePiece], a1: var WoodlandMansionPiecesPlacementData) {.impl: "woodlandmansionpieces_entrance".} =
  let at = a1.position.relative(turned(a1.rotation, 4), 9)
  pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], "entrance", at, a1.rotation))
  a1.position = a1.position.relative(turned(a1.rotation, 3), 16)

proc traverseOuterWalls(self: var WoodlandMansionPiecesMansionPiecePlacer, pieces: var seq[StructurePiece], a1: var WoodlandMansionPiecesPlacementData, a2: WoodlandMansionPiecesSimpleGrid, a3: int8, a4: int32, a5: int32, a6: int32, a7: int32) {.impl: "woodlandmansionpieces_traverseOuterWalls".} =
  var x = a4
  var z = a5
  var dir = a3
  while true:
    let nx = x + stepX(dir)
    let nz = z + stepZ(dir)
    if house(a2, nx, nz):
      let left = Facing.getCounterClockWise(dir)
      if house(a2, nx + stepX(left), nz + stepZ(left)):
        self.traverseInnerTurn(pieces, a1)
        dir = left
        x = nx
        z = nz
      else:
        x = nx
        z = nz
        if not (dir == a3 and x == a6 and z == a7):
          self.traverseWallPiece(pieces, a1)
    else:
      self.traverseTurn(pieces, a1)
      dir = Facing.getClockWise(dir)
      if not (x == a6 and z == a7 and dir == a3):
        self.traverseWallPiece(pieces, a1)
    if x == a6 and z == a7 and dir == a3:
      return

proc isHouse(T: typedesc[WoodlandMansionPiecesMansionGrid], grid: WoodlandMansionPiecesSimpleGrid, x: int32, z: int32): bool {.impl: "woodlandmansionpieces_isHouse".} =
  cast[uint32](grid.get(x, z) - 1) < 4'u32

proc traverseWallPiece(self: var WoodlandMansionPiecesMansionPiecePlacer, pieces: var seq[StructurePiece], a1: var WoodlandMansionPiecesPlacementData) {.impl: "woodlandmansionpieces_traverseWallPiece".} =
  let at = a1.position.relative(turned(a1.rotation, 5), 7)
  pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], a1.wallType, at, a1.rotation, Mirror(0)))
  a1.position = a1.position.relative(turned(a1.rotation, 3), 8)

proc createRoof(self: var WoodlandMansionPiecesMansionPiecePlacer, pieces: var seq[StructurePiece], pos: BlockPos, rotation: Rotation, a3: WoodlandMansionPiecesSimpleGrid, a4: WoodlandMansionPiecesSimpleGrid) {.impl: "woodlandmansionpieces_createRoof".} =
  template cellOrigin(x, z: int32): BlockPos =
    pos.relative(turned(rotation, 3), (z - self.startY) * 8 + 8).relative(turned(rotation, 5), (x - self.startX) * 8)
  template put(name: string, at: BlockPos, turn: Rotation) =
    pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], name, at, turn))
  var z = 0'i32
  while z < a3.height:
    var x = 0'i32
    while x < a3.width:
      let at = cellOrigin(x, z)
      let covered = a4 != nil and house(a4, x, z)
      if not covered and house(a3, x, z):
        put("roof", BlockPos(x: at.x, y: at.y + 3, z: at.z), rotation)
        if not house(a3, x + 1, z):
          put("roof_front", at.relative(turned(rotation, 5), 6), rotation)
        if not house(a3, x - 1, z):
          put("roof_front", at.relative(turned(rotation, 5), 0).relative(turned(rotation, 3), 7), plus(rotation, 2))
        if not house(a3, x, z - 1):
          put("roof_front", at.relative(turned(rotation, 4), 1), plus(rotation, 3))
        if not house(a3, x, z + 1):
          put("roof_front", at.relative(turned(rotation, 5), 6).relative(turned(rotation, 3), 6), plus(rotation, 1))
      inc x
    inc z
  if a4 != nil:
    z = 0
    while z < a3.height:
      var x = 0'i32
      while x < a3.width:
        let at = cellOrigin(x, z)
        if house(a4, x, z) and house(a3, x, z):
          if not house(a3, x + 1, z):
            put("small_wall", at.relative(turned(rotation, 5), 7), rotation)
          if not house(a3, x - 1, z):
            put("small_wall", at.relative(turned(rotation, 4), 1).relative(turned(rotation, 3), 6), plus(rotation, 2))
          if not house(a3, x, z - 1):
            put("small_wall", at.relative(turned(rotation, 4), 0).relative(turned(rotation, 2), 1), plus(rotation, 3))
          if not house(a3, x, z + 1):
            put("small_wall", at.relative(turned(rotation, 5), 6).relative(turned(rotation, 3), 7), plus(rotation, 1))
          if not house(a3, x + 1, z):
            if not house(a3, x, z - 1):
              put("small_wall_corner", at.relative(turned(rotation, 5), 7).relative(turned(rotation, 2), 2), rotation)
            if not house(a3, x, z + 1):
              put("small_wall_corner", at.relative(turned(rotation, 5), 8).relative(turned(rotation, 3), 7), plus(rotation, 1))
          if not house(a3, x - 1, z):
            if not house(a3, x, z - 1):
              put("small_wall_corner", at.relative(turned(rotation, 4), 2).relative(turned(rotation, 2), 1), plus(rotation, 3))
            if not house(a3, x, z + 1):
              put("small_wall_corner", at.relative(turned(rotation, 4), 1).relative(turned(rotation, 3), 8), plus(rotation, 2))
        inc x
      inc z
  z = 0
  while z < a3.height:
    var x = 0'i32
    while x < a3.width:
      let at = cellOrigin(x, z)
      let covered = a4 != nil and house(a4, x, z)
      if not covered and house(a3, x, z):
        if not house(a3, x + 1, z):
          let east = at.relative(turned(rotation, 5), 6)
          if house(a3, x, z + 1):
            if house(a3, x + 1, z + 1):
              put("roof_inner_corner", east.relative(turned(rotation, 3), 5), rotation)
          else:
            put("roof_corner", east.relative(turned(rotation, 3), 6), rotation)
          if house(a3, x, z - 1):
            if house(a3, x + 1, z - 1):
              put("roof_inner_corner", at.relative(turned(rotation, 5), 9).relative(turned(rotation, 2), 2), plus(rotation, 1))
          else:
            put("roof_corner", east, plus(rotation, 3))
        if not house(a3, x - 1, z):
          let west = at.relative(turned(rotation, 5), 0).relative(turned(rotation, 3), 0)
          if house(a3, x, z + 1):
            if house(a3, x - 1, z + 1):
              put("roof_inner_corner", west.relative(turned(rotation, 3), 8).relative(turned(rotation, 4), 3), plus(rotation, 3))
          else:
            put("roof_corner", west.relative(turned(rotation, 3), 6), plus(rotation, 1))
          if house(a3, x, z - 1):
            if house(a3, x - 1, z - 1):
              put("roof_inner_corner", west.relative(turned(rotation, 3), 1), plus(rotation, 2))
          else:
            put("roof_corner", west, plus(rotation, 2))
      inc x
    inc z

proc get(self: WoodlandMansionPiecesSimpleGrid, x: int32, z: int32): int32 {.impl: "woodlandmansionpieces_get".} =
  if x < 0 or z < 0 or self.width <= x or self.height <= z:
    return self.valueIfOutside
  self.data[x][z]

proc isRoomId(self: WoodlandMansionPiecesMansionGrid, grid: WoodlandMansionPiecesSimpleGrid, x: int32, z: int32, floor: int32, roomId: int32): bool {.impl: "woodlandmansionpieces_isRoomId".} =
  (self.floorRooms[floor].get(x, z) and 0xffff) == roomId

proc addRoom1x1(self: var WoodlandMansionPiecesMansionPiecePlacer, pieces: var seq[StructurePiece], pos: BlockPos, rotation: Rotation, a3: int8, a4: WoodlandMansionPiecesFloorRoomCollection) {.impl: "woodlandmansionpieces_addRoom1x1".} =
  var name = a4.get1x1(self.random[])
  var turn = Rotation(0)
  case a3
  of 2: turn = plus(Rotation(0), 3)
  of 3: turn = plus(Rotation(0), 1)
  of 4: turn = plus(Rotation(0), 2)
  of 5: discard
  else: name = a4.get1x1Secret(self.random[])
  let zero = StructureTemplate.getZeroPositionWithTransform(BlockPos(x: 1, y: 0, z: 0), Mirror(0), turn, 7, 7)
  let total = RotationUtil.getRotated(turn, rotation)
  let off = RotationUtil.rotate(zero, rotation)
  pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], name,
    BlockPos(x: off.x + pos.x, y: pos.y, z: off.z + pos.z), total, Mirror(0)))

proc get1x2RoomDirection(self: WoodlandMansionPiecesMansionGrid, grid: WoodlandMansionPiecesSimpleGrid, x: int32, z: int32, floor: int32, roomId: int32): int32 {.impl: "woodlandmansionpieces_get1x2RoomDirection".} =
  for face in FacingPlane.HORIZONTAL:
    if (self.floorRooms[floor].get(x + stepX(face), z + stepZ(face)) and 0xffff) == roomId:
      return int32(face)
  6

proc addRoom1x2(self: var WoodlandMansionPiecesMansionPiecePlacer, pieces: var seq[StructurePiece], pos: BlockPos, rotation: Rotation, a3: int8, a4: int8, a5: WoodlandMansionPiecesFloorRoomCollection, flag: bool) {.impl: "woodlandmansionpieces_addRoom1x2".} =
  template east(n: int32): BlockPos = pos.relative(turned(rotation, 5), n)
  template south(p: BlockPos, n: int32): BlockPos = p.relative(turned(rotation, 3), n)
  template side(at: BlockPos, turn: int, mirror: int) =
    let p = at
    let name = a5.get1x2SideEntrance(self.random[], flag)
    pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], name, p,
      (if turn == 0: rotation else: plus(rotation, turn)), Mirror(mirror)))
  template front(at: BlockPos, turn: int) =
    let p = at
    let name = a5.get1x2FrontEntrance(self.random[], flag)
    pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], name, p,
      (if turn == 0: rotation else: plus(rotation, turn)), Mirror(0)))
  template secret(at: BlockPos, turn: int) =
    let p = at
    let name = a5.get1x2Secret(self.random[])
    pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], name, p,
      (if turn == 0: rotation else: plus(rotation, turn)), Mirror(0)))
  if a3 == 3 and a4 == 5:
    side(east(1), 0, 0)
  elif a3 == 2 and a4 == 5:
    side(south(east(1), 6), 0, 1)
  elif a3 == 2 and a4 == 4:
    side(south(east(7), 6), 2, 0)
  elif a3 == 3 and a4 == 4:
    side(east(7), 0, 2)
  elif a3 == 5 and a4 == 3:
    side(east(1), 1, 1)
  elif a3 == 4 and a4 == 3:
    side(east(7), 1, 0)
  elif a3 == 4 and a4 == 2:
    side(south(east(7), 6), 1, 2)
  elif a3 == 5 and a4 == 2:
    side(south(east(1), 6), 3, 0)
  elif a3 == 2 and a4 == 3:
    front(east(1).relative(turned(rotation, 2), 8), 0)
  elif a3 == 3 and a4 == 2:
    front(south(east(7), 14), 2)
  elif a3 == 5 and a4 == 4:
    front(east(15), 1)
  elif a3 == 4 and a4 == 5:
    front(south(pos.relative(turned(rotation, 4), 7), 6), 3)
  elif a3 == 5 and a4 == 1:
    secret(east(15), 1)
  elif a3 == 3 and a4 == 1:
    secret(east(1).relative(turned(rotation, 2), 0), 0)

proc addRoom2x2(self: var WoodlandMansionPiecesMansionPiecePlacer, pieces: var seq[StructurePiece], pos: BlockPos, rotation: Rotation, a3: int8, a4: int8, a5: WoodlandMansionPiecesFloorRoomCollection) {.impl: "woodlandmansionpieces_addRoom2x2".} =
  var alongEast = -7'i32
  var alongSouth = 0'i32
  var turn = rotation
  var mirror = 0
  if a3 == 3 and a4 == 5:
    discard
  elif a3 == 2 and a4 == 5:
    alongSouth = 6
    mirror = 1
  elif a3 == 5 and a4 == 2:
    alongEast = 1
    alongSouth = 14
    turn = plus(rotation, 3)
  elif a3 == 4 and a4 == 2:
    alongEast = 7
    alongSouth = 14
    turn = plus(rotation, 3)
    mirror = 1
  elif a3 == 4 and a4 == 3:
    alongEast = 7
    alongSouth = -8
    turn = plus(rotation, 1)
  elif a3 == 5 and a4 == 3:
    alongEast = 1
    alongSouth = -8
    turn = plus(rotation, 1)
    mirror = 1
  elif a3 == 2 and a4 == 4:
    alongEast = 15
    alongSouth = 6
    turn = plus(rotation, 2)
  elif a3 == 3 and a4 == 4:
    alongEast = 15
    mirror = 2
  else:
    alongEast = 0
  let at = pos.relative(turned(rotation, 5), alongEast).relative(turned(rotation, 3), alongSouth)
  let name = a5.get2x2(self.random[])
  pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], name, at, turn, Mirror(mirror)))

proc addRoom2x2Secret(self: var WoodlandMansionPiecesMansionPiecePlacer, pieces: var seq[StructurePiece], pos: BlockPos, rotation: Rotation, a3: WoodlandMansionPiecesFloorRoomCollection) {.impl: "woodlandmansionpieces_addRoom2x2Secret".} =
  let at = pos.relative(turned(rotation, 5), 1)
  let name = a3.get2x2Secret(self.random[])
  pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], name, at, rotation, Mirror(0)))

proc traverseTurn(self: var WoodlandMansionPiecesMansionPiecePlacer, pieces: var seq[StructurePiece], a1: var WoodlandMansionPiecesPlacementData) {.impl: "woodlandmansionpieces_traverseTurn".} =
  a1.position = a1.position.relative(turned(a1.rotation, 3), -1)
  pieces.add(newWoodlandMansionPiecesWoodlandMansionPiece(self.manager[], "wall_corner", a1.position, a1.rotation))
  a1.position = a1.position.relative(turned(a1.rotation, 3), -7)
  a1.position = a1.position.relative(turned(a1.rotation, 4), -6)
  a1.rotation = plus(a1.rotation, 1)

proc traverseInnerTurn(self: var WoodlandMansionPiecesMansionPiecePlacer, pieces: var seq[StructurePiece], a1: var WoodlandMansionPiecesPlacementData) {.impl: "woodlandmansionpieces_traverseInnerTurn".} =
  a1.position = a1.position.relative(turned(a1.rotation, 3), 6)
  a1.position = a1.position.relative(turned(a1.rotation, 5), 8)
  a1.rotation = plus(a1.rotation, 3)

proc construct(self: WoodlandMansionPiecesSimpleGrid, width: int32, height: int32, valueIfOutside: int32) {.impl: "woodlandmansionpieces_constructV5".} =
  self.width = width
  self.height = height
  self.valueIfOutside = valueIfOutside
  self.data = newSeq[seq[int32]](width)
  for column in self.data.mitems:
    column = newSeq[int32](height)

proc set(self: WoodlandMansionPiecesSimpleGrid, x: int32, z: int32, value: int32) {.impl: "woodlandmansionpieces_set".} =
  if x >= 0 and z >= 0 and self.width > x and self.height > z:
    self.data[x][z] = value

proc set(self: WoodlandMansionPiecesSimpleGrid, x0: int32, z0: int32, x1: int32, z1: int32, value: int32) {.impl: "woodlandmansionpieces_setV2".} =
  if z0 > z1 or x0 > x1:
    return
  for z in z0 .. z1:
    for x in x0 .. x1:
      if z >= 0 and x >= 0 and self.width > x and self.height > z:
        self.data[x][z] = value

proc setIf(self: WoodlandMansionPiecesSimpleGrid, x: int32, z: int32, ifValue: int32, value: int32) {.impl: "woodlandmansionpieces_setIf".} =
  if self.get(x, z) == ifValue:
    self.set(x, z, value)

proc edgesTo(self: WoodlandMansionPiecesSimpleGrid, x: int32, z: int32, value: int32): bool {.impl: "woodlandmansionpieces_edgesTo".} =
  self.get(x - 1, z) == value or self.get(x + 1, z) == value or self.get(x, z + 1) == value or self.get(x, z - 1) == value

proc construct(self: var WoodlandMansionPiecesMansionGrid, random: var Random) {.impl: "woodlandmansionpieces_constructV6".} =
  self.random = addr random
  self.entranceX = 7
  self.entranceY = 4
  self.floorRooms = @[]
  self.thirdFloorGrid = nil
  let base = newWoodlandMansionPiecesSimpleGrid(11, 11, 5)
  self.baseGrid = base
  let ex = self.entranceX
  let ey = self.entranceY
  base.set(ex, ey, ex + 1, ey + 1, 3)
  base.set(ex - 1, ey, ex - 1, ey + 1, 2)
  base.set(ex + 2, ey - 2, ex + 3, ey + 3, 5)
  base.set(ex + 1, ey - 2, ex + 1, ey - 1, 1)
  base.set(ex + 1, ey + 2, ex + 1, ey + 3, 1)
  base.set(ex - 1, ey - 1, 1)
  base.set(ex - 1, ey + 2, 1)
  base.set(0, 0, 11, 1, 5)
  base.set(0, 9, 11, 11, 5)
  self.recursiveCorridor(base, self.entranceX, self.entranceY - 2, 4, 6)
  self.recursiveCorridor(base, self.entranceX, self.entranceY + 3, 4, 6)
  self.recursiveCorridor(base, self.entranceX - 2, self.entranceY - 1, 4, 3)
  self.recursiveCorridor(base, self.entranceX - 2, self.entranceY + 2, 4, 3)
  while self.cleanEdges(base):
    discard
  for i in 0 ..< 3:
    self.floorRooms.add(newWoodlandMansionPiecesSimpleGrid(11, 11, 5))
  self.identifyRooms(base, self.floorRooms[0])
  self.identifyRooms(base, self.floorRooms[1])
  self.floorRooms[0].set(self.entranceX + 1, self.entranceY, self.entranceX + 1, self.entranceY + 1, 0x800000)
  self.floorRooms[1].set(self.entranceX + 1, self.entranceY, self.entranceX + 1, self.entranceY + 1, 0x800000)
  self.thirdFloorGrid = newWoodlandMansionPiecesSimpleGrid(base.width, base.height, 5)
  self.setupThirdFloor()
  self.identifyRooms(self.thirdFloorGrid, self.floorRooms[2])

proc recursiveCorridor(self: var WoodlandMansionPiecesMansionGrid, grid: WoodlandMansionPiecesSimpleGrid, x: int32, z: int32, direction: int8, depth: int32) {.impl: "woodlandmansionpieces_recursiveCorridor".} =
  if depth <= 0:
    return
  grid.set(x, z, 1)
  let dx = stepX(direction)
  let dz = stepZ(direction)
  let nx = x + dx
  let nz = z + dz
  grid.setIf(nx, nz, 0, 1)
  let back = Facing.OPPOSITE_FACING[direction]
  for i in 0 ..< 8:
    let face = Facing.BY2DDATA[int(self.random[].genrand_int32() and 3'u32)]
    if face != back and (face != 5 or (self.random[].genrand_int32() and 0x8000000'u32) == 0):
      let fx = stepX(face)
      let fz = stepZ(face)
      if grid.get(nx + fx, nz + fz) == 0 and grid.get(nx + fx * 2, nz + fz * 2) == 0:
        self.recursiveCorridor(grid, nx + fx, nz + fz, face, depth - 1)
        break
  let right = Facing.getClockWise(direction)
  let left = Facing.getCounterClockWise(direction)
  let rx = stepX(right)
  let rz = stepZ(right)
  let lx = stepX(left)
  let lz = stepZ(left)
  grid.setIf(x + rx, z + rz, 0, 2)
  grid.setIf(x + lx, z + lz, 0, 2)
  grid.setIf(nx + rx, nz + rz, 0, 2)
  grid.setIf(nx + lx, nz + lz, 0, 2)
  grid.setIf(x + dx * 2, z + dz * 2, 0, 2)
  grid.setIf(x + rx * 2, z + rz * 2, 0, 2)
  grid.setIf(x + lx * 2, z + lz * 2, 0, 2)

proc cleanEdges(self: var WoodlandMansionPiecesMansionGrid, grid: WoodlandMansionPiecesSimpleGrid): bool {.impl: "woodlandmansionpieces_cleanEdges".} =
  var z = 0'i32
  while z < grid.height:
    var x = 0'i32
    while x < grid.width:
      if grid.get(x, z) == 0:
        let sides = ord(house(grid, x + 1, z)) + ord(house(grid, x - 1, z)) + ord(house(grid, x, z + 1)) + ord(house(grid, x, z - 1))
        if sides >= 3:
          result = true
          grid.set(x, z, 2)
        elif sides == 2:
          let corners = ord(house(grid, x + 1, z + 1)) + ord(house(grid, x - 1, z + 1)) + ord(house(grid, x + 1, z - 1)) + ord(house(grid, x - 1, z - 1))
          if corners < 2:
            result = true
            grid.set(x, z, 2)
      inc x
    inc z

proc identifyRooms(self: var WoodlandMansionPiecesMansionGrid, grid: WoodlandMansionPiecesSimpleGrid, rooms: WoodlandMansionPiecesSimpleGrid) {.impl: "woodlandmansionpieces_identifyRooms".} =
  var cells: seq[GridPos]
  var z = 0'i32
  while z < grid.height:
    var x = 0'i32
    while x < grid.width:
      if grid.get(x, z) == 2:
        cells.add(GridPos(x: x, z: z))
      inc x
    inc z
  deterministicRandomShuffle(cells, self.random[])
  var roomId = 10'i32
  for cell in cells:
    let k = cell.x
    let l = cell.z
    if rooms.get(k, l) != 0:
      continue
    var x0 = k
    var x1 = k
    var z0 = l
    var z1 = l
    var kind = 0x10000'i32
    if rooms.get(k + 1, l) == 0 and rooms.get(k, l + 1) == 0 and rooms.get(k + 1, l + 1) == 0 and
        grid.get(k + 1, l) == 2 and grid.get(k, l + 1) == 2 and grid.get(k + 1, l + 1) == 2:
      inc x1
      inc z1
      kind = 0x40000
    elif rooms.get(k - 1, l) == 0 and rooms.get(k, l + 1) == 0 and rooms.get(k - 1, l + 1) == 0 and
        grid.get(k - 1, l) == 2 and grid.get(k, l + 1) == 2 and grid.get(k - 1, l + 1) == 2:
      dec x0
      inc z1
      kind = 0x40000
    elif rooms.get(k - 1, l) == 0 and rooms.get(k, l - 1) == 0 and rooms.get(k - 1, l - 1) == 0 and
        grid.get(k - 1, l) == 2 and grid.get(k, l - 1) == 2 and grid.get(k - 1, l - 1) == 2:
      dec x0
      dec z0
      kind = 0x40000
    elif rooms.get(k + 1, l) == 0 and grid.get(k + 1, l) == 2:
      inc x1
      kind = 0x20000
    elif rooms.get(k, l + 1) == 0 and grid.get(k, l + 1) == 2:
      inc z1
      kind = 0x20000
    elif rooms.get(k - 1, l) == 0 and grid.get(k - 1, l) == 2:
      dec x0
      kind = 0x20000
    elif rooms.get(k, l - 1) == 0 and grid.get(k, l - 1) == 2:
      dec z0
      kind = 0x20000
    var doorX = if (self.random[].genrand_int32() and 0x8000000'u32) != 0: x0 else: x1
    var doorZ = if (self.random[].genrand_int32() and 0x8000000'u32) != 0: z0 else: z1
    var doorFlags = 0x300000'i32
    if not grid.edgesTo(doorX, doorZ, 1):
      doorX = if doorX != x0: x0 else: x1
      doorZ = if doorZ != z0: z0 else: z1
      if not grid.edgesTo(doorX, doorZ, 1):
        doorZ = if doorZ != z0: z0 else: z1
        if not grid.edgesTo(doorX, doorZ, 1):
          doorX = if doorX != x0: x0 else: x1
          doorZ = if doorZ != z0: z0 else: z1
          if not grid.edgesTo(doorX, doorZ, 1):
            doorFlags = 0x100000
            doorX = x0
            doorZ = z0
    for cz in z0 .. z1:
      for cx in x0 .. x1:
        if cx == doorX and cz == doorZ:
          rooms.set(cx, cz, doorFlags or kind or roomId)
        else:
          rooms.set(cx, cz, kind or roomId)
    inc roomId

proc setupThirdFloor(self: var WoodlandMansionPiecesMansionGrid) {.impl: "woodlandmansionpieces_setupThirdFloor".} =
  let third = self.thirdFloorGrid
  let second = self.floorRooms[1]
  var candidates: seq[GridPos]
  var z = 0'i32
  while z < third.height:
    var x = 0'i32
    while x < third.width:
      if (second.get(x, z) and 0x2f0000) == 0x220000:
        candidates.add(GridPos(x: x, z: z))
      inc x
    inc z
  if candidates.len == 0:
    third.set(0, 0, third.width, third.height, 5)
    return
  let chosen = candidates[int(self.random[].genrand_int32() mod uint32(candidates.len))]
  let cell = second.get(chosen.x, chosen.z)
  second.set(chosen.x, chosen.z, cell or 0x400000)
  let along = cast[int8](self.get1x2RoomDirection(self.baseGrid, chosen.x, chosen.z, 1, cell and 0xffff))
  let sx = chosen.x + stepX(along)
  let sz = chosen.z + stepZ(along)
  z = 0
  while z < third.height:
    var x = 0'i32
    while x < third.width:
      if not house(self.baseGrid, x, z):
        third.set(x, z, 5)
      elif z == chosen.z and x == chosen.x:
        third.set(x, z, 3)
      elif z == sz and x == sx:
        third.set(x, z, 3)
        self.floorRooms[2].set(x, z, 0x800000)
      inc x
    inc z
  var open: seq[int8]
  for face in FacingPlane.HORIZONTAL:
    if third.get(sx + stepX(face), sz + stepZ(face)) == 0:
      open.add(face)
  if open.len == 0:
    third.set(0, 0, third.width, third.height, 5)
    second.set(chosen.x, chosen.z, cell)
    return
  let face = open[int(self.random[].genrand_int32() mod uint32(open.len))]
  self.recursiveCorridor(third, sx + stepX(face), sz + stepZ(face), face, 4)
  while self.cleanEdges(third):
    discard

proc get1x1(self: WoodlandMansionPiecesFirstFloorRoomCollection, random: var Random): string {.impl: "woodlandmansionpieces_get1x1".} =
  "1x1_a" & $(random.genrand_int32() mod 5'u32 + 1)

proc get1x1Secret(self: WoodlandMansionPiecesFirstFloorRoomCollection, random: var Random): string {.impl: "woodlandmansionpieces_get1x1Secret".} =
  "1x1_as" & $((random.genrand_int32() and 3'u32) + 1)

proc get1x2SideEntrance(self: WoodlandMansionPiecesFirstFloorRoomCollection, random: var Random, isStairs: bool): string {.impl: "woodlandmansionpieces_get1x2SideEntrance".} =
  "1x2_a" & $(random.genrand_int32() mod 9'u32 + 1)

proc get1x2FrontEntrance(self: WoodlandMansionPiecesFirstFloorRoomCollection, random: var Random, isStairs: bool): string {.impl: "woodlandmansionpieces_get1x2FrontEntrance".} =
  "1x2_b" & $(random.genrand_int32() mod 5'u32 + 1)

proc get1x2Secret(self: WoodlandMansionPiecesFirstFloorRoomCollection, random: var Random): string {.impl: "woodlandmansionpieces_get1x2Secret".} =
  "1x2_s" & $((random.genrand_int32() and 1'u32) + 1)

proc get2x2(self: WoodlandMansionPiecesFirstFloorRoomCollection, random: var Random): string {.impl: "woodlandmansionpieces_get2x2".} =
  "2x2_a" & $((random.genrand_int32() and 3'u32) + 1)

proc get2x2Secret(self: WoodlandMansionPiecesFirstFloorRoomCollection, random: var Random): string {.impl: "woodlandmansionpieces_get2x2Secret".} =
  "2x2_s1"

proc get1x1(self: WoodlandMansionPiecesSecondFloorRoomCollection, random: var Random): string {.impl: "woodlandmansionpieces_get1x1V2".} =
  "1x1_b" & $(random.genrand_int32() mod 5'u32 + 1)

proc get1x1Secret(self: WoodlandMansionPiecesSecondFloorRoomCollection, random: var Random): string {.impl: "woodlandmansionpieces_get1x1SecretV2".} =
  "1x1_as" & $((random.genrand_int32() and 3'u32) + 1)

proc get1x2SideEntrance(self: WoodlandMansionPiecesSecondFloorRoomCollection, random: var Random, isStairs: bool): string {.impl: "woodlandmansionpieces_get1x2SideEntranceV2".} =
  if isStairs:
    return "1x2_c_stairs"
  "1x2_c" & $((random.genrand_int32() and 3'u32) + 1)

proc get1x2FrontEntrance(self: WoodlandMansionPiecesSecondFloorRoomCollection, random: var Random, isStairs: bool): string {.impl: "woodlandmansionpieces_get1x2FrontEntranceV2".} =
  if isStairs:
    return "1x2_d_stairs"
  "1x2_d" & $(random.genrand_int32() mod 5'u32 + 1)

proc get1x2Secret(self: WoodlandMansionPiecesSecondFloorRoomCollection, random: var Random): string {.impl: "woodlandmansionpieces_get1x2SecretV2".} =
  discard random.genrand_int32()
  "1x2_se" & $1

proc get2x2(self: WoodlandMansionPiecesSecondFloorRoomCollection, random: var Random): string {.impl: "woodlandmansionpieces_get2x2V2".} =
  "2x2_b" & $(random.genrand_int32() mod 5'u32 + 1)

proc get2x2Secret(self: WoodlandMansionPiecesSecondFloorRoomCollection, random: var Random): string {.impl: "woodlandmansionpieces_get2x2SecretV2".} =
  "2x2_s1"

proc destruct(self: WoodlandMansionPiecesFirstFloorRoomCollection) {.impl: "woodlandmansionpieces_destruct".} =
  discard

proc destruct(self: WoodlandMansionPiecesSecondFloorRoomCollection) {.impl: "woodlandmansionpieces_destructV2".} =
  discard

proc destruct(self: WoodlandMansionPiecesWoodlandMansionPiece) {.impl: "woodlandmansionpieces_destructV3".} =
  discard

proc getType(self: WoodlandMansionPiecesWoodlandMansionPiece): StructurePieceType {.impl: "woodlandmansionpieces_getType".} =
  sptWoodlandMansionPiecesWoodlandMansionPiece

proc destruct(self: WoodlandMansionPiecesMansionGrid) {.impl: "woodlandmansionpieces_destructV4".} =
  discard

proc destruct(self: WoodlandMansionPiecesFloorRoomCollection) {.impl: "woodlandmansionpieces_destructV5".} =
  discard

proc destruct(self: WoodlandMansionPiecesThirdFloorRoomCollection) {.impl: "woodlandmansionpieces_destructV6".} =
  discard
