import api
import gfxmodelstypes

proc construct(self: var SkinModel) {.impl: "skinmodel_construct".} =
  self.skin = nil
  self.repository = nil
  self.userManager = nil

proc setup(self: var SkinModel, skin: ptr Skin, repository: SkinRepository, userManager: pointer) {.impl: "skinmodel_setup".} =
  self.skin = skin
  self.repository = repository
  self.userManager = userManager

proc getName(self: SkinModel): string {.impl: "skinmodel_getName".} =
  if self.skin == nil: ""
  else: self.skin[].getName()

proc getSerializableName(self: SkinModel): string {.impl: "skinmodel_getSerializableName".} =
  if self.skin == nil: ""
  else: self.skin[].getSerializable()

proc isLocked(self: SkinModel): bool {.impl: "skinmodel_isLocked".} =
  if self.skin == nil: false
  else: self.skin[].premiumLocked()

proc addRecent(self: var SkinModel) {.impl: "skinmodel_addRecent".} =
  if self.skin != nil and self.repository != nil:
    if self.repository.addRecentSkin(self.skin):
      self.repository.saveRecentSkins()

proc setSelected(self: var SkinModel) {.impl: "skinmodel_setSelected".} =
  if self.skin != nil and self.repository != nil:
    self.repository.setSkin(self.skin, true)

proc setLastCustom(self: var SkinModel) {.impl: "skinmodel_setLastCustom".} =
  if self.skin != nil and self.repository != nil:
    self.repository.setLastCustomSkin(self.skin)
