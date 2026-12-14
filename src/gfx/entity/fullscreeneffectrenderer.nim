import std/tables
import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc cubeKey(fullBlock: FullBlock): uint16 =
  uint16(fullBlock.id.value) or (uint16(fullBlock.data) shl 8)

proc clearCubes(self: FullScreenEffectRenderer) =
  for mesh in self.cubes.mvalues:
    destruct(mesh)
  self.cubes.clear()

proc construct(self: FullScreenEffectRenderer, textures: MceTextureGroup) {.impl: "fullscreeneffectrenderer_construct".} =
  construct(AppPlatformListener(self))
  self.cubes = initHashMap[uint16, MceMesh](10)
  construct(self.faceMesh)
  self.textures[0] = newMceTexturePtr(textures, ResourceLocation(path: "atlas.terrain"), false)
  self.textures[1] = newMceTexturePtr(textures, ResourceLocation(path: "textures/misc/pumpkinblur"), false)
  let group = MceRenderMaterialGroup.common
  self.materials[0] = newMceMaterialPtr(group, "fullscreen_cube_overlay_opaque")
  self.materials[1] = newMceMaterialPtr(group, "fullscreen_cube_overlay_blend")

proc getFaceMesh(self: FullScreenEffectRenderer): ptr MceMesh {.impl: "fullscreeneffectrenderer_getFaceMesh".} =
  if not self.faceMesh.isValid():
    let tessellator = Tessellator.instance
    tessellator.begin(McePrimitiveMode(1), 4'i32)
    tessellator.color(Color.WHITE)
    tessellator.vertexUV(-0.5'f32, -0.5'f32, -0.5'f32, 0'f32, 1'f32)
    tessellator.vertexUV(0.5'f32, -0.5'f32, -0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(0.5'f32, 0.5'f32, -0.5'f32, 1'f32, 0'f32)
    tessellator.vertexUV(-0.5'f32, 0.5'f32, -0.5'f32, 0'f32, 0'f32)
    tessellator.vertexUV(-0.5'f32, -0.5'f32, 0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(0.5'f32, -0.5'f32, 0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(0.5'f32, -0.5'f32, -0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(-0.5'f32, -0.5'f32, -0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(-0.5'f32, 0.5'f32, -0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(0.5'f32, 0.5'f32, -0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(0.5'f32, 0.5'f32, 0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(-0.5'f32, 0.5'f32, 0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(-0.5'f32, 0.5'f32, -0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(-0.5'f32, 0.5'f32, 0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(-0.5'f32, -0.5'f32, 0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(-0.5'f32, -0.5'f32, -0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(0.5'f32, -0.5'f32, -0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(0.5'f32, -0.5'f32, 0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(0.5'f32, 0.5'f32, 0.5'f32, 1'f32, 1'f32)
    tessellator.vertexUV(0.5'f32, 0.5'f32, -0.5'f32, 1'f32, 1'f32)
    var built = tessellator.`end`(nil, false)
    self.faceMesh.assign(built)
    destruct(built)
  addr self.faceMesh

proc renderHeadlocked(self: FullScreenEffectRenderer, player: Player, partialTicks: float32) {.impl: "fullscreeneffectrenderer_renderHeadlocked".} =
  let helmet = player.getArmor(ArmorSlot(0))
  if helmet.blockObj != nil and helmet.blockObj.isType(Block.mPumpkin):
    let mesh = self.getFaceMesh()
    mesh[].render(ScreenRenderer.singleton()[].getMaterial(ScreenRendererScreenMaterial(4)), self.textures[1], 0, 0)
  if player.isSleeping():
    self.renderSleepOverlay(player)

proc renderSleepOverlay(self: FullScreenEffectRenderer, player: Player) {.impl: "fullscreeneffectrenderer_renderSleepOverlay".} =
  let timer = player.getSleepTimer()
  var fade = 0.01'f32 * float32(timer)
  if 1'f32 < fade:
    fade = (100'f32 - float32(timer)) * 0.1'f32 + 1'f32
  let alpha = float32(ftoi(fade * 220'f32) and 0xff) * 0.003921568859368563'f32
  ShaderColor.currentShaderColor.setColor(Color(
    r: 0.062745101749897'f32, g: 0.062745101749897'f32, b: 0.125490203499794'f32, a: alpha))
  let mesh = self.getFaceMesh()
  mesh[].render(ScreenRenderer.singleton()[].getMaterial(ScreenRendererScreenMaterial(1)), 0, 0)

proc render(self: FullScreenEffectRenderer, levelRenderer: LevelRenderer, player: LocalPlayer, partialTicks: float32) {.impl: "fullscreeneffectrenderer_render".} =
  let region = player.getRegion()
  let cameraPos = levelRenderer.getLevelRendererPlayer().getCameraPosFromEntity(player, partialTicks)
  var mref = worldStack().push()
  if not player.hasEffect(MobEffect.CONFUSION):
    let oldTime = player.getOPortalEffectTime()
    let time = player.getPortalEffectTime()
    let oldAgain = player.getOPortalEffectTime()
    var alpha = (time - oldAgain) * partialTicks + oldTime
    if 0'f32 < alpha:

      if not (alpha >= 1'f32):
        alpha = alpha * alpha
        alpha = alpha * alpha
        alpha = alpha * 0.8'f32 + 0.2'f32
      ShaderColor.currentShaderColor.setColor(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: alpha))
      let cube = self.getCubeFor(FullBlock(id: Block.mPortal.blockId, data: 0'u8), true)
      cube[].render(self.materials[1], self.textures[0], 0, 0)
  if player.isOnFire():
    let rotation = player.getRotation()
    var fireRef = worldStack().push()
    glmRotate(fireRef.deref()[], -rotation.y, 0, 1, 0)
    glmRotate(fireRef.deref()[], rotation.x, 1, 0, 0)
    block:
      let m = fireRef.deref()
      for i in 0 .. 3:
        m.m[12 + i] = m.m[12 + i] - m.m[4 + i] * 0.2'f32
    matScale(fireRef.deref()[], 0.7'f32)
    ShaderColor.currentShaderColor.setColor(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 0.9'f32))
    let cube = self.getCubeFor(FullBlock(id: Block.mFire.blockId, data: 0'u8), false)
    cube[].render(self.materials[1], self.textures[0], 0, 0)
    destruct(fireRef)
  if not player.isRiding():
    if not region.isEmptyBlock(initBlockPos(cameraPos)):
      if not player.abilities.getBool(Abilities.NOCLIP):
        let fullBlock = region.getBlockAndData(initBlockPos(cameraPos))
        if BlockGraphics.isFullAndOpaque(fullBlock.getBlock()) or region.isInWall(cameraPos):
          let tint = self.getColor(levelRenderer, region, fullBlock, cameraPos)
          ShaderColor.currentShaderColor.setColor(tint)
          let cube = self.getCubeFor(fullBlock, true)
          let layer = int32(fullBlock.getBlock().getRenderLayer())
          let material = if (layer or 4) != 7: self.materials[1] else: self.materials[0]
          cube[].render(material, self.textures[0], 0, 0)
  destruct(mref)

proc renderPortalOverlay(self: FullScreenEffectRenderer, alpha: float32, texture: var MceTexturePtr) {.impl: "fullscreeneffectrenderer_renderPortalOverlay".} =
  var fade = alpha
  if fade < 1'f32:
    fade = fade * fade
    fade = fade * fade
    fade = fade * 0.8'f32 + 0.2'f32
  ShaderColor.currentShaderColor.setColor(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: fade))
  let cube = self.getCubeFor(FullBlock(id: Block.mPortal.blockId, data: 0'u8), true)
  cube[].render(self.materials[1], texture, 0, 0)

proc getCubeFor(self: FullScreenEffectRenderer, fullBlock: FullBlock, a1: bool): ptr MceMesh {.impl: "fullscreeneffectrenderer_getCubeFor".} =
  let key = cubeKey(fullBlock)
  var blank: MceMesh
  if key in self.cubes:
    return addr self.cubes.mgetOrPut(key, blank)
  if 0x14 < self.cubes.len:
    self.clearCubes()
  construct(blank)
  let slot = addr self.cubes.mgetOrPut(key, blank)
  var built = self.createCubeFor(fullBlock, a1)
  slot[].assign(built)
  destruct(built)
  slot

proc getColor(self: FullScreenEffectRenderer, levelRenderer: LevelRenderer, region: BlockSource, fullBlock: FullBlock, pos: Vec3): Color {.impl: "fullscreeneffectrenderer_getColor".} =
  result = Color(r: 0.3'f32, g: 0.3'f32, b: 0.3'f32, a: 1'f32)
  let blockPos = initBlockPos(pos)
  let blk = fullBlock.getBlock()
  let packed = cast[uint32](blk.getColorForParticle(region, blockPos, int32(fullBlock.data)))
  if blk.isSeasonTinted(region, blockPos):
    let base = Color(
      r: float32((packed shr 16) and 0xff) * 0.003921568859368563'f32,
      g: float32((packed shr 8) and 0xff) * 0.003921568859368563'f32,
      b: float32(packed and 0xff) * 0.003921568859368563'f32,
      a: float32(packed shr 24) * 0.003921568859368563'f32)
    let tinted = levelRenderer.seasonsRenderer[].getTintedColor(base)
    var red = tinted.r * 0.3'f32
    var green = tinted.g * 0.3'f32
    var blue = 0.3'f32 * tinted.b
    result.a = tinted.a
    if not (red > 0'f32):
      red = 0'f32
    if not (red < 1'f32):
      red = 1'f32
    result.r = red
    if not (green > 0'f32):
      green = 0'f32
    if not (green < 1'f32):
      green = 1'f32
    result.g = green
    if not (blue > 0'f32):
      blue = 0'f32
    if not (blue < 1'f32):
      blue = 1'f32
    result.b = blue
    var alpha = tinted.a
    if 0'f32 > alpha:
      alpha = 0'f32
    if not (alpha < 1'f32):
      alpha = 1'f32
    result.a = alpha
  else:
    let alpha = float32(packed shr 24) * 0.003921568859368563'f32
    result.r = float32((packed shr 16) and 0xff) * 0.0011764706578105688'f32
    result.g = float32((packed shr 8) and 0xff) * 0.0011764706578105688'f32
    result.b = float32(packed and 0xff) * 0.0011764706578105688'f32
    result.a = alpha

proc renderTex(self: FullScreenEffectRenderer, fullBlock: FullBlock, texture: MceTexturePtr, color: Color) {.impl: "fullscreeneffectrenderer_renderTex".} =
  ShaderColor.currentShaderColor.setColor(color)
  let cube = self.getCubeFor(fullBlock, true)
  let layer = int32(fullBlock.getBlock().getRenderLayer())
  let material = if (layer or 4) == 7: self.materials[0] else: self.materials[1]
  cube[].render(material, texture, 0, 0)

proc getMaterialFor(self: FullScreenEffectRenderer, fullBlock: FullBlock): MceMaterialPtr {.impl: "fullscreeneffectrenderer_getMaterialFor".} =
  let layer = int32(fullBlock.getBlock().getRenderLayer())
  if (layer or 4) == 7: self.materials[0] else: self.materials[1]

proc createCubeFor(self: FullScreenEffectRenderer, fullBlock: FullBlock, a1: bool): MceMesh {.impl: "fullscreeneffectrenderer_createCubeFor".} =
  let graphics = BlockGraphics.mBlocks[fullBlock.getBlock().blockId.value]
  let variant = fullBlock.getBlock().getVariant(int32(fullBlock.data))
  var uv = graphics.getTexture(1'i8, variant, 0'i32)
  let tessellator = Tessellator.instance
  tessellator.begin(McePrimitiveMode(1), 4'i32)
  tessellator.vertexUV(-0.5'f32, 0.5'f32, 0.5'f32, uv.u0, uv.v0)
  tessellator.vertexUV(0.5'f32, 0.5'f32, 0.5'f32, uv.u1, uv.v0)
  tessellator.vertexUV(0.5'f32, -0.5'f32, 0.5'f32, uv.u1, uv.v1)
  tessellator.vertexUV(-0.5'f32, -0.5'f32, 0.5'f32, uv.u0, uv.v1)
  tessellator.vertexUV(-0.5'f32, -0.5'f32, -0.5'f32, uv.u0, uv.v1)
  tessellator.vertexUV(0.5'f32, -0.5'f32, -0.5'f32, uv.u1, uv.v1)
  tessellator.vertexUV(0.5'f32, 0.5'f32, -0.5'f32, uv.u1, uv.v0)
  tessellator.vertexUV(-0.5'f32, 0.5'f32, -0.5'f32, uv.u0, uv.v0)
  tessellator.vertexUV(-0.5'f32, 0.5'f32, -0.5'f32, uv.u0, uv.v0)
  tessellator.vertexUV(-0.5'f32, 0.5'f32, 0.5'f32, uv.u1, uv.v0)
  tessellator.vertexUV(-0.5'f32, -0.5'f32, 0.5'f32, uv.u1, uv.v1)
  tessellator.vertexUV(-0.5'f32, -0.5'f32, -0.5'f32, uv.u0, uv.v1)
  tessellator.vertexUV(0.5'f32, -0.5'f32, -0.5'f32, uv.u0, uv.v1)
  tessellator.vertexUV(0.5'f32, -0.5'f32, 0.5'f32, uv.u1, uv.v1)
  tessellator.vertexUV(0.5'f32, 0.5'f32, 0.5'f32, uv.u1, uv.v0)
  tessellator.vertexUV(0.5'f32, 0.5'f32, -0.5'f32, uv.u0, uv.v0)
  tessellator.vertexUV(-0.5'f32, -0.5'f32, 0.5'f32, uv.u0, uv.v0)
  tessellator.vertexUV(0.5'f32, -0.5'f32, 0.5'f32, uv.u1, uv.v0)
  tessellator.vertexUV(0.5'f32, -0.5'f32, -0.5'f32, uv.u1, uv.v1)
  tessellator.vertexUV(-0.5'f32, -0.5'f32, -0.5'f32, uv.u0, uv.v1)
  if not a1:
    tessellator.tilt()
    uv = uv.getFlippedVertically()
    tessellator.setRotationOffset(-10'f32, Vec3.UNIT_X)
    tessellator.vertexUV(-0.5'f32, -0.5'f32, 0.5'f32, uv.u0, uv.v0)
    tessellator.vertexUV(0.5'f32, -0.5'f32, 0.5'f32, uv.u1, uv.v0)
    tessellator.vertexUV(0.5'f32, -0.5'f32, -0.5'f32, uv.u1, uv.v1)
    tessellator.vertexUV(-0.5'f32, -0.5'f32, -0.5'f32, uv.u0, uv.v1)
    tessellator.setRotationOffset(90'f32, Vec3.UNIT_Y)
    tessellator.addRotationOffset(10'f32, Vec3.UNIT_Z)
    tessellator.vertexUV(-0.5'f32, -0.5'f32, 0.5'f32, uv.u0, uv.v0)
    tessellator.vertexUV(0.5'f32, -0.5'f32, 0.5'f32, uv.u1, uv.v0)
    tessellator.vertexUV(0.5'f32, -0.5'f32, -0.5'f32, uv.u1, uv.v1)
    tessellator.vertexUV(-0.5'f32, -0.5'f32, -0.5'f32, uv.u0, uv.v1)
    tessellator.setRotationOffset(180'f32, Vec3.UNIT_Y)
    tessellator.addRotationOffset(10'f32, Vec3.UNIT_X)
    tessellator.vertexUV(-0.5'f32, -0.5'f32, 0.5'f32, uv.u0, uv.v0)
    tessellator.vertexUV(0.5'f32, -0.5'f32, 0.5'f32, uv.u1, uv.v0)
    tessellator.vertexUV(0.5'f32, -0.5'f32, -0.5'f32, uv.u1, uv.v1)
    tessellator.vertexUV(-0.5'f32, -0.5'f32, -0.5'f32, uv.u0, uv.v1)
    tessellator.setRotationOffset(270'f32, Vec3.UNIT_Y)
    tessellator.addRotationOffset(-10'f32, Vec3.UNIT_Z)
    tessellator.vertexUV(-0.5'f32, -0.5'f32, 0.5'f32, uv.u0, uv.v0)
    tessellator.vertexUV(0.5'f32, -0.5'f32, 0.5'f32, uv.u1, uv.v0)
    tessellator.vertexUV(0.5'f32, -0.5'f32, -0.5'f32, uv.u1, uv.v1)
    tessellator.vertexUV(-0.5'f32, -0.5'f32, -0.5'f32, uv.u0, uv.v1)
    tessellator.resetTilt()
  else:
    tessellator.vertexUV(-0.5'f32, -0.5'f32, 0.5'f32, uv.u0, uv.v0)
    tessellator.vertexUV(0.5'f32, -0.5'f32, 0.5'f32, uv.u1, uv.v0)
    tessellator.vertexUV(0.5'f32, -0.5'f32, -0.5'f32, uv.u1, uv.v1)
    tessellator.vertexUV(-0.5'f32, -0.5'f32, -0.5'f32, uv.u0, uv.v1)
    tessellator.vertexUV(-0.5'f32, 0.5'f32, -0.5'f32, uv.u0, uv.v1)
    tessellator.vertexUV(0.5'f32, 0.5'f32, -0.5'f32, uv.u1, uv.v1)
    tessellator.vertexUV(0.5'f32, 0.5'f32, 0.5'f32, uv.u1, uv.v0)
    tessellator.vertexUV(-0.5'f32, 0.5'f32, 0.5'f32, uv.u0, uv.v0)
  tessellator.`end`(nil, false)

proc onLowMemory(self: FullScreenEffectRenderer) {.impl: "fullscreeneffectrenderer_onLowMemory".} =
  AppPlatformListener(self).onAppSuspended()

proc onAppSuspended(self: FullScreenEffectRenderer) {.impl: "fullscreeneffectrenderer_onAppSuspended".} =
  self.clearCubes()
  self.faceMesh.reset()

proc destruct(self: FullScreenEffectRenderer) {.impl: "fullscreeneffectrenderer_destruct".} =
  destruct(self.materials[1])
  destruct(self.materials[0])
  destruct(self.textures[1])
  destruct(self.textures[0])
  destruct(self.faceMesh)
  self.clearCubes()
  AppPlatformListener_destruct(self)
