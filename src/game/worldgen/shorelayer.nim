import api

proc construct(self: ShoreLayer, seedMixup: uint32, parent: Layer) {.impl: "shorelayer_construct".} =
  construct(Layer(self), seedMixup)
  self.parent = parent

proc fillArea(self: ShoreLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "shorelayer_fillArea".} =
  self.parent.fillArea(data, x - 1, z - 1, width + 2, height + 2)
  let pw = width + 2
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      self.initRandom(int64(x + i), int64(j + z))
      let front = cast[ptr UncheckedArray[int32]](data.front)
      let back = cast[ptr UncheckedArray[int32]](data.back)
      let o = j * width + i
      let c = front[(j + 1) * pw + i + 1]
      let up = front[j * pw + i + 1]
      let right = front[(j + 1) * pw + i + 2]
      let left = front[(j + 1) * pw + i]
      let down = front[(j + 2) * pw + i + 1]
      let b = Biome.getBiome(c)
      if c == Biome.mushroomIsland.id:
        let ocean = Biome.ocean.id
        if down != ocean and left != ocean and up != ocean and right != ocean:
          back[o] = c
        else:
          back[o] = Biome.mushroomIslandShore.id
      elif b == nil or b.getBiomeType().int32 != 7:
        if c == Biome.extremeHills.id or c == Biome.extremeHillsWithTrees.id or c == Biome.smallerExtremeHills.id:
          self.replaceIfNeighborOcean(data, i, j, width, c, Biome.stoneBeach.id)
        elif b != nil and b.isSnowCovered():
          self.replaceIfNeighborOcean(data, i, j, width, c, Biome.coldBeach.id)
        elif c == Biome.mesa.id or c == Biome.mesaRock.id:
          if not Layer.isOcean(up) and not Layer.isOcean(right) and not Layer.isOcean(left) and not Layer.isOcean(down):
            if self.isMesa(up) and self.isMesa(right) and self.isMesa(left) and self.isMesa(down):
              back[o] = c
            else:
              back[o] = Biome.desert.id
          else:
            back[o] = c
        elif c == Biome.ocean.id or c == Biome.deepOcean.id or c == Biome.river.id or c == Biome.swampland.id:
          back[o] = c
        else:
          if Layer.isOcean(up) or Layer.isOcean(right) or Layer.isOcean(left) or Layer.isOcean(down):
            back[o] = Biome.beaches.id
          else:
            back[o] = c
      else:
        if not self.isJungleCompatible(up) or not self.isJungleCompatible(right) or
            not self.isJungleCompatible(left) or not self.isJungleCompatible(down):
          back[o] = Biome.jungleEdge.id
        elif not Layer.isOcean(up) and not Layer.isOcean(right) and not Layer.isOcean(left) and not Layer.isOcean(down):
          back[o] = c
        else:
          back[o] = Biome.beaches.id
  data.swap()

proc isJungleCompatible(self: ShoreLayer, id: int32): bool {.impl: "shorelayer_isJungleCompatible".} =
  let b = Biome.getBiome(id)
  if b != nil and b.getBiomeType().int32 == 7:
    return true
  if Biome.jungleEdge.id != id and Biome.jungle.id != id and Biome.jungleHills.id != id and
      Biome.forest.id != id and Biome.taiga.id != id:
    return Layer.isOcean(id)
  true

proc replaceIfNeighborOcean(self: ShoreLayer, data: var LayerData, x: int32, z: int32, width: int32, id: int32, replacement: int32) {.impl: "shorelayer_replaceIfNeighborOcean".} =
  let back = cast[ptr UncheckedArray[int32]](data.back)
  if not Layer.isOcean(id):
    let pw = width + 2
    let front = cast[ptr UncheckedArray[int32]](data.front)
    let right = front[(z + 1) * pw + x + 2]
    let left = front[(z + 1) * pw + x]
    let down = front[(z + 2) * pw + 1 + x]
    let up = front[pw * z + 1 + x]
    if not Layer.isOcean(up) and not Layer.isOcean(right) and not Layer.isOcean(left) and not Layer.isOcean(down):
      back[width * z + x] = id
      return
    back[width * z + x] = replacement
  else:
    back[width * z + x] = id

proc isMesa(self: ShoreLayer, id: int32): bool {.impl: "shorelayer_isMesa".} =
  let b = Biome.getBiome(id)
  b != nil and b.getBiomeType().int32 == 8

proc destruct(self: ShoreLayer) {.impl: "shorelayer_destruct".} =
  discard
