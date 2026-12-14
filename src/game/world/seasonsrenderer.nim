import api

proc construct(self: var SeasonsRenderer, textures: MceTextureGroup) {.impl: "seasonsrenderer_construct".} =
  self.textures = textures
  self.tickCount = 0
  self.pair = nil

proc tick(self: var SeasonsRenderer) {.impl: "seasonsrenderer_tick".} =
  if self.pair == nil:
    self.pair = self.textures.getTexturePair(MceTextureGroup.getLocationFor(DynamicTexture(2)))
  if self.tickCount == (self.tickCount div 0x14) * 0x14:
    self.updateTexture()
  self.tickCount = self.tickCount + 1

proc updateTexture(self: var SeasonsRenderer) {.impl: "seasonsrenderer_updateTexture".} =
  let image = self.pair[].textureData.getImageData(0, 0)
  let pixels = cast[ptr UncheckedArray[uint32]](image)
  let width = int(self.pair[].textureData.description.width)
  var row = 0'u32
  while row < self.pair[].textureData.description.height:
    let biome = Biome.getBiome(int32(row))
    if biome == nil:
      for x in 0 ..< width:
        pixels[int(row) * width + x] = uint32(Color.RED.toABGR()) or 0xff000000'u32
    else:
      let temperature = biome.getTemperature()
      let downfall = biome.getDownfall()
      for x in 0 ..< width:
        let sel = uint32(x) and 7
        var argb: uint32
        if sel - 2 < 3:
          argb = uint32(FoliageColor.getBirchColor(temperature, downfall))
        elif sel == 1:
          argb = uint32(FoliageColor.getEvergreenColor(temperature, downfall))
        elif sel == 0:
          argb = uint32(FoliageColor.getGrassColor(temperature, downfall))
        else:
          argb = uint32(FoliageColor.getFoliageColor(temperature, downfall))
        var r = float32((argb shr 16) and 0xff) * 0.003921568859368563'f32
        var g = float32((argb shr 8) and 0xff) * 0.003921568859368563'f32
        var b = float32(argb and 0xff) * 0.003921568859368563'f32
        var a = float32(argb shr 24) * 0.003921568859368563'f32
        if x > 7 and 0.0'f32 < biome.foliageSnow:
          let s = minss(biome.foliageSnow, 1.0'f32)
          let keep = 1.0'f32 - s
          let lift = s * 1.7999999523162842'f32
          r = r * keep + lift
          g = g * keep + lift
          b = b * keep + lift
          a = a * keep + s
        let color = Color(r: r * 0.5'f32, g: g * 0.5'f32, b: b * 0.5'f32, a: a)
        pixels[int(row) * width + x] = uint32(color.toABGR()) or 0xff000000'u32
    inc row
  self.pair[].sync()

proc getTintedColor(self: var SeasonsRenderer, color: Color): Color {.impl: "seasonsrenderer_getTintedColor".} =
  let fx = color.r * 16.0'f32
  let fy = color.g * 255.0'f32
  let ix = ftoi(fx)
  let iy = ftoi(fy)
  let width = int32(self.pair[].textureData.description.width)
  let pixels = cast[ptr UncheckedArray[uint32]](self.pair[].textureData.getImageData(0, 0))
  let px = pixels[(iy -% int32(fy < float32(iy))) * width + (ix -% int32(fx < float32(ix)))]
  result.a = float32(px shr 24) * 0.003921568859368563'f32
  result.r = float32(px and 0xff) * 0.007843137718737125'f32
  result.g = float32((px shr 8) and 0xff) * 0.007843137718737125'f32
  result.b = float32((px shr 16) and 0xff) * 0.007843137718737125'f32
