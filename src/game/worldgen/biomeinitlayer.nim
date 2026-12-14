import api

proc construct(self: BiomeInitLayer, seedMixup: uint32, parent: Layer, generator: GeneratorType) {.impl: "biomeinitlayer_construct".} =
  construct(Layer(self), seedMixup)
  self.parent = parent
  self.warmBiomes = [unowned(Biome.desert), unowned(Biome.desert), unowned(Biome.desert), unowned(Biome.savanna),
    unowned(Biome.savanna), unowned(Biome.plains)]
  self.unk44.add unowned(Biome.forest)
  if generator.int32 == 1:
    self.unk44.add unowned(Biome.roofedForest)
  self.unk44.add unowned(Biome.extremeHills)
  self.unk44.add unowned(Biome.plains)
  self.unk44.add unowned(Biome.plains)
  self.unk44.add unowned(Biome.plains)
  self.unk44.add unowned(Biome.birchForest)
  self.unk44.add unowned(Biome.swampland)
  self.coldBiomes = [unowned(Biome.forest), unowned(Biome.extremeHills), unowned(Biome.taiga), unowned(Biome.plains)]
  self.iceBiomes = [unowned(Biome.iceFlats), unowned(Biome.iceFlats), unowned(Biome.iceFlats), unowned(Biome.taigaCold)]

proc fillArea(self: BiomeInitLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "biomeinitlayer_fillArea".} =
  self.parent.fillArea(data, x, z, width, height)
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      self.initRandom(int64(x + i), int64(j + z))
      let o = j * width + i
      let v = cast[uint32](front[o])
      let id = cast[int32](v and 0xfffff0ff'u32)
      if Layer.isOcean(id):
        back[o] = id
        continue
      let mush = Biome.mushroomIsland.id
      if id == mush:
        back[o] = id
      elif cast[uint32](id) - 1 < 4:
        let special = (v shr 8) and 0xf
        case id
        of 1:
          if special != 0:
            if self.nextRandom(3) == 0:
              back[o] = Biome.mesaClearRock.id
            else:
              back[o] = Biome.mesaRock.id
          else:
            back[o] = self.warmBiomes[self.nextRandom(6)].id
        of 2:
          if special == 0:
            back[o] = self.unk44[self.nextRandom(int32(self.unk44.len))].id
          else:
            back[o] = Biome.jungle.id
        of 3:
          if special != 0:
            back[o] = Biome.redwoodTaiga.id
          else:
            back[o] = self.coldBiomes[self.nextRandom(4)].id
        else:
          back[o] = self.iceBiomes[self.nextRandom(4)].id
      else:
        back[o] = mush
  data.swap()

proc destruct(self: BiomeInitLayer) {.impl: "biomeinitlayer_destruct".} =
  discard
