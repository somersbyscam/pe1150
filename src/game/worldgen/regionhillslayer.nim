import api

proc construct(self: RegionHillsLayer, seedMixup: uint32, parent: Layer, riverLayer: Layer) {.impl: "regionhillslayer_construct".} =
  construct(Layer(self), seedMixup)
  self.riverLayer = riverLayer
  self.parent = parent

proc fillArea(self: RegionHillsLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "regionhillslayer_fillArea".} =
  self.parent.fillArea(data, x - 1, z - 1, width + 2, height + 2)
  var bufA: array[576, int32]
  var bufB: array[576, int32]
  var rd = LayerData(front: addr bufA[0], back: addr bufB[0])
  self.riverLayer.fillArea(rd, x - 1, z - 1, width + 2, height + 2)
  let pw = width + 2
  let rv = cast[ptr UncheckedArray[int32]](rd.front)
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      self.initRandom(int64(x + i), int64(j + z))
      let front = cast[ptr UncheckedArray[int32]](data.front)
      let back = cast[ptr UncheckedArray[int32]](data.back)
      let o = j * width + i
      let r = rv[(j + 1) * pw + i + 1]
      let m = (r - 2) mod 29
      let c = front[(j + 1) * pw + i + 1]
      if c == 0 or r < 2 or c > 0x7f or m != 1:
        let rnd = self.nextRandom(3)
        if m == 0 or rnd == 0:
          var hill: Biome = nil
          if c == Biome.desert.id: hill = Biome.desertHills
          elif c == Biome.forest.id: hill = Biome.forestHills
          elif c == Biome.birchForest.id: hill = Biome.birchForestHills
          elif c == Biome.roofedForest.id: hill = Biome.plains
          elif c == Biome.taiga.id: hill = Biome.taigaHills
          elif c == Biome.redwoodTaiga.id: hill = Biome.redwoodTaigaHills
          elif c == Biome.taigaCold.id: hill = Biome.taigaColdHills
          elif c == Biome.plains.id:
            if self.nextRandom(3) == 0: hill = Biome.forestHills
            else: hill = Biome.forest
          elif c == Biome.iceFlats.id: hill = Biome.iceMountains
          elif c == Biome.jungle.id: hill = Biome.jungleHills
          elif c == Biome.ocean.id: hill = Biome.deepOcean
          elif c == Biome.extremeHills.id: hill = Biome.extremeHillsWithTrees
          elif c == Biome.savanna.id: hill = Biome.savannaRock
          elif Layer.isSame(c, Biome.mesaRock.id): hill = Biome.mesa
          elif c == Biome.deepOcean.id and self.nextRandom(3) == 0:
            if self.nextRandom(2) == 0: hill = Biome.plains
            else: hill = Biome.forest
          if hill == nil:
            back[o] = c
            continue
          var h = hill.id
          if h != c and m == 0:
            if Biome.getBiome(h + 0x80) != nil:
              h = h + 0x80
            else:
              h = c
          if h != c:
            var n = 0
            if Layer.isSame(front[j * pw + i + 1], c): inc n
            if Layer.isSame(front[(j + 1) * pw + i + 2], c): inc n
            if Layer.isSame(front[(j + 1) * pw + i], c): inc n
            if Layer.isSame(front[(j + 2) * pw + i + 1], c): inc n
            if n < 3:
              back[o] = c
            else:
              back[o] = h
          else:
            back[o] = c
        else:
          back[o] = c
      else:
        if Biome.getBiome(c + 0x80) == nil:
          back[o] = c
        else:
          back[o] = c + 0x80
  data.swap()

proc destruct(self: RegionHillsLayer) {.impl: "regionhillslayer_destruct".} =
  discard
