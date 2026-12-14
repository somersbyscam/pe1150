import api

proc faceVec(face: int8): array[3, float32] =
  result[0] = if face == 4: -1'f32 elif face == 5: 1'f32 else: 0'f32
  result[1] = if face == 0: -1'f32 elif face == 1: 1'f32 else: 0'f32
  result[2] = if face == 2: -1'f32 elif face == 3: 1'f32 else: 0'f32

proc patternOffset(f, u: array[3, float32], row, col: int32): BlockPos =
  let fj = float32(row)
  let fi = float32(col)
  var v: Vec3
  v.x = fj * u[0] + fi * (u[2] * f[1] - u[1] * f[2])
  v.y = fj * u[1] + fi * (f[2] * u[0] - u[2] * f[0])
  v.z = fj * u[2] + fi * (f[0] * u[1] - f[1] * u[0])
  initBlockPos(v)

proc start(T: typedesc[BlockPatternBuilder], region: BlockSource): BlockPatternBuilder {.impl: "blockpatternbuilder_start".} =
  result = BlockPatternBuilder(region: region)

proc construct(self: BlockPatternBuilder, region: BlockSource) {.impl: "blockpatternbuilder_construct".} =
  self.region = region
  self.pattern = @[]
  self.entries.clear()
  self.readyForMatch = false
  self.numRows = 0
  self.numCols = 0

proc aisle(self: BlockPatternBuilder, count: int32, rows: seq[string]): BlockPatternBuilder {.impl: "blockpatternbuilder_aisle".} =
  var last = ""
  for i in 0 ..< count:
    last = rows[i]
    self.pattern.add(last)
  self.numRows = count
  self.numCols = int32(last.len)
  self

proc define(self: BlockPatternBuilder, symbol: char, blockId: BlockID, predicate: proc (a0: BlockSource, a1: BlockPos, a2: BlockID): bool {.closure, raises: [].}): BlockPatternBuilder {.impl: "blockpatternbuilder_define".} =
  let key = cast[int8](symbol)
  if not self.entries.contains(key):
    self.entries.emplace(key, PatternEntry(blockId: blockId, predicate: predicate))
  self

proc build(self: BlockPatternBuilder): BlockPatternBuilder {.impl: "blockpatternbuilder_build".} =
  self.readyForMatch = self.allCharactersMatched()
  self

proc allCharactersMatched(self: BlockPatternBuilder): bool {.impl: "blockpatternbuilder_allCharactersMatched".} =
  for row in self.pattern:
    for c in row:
      if c != ' ' and not self.entries.contains(cast[int8](c)):
        return false
  true

proc match(self: BlockPatternBuilder, pos: BlockPos): BuildMatch {.impl: "blockpatternbuilder_match".} =
  if not self.readyForMatch:
    return
  var m = self.numCols
  if self.numCols <= self.numRows:
    m = self.numRows
  if m < 0:
    return
  var x = pos.x - m
  while true:
    var y = pos.y - m
    while true:
      var z = pos.z - m
      while true:
        let p = BlockPos(x: x, y: y, z: z)
        let id = self.region.getBlockID(p)
        var row = 0'i32
        while row < self.numRows:
          var col = 0'i32
          while col < self.numCols:
            if self.fitsBlockPatternEntry(row, col, p, id):
              result = self.match(p, row, col)
              if result.matched:
                return
            inc col
          inc row
        if z >= pos.z:
          break
        inc z
      if y >= pos.y:
        break
      inc y
    if x >= pos.x:
      break
    inc x

proc fitsBlockPatternEntry(self: BlockPatternBuilder, row: int32, col: int32, pos: BlockPos, blockId: BlockID): bool {.impl: "blockpatternbuilder_fitsBlockPatternEntry".} =
  if self.pattern[row][col] == ' ':
    return true
  let entry = self.getBlockPatternEntry(row, col)
  if entry.predicate == nil:
    return entry.blockId == blockId
  entry.predicate(self.region, pos, blockId)

proc match(self: BlockPatternBuilder, pos: BlockPos, row: int32, col: int32): BuildMatch {.impl: "blockpatternbuilder_matchV2".} =
  if not self.readyForMatch:
    return
  for forward in 0'i8 .. 5'i8:
    for up in 0'i8 .. 5'i8:
      if forward != up and up != Facing.OPPOSITE_FACING[forward]:

        result = self.match(pos, row, col, forward, up)
        if result.matched:
          return

proc match(self: BlockPatternBuilder, pos: BlockPos, row: int32, col: int32, forward: int8, up: int8): BuildMatch {.impl: "blockpatternbuilder_matchV3".} =
  result.matched = false
  result.forward = forward
  result.up = up
  result.numRows = self.numRows
  result.numCols = self.numCols
  result.row = row
  result.col = col
  result.pos = pos
  if not self.readyForMatch:
    return
  let f = faceVec(forward)
  let u = faceVec(up)
  var i = 0'i32
  while i < self.numCols:
    var j = 0'i32
    while j < self.numRows:
      let o = patternOffset(f, u, j, i)
      let p = initBlockPos(initVec3(BlockPos(x: o.x + pos.x, y: o.y + pos.y, z: o.z + pos.z)))
      if not self.fitsBlockPatternEntry(j, i, p, self.region.getBlockID(p)):
        return
      inc j
    inc i
  result.matched = true
  let half = float32(self.numCols - 1) * 0.5'f32
  result.center.x = float32(pos.x) + half
  result.center.y = float32(pos.y) - float32(self.numRows - 1)
  result.center.z = float32(pos.z) + half

proc fitsBlockPatternEntry(self: BlockPatternBuilder, row: int32, col: int32, pos: BlockPos): bool {.impl: "blockpatternbuilder_fitsBlockPatternEntryV2".} =
  return self.fitsBlockPatternEntry(row, col, pos, self.region.getBlockID(pos))

proc replaceBlocks(self: BlockPatternBuilder, symbol: char, match: BuildMatch, blockId: BlockID, flag: bool) {.impl: "blockpatternbuilder_replaceBlocks".} =
  var i = 0'i32
  while i < match.numCols:
    var j = 0'i32
    while j < match.numRows:
      if symbol == ' ' or self.pattern[j][i] == symbol:
        let o = patternOffset(faceVec(match.forward), faceVec(match.up), j, i)
        let v = initVec3(BlockPos(x: o.x + match.pos.x, y: o.y + match.pos.y, z: o.z + match.pos.z))
        if flag:
          let old = self.region.getBlock(initBlockPos(v))
          discard self.region.setBlockAndData(initBlockPos(v), FullBlock(id: old.blockId, data: 8), 3, nil)
        discard self.region.setBlockAndData(initBlockPos(v), FullBlock(id: blockId, data: 0), 3, nil)
      inc j
    inc i

proc isAnyPattern(self: BlockPatternBuilder, symbol: char): bool {.impl: "blockpatternbuilder_isAnyPattern".} =
  symbol == ' '

proc getPattern(self: BlockPatternBuilder, row: int32, col: int32): int32 {.impl: "blockpatternbuilder_getPattern".} =
  int32(cast[int8](self.pattern[row][col]))

proc isReadyForMatch(self: BlockPatternBuilder): bool {.impl: "blockpatternbuilder_isReadyForMatch".} =
  self.readyForMatch

proc getBlockPatternEntry(self: BlockPatternBuilder, row: int32, col: int32): PatternEntry {.impl: "blockpatternbuilder_getBlockPatternEntry".} =
  let key = cast[int8](self.pattern[row][col])
  if self.entries.contains(key):
    return self.entries.getOrDefault(key)

  PatternEntry(blockId: BlockID(value: uint8(self.readyForMatch)))

proc fitsAnyPattern(self: BlockPatternBuilder, row: int32, col: int32): bool {.impl: "blockpatternbuilder_fitsAnyPattern".} =
  self.pattern[row][col] == ' '
