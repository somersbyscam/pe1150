import api

proc construct(self: FlipbookTexture, textureGroup: MceTextureGroup, uv: TextureUVCoordinateSet, location: ResourceLocation, frames: seq[int32], a4: int32, a5: int32, a6: int32) {.impl: "flipbooktexture_construct".} =
  construct(TickingTexture(self), uv, a5)
  self.frames = @[]
  self.textureGroup = textureGroup
  self.texture = newMceTexturePtr()
  self.material = newMceMaterialPtr(MceRenderMaterialGroup.common, "animated_texture_blit")
  construct(self.mesh)
  self.location = location
  self.ticksPerFrame = if a6 > 0: a6 else: 1
  self.unkdc = 0
  self.unke0 = 0
  self.unke4 = a4
  let pair = textureGroup.getTexturePair(location)
  self.unkdc = int32(pair.textureData.getTextureDescription().width)
  self.unke0 = int32(pair.textureData.getTextureDescription().height)
  var found = self.textureGroup.getTexture(location, false)
  assign(self.texture, found)
  destruct(found)
  self.frameTime = 0
  self.unkd0 = self.unke0 div self.unkdc
  var count = int32(frames.len)
  if count == 0:
    count = self.unkd0
  self.frameCount = count
  self.frames.setLen(int(count))
  if frames.len == 0:
    for i in 0 ..< int(self.frameCount):
      self.frames[i] = int32(i)
  else:
    for i in 0 ..< int(self.frameCount):
      self.frames[i] = frames[i]

proc getFrameIndex(self: FlipbookTexture, frame: int32): int32 {.impl: "flipbooktexture_getFrameIndex".} =
  if self.frameCount == 0 or self.frames.len == 0:
    return 0
  let i = frame mod self.frameCount
  if i < 0 or i >= self.frames.len:
    return 0
  self.frames[i]

proc tick(self: FlipbookTexture) {.impl: "flipbooktexture_tick".} =
  let t = 1.0'f32 / float32(self.ticksPerFrame) + self.frameTime
  self.frameTime = t
  if float32(self.frameCount) <= t:
    self.frameTime = t - float32(self.frameCount)

proc render(self: FlipbookTexture, a0: var RenderGraphContext) {.impl: "flipbooktexture_render".} =
  let time = (1.0'f32 / float32(self.ticksPerFrame)) * a0.uiScreenContext.unkc + self.frameTime

  let whole = if time != time or time >= 2147483648.0'f32 or time < -2147483648.0'f32: low(int32) else: ftoi(time)
  let below = if float32(whole) > time: 1'i32 else: 0'i32
  let frame = whole -% below
  let current = self.frames[frame mod self.frameCount]
  let next = self.frames[((whole +% 1) -% below) mod self.frameCount]
  ShaderColor.currentShaderColor.setColor(Color(r: 0, g: 0, b: 0, a: time - float32(frame)))
  let step = 1.0'f32 / float32(self.unkd0)
  let constants = MceGlobalConstantBuffers.instance.flipbookTextureConstants
  cast[ptr float32](constants.vOffset.data)[] = float32(current) * step
  constants.vOffset.dirty = true
  cast[ptr float32](constants.vBlendOffset.data)[] = step * float32(next)
  constants.vBlendOffset.dirty = true
  constants.sync(a0.renderContext[])
  self.mesh.render(self.material, self.texture, 0, 0)

proc load(self: FlipbookTexture) {.impl: "flipbooktexture_load".} =
  let tessellator = Tessellator.instance
  let vScale = 1.0'f32 / float32(self.unkd0)
  tessellator.begin(4)
  let count = float32(self.replicationCount)
  let u1 = (self.uv.u1 - self.uv.u0) * count + self.uv.u0
  let v1 = (self.uv.v1 - self.uv.v0) * count + self.uv.v0
  let left = (self.uv.u0 + -1.0'f32) + self.uv.u0
  let right = (u1 + -1.0'f32) + u1
  let top = (self.uv.v0 + -1.0'f32) + self.uv.v0
  let bottom = (-1.0'f32 + v1) + v1
  tessellator.vertexUV(left, top, 0, 0, 0)
  tessellator.vertexUV(right, top, 0, 1, 0)
  tessellator.vertexUV(right, bottom, 0, 1, vScale)
  tessellator.vertexUV(left, bottom, 0, 0, vScale)
  if self.unke4 > 0:
    let pad = float32(self.unke4)
    var padY = pad / float32(self.uv.texHeight)
    padY = padY + padY
    var padX = pad / float32(self.uv.texWidth)
    padX = padX + padX
    let outerLeft = left - padX
    tessellator.vertexUV(outerLeft, top, 0, 0, 0)
    let outerTop = top - padY
    tessellator.vertexUV(outerLeft, outerTop, 0, 0, 0)
    tessellator.vertexUV(left, outerTop, 0, 0, 0)
    tessellator.vertexUV(left, top, 0, 0, 0)
    tessellator.vertexUV(left, top, 0, 0, 0)
    tessellator.vertexUV(left, outerTop, 0, 0, 0)
    tessellator.vertexUV(right, outerTop, 0, 1, 0)
    tessellator.vertexUV(right, top, 0, 1, 0)
    tessellator.vertexUV(right, top, 0, 1, 0)
    tessellator.vertexUV(right, outerTop, 0, 1, 0)
    let outerRight = padX + right
    tessellator.vertexUV(outerRight, outerTop, 0, 1, 0)
    tessellator.vertexUV(outerRight, top, 0, 1, 0)
    tessellator.vertexUV(right, top, 0, 1, 0)
    tessellator.vertexUV(outerRight, top, 0, 1, 0)
    tessellator.vertexUV(outerRight, bottom, 0, 1, vScale)
    tessellator.vertexUV(right, bottom, 0, 1, vScale)
    tessellator.vertexUV(right, bottom, 0, 1, vScale)
    tessellator.vertexUV(outerRight, bottom, 0, 1, vScale)
    let outerBottom = padY + bottom
    tessellator.vertexUV(outerRight, outerBottom, 0, 1, vScale)
    tessellator.vertexUV(right, outerBottom, 0, 1, vScale)
    tessellator.vertexUV(right, bottom, 0, 1, vScale)
    tessellator.vertexUV(right, outerBottom, 0, 1, vScale)
    tessellator.vertexUV(left, outerBottom, 0, 0, vScale)
    tessellator.vertexUV(left, bottom, 0, 0, vScale)
    tessellator.vertexUV(left, bottom, 0, 0, vScale)
    tessellator.vertexUV(left, outerBottom, 0, 0, vScale)
    tessellator.vertexUV(outerLeft, outerBottom, 0, 0, vScale)
    tessellator.vertexUV(outerLeft, bottom, 0, 0, vScale)
    tessellator.vertexUV(outerLeft, bottom, 0, 0, vScale)
    tessellator.vertexUV(left, bottom, 0, 0, vScale)
    tessellator.vertexUV(left, top, 0, 0, 0)
    tessellator.vertexUV(outerLeft, top, 0, 0, 0)
  var built: MceMesh = tessellator.`end`(nil, false)
  self.mesh.assign(built)
  built.destruct()

proc unload(self: FlipbookTexture) {.impl: "flipbooktexture_unload".} =
  reset(self.mesh)

proc destruct(self: FlipbookTexture) {.impl: "flipbooktexture_destruct".} =
  destruct(self.mesh)
  destruct(self.material)
  destruct(self.texture)
  TickingTexture_destruct(self)
