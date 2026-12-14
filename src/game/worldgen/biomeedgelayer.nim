import api

proc construct(self: BiomeEdgeLayer, seedMixup: uint32, parent: Layer, unk2c: bool) {.impl: "biomeedgelayer_construct".} =
  construct(Layer(self), seedMixup)
  self.unk2c = unk2c
  self.parent = parent

proc fillArea(self: BiomeEdgeLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "biomeedgelayer_fillArea".} =
  self.parent.fillArea(data, x - 1, z - 1, width + 2, height + 2)
  let pw = width + 2
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      self.initRandom(int64(x + i), int64(j + z))
      let front = cast[ptr UncheckedArray[int32]](data.front)
      let back = cast[ptr UncheckedArray[int32]](data.back)
      let c = front[(j + 1) * pw + i + 1]
      if self.checkEdge(data, i, j, width, c, Biome.extremeHills.id, Biome.smallerExtremeHills.id): continue
      if self.checkEdgeStrict(data, i, j, width, c, Biome.mesaRock.id, Biome.mesa.id): continue
      if self.checkEdgeStrict(data, i, j, width, c, Biome.mesaClearRock.id, Biome.mesa.id): continue
      if self.checkEdgeStrict(data, i, j, width, c, Biome.redwoodTaiga.id, Biome.taiga.id): continue
      let up = front[j * pw + i + 1]
      let right = front[(j + 1) * pw + i + 2]
      let left = front[(j + 1) * pw + i]
      let down = front[(j + 2) * pw + i + 1]
      let o = j * width + i
      let desert = Biome.desert.id
      if c == desert:
        let ice = Biome.iceFlats.id
        if down == ice or left == ice or up == ice or right == ice:
          back[o] = Biome.extremeHillsWithTrees.id
        else:
          back[o] = c
      elif not self.unk2c or c != Biome.swampland.id:
        back[o] = c
      else:
        let cold = Biome.taigaCold.id
        let ice = Biome.iceFlats.id
        let jungle = Biome.jungle.id
        if up == desert or right == desert or left == desert or down == desert or
            down == cold or left == cold or up == cold or right == cold or
            down == ice or left == ice or up == ice or right == ice:
          back[o] = Biome.plains.id
        elif left != jungle and right != jungle and up != jungle and down != jungle:
          back[o] = c
        else:
          back[o] = Biome.jungleEdge.id
  data.swap()

proc checkEdge(self: BiomeEdgeLayer, data: var LayerData, x: int32, z: int32, width: int32, id: int32, checkId: int32, edgeId: int32): bool {.impl: "biomeedgelayer_checkEdge".} =
  if not Layer.isSame(id, checkId): return false
  let pw = width + 2
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  let up = front[pw * z + 1 + x]
  let right = front[(z + 1) * pw + x + 2]
  let left = front[(z + 1) * pw + x]
  let down = front[(z + 2) * pw + 1 + x]
  if self.isValidTemperatureEdge(up, checkId) and self.isValidTemperatureEdge(right, checkId) and
      self.isValidTemperatureEdge(left, checkId) and self.isValidTemperatureEdge(down, checkId):
    back[width * z + x] = id
  else:
    back[width * z + x] = edgeId
  true

proc checkEdgeStrict(self: BiomeEdgeLayer, data: var LayerData, x: int32, z: int32, width: int32, id: int32, checkId: int32, edgeId: int32): bool {.impl: "biomeedgelayer_checkEdgeStrict".} =
  if id != checkId: return false
  let pw = width + 2
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  let up = front[pw * z + 1 + x]
  let right = front[(z + 1) * pw + x + 2]
  let left = front[(z + 1) * pw + x]
  let down = front[(z + 2) * pw + 1 + x]
  if Layer.isSame(up, id) and Layer.isSame(right, id) and Layer.isSame(left, id) and Layer.isSame(down, id):
    back[width * z + x] = id
  else:
    back[width * z + x] = edgeId
  true

proc isValidTemperatureEdge(self: BiomeEdgeLayer, a: int32, b: int32): bool {.impl: "biomeedgelayer_isValidTemperatureEdge".} =
  if Layer.isSame(a, b): return true
  let ba = Biome.getBiome(a)
  let bb = Biome.getBiome(b)
  if ba == nil or bb == nil: return false
  let ta = ba.getTemperatureCategory()
  let tb = bb.getTemperatureCategory()
  tb == 2 or ta == tb or ta == 2

proc destruct(self: BiomeEdgeLayer) {.impl: "biomeedgelayer_destruct".} =
  discard
