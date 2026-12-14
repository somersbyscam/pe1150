import api, structurestypes
import game/entity/entitytypes
proc properBox(self: MonumentBuilding, xa, ya, za, xb, yb, zb: int32): BoundingBox =
  let ax = self.getWorldX(xa, za)
  let ay = self.getWorldY(ya)
  let az = self.getWorldZ(xa, za)
  let bx = self.getWorldX(xb, zb)
  let by = self.getWorldY(yb)
  let bz = self.getWorldZ(xb, zb)
  BoundingBox(x0: min(ax, bx), y0: min(ay, by), z0: min(az, bz), x1: max(ax, bx), y1: max(ay, by), z1: max(az, bz))

proc construct(self: MonumentBuilding, random: var Random, x: int32, z: int32, direction: var int32) {.impl: "monumentbuilding_construct".} =
  construct(OceanMonumentPiece(self))
  self.childPieces = @[]
  self.grid = @[]
  self.sourceRoom = nil
  self.coreRoom = nil
  self.orientation = direction
  self.boundingBox = BoundingBox(x0: x, y0: 39, z0: z, x1: x + 57, y1: 61, z1: z + 57)
  let rooms = self.generateRoomGraph(random)
  self.sourceRoom.unk2c = true
  self.childPieces.add(newOceanMonumentEntryRoom(direction, self.sourceRoom))
  self.childPieces.add(newOceanMonumentCoreRoom(direction, self.coreRoom, random))
  let fitters = [MonumentRoomFitter(FitDoubleXYRoom()), FitDoubleYZRoom(), FitDoubleZRoom(), FitDoubleXRoom(),
    FitDoubleYRoom(), FitSimpleTopRoom(), FitSimpleRoom()]
  for def in rooms:
    if not def.unk2c and def.index < 0x4b:
      for fitter in fitters:
        if fitter.fits(def):
          self.childPieces.add(fitter.create(direction, def, random))
          break
  let y0 = self.boundingBox.y0
  let wx = self.getWorldX(9, 22)
  let wz = self.getWorldZ(9, 22)
  var i = 0
  while i < self.childPieces.len:
    self.childPieces[i].moveBoundingBox(wx, y0, wz)
    inc i
  var leftBox = properBox(self, 1, 1, 1, 23, 8, 21)
  var rightBox = properBox(self, 34, 1, 1, 56, 8, 21)
  var topBox = properBox(self, 22, 13, 22, 35, 17, 35)
  let design = cast[int32]((random.genrand_int32() shr 1) and 1'u32)
  self.childPieces.add(newOceanMonumentWingRoom(direction, leftBox, design, false))
  self.childPieces.add(newOceanMonumentWingRoom(direction, rightBox, design xor 1, true))
  self.childPieces.add(newOceanMonumentPenthouse(direction, topBox))

proc gridIndex(x, y, z: int32): int32 {.inline.} = y * 25 + z * 5 + x

proc generateRoomGraph(self: MonumentBuilding, random: var Random): seq[RoomDefinition] {.impl: "monumentbuilding_generateRoomGraph".} =
  self.grid = newSeq[RoomDefinition](75)
  for x in 0'i32 .. 4'i32:
    for z in 0'i32 .. 3'i32:
      let index = gridIndex(x, 0, z)
      self.grid[index] = newRoomDefinition(index)
  for x in 0'i32 .. 4'i32:
    for z in 0'i32 .. 3'i32:
      let index = gridIndex(x, 1, z)
      self.grid[index] = newRoomDefinition(index)
  for x in 1'i32 .. 3'i32:
    for z in 0'i32 .. 1'i32:
      let index = gridIndex(x, 2, z)
      self.grid[index] = newRoomDefinition(index)
  self.sourceRoom = self.grid[OceanMonumentPiece.mGridroomSourceIndex]
  for x in 0'i32 .. 4'i32:
    for z in 0'i32 .. 4'i32:
      for y in 0'i32 .. 2'i32:
        let index = gridIndex(x, y, z)
        if self.grid[index] != nil:
          for face in Facing.ALL_FACES:
            let f = int32(face)
            let dx = if f == 4: -1'i32 elif f == 5: 1'i32 else: 0'i32
            let dy = if f == 0: -1'i32 elif f == 1: 1'i32 else: 0'i32
            let dz = if f == 2: -1'i32 elif f == 3: 1'i32 else: 0'i32
            let ny = y + dy
            let nz = z + dz
            let nx = x + dx
            if cast[uint32](ny) < 3'u32 and cast[uint32](nz) < 5'u32 and cast[uint32](nx) < 5'u32:
              let other = self.grid[gridIndex(nx, ny, nz)]
              if other != nil:
                if dz == 0:
                  self.grid[index].setConnection(face, other)
                else:
                  self.grid[index].setConnection(Facing.OPPOSITE_FACING[f], other)
  let top = newRoomDefinition(OceanMonumentPiece.mPenthouseIndex)
  let left = newRoomDefinition(OceanMonumentPiece.mLeftWingIndex)
  let right = newRoomDefinition(OceanMonumentPiece.mRightWingIndex)
  self.grid[OceanMonumentPiece.mGridroomTopConnectIndex].setConnection(1, top)
  self.grid[OceanMonumentPiece.mGridroomLeftWingConnectIndex].setConnection(3, left)
  self.grid[OceanMonumentPiece.mGridroomRightWingConnectIndex].setConnection(3, right)
  top.unk2c = true
  left.unk2c = true
  right.unk2c = true
  self.sourceRoom.unk2d = true
  self.coreRoom = self.grid[10 + int(random.genrand_int32() and 3'u32)]
  let core = self.coreRoom
  core.unk2c = true
  core.connections[5].unk2c = true
  core.connections[2].unk2c = true
  core.connections[5].connections[2].unk2c = true
  core.connections[1].unk2c = true
  core.connections[5].connections[1].unk2c = true
  core.connections[2].connections[1].unk2c = true
  core.connections[5].connections[2].connections[1].unk2c = true
  for def in self.grid:
    if def != nil:
      def.updateOpenings()
      result.add(def)
  top.updateOpenings()
  var shuffler: Random
  shuffler.setSeed(random.seed)
  deterministicRandomShuffle(result, shuffler)
  var scan = 1'i32
  for def in result:
    var tries = 0'i32
    var closed = 0'i32
    while closed < 2 and tries < 5:
      inc tries
      let face = int(random.genrand_int32() mod 6'u32)
      if def.hasOpening[face]:
        let opposite = int(Facing.OPPOSITE_FACING[face])
        let other = def.connections[face]
        def.hasOpening[face] = false
        other.hasOpening[opposite] = false
        var kept = false
        if def.findSource(scan):
          kept = other.findSource(scan + 1)
          scan += 2
        else:
          scan += 1
        if kept:
          inc closed
        else:
          def.hasOpening[face] = true
          other.hasOpening[opposite] = true
  result.add(top)
  result.add(left)
  result.add(right)

proc construct(self: MonumentBuilding) {.impl: "monumentbuilding_constructV2".} =
  construct(OceanMonumentPiece(self))
  self.childPieces = @[]
  self.grid = @[]
  self.sourceRoom = nil
  self.coreRoom = nil

proc postProcess(self: MonumentBuilding, region: BlockSource, random: var Random, box: BoundingBox): bool {.impl: "monumentbuilding_postProcess".} =
  let r1 = region.getDimension2()
  if ((if int32(r1.seaLevel) > 63: int32(r1.seaLevel) else: 64) - self.boundingBox.y0) >= 0:
    var i = 0'i32
    while true:
      for j in 0'i32 .. 58'i32:
        for k in 0'i32 .. 58'i32:
          let r2 = self.getWorldY(i)
          let r3 = region.getDimension2()
          self.placeBlock(region, makeFullBlock((if r2 >= int32(r3.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), j, i, k, box)
      if i >= ((if int32(r1.seaLevel) > 63: int32(r1.seaLevel) else: 64) - self.boundingBox.y0):
        break
      inc i
  self.generateWing(false, 0, region, random, box)
  self.generateWing(true, 33, region, random, box)
  self.generateEntranceArchs(region, random, box)
  self.generateEntranceWall(region, random, box)
  self.generateRoofPiece(region, random, box)
  self.generateLowerWall(region, random, box)
  self.generateMiddleWall(region, random, box)
  self.generateUpperWall(region, random, box)
  var n = 0'i32
  for m in 0'i32 .. 6'i32:
    if m == 6:
      for p in 0'i32 .. 6'i32:
        var q = 4'i32
        var v7: int32 = n
        while true:
          self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mBaseLight.id, 0), v7, 0, (p + (p * 8)), box)
          self.fillColumnDown(region, OceanMonumentPiece.mBaseLight, v7, -1, (p + (p * 8)), box)
          self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mBaseLight.id, 0), v7, 0, ((p + 1) + (p * 8)), box)
          self.fillColumnDown(region, OceanMonumentPiece.mBaseLight, v7, -1, ((p + 1) + (p * 8)), box)
          self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mBaseLight.id, 0), v7, 0, ((p + 2) + (p * 8)), box)
          self.fillColumnDown(region, OceanMonumentPiece.mBaseLight, v7, -1, ((p + 2) + (p * 8)), box)
          self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mBaseLight.id, 0), v7, 0, ((p + 3) + (p * 8)), box)
          self.fillColumnDown(region, OceanMonumentPiece.mBaseLight, v7, -1, ((p + 3) + (p * 8)), box)
          if (q - 1) == 0:
            break
          dec q
          inc v7
    else:
      if m != 3:
        var v8 = 0'i32
        while true:
          for v9 in 0'i32 .. 3'i32:
            self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mBaseLight.id, 0), (n + v9), 0, (v8 + (v8 * 8)), box)
            self.fillColumnDown(region, OceanMonumentPiece.mBaseLight, (n + v9), -1, (v8 + (v8 * 8)), box)
            self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mBaseLight.id, 0), (n + v9), 0, ((v8 + 1) + (v8 * 8)), box)
            self.fillColumnDown(region, OceanMonumentPiece.mBaseLight, (n + v9), -1, ((v8 + 1) + (v8 * 8)), box)
            self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mBaseLight.id, 0), (n + v9), 0, ((v8 + 2) + (v8 * 8)), box)
            self.fillColumnDown(region, OceanMonumentPiece.mBaseLight, (n + v9), -1, ((v8 + 2) + (v8 * 8)), box)
            self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mBaseLight.id, 0), (n + v9), 0, ((v8 + 3) + (v8 * 8)), box)
            self.fillColumnDown(region, OceanMonumentPiece.mBaseLight, (n + v9), -1, ((v8 + 3) + (v8 * 8)), box)
          if m != 6:
            if (if m != 0: (v8 + 6) else: (v8 + 1)) < 7:
              v8 = (if m != 0: (v8 + 6) else: (v8 + 1))
              continue
            else:
              break
          if (v8 + 1) < 7:
            inc v8
            continue
          else:
            break
      else:
        for v10 in 0'i32 .. 3'i32:
          self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mBaseLight.id, 0), (n + v10), 0, 54, box)
          self.fillColumnDown(region, OceanMonumentPiece.mBaseLight, (n + v10), -1, 54, box)
          self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mBaseLight.id, 0), (n + v10), 0, 55, box)
          self.fillColumnDown(region, OceanMonumentPiece.mBaseLight, (n + v10), -1, 55, box)
          self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mBaseLight.id, 0), (n + v10), 0, 56, box)
          self.fillColumnDown(region, OceanMonumentPiece.mBaseLight, (n + v10), -1, 56, box)
          self.placeBlock(region, makeFullBlock(OceanMonumentPiece.mBaseLight.id, 0), (n + v10), 0, 57, box)
          self.fillColumnDown(region, OceanMonumentPiece.mBaseLight, (n + v10), -1, 57, box)
    n = (n + 9)
  var v12 = 58'i32
  var v13 = 60'i32
  for v11 in 0'i32 .. 4'i32:
    var v14: int32 = (v11 + v11)
    while true:
      var v15: int32 = (not v11)
      var v16: int32 = v13
      while true:
        let r4 = self.getWorldY(v14)
        let r5 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r4 >= int32(r5.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), (not v11), v14, v15, box)
        if (v16 - 1) == 0:
          break
        inc v15
        dec v16
      if (v14 + 1) == 24:
        break
      inc v14
    var v17: int32 = (v11 + v11)
    while true:
      var v18: int32 = (not v11)
      var v19 = 0'i32
      while true:
        let r6 = self.getWorldY(v17)
        let r7 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r6 >= int32(r7.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), (v11 + 58), v17, v18, box)
        if v13 == (v19 + 1):
          break
        inc v18
        inc v19
      if (v17 + 1) == 24:
        break
      inc v17
    var v20: int32 = (v11 + v11)
    while true:
      var v21: int32 = -v11
      var v22: int32 = v12
      while true:
        let r8 = self.getWorldY(v20)
        let r9 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r8 >= int32(r9.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), v21, v20, (not v11), box)
        if (v22 - 1) == 0:
          break
        inc v21
        dec v22
      if (v20 + 1) == 24:
        break
      inc v20
    var v23: int32 = (v11 + v11)
    while true:
      var v24: int32 = -v11
      var v25 = 0'i32
      while true:
        let r10 = self.getWorldY(v23)
        let r11 = region.getDimension2()
        self.placeBlock(region, makeFullBlock((if r10 >= int32(r11.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), v24, v23, (v11 + 58), box)
        if v12 == (v25 + 1):
          break
        inc v24
        inc v25
      if (v23 + 1) == 24:
        break
      inc v23
    v12 = (v12 + 2)
    v13 = (v13 + 2)
  for piece in self.childPieces:
    if piece.boundingBox.intersects(box):
      discard piece.postProcess(region, random, box)
  return true

proc generateWing(self: MonumentBuilding, isFlipped: bool, xOffset: int32, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "monumentbuilding_generateWing".} =
  let r1 = self.getWorldX(xOffset, 0)
  let r2 = self.getWorldZ(xOffset, 0)
  let r3 = self.getWorldX((xOffset + 23), 20)
  let r4 = self.getWorldZ((xOffset + 23), 20)
  if box.x1 >= (if r1 <= r3: r1 else: r3):
    if box.x0 <= (if r1 >= r3: r1 else: r3):
      if box.z1 >= (if r2 <= r4: r2 else: r4):
        if box.z0 <= (if r2 >= r4: r2 else: r4):
          self.generateBox(region, box, xOffset, 0, 0, (xOffset + 24), 0, 20, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          if self.unk24:
            for i in 1'i32 .. 10'i32:
              var j: int32 = xOffset
              while true:
                for k in 0'i32 .. 20'i32:
                  let r5 = self.getWorldY(i)
                  let r6 = region.getDimension2()
                  self.placeBlock(region, makeFullBlock((if r5 >= int32(r6.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), j, i, k, box)
                if j >= (xOffset + 24):
                  break
                inc j
          var n = 0'i32
          for m in 0'i32 .. 3'i32:
            self.generateBox(region, box, (xOffset + m), (m + 1), m, (xOffset + m), (m + 1), 20, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, ((xOffset + 7) + m), (m + 5), (m + 7), ((xOffset + 7) + m), (m + 5), 20, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, ((xOffset + 17) + n), (m + 5), (m + 7), ((xOffset + 17) + n), (m + 5), 20, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, ((xOffset + 24) + n), (m + 1), m, ((xOffset + 24) + n), (m + 1), 20, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, ((xOffset + 1) + m), (m + 1), m, ((xOffset + 23) + n), (m + 1), m, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, ((xOffset + 8) + m), (m + 5), (m + 7), ((xOffset + 16) + n), (m + 5), (m + 7), OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            dec n
          self.generateBox(region, box, (xOffset + 4), 4, 4, (xOffset + 6), 4, 20, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, (xOffset + 7), 4, 4, (xOffset + 17), 4, 6, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, (xOffset + 18), 4, 4, (xOffset + 20), 4, 20, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, (xOffset + 11), 8, 11, (xOffset + 13), 8, 20, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, (xOffset + 12), 9, 12, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, (xOffset + 12), 9, 15, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, (xOffset + 12), 9, 18, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, ((if isFlipped: 19'i32 else: 5) + xOffset), 5, 20, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, ((if isFlipped: 19'i32 else: 5) + xOffset), 5, 17, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, ((if isFlipped: 19'i32 else: 5) + xOffset), 5, 14, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, ((if isFlipped: 19'i32 else: 5) + xOffset), 5, 11, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, ((if isFlipped: 19'i32 else: 5) + xOffset), 5, 8, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, ((if isFlipped: 19'i32 else: 5) + xOffset), 5, 5, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, ((if not isFlipped: 19'i32 else: 5) + xOffset), 5, 19, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, ((if not isFlipped: 19'i32 else: 5) + xOffset), 5, 16, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, ((if not isFlipped: 19'i32 else: 5) + xOffset), 5, 13, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, ((if not isFlipped: 19'i32 else: 5) + xOffset), 5, 10, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, ((if not isFlipped: 19'i32 else: 5) + xOffset), 5, 7, box)
          if not isFlipped:
            self.placeBlock(region, OceanMonumentPiece.mDotDeco, (xOffset + 17), 5, 5, box)
            self.placeBlock(region, OceanMonumentPiece.mDotDeco, (xOffset + 14), 5, 5, box)
            self.placeBlock(region, OceanMonumentPiece.mDotDeco, (xOffset + 11), 5, 5, box)
            self.placeBlock(region, OceanMonumentPiece.mDotDeco, (xOffset + 8), 5, 5, box)
          else:
            self.placeBlock(region, OceanMonumentPiece.mDotDeco, (xOffset + 7), 5, 5, box)
            self.placeBlock(region, OceanMonumentPiece.mDotDeco, (xOffset + 10), 5, 5, box)
            self.placeBlock(region, OceanMonumentPiece.mDotDeco, (xOffset + 13), 5, 5, box)
            self.placeBlock(region, OceanMonumentPiece.mDotDeco, (xOffset + 16), 5, 5, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, ((if not isFlipped: 19'i32 else: 5) + xOffset), 5, 5, box)
          self.generateBox(region, box, (xOffset + 11), 1, 12, (xOffset + 13), 7, 12, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, (xOffset + 12), 1, 11, (xOffset + 12), 7, 13, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)

proc generateEntranceArchs(self: MonumentBuilding, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "monumentbuilding_generateEntranceArchs".} =
  let r1 = self.getWorldX(22, 5)
  let r2 = self.getWorldZ(22, 5)
  let r3 = self.getWorldX(35, 17)
  let r4 = self.getWorldZ(35, 17)
  if box.x1 >= (if r1 <= r3: r1 else: r3):
    if box.x0 <= (if r1 >= r3: r1 else: r3):
      if box.z1 >= (if r2 <= r4: r2 else: r4):
        if box.z0 <= (if r2 >= r4: r2 else: r4):
          if self.unk24:
            for i in 0'i32 .. 8'i32:
              for j in 25'i32 .. 32'i32:
                for k in 0'i32 .. 20'i32:
                  let r5 = self.getWorldY(i)
                  let r6 = region.getDimension2()
                  self.placeBlock(region, makeFullBlock((if r5 >= int32(r6.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), j, i, k, box)
          var m = 5'i32
          while true:
            self.generateBox(region, box, 24, 2, m, 24, 4, m, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 22, 4, m, 23, 4, m, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.placeBlock(region, OceanMonumentPiece.mBaseLight, 25, 5, m, box)
            self.placeBlock(region, OceanMonumentPiece.mBaseLight, 26, 6, m, box)
            self.placeBlock(region, OceanMonumentPiece.mLampBlock, 26, 5, m, box)
            self.generateBox(region, box, 33, 2, m, 33, 4, m, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, 34, 4, m, 35, 4, m, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.placeBlock(region, OceanMonumentPiece.mBaseLight, 32, 5, m, box)
            self.placeBlock(region, OceanMonumentPiece.mBaseLight, 31, 6, m, box)
            self.placeBlock(region, OceanMonumentPiece.mLampBlock, 31, 5, m, box)
            self.generateBox(region, box, 27, 6, m, 30, 6, m, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
            if (m + 4) == 21:
              break
            m = (m + 4)

proc generateEntranceWall(self: MonumentBuilding, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "monumentbuilding_generateEntranceWall".} =
  let r1 = self.getWorldX(15, 20)
  let r2 = self.getWorldZ(15, 20)
  let r3 = self.getWorldX(42, 21)
  let r4 = self.getWorldZ(42, 21)
  if box.x1 >= (if r1 <= r3: r1 else: r3):
    if box.x0 <= (if r1 >= r3: r1 else: r3):
      if box.z1 >= (if r2 <= r4: r2 else: r4):
        if box.z0 <= (if r2 >= r4: r2 else: r4):
          self.generateBox(region, box, 15, 0, 21, 42, 0, 21, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          if self.unk24:
            for i in 26'i32 .. 31'i32:
              let r5 = self.getWorldY(1)
              let r6 = region.getDimension2()
              self.placeBlock(region, makeFullBlock((if r5 >= int32(r6.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), i, 1, 21, box)
            for j in 26'i32 .. 31'i32:
              let r7 = self.getWorldY(2)
              let r8 = region.getDimension2()
              self.placeBlock(region, makeFullBlock((if r7 >= int32(r8.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), j, 2, 21, box)
            for k in 26'i32 .. 31'i32:
              let r9 = self.getWorldY(3)
              let r10 = region.getDimension2()
              self.placeBlock(region, makeFullBlock((if r9 >= int32(r10.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), k, 3, 21, box)
          self.generateBox(region, box, 21, 12, 21, 36, 12, 21, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 17, 11, 21, 40, 11, 21, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 16, 10, 21, 41, 10, 21, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 15, 7, 21, 42, 9, 21, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 16, 6, 21, 41, 6, 21, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 17, 5, 21, 40, 5, 21, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 21, 4, 21, 36, 4, 21, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 22, 3, 21, 26, 3, 21, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 31, 3, 21, 35, 3, 21, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 23, 2, 21, 25, 2, 21, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 32, 2, 21, 34, 2, 21, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 28, 4, 20, 29, 4, 21, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.placeBlock(region, OceanMonumentPiece.mBaseLight, 27, 3, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseLight, 30, 3, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseLight, 26, 2, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseLight, 31, 2, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseLight, 25, 1, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseLight, 32, 1, 21, box)
          var m = 28'i32
          var n = 29'i32
          while true:
            self.placeBlock(region, OceanMonumentPiece.mBaseBlack, m, (n - 23), 21, box)
            self.placeBlock(region, OceanMonumentPiece.mBaseBlack, n, (n - 23), 21, box)
            if (m - 1) == 21:
              break
            dec m
            inc n
          self.placeBlock(region, OceanMonumentPiece.mBaseBlack, 28, 9, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseBlack, 29, 9, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseBlack, 27, 10, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseBlack, 30, 10, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseBlack, 26, 11, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseBlack, 31, 11, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseBlack, 25, 12, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseBlack, 32, 12, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseBlack, 28, 12, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseBlack, 29, 12, 21, box)
          var p = 22'i32
          var q = 35'i32
          while true:
            self.placeBlock(region, OceanMonumentPiece.mBaseBlack, p, 8, 21, box)
            self.placeBlock(region, OceanMonumentPiece.mBaseBlack, p, 9, 21, box)
            self.placeBlock(region, OceanMonumentPiece.mBaseBlack, q, 8, 21, box)
            self.placeBlock(region, OceanMonumentPiece.mBaseBlack, q, 9, 21, box)
            if (p - 2) == 16:
              break
            p = (p - 2)
            q = (q + 2)
          if self.unk24:
            for v7 in 15'i32 .. 42'i32:
              let r11 = self.getWorldY(13)
              let r12 = region.getDimension2()
              self.placeBlock(region, makeFullBlock((if r11 >= int32(r12.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), v7, 13, 21, box)
            for v8 in 15'i32 .. 42'i32:
              let r13 = self.getWorldY(14)
              let r14 = region.getDimension2()
              self.placeBlock(region, makeFullBlock((if r13 >= int32(r14.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), v8, 14, 21, box)
            for v9 in 15'i32 .. 42'i32:
              let r15 = self.getWorldY(15)
              let r16 = region.getDimension2()
              self.placeBlock(region, makeFullBlock((if r15 >= int32(r16.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), v9, 15, 21, box)
            for v10 in 1'i32 .. 6'i32:
              let r17 = self.getWorldY(v10)
              let r18 = region.getDimension2()
              self.placeBlock(region, makeFullBlock((if r17 >= int32(r18.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 15, v10, 21, box)
            for v11 in 1'i32 .. 5'i32:
              let r19 = self.getWorldY(v11)
              let r20 = region.getDimension2()
              self.placeBlock(region, makeFullBlock((if r19 >= int32(r20.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 16, v11, 21, box)
            for v12 in 1'i32 .. 4'i32:
              for v13 in 17'i32 .. 20'i32:
                let r21 = self.getWorldY(v12)
                let r22 = region.getDimension2()
                self.placeBlock(region, makeFullBlock((if r21 >= int32(r22.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), v13, v12, 21, box)
            let r23 = self.getWorldY(1)
            let r24 = region.getDimension2()
            self.placeBlock(region, makeFullBlock((if r23 >= int32(r24.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 21, 1, 21, box)
            let r25 = self.getWorldY(2)
            let r26 = region.getDimension2()
            self.placeBlock(region, makeFullBlock((if r25 >= int32(r26.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 21, 2, 21, box)
            let r27 = self.getWorldY(3)
            let r28 = region.getDimension2()
            self.placeBlock(region, makeFullBlock((if r27 >= int32(r28.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 21, 3, 21, box)
            let r29 = self.getWorldY(1)
            let r30 = region.getDimension2()
            self.placeBlock(region, makeFullBlock((if r29 >= int32(r30.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 22, 1, 21, box)
            let r31 = self.getWorldY(2)
            let r32 = region.getDimension2()
            self.placeBlock(region, makeFullBlock((if r31 >= int32(r32.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 22, 2, 21, box)
            let r33 = self.getWorldY(1)
            let r34 = region.getDimension2()
            self.placeBlock(region, makeFullBlock((if r33 >= int32(r34.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 23, 1, 21, box)
            let r35 = self.getWorldY(1)
            let r36 = region.getDimension2()
            self.placeBlock(region, makeFullBlock((if r35 >= int32(r36.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 24, 1, 21, box)
            for v14 in 1'i32 .. 6'i32:
              let r37 = self.getWorldY(v14)
              let r38 = region.getDimension2()
              self.placeBlock(region, makeFullBlock((if r37 >= int32(r38.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 42, v14, 21, box)
            for v15 in 1'i32 .. 5'i32:
              let r39 = self.getWorldY(v15)
              let r40 = region.getDimension2()
              self.placeBlock(region, makeFullBlock((if r39 >= int32(r40.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 41, v15, 21, box)
            for v16 in 1'i32 .. 4'i32:
              for v17 in 37'i32 .. 40'i32:
                let r41 = self.getWorldY(v16)
                let r42 = region.getDimension2()
                self.placeBlock(region, makeFullBlock((if r41 >= int32(r42.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), v17, v16, 21, box)
            let r43 = self.getWorldY(1)
            let r44 = region.getDimension2()
            self.placeBlock(region, makeFullBlock((if r43 >= int32(r44.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 36, 1, 21, box)
            let r45 = self.getWorldY(2)
            let r46 = region.getDimension2()
            self.placeBlock(region, makeFullBlock((if r45 >= int32(r46.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 36, 2, 21, box)
            let r47 = self.getWorldY(3)
            let r48 = region.getDimension2()
            self.placeBlock(region, makeFullBlock((if r47 >= int32(r48.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 36, 3, 21, box)
            let r49 = self.getWorldY(1)
            let r50 = region.getDimension2()
            self.placeBlock(region, makeFullBlock((if r49 >= int32(r50.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 33, 1, 21, box)
            let r51 = self.getWorldY(1)
            let r52 = region.getDimension2()
            self.placeBlock(region, makeFullBlock((if r51 >= int32(r52.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 34, 1, 21, box)
            let r53 = self.getWorldY(1)
            let r54 = region.getDimension2()
            self.placeBlock(region, makeFullBlock((if r53 >= int32(r54.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 35, 1, 21, box)
            let r55 = self.getWorldY(2)
            let r56 = region.getDimension2()
            self.placeBlock(region, makeFullBlock((if r55 >= int32(r56.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), 35, 2, 21, box)

proc generateRoofPiece(self: MonumentBuilding, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "monumentbuilding_generateRoofPiece".} =
  let r1 = self.getWorldX(21, 21)
  let r2 = self.getWorldZ(21, 21)
  let r3 = self.getWorldX(36, 36)
  let r4 = self.getWorldZ(36, 36)
  if box.x1 >= (if r1 <= r3: r1 else: r3):
    if box.x0 <= (if r1 >= r3: r1 else: r3):
      if box.z1 >= (if r2 <= r4: r2 else: r4):
        if box.z0 <= (if r2 >= r4: r2 else: r4):
          self.generateBox(region, box, 21, 0, 22, 36, 0, 36, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          if self.unk24:
            for i in 1'i32 .. 23'i32:
              for j in 21'i32 .. 36'i32:
                for k in 22'i32 .. 36'i32:
                  let r5 = self.getWorldY(i)
                  let r6 = region.getDimension2()
                  self.placeBlock(region, makeFullBlock((if r5 >= int32(r6.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), j, i, k, box)
          var m = 36'i32
          var n = 22'i32
          while true:
            self.generateBox(region, box, (n - 1), (n - 9), (n - 1), m, (n - 9), (n - 1), OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, (n - 1), (n - 9), m, m, (n - 9), m, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, (n - 1), (n - 9), n, (n - 1), (n - 9), (m - 1), OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            self.generateBox(region, box, m, (n - 9), n, m, (n - 9), (m - 1), OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
            if (m - 1) == 32:
              break
            dec m
            inc n
          self.generateBox(region, box, 25, 16, 25, 32, 16, 32, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 25, 17, 25, 25, 19, 25, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 32, 17, 25, 32, 19, 25, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 25, 17, 32, 25, 19, 32, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 32, 17, 32, 32, 19, 32, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.placeBlock(region, OceanMonumentPiece.mBaseLight, 26, 20, 26, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseLight, 27, 21, 27, box)
          self.placeBlock(region, OceanMonumentPiece.mLampBlock, 27, 20, 27, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseLight, 26, 20, 31, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseLight, 27, 21, 30, box)
          self.placeBlock(region, OceanMonumentPiece.mLampBlock, 27, 20, 30, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseLight, 31, 20, 31, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseLight, 30, 21, 30, box)
          self.placeBlock(region, OceanMonumentPiece.mLampBlock, 30, 20, 30, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseLight, 31, 20, 26, box)
          self.placeBlock(region, OceanMonumentPiece.mBaseLight, 30, 21, 27, box)
          self.placeBlock(region, OceanMonumentPiece.mLampBlock, 30, 20, 27, box)
          self.generateBox(region, box, 28, 21, 27, 29, 21, 27, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 27, 21, 28, 27, 21, 29, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 28, 21, 30, 29, 21, 30, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 30, 21, 28, 30, 21, 29, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)

proc generateLowerWall(self: MonumentBuilding, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "monumentbuilding_generateLowerWall".} =
  let r1 = self.getWorldX(0, 21)
  let r2 = self.getWorldZ(0, 21)
  let r3 = self.getWorldX(6, 58)
  let r4 = self.getWorldZ(6, 58)
  if box.x1 >= (if r1 <= r3: r1 else: r3):
    if box.x0 <= (if r1 >= r3: r1 else: r3):
      if box.z1 >= (if r2 <= r4: r2 else: r4):
        if box.z0 <= (if r2 >= r4: r2 else: r4):
          self.generateBox(region, box, 0, 0, 21, 6, 0, 57, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          if self.unk24:
            for i in 1'i32 .. 7'i32:
              for j in 0'i32 .. 6'i32:
                for k in 21'i32 .. 57'i32:
                  let r5 = self.getWorldY(i)
                  let r6 = region.getDimension2()
                  self.placeBlock(region, makeFullBlock((if r5 >= int32(r6.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), j, i, k, box)
          self.generateBox(region, box, 4, 4, 21, 6, 4, 53, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 0, 1, 21, 0, 1, 57, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 1, 2, 21, 1, 2, 56, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 2, 3, 21, 2, 3, 55, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 3, 4, 21, 3, 4, 54, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          var m = 23'i32
          while true:
            self.placeBlock(region, OceanMonumentPiece.mDotDeco, 5, 5, m, box)
            if (m + 3) >= 53:
              break
            m = (m + 3)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 5, 5, 52, box)
          self.generateBox(region, box, 0, 1, 21, 0, 1, 57, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 1, 2, 21, 1, 2, 56, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 2, 3, 21, 2, 3, 55, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 3, 4, 21, 3, 4, 54, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 4, 1, 52, 6, 3, 52, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 5, 1, 51, 5, 3, 53, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  let r7 = self.getWorldX(51, 21)
  let r8 = self.getWorldZ(51, 21)
  let r9 = self.getWorldX(58, 58)
  let r10 = self.getWorldZ(58, 58)
  if box.x1 >= (if r7 <= r9: r7 else: r9):
    if box.x0 <= (if r7 >= r9: r7 else: r9):
      if box.z1 >= (if r8 <= r10: r8 else: r10):
        if box.z0 <= (if r8 >= r10: r8 else: r10):
          self.generateBox(region, box, 51, 0, 21, 57, 0, 57, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          if self.unk24:
            for n in 1'i32 .. 7'i32:
              for p in 51'i32 .. 57'i32:
                for q in 21'i32 .. 57'i32:
                  let r11 = self.getWorldY(n)
                  let r12 = region.getDimension2()
                  self.placeBlock(region, makeFullBlock((if r11 >= int32(r12.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), p, n, q, box)
          self.generateBox(region, box, 51, 4, 21, 53, 4, 53, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 57, 1, 21, 57, 1, 57, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 56, 2, 21, 56, 2, 56, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 55, 3, 21, 55, 3, 55, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 54, 4, 21, 54, 4, 54, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          var v7 = 23'i32
          while true:
            self.placeBlock(region, OceanMonumentPiece.mDotDeco, 52, 5, v7, box)
            if (v7 + 3) >= 53:
              break
            v7 = (v7 + 3)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 52, 5, 52, box)
          self.generateBox(region, box, 51, 1, 52, 53, 3, 52, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 52, 1, 51, 52, 3, 53, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
  let r13 = self.getWorldX(0, 51)
  let r14 = self.getWorldZ(0, 51)
  let r15 = self.getWorldX(57, 57)
  let r16 = self.getWorldZ(57, 57)
  if box.x1 >= (if r13 <= r15: r13 else: r15):
    if box.x0 <= (if r13 >= r15: r13 else: r15):
      if box.z1 >= (if r14 <= r16: r14 else: r16):
        if box.z0 <= (if r14 >= r16: r14 else: r16):
          self.generateBox(region, box, 7, 0, 51, 50, 0, 57, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          if self.unk24:
            for v8 in 1'i32 .. 10'i32:
              for v9 in 7'i32 .. 50'i32:
                for v10 in 51'i32 .. 57'i32:
                  let r17 = self.getWorldY(v8)
                  let r18 = region.getDimension2()
                  self.placeBlock(region, makeFullBlock((if r17 >= int32(r18.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), v9, v8, v10, box)
          self.generateBox(region, box, 1, 1, 57, 56, 1, 57, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 2, 2, 56, 55, 2, 56, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 3, 3, 55, 54, 3, 55, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 4, 4, 54, 53, 4, 54, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)

proc generateMiddleWall(self: MonumentBuilding, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "monumentbuilding_generateMiddleWall".} =
  let r1 = self.getWorldX(7, 21)
  let r2 = self.getWorldZ(7, 21)
  let r3 = self.getWorldX(13, 54)
  let r4 = self.getWorldZ(13, 54)
  if box.x1 >= (if r1 <= r3: r1 else: r3):
    if box.x0 <= (if r1 >= r3: r1 else: r3):
      if box.z1 >= (if r2 <= r4: r2 else: r4):
        if box.z0 <= (if r2 >= r4: r2 else: r4):
          self.generateBox(region, box, 7, 0, 21, 13, 0, 50, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          if self.unk24:
            for i in 1'i32 .. 10'i32:
              for j in 7'i32 .. 13'i32:
                for k in 21'i32 .. 50'i32:
                  let r5 = self.getWorldY(i)
                  let r6 = region.getDimension2()
                  self.placeBlock(region, makeFullBlock((if r5 >= int32(r6.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), j, i, k, box)
          self.generateBox(region, box, 11, 8, 21, 13, 8, 53, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 7, 5, 21, 7, 5, 54, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 8, 6, 21, 8, 6, 54, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 9, 7, 21, 9, 7, 54, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 10, 8, 21, 10, 8, 54, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 12, 9, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 12, 9, 24, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 12, 9, 27, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 12, 9, 30, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 12, 9, 33, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 12, 9, 36, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 12, 9, 39, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 12, 9, 42, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 12, 9, 45, box)
  let r7 = self.getWorldX(44, 21)
  let r8 = self.getWorldZ(44, 21)
  let r9 = self.getWorldX(50, 54)
  let r10 = self.getWorldZ(50, 54)
  if box.x1 >= (if r7 <= r9: r7 else: r9):
    if box.x0 <= (if r7 >= r9: r7 else: r9):
      if box.z1 >= (if r8 <= r10: r8 else: r10):
        if box.z0 <= (if r8 >= r10: r8 else: r10):
          self.generateBox(region, box, 44, 0, 21, 50, 0, 50, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          if self.unk24:
            for m in 1'i32 .. 10'i32:
              for n in 44'i32 .. 50'i32:
                for p in 21'i32 .. 50'i32:
                  let r11 = self.getWorldY(m)
                  let r12 = region.getDimension2()
                  self.placeBlock(region, makeFullBlock((if r11 >= int32(r12.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), n, m, p, box)
          self.generateBox(region, box, 44, 8, 21, 46, 8, 53, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 50, 5, 21, 50, 5, 54, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 49, 6, 21, 49, 6, 54, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 48, 7, 21, 48, 7, 54, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 47, 8, 21, 47, 8, 54, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 45, 9, 21, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 45, 9, 24, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 45, 9, 27, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 45, 9, 30, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 45, 9, 33, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 45, 9, 36, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 45, 9, 39, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 45, 9, 42, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 45, 9, 45, box)
  let r13 = self.getWorldX(8, 44)
  let r14 = self.getWorldZ(8, 44)
  let r15 = self.getWorldX(49, 54)
  let r16 = self.getWorldZ(49, 54)
  if box.x1 >= (if r13 <= r15: r13 else: r15):
    if box.x0 <= (if r13 >= r15: r13 else: r15):
      if box.z1 >= (if r14 <= r16: r14 else: r16):
        if box.z0 <= (if r14 >= r16: r14 else: r16):
          self.generateBox(region, box, 14, 0, 44, 43, 0, 50, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          if self.unk24:
            for q in 1'i32 .. 10'i32:
              for v7 in 14'i32 .. 43'i32:
                for v8 in 44'i32 .. 50'i32:
                  let r17 = self.getWorldY(q)
                  let r18 = region.getDimension2()
                  self.placeBlock(region, makeFullBlock((if r17 >= int32(r18.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), v7, q, v8, box)
          var v9 = 12'i32
          while true:
            self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 9, 45, box)
            self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 9, 52, box)
            if cast[uint32]((v9 - 18)) <= 27'u32:
              if ((136347713'u32 shr int32(lo8((v9 - 18)))) and 1'u32) == 0:
                if v9 == 12:
                  self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 9, 47, box)
                  self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 9, 50, box)
                  self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 10, 45, box)
                  self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 10, 46, box)
                  self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 10, 51, box)
                  self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 10, 52, box)
                  self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 11, 47, box)
                  self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 11, 50, box)
                  self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 12, 48, box)
                  self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 12, 49, box)
                if (v9 + 3) < 46:
                  v9 = (v9 + 3)
                  continue
                else:
                  break
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 9, 47, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 9, 50, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 10, 45, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 10, 46, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 10, 51, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 10, 52, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 11, 47, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 11, 50, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 12, 48, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 12, 49, box)
              if (v9 + 3) < 46:
                v9 = (v9 + 3)
                continue
              else:
                break
            if v9 == 12:
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 9, 47, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 9, 50, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 10, 45, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 10, 46, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 10, 51, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 10, 52, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 11, 47, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 11, 50, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 12, 48, box)
              self.placeBlock(region, OceanMonumentPiece.mDotDeco, v9, 12, 49, box)
            if (v9 + 3) < 46:
              v9 = (v9 + 3)
              continue
            else:
              break
          self.generateBox(region, box, 8, 5, 54, 49, 5, 54, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 9, 6, 54, 48, 6, 54, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 10, 7, 54, 47, 7, 54, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 11, 8, 54, 46, 8, 54, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 14, 8, 44, 43, 8, 53, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)

proc generateUpperWall(self: MonumentBuilding, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "monumentbuilding_generateUpperWall".} =
  let r1 = self.getWorldX(14, 21)
  let r2 = self.getWorldZ(14, 21)
  let r3 = self.getWorldX(20, 43)
  let r4 = self.getWorldZ(20, 43)
  if box.x1 >= (if r1 <= r3: r1 else: r3):
    if box.x0 <= (if r1 >= r3: r1 else: r3):
      if box.z1 >= (if r2 <= r4: r2 else: r4):
        if box.z0 <= (if r2 >= r4: r2 else: r4):
          self.generateBox(region, box, 14, 0, 21, 20, 0, 43, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          if self.unk24:
            for i in 1'i32 .. 14'i32:
              for j in 14'i32 .. 20'i32:
                for k in 22'i32 .. 43'i32:
                  let r5 = self.getWorldY(i)
                  let r6 = region.getDimension2()
                  self.placeBlock(region, makeFullBlock((if r5 >= int32(r6.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), j, i, k, box)
          self.generateBox(region, box, 18, 12, 22, 20, 12, 39, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 18, 12, 21, 20, 12, 21, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 14, 9, 21, 14, 9, 43, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 15, 10, 21, 15, 10, 42, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 16, 11, 21, 16, 11, 41, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 17, 12, 21, 17, 12, 40, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 19, 13, 23, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 19, 13, 26, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 19, 13, 29, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 19, 13, 32, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 19, 13, 35, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 19, 13, 38, box)
  let r7 = self.getWorldX(37, 21)
  let r8 = self.getWorldZ(37, 21)
  let r9 = self.getWorldX(43, 43)
  let r10 = self.getWorldZ(43, 43)
  if box.x1 >= (if r7 <= r9: r7 else: r9):
    if box.x0 <= (if r7 >= r9: r7 else: r9):
      if box.z1 >= (if r8 <= r10: r8 else: r10):
        if box.z0 <= (if r8 >= r10: r8 else: r10):
          self.generateBox(region, box, 37, 0, 21, 43, 0, 43, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          if self.unk24:
            for m in 1'i32 .. 14'i32:
              for n in 37'i32 .. 43'i32:
                for p in 22'i32 .. 43'i32:
                  let r11 = self.getWorldY(m)
                  let r12 = region.getDimension2()
                  self.placeBlock(region, makeFullBlock((if r11 >= int32(r12.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), n, m, p, box)
          self.generateBox(region, box, 37, 12, 22, 39, 12, 39, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 37, 12, 21, 39, 12, 21, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 43, 9, 21, 43, 9, 43, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 42, 10, 21, 42, 10, 42, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 41, 11, 21, 41, 11, 41, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 40, 12, 21, 40, 12, 40, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 38, 13, 23, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 38, 13, 26, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 38, 13, 29, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 38, 13, 32, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 38, 13, 35, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 38, 13, 38, box)
  let r13 = self.getWorldX(15, 37)
  let r14 = self.getWorldZ(15, 37)
  let r15 = self.getWorldX(42, 43)
  let r16 = self.getWorldZ(42, 43)
  if box.x1 >= (if r13 <= r15: r13 else: r15):
    if box.x0 <= (if r13 >= r15: r13 else: r15):
      if box.z1 >= (if r14 <= r16: r14 else: r16):
        if box.z0 <= (if r14 >= r16: r14 else: r16):
          self.generateBox(region, box, 21, 0, 37, 36, 0, 43, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          if self.unk24:
            for q in 1'i32 .. 14'i32:
              for v7 in 21'i32 .. 36'i32:
                for v8 in 37'i32 .. 43'i32:
                  let r17 = self.getWorldY(q)
                  let r18 = region.getDimension2()
                  self.placeBlock(region, makeFullBlock((if r17 >= int32(r18.seaLevel): bid(mAir) else: OceanMonumentPiece.mFillBlock.id), 0), v7, q, v8, box)
          self.generateBox(region, box, 21, 12, 37, 36, 12, 39, OceanMonumentPiece.mBaseGray, OceanMonumentPiece.mBaseGray, false)
          self.generateBox(region, box, 15, 9, 43, 42, 9, 43, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 16, 10, 42, 41, 10, 42, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 17, 11, 41, 40, 11, 41, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.generateBox(region, box, 18, 12, 40, 39, 12, 40, OceanMonumentPiece.mBaseLight, OceanMonumentPiece.mBaseLight, false)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 21, 13, 38, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 24, 13, 38, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 27, 13, 38, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 30, 13, 38, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 33, 13, 38, box)
          self.placeBlock(region, OceanMonumentPiece.mDotDeco, 36, 13, 38, box)

proc postProcessMobsAt(self: MonumentBuilding, region: BlockSource, random: var Random, box: BoundingBox) {.impl: "monumentbuilding_postProcessMobsAt".} =
  let area = initAABB(float32(box.x0), float32(box.y0), float32(box.z0), float32(box.x1), float32(box.y1), float32(box.z1))
  var count = int32(region.getEntities(EntityType(0xb31), area, nil)[].len)
  if count < 4:
    while true:
      var pos: Vec3
      var lo = float32(self.boundingBox.x0)
      var hi = float32(self.boundingBox.x1)
      pos.x = (hi - lo) * random.nextFloat() + lo
      lo = float32(self.boundingBox.y0)
      hi = float32(self.boundingBox.y1)
      pos.y = (hi - lo) * random.nextFloat() + lo
      lo = float32(self.boundingBox.z0)
      hi = float32(self.boundingBox.z1)
      pos.z = (hi - lo) * random.nextFloat() + lo
      let at = initBlockPos(pos)
      if box.x0 <= at.x and at.x <= box.x1 and box.z0 <= at.z and at.z <= box.z1 and box.y0 <= at.y and at.y <= box.y1:
        let spawner = region.getLevel2().getSpawner()
        let ident = initEntityDefinitionIdentifier(GlobalScope.entityTypeToString(EntityType(0xb31), EntityTypeNamespaceRules(1)))
        discard spawner[].spawnMob(region, ident, nil, pos, false, true, false)
        inc count
      if count >= 4:
        break
  for piece in self.childPieces:
    piece.postProcessMobsAt(region, random, box)

proc destruct(self: MonumentBuilding) {.impl: "monumentbuilding_destruct".} =
  discard

proc getType(self: MonumentBuilding): StructurePieceType {.impl: "monumentbuilding_getType".} =
  sptMonumentBuilding
