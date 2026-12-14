import api
import core/resource/coreresourceutil

proc construct(self: var JpegCommentWriter, game: MinecraftGame) {.impl: "jpegcommentwriter_construct".} =
  self.game = game
  self.font = game.getFont()
  construct(MceTexture(self.texture))
  self.texture.textureData = emptyTextureContainer()
  self.texture.unk78 = true
  construct(MceTexture(self.overlay))
  self.overlay.textureData = emptyTextureContainer()
  self.overlay.unk78 = true
  self.material = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_texture_and_color")
  var location: ResourceLocation
  location.path = "textures/gui/newgui/portfolio/screenshot_frame"
  location.fileSystem = ResourceFileSystem(0)
  location.unk8 = ""
  self.texture.textureData = Resource.loadTexture(location)
  let width = ftoi(float32(game.getScreenWidth()) * cast[float32](0x3e888889'u32))
  let height = ftoi(float32(game.getScreenHeight()) * cast[float32](0x3eda740e'u32))
  discard ImageUtils.scaleImage(self.texture.textureData, uint32(width), uint32(height))

proc destruct(self: var JpegCommentWriter) {.impl: "jpegcommentwriter_destruct".} =
  destruct(MceTexture(self.overlay))
  destruct(MceTexture(self.texture))

proc drawImage(self: var JpegCommentWriter, texture: var TexturePair) {.impl: "jpegcommentwriter_drawImage".} =
  let gui = self.game.getGuiData()
  let guiWidth = gui.getScreenWidth()
  let guiHeight = gui.getScreenHeight()
  let description = texture.textureData.getTextureDescription()
  let width = (float32(description.width) / float32(self.game.getScreenWidth())) * float32(guiWidth)
  let height = (float32(description.height) / float32(self.game.getScreenHeight())) * float32(guiHeight)
  if not MceTexture(texture).isCreated():
    texture.load()
  let tessellator = Tessellator.instance
  tessellator.begin(4)
  tessellator.color(Color.WHITE)
  tessellator.vertexUV(0, height, 0, 0, 1)
  tessellator.vertexUV(width, height, 0, 1, 1)
  tessellator.vertexUV(width, 0, 0, 1, 0)
  tessellator.vertexUV(0, 0, 0, 0, 0)
  tessellator.draw(self.material, MceTexturePtr.makeTemporaryWrapper(texture))

proc drawPolaroidText(self: var JpegCommentWriter, x: int32, y: int32, text: string, color: Color) {.impl: "jpegcommentwriter_drawPolaroidText".} =
  let gui = self.game.getGuiData()
  let guiWidth = gui.getScreenWidth()
  let guiHeight = gui.getScreenHeight()
  let screenWidth = self.game.getScreenWidth()
  let screenHeight = self.game.getScreenHeight()
  let scaledX = (float32(x) / float32(screenWidth)) * float32(guiWidth)
  let scaledY = (float32(y) / float32(screenHeight)) * float32(guiHeight)
  let width = cast[float32](0x3f7851ec'u32) * scaledX
  let top = scaledY * cast[float32](0x3f5c28f6'u32) + cast[float32](0xc0800000'u32)
  let left = GuiData.floorAlignToScreenPixel(scaledX * cast[float32](0x3f000000'u32))
  let aligned = GuiData.floorAlignToScreenPixel(top)
  self.font.drawWordWrapMaxLine(text, left, aligned, width, color, 2, 1.0'f32, false, true, false, nil)

proc execute(self: var JpegCommentWriter, path: string, text: string, color: Color): bool {.impl: "jpegcommentwriter_execute".} =
  var picture: TexturePair
  construct(MceTexture(picture))
  picture.textureData = emptyTextureContainer()
  picture.unk78 = true
  var captured = MceImageBuffer(description: MceImageDescription(arraySize: 1))
  block work:
    picture.textureData.allocateStorage(self.texture.textureData.getTextureDescription())
    if not ImageUtils.loadImageFromFile(picture.textureData.getImage(0)[], path):
      break work
    picture.textureData.updateDescriptionFromImage()
    let context = MceRenderContextImmediate.get()
    context[].setViewport(uint32(self.game.getScreenWidth()), uint32(self.game.getScreenHeight()), 0.0'f32, 1.0'f32)
    context[].setRenderTarget()
    context[].clearDepthStencilBuffer()
    let inFrame = context[].isWithinFrame()
    if not inFrame:
      context[].beginFrame()
    self.drawImage(self.texture)
    let frame = self.texture.textureData.getTextureDescription()
    self.drawPolaroidText(int32(frame.width), int32(frame.height), text, color)
    if not inFrame:
      context[].endFrame()
    if not self.game.captureScreenAsImage(captured):
      break work
    let frameSize = self.texture.textureData.getTextureDescription()
    if not ImageUtils.cropImage(captured, frameSize.width, frameSize.height, false):
      break work
    let pictureSize = picture.textureData.getTextureDescription()
    if not ImageUtils.scaleImage(captured, pictureSize.width, pictureSize.height):
      break work
    let overlaySize = self.overlay.textureData.getTextureDescription()
    if overlaySize.width != pictureSize.width or overlaySize.height != pictureSize.height:
      self.overlay.textureData.allocateStorage(self.texture.textureData.getTextureDescription())
      self.overlay.textureData = self.texture.textureData
      if not ImageUtils.scaleImage(self.overlay.textureData, pictureSize.width, pictureSize.height):
        break work
    if not ImageUtils.overlayImage(picture.textureData.getImage(0)[], captured, self.overlay.textureData.getImage(0)):
      break work
    if not ImageUtils.saveJPEG(picture.textureData.getImage(0)[], path, 0x5a):
      break work
    result = ImageUtils.saveMetadataJPEG(text, path)
  destruct(MceTexture(picture))
