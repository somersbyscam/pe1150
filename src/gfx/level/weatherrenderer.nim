import gamemath
import api
import gfx/level/gfxleveltypes

proc unit(random: var Random): float32 =
  float32(float64(random.genrand_int32()) * 2.3283064365386963e-10)

proc construct(self: WeatherRenderer, player: LocalPlayer, options: Options, textures: MceTextureGroup, levelRenderer: LevelRenderer) {.impl: "weatherrenderer_construct".} =
  construct(AppPlatformListener(self))
  self.player = player
  self.options = options
  self.textures = textures
  self.levelRenderer = levelRenderer
  self.mesh = initMceMesh()
  self.time = 0.0'f32
  self.rain = 0.0'f32
  self.rainTarget = 0.0'f32
  self.snow = 0.0'f32
  self.snowTarget = 0.0'f32
  self.lastOcclusionTime = -1000.0'f32
  self.lastOcclusionPos = BlockPos()
  self.noiseA = initPerlinSimplexNoise(0x929'u32, 1)
  self.noiseB = initPerlinSimplexNoise(0x1a85'u32, 3)
  self.cameraTargetPos = Vec3()
  self.forward = Vec3()
  self.boxOrigin = Vec3()
  self.materialRain = newMceMaterialPtr(MceRenderMaterialGroup.common, "rain")
  self.materialSnow = newMceMaterialPtr(MceRenderMaterialGroup.common, "snow")
  self.precipitationO = [0.0'f32, 0.0, 0.0, 0.0]
  self.precipitation = [0.0'f32, 0.0, 0.0, 0.0]
  var random = initRandom()
  self.boxSize = 30.0'f32
  self.params[0] = WeatherRenderer.paramsRain
  self.params[1] = WeatherRenderer.paramsSnow
  for group in 0 .. 3:
    for i in 0 .. 9:
      let p = addr self.particles[group][i]
      p.prev.unk0 = random.unit() * 0.5'f32 + 0.75'f32
      var box = self.boxSize
      let a = random.genrand_int32()
      let b = random.genrand_int32()
      let c = random.genrand_int32()
      p.prev.pos = Vec3(x: float32(float64(a) * 2.3283064365386963e-10) * box,
        y: float32(float64(b) * 2.3283064365386963e-10) * box, z: float32(float64(c) * 2.3283064365386963e-10) * box)
      p.prev.velocity = Vec3()
      p.prev.unk4 = random.unit() * 0.5'f32 + 0.5'f32
      box = self.boxSize
      let d = random.genrand_int32()
      let e = random.genrand_int32()
      let f = random.genrand_int32()
      p.prev.offset = Vec3(x: float32(float64(d) * 2.3283064365386963e-10) * box,
        y: float32(float64(e) * 2.3283064365386963e-10) * box, z: float32(float64(f) * 2.3283064365386963e-10) * box)
      let nx = random.unit() * 10.0'f32
      let ny = random.unit() * 10.0'f32
      let nz = random.unit() * 10.0'f32
      p.prev.noisePos = Vec3(x: nx, y: ny, z: nz)
      p.cur = p.prev
  self.particleCount = 0x9c4
  self.vertexCount = 10000
  self.indexCount = 15000
  self.init()

proc init(self: WeatherRenderer) {.impl: "weatherrenderer_init".} =
  let base = self.boxSize
  var random = initRandom()
  let t = Tessellator.instance
  t.begin(McePrimitiveMode(1), self.vertexCount)
  var i = 0'i32
  while i < self.particleCount:
    let box = self.boxSize
    let a = random.genrand_int32()
    let b = random.genrand_int32()
    let c = random.genrand_int32()
    let pos = Vec3(x: float32(float64(a) * 2.3283064365386963e-10) * box + base,
      y: float32(float64(b) * 2.3283064365386963e-10) * box + base,
      z: float32(float64(c) * 2.3283064365386963e-10) * box + base)
    let shade = random.genrand_int32()
    t.color(float32(shade and 7) * cast[float32](0x3b808081'u32), 1.0'f32, 1.0'f32, 1.0'f32)
    t.vertexUV(pos, 0.0'f32, 1.0'f32)
    t.vertexUV(pos, 0.0'f32, 0.0'f32)
    t.vertexUV(pos, 1.0'f32, 0.0'f32)
    t.vertexUV(pos, 1.0'f32, 1.0'f32)
    i = i +% 1
  var built = t.`end`(nil, false)
  self.mesh.assign(built)
  built.destruct()

proc tick(self: WeatherRenderer, region: BlockSource, a: float32) {.impl: "weatherrenderer_tick".} =
  let weather = region.getDimension2().getWeather()
  let playerPos = initBlockPos(self.player.getPos())
  self.updatePrecipitation(weather.getRainLevel(0.0'f32), playerPos)
  weather.setFogLevel(self.fogLevel)
  self.rainTarget = self.precipitation[0]
  self.snowTarget = self.precipitation[1]
  let rainSum = self.precipitation[0] + self.rain
  self.rain = rainSum * 0.5'f32
  let snowSum = self.precipitation[1] + self.snow
  self.snow = snowSum * 0.5'f32
  let time = 0.05'f32 * a
  self.time = time
  if 0.0'f32 < (rainSum + snowSum) * 0.5'f32:
    let windTime = a * cast[float32](0x3ba3d70b'u32)
    let windX = self.noiseA.getValue(windTime, 0.1'f32)
    let windY = self.noiseA.getValue(windTime, 0.5'f32) * 0.1'f32
    let windZ = self.noiseA.getValue(windTime, 1.0'f32)
    for group in 0 .. 3:
      for i in 0 .. 9:
        let p = addr self.particles[group][i]
        let fall = p.cur.unk0
        p.prev = p.cur
        var x = p.cur.pos.x
        var y = p.cur.pos.y
        var z = p.cur.pos.z
        let weight = p.cur.unk4
        let strength = self.params[group][4]
        var vx = weight * windX * strength
        var vy = windY * weight * strength
        var vz = weight * windZ * strength
        let gravity = self.params[group][0]
        p.cur.velocity = Vec3(x: vx, y: vy, z: vz)
        if group == 1:
          let nx = self.noiseB.getValue(time, p.cur.noisePos.x)
          let ny = self.noiseB.getValue(time, p.cur.noisePos.y)
          let nz = self.noiseB.getValue(time, p.cur.noisePos.z)
          let w = p.cur.unk4
          let sy = ny * 0.01'f32
          let sz = 0.01'f32 * nz
          vx = nx * 0.01'f32 * w + p.cur.velocity.x
          p.cur.velocity.x = vx
          vy = sy * w + p.cur.velocity.y
          p.cur.velocity.y = vy
          vz = sz * w + p.cur.velocity.z
          p.cur.velocity.z = vz
          x = p.cur.pos.x
          y = p.cur.pos.y
          z = p.cur.pos.z
        vy = vy - fall * gravity
        p.cur.velocity.y = vy
        p.cur.pos.x = x + vx
        p.cur.pos.y = vy + y
        p.cur.pos.z = z + vz
    let at = initBlockPos(self.player.getPos())
    if at.x != self.lastOcclusionPos.x or at.y != self.lastOcclusionPos.y or 0.5'f32 < self.time - self.lastOcclusionTime or
        at.z != self.lastOcclusionPos.z:
      let pair = self.textures.getTexturePair(MceTextureGroup.getLocationFor(dynWeather))
      let width = cast[uint32](pair.textureData.getTextureDescription().width)
      let height = cast[uint32](pair.textureData.getTextureDescription().height)
      let pixels = cast[ptr UncheckedArray[uint32]](pair.textureData.getImageData(0, 0))
      var sample = BlockPos(x: at.x -% cast[int32](width) div 2, y: at.y, z: at.z -% cast[int32](height) div 2)
      var index = 0
      var row = 0'u32
      while row < height:
        sample.x = at.x -% cast[int32](width shr 1)
        var col = 0'u32
        while col < width:
          var top = region.getTopRainBlockPos(sample)
          if top.y < 0:
            top.y = 0
          let light = region.getLightColor(top, Brightness.MIN)
          var color = LightTexture.getColorForUV(light)
          let luma = (color.b * 0.114'f32 + color.r * 0.299'f32 + color.g * 0.587'f32) * 1.2'f32
          let gray = if 1.0'f32 < luma: 1.0'f32 else: maxss(luma, 0.0'f32)
          color.r = gray
          color.g = gray
          color.b = gray
          pixels[index] = (cast[uint32](color.toARGB()) and 0xffffff'u32) or cast[uint32](top.y shl 0x18)
          index = index + 1
          sample.x = sample.x +% 1
          col = col + 1
        sample.z = sample.z +% 1
        row = row + 1
      self.lastOcclusionTime = self.time
      self.lastOcclusionPos = at
      pair[].sync()

proc updatePrecipitation(self: WeatherRenderer, a: float32, pos: BlockPos) {.impl: "weatherrenderer_updatePrecipitation".} =
  self.precipitationO = self.precipitation
  self.precipitation = [0.0'f32, 0.0, 0.0, 0.0]
  let region = self.player.getRegion()
  let threshold = Biome.RAIN_TEMP_THRESHOLD
  for offset in WeatherRenderer.biomeOffsets:
    let biome = region.getBiome(BlockPos(x: pos.x +% offset.x, y: pos.y +% offset.y, z: pos.z +% offset.z))
    let downfall = biome.getDownfall()
    if biome.rain:
      let amount = maxss(downfall * a, 0.0'f32)
      if biome.temperature <= threshold:
        self.precipitation[1] = amount + self.precipitation[1]
      else:
        self.precipitation[0] = amount + self.precipitation[0]
  let total = (self.precipitation[1] + self.precipitation[0]) * 0.2'f32

  let intensity = if 1.0'f32 < total: 1.0'f32 else: maxss(0.0'f32, total)
  self.intensity = intensity
  self.fogLevel = self.fogLevel * 0.99'f32 + intensity * 0.01'f32

proc getPrecipitationAmount(self: WeatherRenderer, precipitation: WeatherRendererPrecipitationType, a: float32): float32 {.impl: "weatherrenderer_getPrecipitationAmount".} =
  self.precipitation[int32(precipitation)]

proc render(self: WeatherRenderer, a: float32) {.impl: "weatherrenderer_render".} =
  if not (0.01'f32 > self.rain) or not (0.01'f32 > self.snow):
    var top = MatrixStack.World.pushIdentity()
    self.cameraTargetPos = self.levelRenderer.getLevelRendererPlayer().getCameraTargetPos()
    for kind in 0'i32 .. 3:
      var amount: float32
      var material: MceMaterialPtr
      if kind == 0:
        amount = self.rain
        material = self.materialRain
      elif kind == 1:
        amount = self.snow
        material = self.materialSnow
      else:
        continue
      if not self.options.getFancyGraphics():
        amount = amount * 0.5'f32
      let scaled = float32(self.particleCount) * (amount * 0.1'f32)
      let count = ftoi(scaled) -% int32(ord(scaled < float32(ftoi(scaled))))
      if 0 < count:
        for pass in 0'i32 ..< 10:
          self.setPassConstants(WeatherRendererPrecipitationType(kind), pass, a)
          let texture = self.textures.getTexture(
            ResourceLocation(path: "textures/environment/weather", fileSystem: ResourceFileSystem(0)), false)
          let occlusion = self.textures.getTexture(dynWeather)
          self.mesh.render(material, texture, occlusion, 0, cast[uint32](count *% 6))
    top.destruct()

proc setConstants(self: WeatherRenderer, a: float32) {.impl: "weatherrenderer_setConstants".} =
  self.cameraTargetPos = self.levelRenderer.getLevelRendererPlayer().getCameraTargetPos()

proc wrap(value, size: float32): float32 =
  if 0.0'f32 <= value: value else: value + size

proc setPassConstants(self: WeatherRenderer, precipitation: WeatherRendererPrecipitationType, pass: int32, a: float32) {.impl: "weatherrenderer_setPassConstants".} =
  template f4(c: untyped, x, y, z, w: float32) =
    let data = cast[ptr array[4, float32]](c.data)
    data[0] = x
    data[1] = y
    data[2] = z
    data[3] = w
    c.dirty = true
  let kind = int32(precipitation)
  let view = MatrixStack.View.top()
  let half = 0.5'f32 * self.boxSize
  let fx = view.m[2] * half
  let fy = view.m[6] * half
  let fz = half * view.m[10]
  let corner = self.boxSize * -0.5'f32
  self.forward = Vec3(x: -0.0'f32 - fx, y: -0.0'f32 - fy, z: -0.0'f32 - fz)
  self.boxOrigin = Vec3(x: corner - fx, y: corner - fy, z: corner - fz)
  let constants = MceGlobalConstantBuffers.instance.weatherConstants
  f4(constants.positionOffset, 0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32)
  f4(constants.velocity, 0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32)
  f4(constants.alpha, 0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32)
  f4(constants.sizeScale, 0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32)
  f4(constants.viewPosition, self.cameraTargetPos.x, self.cameraTargetPos.y, self.cameraTargetPos.z, 1.0'f32)
  f4(constants.forward, self.forward.x, self.forward.y, self.forward.z, 0.0'f32)
  let projection = MatrixStack.Projection.top()
  let params = self.params[kind]
  f4(constants.sizeScale, projection.m[5] * cast[float32](0x3f0ff453'u32) * params[2], params[1] / params[0], 0.0'f32,
    0.0'f32)
  let p = addr self.particles[kind][pass]
  let box = self.boxSize
  let x = wrap(((p.cur.pos.x - p.prev.pos.x) * a + p.prev.pos.x) mod box, box)
  let y = wrap(((p.cur.pos.y - p.prev.pos.y) * a + p.prev.pos.y) mod box, box)
  let z = wrap(((p.cur.pos.z - p.prev.pos.z) * a + p.prev.pos.z) mod box, box)
  let ox = (((x - self.cameraTargetPos.x) + p.cur.offset.x) - self.boxOrigin.x) mod box
  let oy = (((y - self.cameraTargetPos.y) + p.cur.offset.y) - self.boxOrigin.y) mod box
  let oz = (((z - self.cameraTargetPos.z) + p.cur.offset.z) - self.boxOrigin.z) mod box
  f4(constants.positionOffset, wrap(ox, box), wrap(oy, box), wrap(oz, box), 1.0'f32)
  f4(constants.velocity, (p.cur.velocity.x - p.prev.velocity.x) * a + p.prev.velocity.x,
    (p.cur.velocity.y - p.prev.velocity.y) * a + p.prev.velocity.y,
    (p.cur.velocity.z - p.prev.velocity.z) * a + p.prev.velocity.z, 0.0'f32)
  let light = LightTexture.getColorForUV(BrightnessPair(sky: Brightness.MIN, blk: Brightness.MAX))
  let luma = light.b * 0.114'f32 + light.r * 0.299'f32 + light.g * 0.587'f32
  f4(constants.alpha, luma, luma, luma, 1.0'f32)
  f4(constants.uvInfo, 0.0'f32, (if kind == 0: 0.125'f32 else: 0.0'f32), 0.125'f32, (if kind != 0: 0.125'f32 else: 0.5'f32))
  f4(constants.particleBox, 30.0'f32, 30.0'f32, 30.0'f32, 1.0'f32)
  constants.sync(MceRenderContextImmediate.get()[])

proc getFogLevel(self: WeatherRenderer): float32 {.impl: "weatherrenderer_getFogLevel".} =
  self.fogLevel

proc destruct(self: WeatherRenderer) {.impl: "weatherrenderer_destruct".} =
  if self.materialSnow != nil:
    self.materialSnow.destruct()
  if self.materialRain != nil:
    self.materialRain.destruct()
  self.noiseB.destruct()
  self.noiseA.destruct()
  self.mesh.destruct()
  AppPlatformListener_destruct(self)

proc onAppSuspended(self: WeatherRenderer) {.impl: "weatherrenderer_onAppSuspended".} =
  self.mesh.reset()

proc onAppResumed(self: WeatherRenderer) {.impl: "weatherrenderer_onAppResumed".} =
  self.init()
