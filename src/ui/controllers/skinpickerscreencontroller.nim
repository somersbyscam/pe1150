import api
import ui/components/controlhelpers
import ui/controllers/containerevents

proc isValidSkinInfo(info: SkinLookupInfo): bool =
  info.packType != -1 and info.packId.len != 0 and info.skinIndex != -1

proc sameSkinInfo(a, b: SkinLookupInfo): bool =
  a.packType == b.packType and a.packId == b.packId and a.skinIndex == b.skinIndex

proc toLookup(info: MinecraftScreenModelSkinInfo): SkinLookupInfo {.raises: [].} =
  SkinLookupInfo(packType: info.packType, packId: info.name, skinIndex: info.skinIndex)

proc gridState(self: SkinPickerScreenController, index: int32): ptr SkinPickerScreenControllerSkinGridState {.raises: [].} =
  addr self.gridStates.mgetOrPut(index, SkinPickerScreenControllerSkinGridState())

proc setSkinBag(bag: UIPropertyBag, info: SkinLookupInfo) {.raises: [].} =
  setBagInt(bag, "#pack_type", info.packType)
  setBagString(bag, "#pack_name", info.packId)
  setBagInt(bag, "#skin_idx", info.skinIndex)

proc defaultSkinIndex(self: SkinPickerScreenController, index: int32, other: int32): int32 {.raises: [].} =
  if index == 2: self.model.getCustomSkinIndex()
  elif index == 1: self.model.getDefaultSkinIndexByType(SkinRepositoryDefaultSkin(3))
  elif index == 0: self.model.getDefaultSkinIndexByType(SkinRepositoryDefaultSkin(2))
  else: other

proc construct(self: SkinPickerScreenController, model: MinecraftScreenModel) {.impl: "skinpickerscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.unk1a5 = false
  self.unk1a8 = -1
  self.unk1ac = -1
  self.selectedSkin = SkinLookupInfo(packType: -1, skinIndex: -1)
  self.unk1bc = SkinLookupInfo(packType: -1, skinIndex: -1)
  self.unk1c8 = SkinLookupInfo(packType: -1, skinIndex: -1)
  self.unk1d4 = SkinLookupInfo(packType: -1, skinIndex: -1)
  self.gridStates = initHashMap[int32, SkinPickerScreenControllerSkinGridState](10)
  self.unk1fc = @[]
  self.previewSkins = @[]
  self.selectedSkin = toLookup(self.model.getSelectedSkinInfo())
  self.model.getSkinModel(self.selectedSkin)[].addRecent()
  for i in 0'i32 ..< 3'i32:
    self.unk1fc.add toLookup(self.model.getRecentSkinInfoByIndex(i))
  let packs = self.model.getNumSkinPacks(SkinPackSkinPackType(1))
  self.gridStates.rehash(int(packs))
  for i in 0'i32 ..< packs:
    self.gridState(i).offset = 0
    self.gridState(i).count = self.model.getSkinPackModel(SkinPackSkinPackType(1), i)[].getNumSkins()
    self.gridState(i).packId = self.model.getSkinPackModel(SkinPackSkinPackType(1), i)[].getName()
  self.unk1bc = toLookup(self.model.getCustomSkinInfo(SkinRepositoryDefaultSkin(1)))
  self.unk1c8 = toLookup(self.model.getCustomSkinInfo(SkinRepositoryDefaultSkin(0)))
  self.unk1d4 = toLookup(self.model.getCustomSkinInfo(SkinRepositoryDefaultSkin(4)))
  self.registerEventHandlers()
  self.registerBindings()

proc registerEventHandlers(self: SkinPickerScreenController) {.impl: "skinpickerscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonClickHandler(int16(self.getNameId("button.close_dialog")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.closeModalDialog()
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.choose_skinny")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.setPreviewSkin(self.unk1bc)
    self.model.getSkinModel(self.unk1bc)[].setLastCustom()
    self.closeModalDialog()
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.choose_fat")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.setPreviewSkin(self.unk1c8)
    self.model.getSkinModel(self.unk1c8)[].setLastCustom()
    self.closeModalDialog()
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.accept_skin")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if not self.model.getSkinModel(self.selectedSkin)[].isLocked():
      self.unk1a5 = true
      return UiViewRequest(int32(self.tryExit()))
    if not self.model.getSkinPackModelByName(self.selectedSkin.packId)[].isAvailableForPurchase():
      self.openModalDialog("upsell_without_store")
    else:
      discard
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.undo_skin")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.previewSkins.len == 0:
      return UiViewRequest(0)
    self.selectedSkin = self.previewSkins[0]
    self.previewSkins.delete(0)
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.choose_custom_skin")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.pickCustomSkin()
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.view_premium_skin")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let packIndex = bagInt(bag, "#packs_collection_index", -1)
    let skinIndex = bagInt(bag, "#skins_collection_index", -1)
    let state = self.gridState(packIndex)
    if skinIndex < state.count:
      self.setPreviewSkin(SkinLookupInfo(packType: 1, packId: state.packId, skinIndex: skinIndex +% state.offset))
      return UiViewRequest(1)
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.view_default_skin")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let index = bagInt(bag, "#collection_index", -1)
    self.setPreviewSkin(SkinLookupInfo(packType: 0, packId: SkinPickerScreenController.standardPackName, skinIndex: self.defaultSkinIndex(index, -1)))
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.view_recent_skin")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let index = bagInt(bag, "#collection_index", -1)
    if index >= 0:
      self.setPreviewSkin(self.unk1fc[index])
    UiViewRequest(int32(index >= 0)))
  self.registerButtonClickHandler(int16(self.getNameId("button.cycle_pack_left")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let state = self.gridState(bagInt(bag, "#collection_index", -1))
    state.offset = if state.offset < 5: 0'i32 else: state.offset - 5
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.cycle_pack_right")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    let state = self.gridState(bagInt(bag, "#collection_index", -1))
    if state.count > 5:
      let next = state.offset + 5
      let last = state.count - 5
      state.offset = if next <= last: next else: last
    UiViewRequest(1))
  self.registerButtonEventHandler(int16(self.getNameId("button.premium_skin_hovered")), ButtonState(1), ScreenControllerPreviousButtonStateRequirement(0), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.unk1a8 = bagInt(bag, "#packs_collection_index", -1)
    self.unk1ac = bagInt(bag, "#skins_collection_index", -1)
    UiViewRequest(1))
  self.registerButtonEventHandler(int16(self.getNameId("button.premium_skin_unhovered")), ButtonState(0), ScreenControllerPreviousButtonStateRequirement(2), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.unk1a8 == bagInt(bag, "#packs_collection_index", -1) and self.unk1ac == bagInt(bag, "#skins_collection_index", -1):
      self.unk1a8 = -1
      self.unk1ac = -1
    UiViewRequest(1))
  self.registerButtonEventHandler(int16(self.getNameId("button.recent_skin_hovered")), ButtonState(1), ScreenControllerPreviousButtonStateRequirement(0), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.unk1ac = bagInt(bag, "#collection_index", -1)
    self.unk1a8 = -2
    UiViewRequest(1))
  self.registerButtonEventHandler(int16(self.getNameId("button.default_skin_hovered")), ButtonState(1), ScreenControllerPreviousButtonStateRequirement(0), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.unk1ac = bagInt(bag, "#collection_index", -1)
    self.unk1a8 = -1
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("modal.escape")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.closeModalDialog()
    UiViewRequest(1))
  self.registerButtonEventHandler(int16(self.getNameId("button.skin_unhovered")), ButtonState(0), ScreenControllerPreviousButtonStateRequirement(2), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.unk1ac == bagInt(bag, "#collection_index", -1):
      self.unk1a8 = -1
      self.unk1ac = -1
    UiViewRequest(1))

proc registerBindings(self: SkinPickerScreenController) {.impl: "skinpickerscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  self.bindString(initStringHash("#pack_name"), proc (): string {.closure, raises: [].} = self.selectedSkin.packId, always)
  self.bindString(initStringHash("#pack_price"), proc (): string {.closure, raises: [].} =
    "", always)
  self.bindForGlobal(initStringHash("#skinny_skin_index"), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    setSkinBag(bag, self.unk1bc))
  self.bindForGlobal(initStringHash("#fat_skin_index"), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    setBagInt(bag, "#pack_type", self.unk1bc.packType)
    setBagString(bag, "#pack_name", self.unk1c8.packId)
    setBagInt(bag, "#skin_idx", self.unk1c8.skinIndex))
  self.bindGridSize(initStringHash("#premium_packs_grid_dimensions"), proc (): (int32, int32) {.closure, raises: [].} =
    (1'i32, self.model.getNumSkinPacks(SkinPackSkinPackType(1))), always)
  self.bindGridSize(initStringHash("#premium_skins_grid_dimensions"), proc (): (int32, int32) {.closure, raises: [].} = (5'i32, 1'i32), always)
  self.bindGridSize(initStringHash("#default_skins_grid_dimensions"), proc (): (int32, int32) {.closure, raises: [].} =
    (int32(self.model.shouldAllowCustomSkins()) or 2'i32, 1'i32), always)
  self.bindGridSize(initStringHash("#recent_skins_grid_dimensions"), proc (): (int32, int32) {.closure, raises: [].} =
    (self.model.getNumRecentSkins(), 1'i32), always)
  self.bindString(initStringHash("#skin_name"), proc (): string {.closure, raises: [].} =
    self.model.getSkinModel(self.selectedSkin)[].getName(), always)
  self.bindBool(initStringHash("#show_reload_custom_skin_button"), proc (): bool {.closure, raises: [].} = self.isCustomSkin(self.selectedSkin), always)
  self.bindBool(initStringHash("#show_preview_skin_lock"), proc (): bool {.closure, raises: [].} =
    self.model.getSkinModel(self.selectedSkin)[].isLocked(), always)
  self.bindString(initStringHash("#accept_skin_button_text"), proc (): string {.closure, raises: [].} =
    if self.model.getSkinModel(self.selectedSkin)[].isLocked(): "skins.picker.unlock.button" else: "skins.picker.accept.button", always)
  self.bindStringForCollection(initStringHash("premium_packs_collection"), initStringHash("#pack_name"), proc (index: int32): string {.closure, raises: [].} =
    self.model.getSkinPackModel(SkinPackSkinPackType(1), index)[].getName(), alwaysAt)
  self.bindBoolForCollection(initStringHash("premium_packs_collection"), initStringHash("#show_pack_locked"), proc (index: int32): bool {.closure, raises: [].} =
    not self.model.getSkinPackModel(SkinPackSkinPackType(1), index)[].isUnlocked(), alwaysAt)
  self.bindBoolForCollection(initStringHash("premium_packs_collection"), initStringHash("#show_pack_unlocked"), proc (index: int32): bool {.closure, raises: [].} =
    self.model.getSkinPackModel(SkinPackSkinPackType(1), index)[].isUnlocked(), alwaysAt)
  self.bindBoolForCollection(initStringHash("premium_packs_collection"), initStringHash("#show_new_pack_icon"), proc (index: int32): bool {.closure, raises: [].} =
    self.model.isSkinPackNew(self.model.getSkinPackModel(SkinPackSkinPackType(1), index)[]), alwaysAt)
  self.bindForGlobal(initStringHash("#preview_skin"), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    setSkinBag(bag, self.selectedSkin))
  self.bindForGlobal(initStringHash("#cycle_pack_left_button_visible"), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let index = bagInt(bag, "#collection_index", -1)
    if index >= 0:
      setBagBool(bag, "#visible", self.gridState(index).count > 5))
  self.bindForGlobal(initStringHash("#cycle_pack_right_button_visible"), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let index = bagInt(bag, "#collection_index", -1)
    if index >= 0:
      setBagBool(bag, "#visible", self.gridState(index).count > 5))
  self.bindForCollection(initStringHash("premium_skins_collection"), initStringHash("#skin_index"), proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let packIndex = bagInt(bag, "#packs_collection_index", -1)
    if packIndex >= 0:
      let state = self.gridState(packIndex)
      setBagInt(bag, "#pack_type", 1)
      setBagString(bag, "#pack_name", state.packId)
      setBagInt(bag, "#skin_idx", state.offset +% index)
      setBagBool(bag, "#skin_rotation", if self.unk1a8 == packIndex: self.unk1ac == index else: false))
  self.bindForCollection(initStringHash("premium_skins_collection"), initStringHash("#skin_lock_visible"), proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let packIndex = bagInt(bag, "#packs_collection_index", -1)
    if packIndex >= 0:
      let state = self.gridState(packIndex)
      let locked = self.model.getSkinModel(SkinLookupInfo(packType: 1, packId: state.packId, skinIndex: index +% state.offset))[].isLocked()
      setBagBool(bag, "#visible", locked))
  self.bindForCollection(initStringHash("default_skins_collection"), initStringHash("#skin_index"), proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let skinIndex = self.defaultSkinIndex(index, 0)
    setBagInt(bag, "#pack_type", 0)
    setBagString(bag, "#pack_name", SkinPickerScreenController.standardPackName)
    setBagInt(bag, "#skin_idx", skinIndex)
    setBagBool(bag, "#skin_rotation", if self.unk1a8 == -1: self.unk1ac == index else: false))
  self.bindForCollection(initStringHash("recent_skins_collection"), initStringHash("#skin_index"), proc (index: int32, name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let recent = self.unk1fc[index]
    setBagInt(bag, "#pack_type", recent.packType)
    setBagString(bag, "#pack_name", recent.packId)
    setBagInt(bag, "#skin_idx", recent.skinIndex)
    setBagBool(bag, "#skin_rotation", if self.unk1a8 == -2: self.unk1ac == index else: false))

proc destruct(self: SkinPickerScreenController) {.impl: "skinpickerscreencontroller_destruct".} =
  discard

proc canExit(self: SkinPickerScreenController): bool {.impl: "skinpickerscreencontroller_canExit".} =
  true

proc onTerminate(self: SkinPickerScreenController) {.impl: "skinpickerscreencontroller_onTerminate".} =
  if not self.unk1a5 or not isValidSkinInfo(self.selectedSkin):
    return
  if sameSkinInfo(self.selectedSkin, self.unk1d4):
    return
  if self.model.getSkinModel(self.selectedSkin)[].isLocked():
    return
  self.model.getSkinModel(self.selectedSkin)[].setSelected()

proc pickCustomSkin(self: SkinPickerScreenController) {.impl: "skinpickerscreencontroller_pickCustomSkin".} =
  let w = weak(self)
  self.showPickCustomSkinDialog(proc (pickResult: SkinRepositoryPickCustomSkinResult) {.closure, raises: [].} =
    let controller = w.lock()
    if controller != nil:
      if int32(pickResult) == 0:
        controller.openModalDialog("choose_skin_type")
      elif int32(pickResult) == 1:
        controller.openModalDialog("invalid_custom_skin")
      else:
        controller.closeModalDialog())

proc openModalDialog(self: SkinPickerScreenController, message: string) {.impl: "skinpickerscreencontroller_openModalDialog".} =
  let bag = newUIPropertyBag()
  setBagString(bag, "name", "popup_dialog")
  setBagBool(bag, "exclusive", true)
  setBagString(bag, "control_id", message)
  self.controlFactoryCreateCallback("popup_dialog_factory", bag)

proc closeModalDialog(self: SkinPickerScreenController) {.impl: "skinpickerscreencontroller_closeModalDialog".} =
  self.controlFactoryDestroyCallback("popup_dialog_factory", "popup_dialog")

proc clearSelectionAndTryExit(self: SkinPickerScreenController) {.impl: "skinpickerscreencontroller_clearSelectionAndTryExit".} =
  self.selectedSkin.packType = -1
  self.selectedSkin.packId = ""
  self.selectedSkin.skinIndex = -1
  discard self.tryExit()

proc isCustomSkin(self: SkinPickerScreenController, info: SkinLookupInfo): bool {.impl: "skinpickerscreencontroller_isCustomSkin".} =
  if not isValidSkinInfo(info):
    return false
  for known in [self.unk1d4, self.unk1c8, self.unk1bc]:
    if isValidSkinInfo(known) and sameSkinInfo(info, known):
      return true
  false

proc setPreviewSkin(self: SkinPickerScreenController, info: SkinLookupInfo) {.impl: "skinpickerscreencontroller_setPreviewSkin".} =
  if not (self.previewSkins.len != 0 and sameSkinInfo(self.previewSkins[0], self.selectedSkin)):
    self.previewSkins.insert(self.selectedSkin, 0)
    if self.previewSkins.len > int(SkinPickerScreenController.SKINS_UNDO_SIZE):
      self.previewSkins.setLen(self.previewSkins.len - 1)
  self.selectedSkin = info
  var i = 0
  while i < self.previewSkins.len:
    if sameSkinInfo(self.previewSkins[i], info) or (self.isCustomSkin(info) and self.isCustomSkin(self.previewSkins[i])):
      self.previewSkins.delete(i)
    else:
      inc i
