import api

proc skinPixels*(textures: MceTextureGroup, skin: Skin): seq[uint8] {.raises: [].} =
  let pair = textures.getTexturePair(skin.getSkinLocation())
  if pair == nil:
    return
  # uploading a packed texture releases its decoded pixels
  var image = pair.textureData.getImage(0)
  if image == nil or image[].isEmpty():
    if not ImageUtils.uncompress(pair.textureData, false):
      return
    image = pair.textureData.getImage(0)
  if image != nil:
    result = image[].getStorageDEPRECATED()
