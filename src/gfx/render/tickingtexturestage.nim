import api

proc construct(self: TickingTextureStage, client: ClientInstance) {.impl: "tickingtexturestage_construct".} =
  construct(MceRenderStage(self))
  construct(self.frameBuffer)
  self.unk68.reset()
  self.created = false
  self.client = client
  self.texture = newMceTexturePtr()

proc destruct(self: TickingTextureStage) {.impl: "tickingtexturestage_destruct".} =
  destruct(self.texture)
  MceRenderStageWithFrameBufferObject_destruct(self)

proc preRender(self: TickingTextureStage, a0: var RenderGraphContext) {.impl: "tickingtexturestage_preRender".} =
  MceRenderStage.preRender(self, a0)

proc postRender(self: TickingTextureStage, a0: var RenderGraphContext) {.impl: "tickingtexturestage_postRender".} = discard

proc render(self: TickingTextureStage, context: var RenderGraphContext) {.impl: "tickingtexturestage_render".} =
  self.wasUsed = false
  let textures = self.client.getTextures()
  if self.client.getLevel() == nil:
    return
  if not self.texture.toBool():
    if not textures.isLoaded(ResourceLocation(path: "atlas.terrain")):
      return
    var atlas = textures.getTexture(ResourceLocation(path: "atlas.terrain"), false)
    self.texture.assign(atlas)
    destruct(atlas)
  if not self.created:
    self.createRenderTarget(self.texture, context.renderContext[])
  if textures.getTickingTextureCount() > 0:
    self.texture.deref2()[].unbindTexture(context.renderContext[], 2'u32)
    let description = self.frameBuffer.getFrameBufferDescription()
    self.frameBuffer.bindFrameBuffer()
    context.renderContext[].setViewport(description.width, description.height, 0'f32, 1'f32)
    if textures.getTickingTextureCount() > 0:
      var index = 0'i32
      while true:
        textures.getTickingTexture(index).render(context)
        inc index
        if not (index < textures.getTickingTextureCount()):
          break
    self.wasUsed = true

proc needsToCreateRenderTarget(self: TickingTextureStage): bool {.impl: "tickingtexturestage_needsToCreateRenderTarget".} =
  not self.created

proc createRenderTarget(self: TickingTextureStage, texturePtr: var MceTexturePtr, context: var MceRenderContext) {.impl: "tickingtexturestage_createRenderTarget".} =
  let texture = texturePtr.deref2()
  let description = texture[].getDescription()
  var frameBufferDescription = initMceFrameBufferDescription()
  frameBufferDescription.width = description.width
  frameBufferDescription.height = description.height
  createFrameBuffer(self.frameBuffer, context, frameBufferDescription)
  var attachment = initMceFrameBufferAttachmentDescription()
  attachment.width = description.width
  attachment.height = description.height
  attachment.mipCount = 1
  attachment.bindFlags = MceBindFlagsBit(0x28)
  attachment.setTextureFormatAndAttachmentType(MceTextureFormat(0x1c))
  var wrapped: MceTexture
  construct(wrapped, texture[].getInternalTexture(), description)
  discard createFrameBufferAttachment(self.frameBuffer, context, attachment, wrapped, 0)
  finalizeFrameBuffer(self.frameBuffer)
  self.created = true
  destruct(wrapped)

proc createRenderTarget(self: TickingTextureStage, context: var MceRenderContext) {.impl: "tickingtexturestage_createRenderTargetV2".} =
  if self.created:
    return
  let textures = self.client.getTextures()
  if textures.isLoaded(ResourceLocation(path: "atlas.terrain")):
    var atlas = textures.getTexture(ResourceLocation(path: "atlas.terrain"), false)
    if not self.created:
      self.createRenderTarget(atlas, context)
    destruct(atlas)

proc resetStage(self: TickingTextureStage) {.impl: "tickingtexturestage_resetStage".} =
  self.created = false
  var empty = newMceTexturePtr()
  assign(self.texture, empty)
  destruct(empty)
  destroyFrameBuffer(self.frameBuffer)
