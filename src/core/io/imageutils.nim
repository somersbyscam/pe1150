import gamemath
import api

proc loadImageFromFile(T: typedesc[ImageUtils], dest: var MceImageBuffer, path: string): bool {.impl: "imageutils_loadImageFromFile".} =
  var width = 0'i32
  var height = 0'i32
  var components = 0'i32
  let file = stdioFopen(path, "rb")
  if file == nil:
    return false
  let pixels = stbiLoadFromFile(file, width, height, components, 0)
  discard stdioFclose(file)
  if pixels == nil:
    return false

  let description = MceImageDescription(width: uint32(width), height: uint32(height), format: MceTextureFormat(if components != 3: 0x1c else: 0x74), arraySize: 1, isCubemap: false)
  dest.allocateStorage(description)
  copyMem(dest.get(0), pixels, int(width *% components *% height))
  imageFree(pixels)
  true

proc loadImageFromMemory(T: typedesc[ImageUtils], dest: var MceImageBuffer, data: ptr int8, size: int32): bool {.impl: "imageutils_loadImageFromMemory".} =
  var width = 0'i32
  var height = 0'i32
  var components = 0'i32
  let pixels = stbiLoadFromMemory(data, size, width, height, components, 0)
  if pixels == nil:
    return false
  let description = MceImageDescription(width: uint32(width), height: uint32(height), format: MceTextureFormat(if components != 3: 0x1c else: 0x74), arraySize: 1, isCubemap: false)
  dest.allocateStorage(description)
  copyMem(dest.get(0), pixels, int(height *% width *% components))
  imageFree(pixels)
  true

func bytesPerPixel(format: int32): int =
  case format
  of 0x1c, 0x57: 4
  of 0x74: 3
  else: 0

proc cropImage(T: typedesc[ImageUtils], image: var MceImageBuffer, width: uint32, height: uint32, center: bool): bool {.impl: "imageutils_cropImage".} =
  let desc = image.getImageDescription()
  if desc.width == width and desc.height == height:
    return true
  let bpp = bytesPerPixel(int32(desc.format))
  let newWidth = min(desc.width, width)
  let newHeight = min(desc.height, height)
  var newDesc = desc
  newDesc.width = newWidth
  newDesc.height = newHeight
  var cropped: MceImageBuffer
  cropped.construct(newDesc)
  var source = cast[int](image.get(0))
  var dest = cast[int](cropped.get(0))
  let sourceWidth = int32(desc.width)
  let sourceHeight = int32(desc.height)
  let xOffset = if center: (sourceWidth - int32(newWidth)) shr 1 else: 0'i32
  var top = 0'i32
  var diff = float32(sourceHeight - int32(newHeight))
  if center:
    diff = diff * 0.5'f32
    top = ftoi(ceil(diff))
  let bottom = ftoi(floor(diff))
  if top < sourceHeight - bottom:
    var rows = (sourceHeight - top) - bottom
    source += (int(xOffset) + int(top) * int(sourceWidth)) * bpp
    while rows != 0:
      copyMem(cast[pointer](dest), cast[pointer](source), int(newWidth) * bpp)
      dest += int(newWidth) * bpp
      source += int(sourceWidth) * bpp
      dec rows
  image = cropped
  true

template byteAt(address: int): uint8 =
  cast[ptr uint8](address)[]

proc blendPixel(pixel: int, source: int, alphaFrom: int) =
  let alpha = byteAt(alphaFrom + 3)
  if alpha < 0xfe'u8:
    let factor = float32(alpha) * cast[float32](0x3b808081'u32)
    for c in 0 ..< 3:
      let have = int32(byteAt(pixel + c))
      let want = int32(byteAt(source + c))
      byteAt(pixel + c) = cast[uint8](ftoi(float32(have) + float32(want - have) * factor) and 0xff'i32)
  else:
    for c in 0 ..< 3:
      byteAt(pixel + c) = byteAt(source + c)

proc overlayImage(T: typedesc[ImageUtils], dest: var MceImageBuffer, overlay: MceImageBuffer, mask: ptr MceImageBuffer): bool {.impl: "imageutils_overlayImage".} =
  let overlayStep = bytesPerPixel(int32(overlay.getImageDescription().format))
  let destDesc = dest.getImageDescription()
  let destStep = bytesPerPixel(int32(destDesc.format))
  var maskStep = 4
  if mask != nil:
    maskStep = if int32(mask[].getImageDescription().format) == 0x74: 3 else: 4
  let destBase = cast[int](dest.get(0))
  let overlayBase = cast[int](overlay.get(0))
  var maskBase = 0
  if mask != nil:
    maskBase = cast[int](mask[].get(0))
  let width = int(destDesc.width)
  let height = int(int32(destDesc.height))
  for row in 0 ..< height:
    var source = width * overlayStep * row + overlayBase
    var pixel = destBase + row * destStep * width
    var maskPixel = width * maskStep * row + maskBase
    for x in 0 ..< width:
      if maskBase == 0:
        blendPixel(pixel, source, source)
      else:
        blendPixel(pixel, source, maskPixel)
        maskPixel += maskStep
      source += overlayStep
      pixel += destStep
  true

proc scaleImage(T: typedesc[ImageUtils], image: var MceImageBuffer, width: uint32, height: uint32): bool {.impl: "imageutils_scaleImage".} =
  let source = image.getImageDescription()
  if source.width == width and source.height == height:
    return true
  let rgb = int32(source.format) == 0x74
  let channels = if rgb: 3'i32 else: 4'i32
  let alphaChannel = if rgb: -1'i32 else: 3'i32
  var target = source
  target.width = width
  target.height = height
  var scaled: MceImageBuffer
  scaled.construct(target)
  let input = image.get(0)
  let output = scaled.get(0)
  let one = cast[float32](0x3f800000'u32)
  if stbirResize(input, int32(source.width), int32(source.height), int32(source.width) *% channels, output, int32(width), int32(height), channels *% int32(width), 0, 0, one, one, channels, alphaChannel, 0, 0, 1, 1, 1, 1, 0) == 0:
    return false
  image = scaled
  true

proc scaleImage(T: typedesc[ImageUtils], container: var MceTextureContainer, width: uint32, height: uint32): bool {.impl: "imageutils_scaleImageV2".} =
  let image = container.getImage(0)
  if not ImageUtils.scaleImage(image[], width, height):
    return false
  container.updateDescriptionFromImage()
  true

proc uncompress(T: typedesc[ImageUtils], container: var MceTextureContainer, a1: bool): bool {.impl: "imageutils_uncompress".} =
  let raw = container.getRawImage()
  if raw.len == 0:
    return false
  var image = MceImageBuffer(description: MceImageDescription(arraySize: 1))
  AppPlatform.singleton().loadImageFromStream(image, raw)
  var texture: MceTextureDescription
  texture.construct(image.getImageDescription(), MceBindFlagsBit(8))
  container.allocateStorage(texture)
  container.setImage2(image, 0)
  if a1:
    var empty = ""
    container.setRawImage(empty)
  true

proc saveJPEG(T: typedesc[ImageUtils], image: MceImageBuffer, path: string, quality: int32): bool {.impl: "imageutils_saveJPEG".} =
  var cinfo: JpegCompress
  cinfo.err = jpegStdError()
  jpegCreateCompress(cinfo)
  let file = stdioFopen(path, "wb")
  if file == nil:
    return false
  jpegStdioDest(cinfo, file)
  cinfo.clientData = nil
  let description = image.getImageDescription()
  cinfo.imageWidth = description.width
  cinfo.imageHeight = description.height
  let format = int32(description.format)
  cinfo.inputComponents =
    if format == 0x1c or format == 0x57: 4
    elif format == 0x74: 3
    else: 0

  cinfo.inColorSpace = if format == 0x1c: 4 else: 2
  cinfo.unkD8 = 0
  jpegSetDefaults(cinfo)
  jpegSetQuality(cinfo, (if quality <= 100: max(quality, 0) else: 100), 1)
  jpegStartCompress(cinfo, 1)
  let stride = int(cinfo.inputComponents *% int32(cinfo.imageWidth))
  let base = cast[int](image.get(0))
  while cinfo.nextScanline < cinfo.imageHeight:
    discard jpegWriteScanlines(cinfo, cast[pointer](base + int(cinfo.nextScanline) * stride), 1)
  jpegFinishCompress(cinfo)
  discard stdioFclose(file)
  jpegDestroyCompress(cinfo)
  true

proc loadMetadataJPEG(T: typedesc[ImageUtils], dest: var string, path: string): bool {.impl: "imageutils_loadMetadataJPEG".} =
  JpegData.ReadJpgComments(cstring(path), dest)

proc saveMetadataJPEG(T: typedesc[ImageUtils], comment: string, path: string): bool {.impl: "imageutils_saveMetadataJPEG".} =
  JpegData.WriteJpgComments(cstring(path), comment)

proc savePNG(T: typedesc[ImageUtils], image: MceImageBuffer, stream: pointer): bool {.impl: "imageutils_savePNG".} =
  false

proc savePNG(T: typedesc[ImageUtils], image: MceImageBuffer, path: string): bool {.impl: "imageutils_savePNGV2".} =
  false
