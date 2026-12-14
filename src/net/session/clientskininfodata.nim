import api
import core/resource/skinpixels

proc disposeSkin(owner: pointer) {.nimcall, raises: [], gcsafe.} =
  {.cast(gcsafe).}:
    ClientSkinInfoData_destruct(cast[ClientSkinInfoData](owner))

proc construct(self: ClientSkinInfoData) {.impl: "clientskininfodata_construct".} =
  construct(SkinInfoData(self))
  self.texture = nil
  self.unk1c = nil
  self.validTexture = false
  var pair = new TexturePair
  construct(pair[], 0x40'i32, 0x40'i32)
  self.texture = pair
  ClientSkinInfoData.mTextures.addManualTexture(self.texture[])
  self.releaseLink = ReleaseLink(owner: cast[pointer](self), release: disposeSkin)

proc destruct(self: ClientSkinInfoData) {.impl: "clientskininfodata_destruct".} =
  self.releaseLink.owner = nil
  if self.texture == nil:
    return
  ClientSkinInfoData.mTextures.removeManualTextureData(self.texture[])
  self.unk1c = nil
  self.texture = nil

proc updateSkin(self: ClientSkinInfoData, skinId: string, data: seq[uint8]) {.impl: "clientskininfodata_updateSkin".} =
  self.unk1c = nil
  var copy = data
  let skin = ClientSkinInfoData.mSkinRepository.getSkin(skinId)
  let premium = skin[].isPremium()
  let valid = self.validateAndResizeSkinData(copy, premium)
  if copy.len != 0x4000:
    return
  self.texture[].textureData.setImageData(addr copy[0], 0, 0)
  if skin[].getSerializable() != skinId:
    let storage = ClientSkinInfoData.mTextures.skinPixels(skin[])
    if storage.len == 0x2000 or storage.len == 0x4000:
      let child = newClientSkinInfoData()
      child.updateSkin(skin[].getSerializable(), storage)
      if child.validTexture:
        self.unk1c = child
  self.validTexture = true
  self.unk4 = premium or valid
  self.geometryName = skin[].getGeometryName()
  self.capeName = skin[].getCapeName()
  SkinInfoData_updateSkin(SkinInfoData(self), skinId, copy)

proc getData(self: ClientSkinInfoData): ptr uint8 {.impl: "clientskininfodata_getData".} =
  self.texture[].textureData.getImageData(0, 0)

proc getDataLength(self: ClientSkinInfoData): int32 {.impl: "clientskininfodata_getDataLength".} =
  cast[int32](self.texture[].textureData.getImage(0)[].description.getStorageSize())

proc getTexturePair(self: ClientSkinInfoData): ptr TexturePair {.impl: "clientskininfodata_getTexturePair".} =
  if self.unk1c == nil:
    if not self.texture[].isCreated():
      self.texture[].load()
    return addr self.texture[]
  self.unk1c.getTexturePair()

proc hasValidTexture(self: ClientSkinInfoData): bool {.impl: "clientskininfodata_hasValidTexture".} =
  self.validTexture
