import api

proc construct(self: ServerSkinInfoData) {.impl: "serverskininfodata_construct".} =
  construct(SkinInfoData(self))

proc updateSkin(self: ServerSkinInfoData, skinId: string, data: seq[uint8]) {.impl: "serverskininfodata_updateSkin".} =
  var copy = data
  let flag = skinId != "Standard_Steve" and skinId != "Standard_Alex" and skinId != "Standard_Custom" and
    skinId != "Standard_CustomSlim"
  discard self.validateAndResizeSkinData(copy, flag)
  SkinInfoData_updateSkin(self, skinId, copy)
  if copy.len == 0x4000:
    self.data = copy

proc getData(self: ServerSkinInfoData): ptr uint8 {.impl: "serverskininfodata_getData".} =
  if self.data.len == 0x4000:
    return addr self.data[0]
  nil

proc getDataLength(self: ServerSkinInfoData): int32 {.impl: "serverskininfodata_getDataLength".} =
  int32(self.data.len)

proc hasValidTexture(self: ServerSkinInfoData): bool {.impl: "serverskininfodata_hasValidTexture".} =
  self.data.len == 0x2000 or self.data.len == 0x4000

proc destruct(self: ServerSkinInfoData) {.impl: "serverskininfodata_destruct".} =
  SkinInfoData_destruct(self)
