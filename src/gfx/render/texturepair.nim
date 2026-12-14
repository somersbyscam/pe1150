import api

proc construct(self: var TexturePair, width: int32, height: int32) {.impl: "texturepair_construct".} =
  construct(MceTexture(self))
  self.textureData = MceTextureContainer(description: MceTextureDescription(arraySize: 1, mipCount: 1, sampleDescription: MceSampleDescription(count: 1), bindFlags: MceBindFlagsBit(8)))
  self.unk78 = true
  let image = initMceImageDescription(uint32(width), uint32(height), MceTextureFormat(0x1c), 1, false)
  allocateStorage(self.textureData, initMceTextureDescription(image, MceBindFlagsBit(8)))

proc construct(self: var TexturePair, description: MceTextureDescription) {.impl: "texturepair_constructV2".} =
  construct(MceTexture(self))
  self.textureData = MceTextureContainer(description: MceTextureDescription(arraySize: 1, mipCount: 1, sampleDescription: MceSampleDescription(count: 1), bindFlags: MceBindFlagsBit(8)))
  self.unk78 = true
  allocateStorage(self.textureData, description)

proc construct(self: var TexturePair, other: var TexturePair) {.impl: "texturepair_constructV3".} =
  construct(MceTexture(self))
  self.unk78 = true
  self.textureData.images = other.textureData.images
  self.textureData.rawImage = other.textureData.rawImage
  self.textureData.description = other.textureData.description
  assign(MceTexture(self), MceTexture(other))

proc construct(self: var TexturePair, textureData: MceTextureContainer) {.impl: "texturepair_constructV4".} =
  construct(MceTexture(self))
  self.unk78 = true
  self.textureData.images = textureData.images
  self.textureData.rawImage = textureData.rawImage
  self.textureData.description = textureData.description

proc construct2(self: var TexturePair, textureData: var MceTextureContainer) {.impl: "texturepair_construct2".} =
  construct(MceTexture(self))
  self.unk78 = true
  self.textureData.images = textureData.images
  self.textureData.rawImage = textureData.rawImage
  self.textureData.description = textureData.description

proc loadTexData(self: var TexturePair) {.impl: "texturepair_loadTexData".} =
  if not self.unk78:
    return
  let context = MceRenderContextImmediate.get()
  var converted = MceTextureContainer(description: MceTextureDescription(arraySize: 1, mipCount: 1, sampleDescription: MceSampleDescription(count: 1), bindFlags: MceBindFlagsBit(8)))
  var source = self.textureData.getTextureDescription()
  if int32(source.format) == 0x74:
    source.format = MceTextureFormat(0x1c)
    converted.allocateStorage(source)
    var pixels = int32(source.width) *% int32(source.height)
    var read = self.textureData.getImageData(0'u32, 0'u32)
    var write = converted.getImageData(0'u32, 0'u32)
    while pixels != 0:
      let input = cast[ptr UncheckedArray[uint8]](read)
      let output = cast[ptr UncheckedArray[uint8]](write)
      output[0] = input[0]
      output[1] = input[1]
      output[2] = input[2]
      output[3] = 0xff'u8
      read = cast[ptr uint8](cast[uint](read) + 3)
      write = cast[ptr uint8](cast[uint](write) + 4)
      pixels = pixels -% 1
  let useConverted = converted.isValid()
  let active = if useConverted: converted else: self.textureData
  if active.isValid():
    let description = active.getTextureDescription()
    let current = MceTexture(self).getDescription()
    if current.width != description.width or current.height != description.height:
      deleteTexture(MceTexture(self))
    if not isCreated(MceTexture(self)):
      createTexture(MceTexture(self), context[], description)
    if description.mipCount != 0:
      var mip = 0'u32
      while true:
        var slice = 0'u32
        if description.getArraySize() != 0:
          while true:
            let data = active.getImageData(mip, slice)
            let width = description.getMipWidth(mip)
            let height = description.getMipHeight(mip)
            subBuffer(MceTexture(self), context[], data, 0'u32, 0'u32, width, height, mip, slice)
            inc slice
            if not (slice < description.getArraySize()):
              break
        inc mip
        if not (mip < description.mipCount):
          break
  if self.textureData.getRawImage().len != 0:
    self.textureData.clearImageBuffers()

proc load(self: var TexturePair) {.impl: "texturepair_load".} =
  self.loadTexData()

proc sync(self: var TexturePair) {.impl: "texturepair_sync".} =
  if isCreated(MceTexture(self)):
    self.loadTexData()

proc unload(self: var TexturePair) {.impl: "texturepair_unload".} =
  deleteTexture(MceTexture(self))

proc softUnload(self: var TexturePair) {.impl: "texturepair_softUnload".} =
  clear(self.textureData)

proc clear(self: var TexturePair) {.impl: "texturepair_clear".} =
  deleteTexture(MceTexture(self))
  clear(self.textureData)

proc setTextureData(self: var TexturePair, textureData: MceTextureContainer) {.impl: "texturepair_setTextureData".} =
  self.textureData.images = textureData.images
  self.textureData.rawImage = textureData.rawImage
  self.textureData.description = textureData.description
  if isCreated(MceTexture(self)):
    self.loadTexData()

proc setTextureData2(self: var TexturePair, textureData: var MceTextureContainer) {.impl: "texturepair_setTextureData2".} =
  self.textureData.images = textureData.images
  self.textureData.rawImage = textureData.rawImage
  self.textureData.description = textureData.description
  if isCreated(MceTexture(self)):
    self.loadTexData()
