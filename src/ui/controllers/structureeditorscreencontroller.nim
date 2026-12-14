import api
import game/components/componentstypes
import ui/components/controlhelpers
import ui/controllers/containerevents

proc construct(self: StructureEditorScreenController, model: MinecraftScreenModel, pos: BlockPos) {.impl: "structureeditorscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.blockPos = pos
  self.unk1b8 = false
  self.unk1b9 = false
  self.modeDropdownOpen = false
  self.rotationDropdownOpen = false
  self.mirrorDropdownOpen = false
  self.editing = false
  self.unk1ba = AppPlatform.singleton().supportsBeihai()
  self.unk1bc = 0
  self.unk1c0 = 0
  self.setExitBehavior(ScreenExitBehavior(0))
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    entity.resetTempData()
  self.registerEventHandlers()
  self.registerBindings()
  self.registerModeDropdown()
  self.registerRotationDropdown()
  self.registerMirrorDropdown()

proc getStructureBlockEntity(self: StructureEditorScreenController): StructureBlockEntity {.impl: "structureeditorscreencontroller_getStructureBlockEntity".} =
  StructureBlockEntity(self.model.getBlockEntity(self.blockPos, BlockEntityType(0x20)))

proc registerEventHandlers(self: StructureEditorScreenController) {.impl: "structureeditorscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#structure_name")), proc (data: var TextEditScreenEventData, index: int32): UiViewRequest {.closure, raises: [].} =
    if not data.finished:
      self.editing = true
    else:
      let entity = self.getStructureBlockEntity()
      if entity != nil:
        var name = self.getTextEditValue(data)
        entity.setStructureName(name)
      self.editing = false
    UiViewRequest(1))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#save_size_edit_box")), proc (data: var TextEditScreenEventData, index: int32): UiViewRequest {.closure, raises: [].} =
    if not data.finished:
      self.editing = true
    else:
      self.validateAndSetSize(self.getTextEditValueAsInt(data), index)
      self.editing = false
    UiViewRequest(1))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#save_offset_edit_box")), proc (data: var TextEditScreenEventData, index: int32): UiViewRequest {.closure, raises: [].} =
    if not data.finished:
      self.editing = true
    else:
      self.validateAndSetOffset(self.getTextEditValueAsInt(data), index)
      self.editing = false
    UiViewRequest(1))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#load_offset_edit_box")), proc (data: var TextEditScreenEventData, index: int32): UiViewRequest {.closure, raises: [].} =
    if not data.finished:
      self.editing = true
    else:
      self.validateAndSetOffset(self.getTextEditValueAsInt(data), index)
      self.editing = false
    UiViewRequest(1))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#export_size_edit_box")), proc (data: var TextEditScreenEventData, index: int32): UiViewRequest {.closure, raises: [].} =
    if not data.finished:
      self.editing = true
    else:
      self.validateAndSetSize(self.getTextEditValueAsInt(data), index)
      self.editing = false
    UiViewRequest(1))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#export_offset_edit_box")), proc (data: var TextEditScreenEventData, index: int32): UiViewRequest {.closure, raises: [].} =
    if not data.finished:
      self.editing = true
    else:
      self.validateAndSetOffset(self.getTextEditValueAsInt(data), index)
      self.editing = false
    UiViewRequest(1))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#structure_integrity")), proc (data: var TextEditScreenEventData, index: int32): UiViewRequest {.closure, raises: [].} =
    if not data.finished:
      self.editing = true
    else:
      self.validateAndSetIntegrity(self.getTextEditValueAsFloat(data))
      self.editing = false
    UiViewRequest(1))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#structure_seed")), proc (data: var TextEditScreenEventData, index: int32): UiViewRequest {.closure, raises: [].} =
    if not data.finished:
      self.editing = true
    else:
      self.validateAndSetSeed(self.getTextEditValueAsInt(data))
      self.editing = false
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.structure_reset")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.resetChanges()
    self.leaveScreen()
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.structure_detect")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.detectCorners()
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.structure_export")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.initiateExport()
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.structure_save")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.initiateSave()
    UiViewRequest(0))
  self.registerButtonClickHandler(int16(self.getNameId("button.structure_load")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.initiateLoad()
    UiViewRequest(0))
  self.registerToggleChangeEventHandler(int16(self.getNameId("#invisible_blocks_toggle")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity != nil:
      entity.setShowAir(data.state)
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId("#include_entities_toggle")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity != nil:
      entity.setIncludeEntities(data.state)
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId("#include_players_toggle")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity != nil:
      entity.setIncludePlayers(data.state)
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId("#remove_blocks_toggle")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity != nil:
      entity.setIgnoreBlocks(data.state)
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId("#show_bounding_box_toggle")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity != nil:
      entity.setShowBoundingBox(data.state)
    UiViewRequest(1))

proc registerBindings(self: StructureEditorScreenController) {.impl: "structureeditorscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  let notEditing = proc (): bool {.closure, raises: [].} = not self.editing
  let notEditingAt = proc (index: int32): bool {.closure, raises: [].} = not self.editing
  let yes = proc (): bool {.closure, raises: [].} = true
  self.bindBool(initStringHash("#save_mode_panel_visible"), proc (): bool {.closure, raises: [].} = int32(self.getStructureBlockMode()) == 1, always)
  self.bindBool(initStringHash("#load_mode_panel_visible"), proc (): bool {.closure, raises: [].} = int32(self.getStructureBlockMode()) == 2, always)
  self.bindBool(initStringHash("#corner_mode_panel_visible"), proc (): bool {.closure, raises: [].} = int32(self.getStructureBlockMode()) == 3, always)
  self.bindBool(initStringHash("#export_mode_panel_visible"), proc (): bool {.closure, raises: [].} = int32(self.getStructureBlockMode()) == 5, always)
  self.bindBool(initStringHash("#invisible_blocks_binding_name"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and entity.getShowAir(), always)
  self.bindBool(initStringHash("#invisible_blocks_enabled"), yes, always)
  self.bindBool(initStringHash("#invisible_blocks_toggle_off"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and not entity.getShowAir(), always)
  self.bindBool(initStringHash("#invisible_blocks_toggle_on"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and entity.getShowAir(), always)
  self.bindBool(initStringHash("#include_entities_binding_name"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and entity.getIncludeEntities(), always)
  self.bindBool(initStringHash("#include_entities_enabled"), yes, always)
  self.bindBool(initStringHash("#include_entities_toggle_off"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and not entity.getIncludeEntities(), always)
  self.bindBool(initStringHash("#include_entities_toggle_on"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and entity.getIncludeEntities(), always)
  self.bindString(initStringHash("#block_type_icon_texture"), proc (): string {.closure, raises: [].} = self.getBlockTypeIcon(), always)
  self.bindString(initStringHash("#structure_name_content_binding_name"), proc (): string {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity == nil: "" else: Util.toString(entity.getStructureName()), notEditing)
  self.bindStringForCollection(initStringHash("save_size_grid"), initStringHash("#save_size_edit_box"), proc (index: int32): string {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity == nil: "" else: axisText(entity.getStructureSize(), index), notEditingAt)
  self.bindStringForCollection(initStringHash("save_offset_grid"), initStringHash("#save_offset_edit_box"), proc (index: int32): string {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity == nil: "" else: axisText(entity.getStructureOffset(), index), notEditingAt)
  self.bindStringForCollection(initStringHash("load_offset_grid"), initStringHash("#load_offset_edit_box"), proc (index: int32): string {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity == nil: "" else: axisText(entity.getStructureOffset(), index), notEditingAt)
  self.bindStringForCollection(initStringHash("export_size_grid"), initStringHash("#export_size_edit_box"), proc (index: int32): string {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity == nil: "" else: axisText(entity.getStructureSize(), index), notEditingAt)
  self.bindStringForCollection(initStringHash("export_offset_grid"), initStringHash("#export_offset_edit_box"), proc (index: int32): string {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity == nil: "" else: axisText(entity.getStructureOffset(), index), notEditingAt)
  self.bindBool(initStringHash("#include_players_binding_name"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and entity.getIncludePlayers(), always)
  self.bindBool(initStringHash("#include_players_enabled"), yes, always)
  self.bindBool(initStringHash("#include_players_toggle_off"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and not entity.getIncludePlayers(), always)
  self.bindBool(initStringHash("#include_players_toggle_on"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and entity.getIncludePlayers(), always)
  self.bindBool(initStringHash("#remove_blocks_binding_name"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and entity.getIgnoreBlocks(), always)
  self.bindBool(initStringHash("#remove_blocks_enabled"), yes, always)
  self.bindBool(initStringHash("#remove_blocks_toggle_off"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and not entity.getIgnoreBlocks(), always)
  self.bindBool(initStringHash("#remove_blocks_toggle_on"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and entity.getIgnoreBlocks(), always)
  self.bindBool(initStringHash("#show_bounding_box_binding_name"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and entity.getShowBoundingBox(), always)
  self.bindBool(initStringHash("#show_bounding_box_enabled"), yes, always)
  self.bindBool(initStringHash("#show_bounding_box_toggle_off"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and not entity.getShowBoundingBox(), always)
  self.bindBool(initStringHash("#show_bounding_box_toggle_on"), proc (): bool {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    entity != nil and entity.getShowBoundingBox(), always)
  self.bindString(initStringHash("#structure_integrity_content_binding_name"), proc (): string {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity == nil: "" else: Util.toString(entity.getStructureSettings().getIntegrity()), notEditing)
  self.bindString(initStringHash("#structure_seed_content_binding_name"), proc (): string {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity == nil: "" else: $entity.getStructureSettings().getSeed(), notEditing)
  self.bindForGlobal(initStringHash("#bottom_left_block"), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity != nil:
      let offset = entity.getStructureOffset()
      var x = offset.x +% self.blockPos.x
      var y = offset.y +% self.blockPos.y
      var z = offset.z +% self.blockPos.z
      let size = entity.getStructureSize()
      if size.z +% z <= z: z = size.z +% z
      if size.y +% y <= y: y = size.y +% y
      if size.x +% x <= x: x = size.x +% x
      bag.set(name, @[x, y, z]))
  self.bindForGlobal(initStringHash("#top_right_block"), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity != nil:
      let offset = entity.getStructureOffset()
      var x = offset.x +% self.blockPos.x
      var y = offset.y +% self.blockPos.y
      var z = offset.z +% self.blockPos.z
      let size = entity.getStructureSize()
      if z < size.z +% z: z = size.z +% z
      if y < size.y +% y: y = size.y +% y
      if x < size.x +% x: x = size.x +% x
      bag.set(name, @[x, y, z]))
  self.bindForGlobal(initStringHash("#include_entities"), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity != nil:
      setBagBool(bag, name, entity.getIncludeEntities()))
  self.bindForGlobal(initStringHash("#remove_blocks"), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity != nil:
      setBagBool(bag, name, entity.getIgnoreBlocks()))
  self.bindForGlobal(initStringHash("#include_players"), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let entity = self.getStructureBlockEntity()
    if entity != nil:
      setBagBool(bag, name, entity.getIncludePlayers()))
  self.bindBool(initStringHash("#structure_renderer_visible"), proc (): bool {.closure, raises: [].} = self.showStructureRenderer(), always)
  self.bindBool(initStringHash("#progress_panel_visible"), proc (): bool {.closure, raises: [].} = self.showExportProgress(), always)
  self.bindFloat(initStringHash("#progress_percentage"), proc (): float32 {.closure, raises: [].} = 1'f32 - self.getExportProgress(), always)

proc registerModeEntry(self: StructureEditorScreenController, name: string, mode: int32) {.raises: [].} =
  let self {.cursor.} = self
  self.bindBool(initStringHash(name), proc (): bool {.closure, raises: [].} = int32(self.getStructureBlockMode()) == mode, always)
  self.registerToggleChangeEventHandler(int16(self.getNameId(name)), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.onStructureTypeChanged(StructureBlockEntityStructureType(mode))
    if data.state:
      self.modeDropdownOpen = false
    UiViewRequest(1))

proc registerRotationEntry(self: StructureEditorScreenController, name: string, rotation: int32) {.raises: [].} =
  let self {.cursor.} = self
  self.bindBool(initStringHash(name), proc (): bool {.closure, raises: [].} = int32(self.getStructureBlockRotationMode()) == rotation, always)
  self.registerToggleChangeEventHandler(int16(self.getNameId(name)), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.onStructureRotationChanged(Rotation(rotation))
    if data.state:
      self.rotationDropdownOpen = false
    UiViewRequest(1))

proc registerMirrorEntry(self: StructureEditorScreenController, name: string, mirror: int32) {.raises: [].} =
  let self {.cursor.} = self
  self.bindBool(initStringHash(name), proc (): bool {.closure, raises: [].} = self.getStructureBlockMirrorMode() == mirror, always)
  self.registerToggleChangeEventHandler(int16(self.getNameId(name)), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.onStructureMirrorChanged(Mirror(mirror))
    if data.state:
      self.mirrorDropdownOpen = false
    UiViewRequest(1))

proc registerModeDropdown(self: StructureEditorScreenController) {.impl: "structureeditorscreencontroller_registerModeDropdown".} =
  let self {.cursor.} = self
  self.bindBool(initStringHash("#mode_dropdown_enabled"), proc (): bool {.closure, raises: [].} = true, always)
  self.registerButtonClickHandler(int16(self.getNameId("button.dropdown_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.modeDropdownOpen = false
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId("mode_dropdown")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.modeDropdownOpen = data.state
    UiViewRequest(1))
  self.bindBool(initStringHash("#" & "mode_dropdown"), proc (): bool {.closure, raises: [].} = self.modeDropdownOpen, always)
  self.bindString(initStringHash("#mode_dropdown_toggle_label"), proc (): string {.closure, raises: [].} =
    case int32(self.getStructureBlockMode())
    of 0, 1, 2, 3, 4: "structure_block.mode.invalid"
    of 5: "structure_block.mode.export"
    else: "", always)

  self.registerModeEntry("#structure_export_mode", 5)
  self.registerModeEntry("#structure_corner_mode", 3)
  self.registerModeEntry("#structure_load_mode", 2)
  self.registerModeEntry("#structure_save_mode", 1)

proc registerRotationDropdown(self: StructureEditorScreenController) {.impl: "structureeditorscreencontroller_registerRotationDropdown".} =
  let self {.cursor.} = self
  self.bindBool(initStringHash("#rotation_dropdown_enabled"), proc (): bool {.closure, raises: [].} = true, always)
  self.registerButtonClickHandler(int16(self.getNameId("button.dropdown_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.rotationDropdownOpen = false
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId("rotation_dropdown")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.rotationDropdownOpen = data.state
    UiViewRequest(1))
  self.bindBool(initStringHash("#" & "rotation_dropdown"), proc (): bool {.closure, raises: [].} = self.rotationDropdownOpen, always)
  self.bindString(initStringHash("#rotation_dropdown_toggle_label"), proc (): string {.closure, raises: [].} =
    case int32(self.getStructureBlockRotationMode())
    of 0: "structure_block.rotation.none"
    of 1: "structure_block.rotation.90"
    of 2: "structure_block.rotation.180"
    of 3: "structure_block.rotation.270"
    else: "", always)

  self.registerRotationEntry("#rotation_270", 3)
  self.registerRotationEntry("#rotation_180", 2)
  self.registerRotationEntry("#rotation_90", 1)
  self.registerRotationEntry("#rotation_none", 0)

proc registerMirrorDropdown(self: StructureEditorScreenController) {.impl: "structureeditorscreencontroller_registerMirrorDropdown".} =
  let self {.cursor.} = self
  self.bindBool(initStringHash("#mirror_dropdown_enabled"), proc (): bool {.closure, raises: [].} = true, always)
  self.registerButtonClickHandler(int16(self.getNameId("button.dropdown_exit")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.mirrorDropdownOpen = false
    UiViewRequest(1))
  self.registerToggleChangeEventHandler(int16(self.getNameId("mirror_dropdown")), proc (data: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].} =
    self.mirrorDropdownOpen = data.state
    UiViewRequest(1))
  self.bindBool(initStringHash("#" & "mirror_dropdown"), proc (): bool {.closure, raises: [].} = self.mirrorDropdownOpen, always)
  self.bindString(initStringHash("#mirror_dropdown_toggle_label"), proc (): string {.closure, raises: [].} =
    case self.getStructureBlockMirrorMode()
    of 0: "structure_block.mirror.none"
    of 1: "structure_block.mirror.left_right"
    of 2: "structure_block.mirror.front_back"
    else: "", always)

  self.registerMirrorEntry("#mirror_front_back", 2)
  self.registerMirrorEntry("#mirror_none", 0)
  self.registerMirrorEntry("#mirror_left_right", 1)

proc destruct(self: StructureEditorScreenController) {.impl: "structureeditorscreencontroller_destruct".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    entity.acceptTempData()
  self.model.sendStructureBlockUpdatePacket(self.blockPos, false)
  MinecraftScreenController_destruct(self)

proc updateStructureBlock(self: StructureEditorScreenController, a0: bool) {.impl: "structureeditorscreencontroller_updateStructureBlock".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    entity.acceptTempData()
  self.model.sendStructureBlockUpdatePacket(self.blockPos, a0)

proc tick(self: StructureEditorScreenController): uint32 {.impl: "structureeditorscreencontroller_tick".} =
  result = MinecraftScreenController_tick(self)

proc isStillValid(self: StructureEditorScreenController): bool {.impl: "structureeditorscreencontroller_isStillValid".} =
  if not MinecraftScreenController_isStillValid(self):
    return false
  if not self.unk1ba:
    return false
  if self.getStructureBlockEntity() == nil:
    return false
  let range = self.model.getPickRange()
  not (self.model.distanceSqrFromPlayerToBlockCenter(initVec3(self.blockPos)) > range * range)

proc addStaticScreenVars(self: StructureEditorScreenController, vars: var JsonValue) {.impl: "structureeditorscreencontroller_addStaticScreenVars".} =
  vars.mget("$3DExport_support") = toJson(self.unk1ba)
  ScreenController_addStaticScreenVars(self, vars)

proc getButtonADescription(self: StructureEditorScreenController): string {.impl: "structureeditorscreencontroller_getButtonADescription".} =
  "controller.buttonTip.select"

proc validateChanges(self: StructureEditorScreenController) {.impl: "structureeditorscreencontroller_validateChanges".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    entity.acceptTempData()

proc getTextEditValue(self: StructureEditorScreenController, data: var TextEditScreenEventData): string {.impl: "structureeditorscreencontroller_getTextEditValue".} =
  bagTextEditValue(cast[UIPropertyBag](data.properties))

proc getTextEditValueAsInt(self: StructureEditorScreenController, data: var TextEditScreenEventData): int32 {.impl: "structureeditorscreencontroller_getTextEditValueAsInt".} =
  let text = self.getTextEditValue(data)
  if text.len != 0:
    var value = 0'i32
    if Util.toInt(text, value) == 0:
      return value
  0

proc getTextEditValueAsFloat(self: StructureEditorScreenController, data: var TextEditScreenEventData): float32 {.impl: "structureeditorscreencontroller_getTextEditValueAsFloat".} =
  let text = self.getTextEditValue(data)
  if text.len != 0:
    var value = 0'f32
    if Util.toFloat(text, value) == 0:
      return value
  0'f32

proc onStructureTypeChanged(self: StructureEditorScreenController, structureType: StructureBlockEntityStructureType) {.impl: "structureeditorscreencontroller_onStructureTypeChanged".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    var kind = int32(structureType)
    if kind == 5 and not self.unk1ba:
      kind = 4
    entity.changeStructureType(StructureBlockEntityStructureType(kind))

proc onStructureMirrorChanged(self: StructureEditorScreenController, mirror: Mirror) {.impl: "structureeditorscreencontroller_onStructureMirrorChanged".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    var settings = entity.getStructureSettings()
    settings.setMirror(mirror)
    entity.setStructureSettings(settings)

proc onStructureRotationChanged(self: StructureEditorScreenController, rotation: Rotation) {.impl: "structureeditorscreencontroller_onStructureRotationChanged".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    var settings = entity.getStructureSettings()
    settings.setRotation(rotation)
    entity.setStructureSettings(settings)

proc validateAndSetSize(self: StructureEditorScreenController, value: int32, axis: int32) {.impl: "structureeditorscreencontroller_validateAndSetSize".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    entity.setStructureSize(withAxis(entity.getStructureSize(), axis, value))

proc validateAndSetOffset(self: StructureEditorScreenController, value: int32, axis: int32) {.impl: "structureeditorscreencontroller_validateAndSetOffset".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    entity.setStructureOffset(withAxis(entity.getStructureOffset(), axis, value))

proc validateAndSetIntegrity(self: StructureEditorScreenController, integrity: float32) {.impl: "structureeditorscreencontroller_validateAndSetIntegrity".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    var settings = entity.getStructureSettings()
    settings.setIntegrity(integrity)
    entity.setStructureSettings(settings)

proc validateAndSetSeed(self: StructureEditorScreenController, seed: int32) {.impl: "structureeditorscreencontroller_validateAndSetSeed".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    var settings = entity.getStructureSettings()
    settings.setSeed(cast[uint32](seed))
    entity.setStructureSettings(settings)

proc resetChanges(self: StructureEditorScreenController) {.impl: "structureeditorscreencontroller_resetChanges".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    entity.resetTempData()

proc detectCorners(self: StructureEditorScreenController) {.impl: "structureeditorscreencontroller_detectCorners".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    entity.acceptTempData()
  self.model.detectStructureBlockCorners(self.blockPos)

proc initiateExport(self: StructureEditorScreenController) {.impl: "structureeditorscreencontroller_initiateExport".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    entity.acceptTempData()
  self.initiateFileGeneration()

proc initiateFileGeneration(self: StructureEditorScreenController) {.impl: "structureeditorscreencontroller_initiateFileGeneration".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    let size = entity.getStructureSize()
    if size.x > 0 and size.y > 0 and size.z > 0:
      if entity.getStructureName().len != 0:
        discard entity.getPosition()

proc initiateSave(self: StructureEditorScreenController) {.impl: "structureeditorscreencontroller_initiateSave".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    entity.acceptTempData()
  self.model.sendStructureBlockUpdatePacket(self.blockPos, true)

proc initiateLoad(self: StructureEditorScreenController) {.impl: "structureeditorscreencontroller_initiateLoad".} =
  let entity = self.getStructureBlockEntity()
  if entity != nil:
    entity.acceptTempData()
  self.model.sendStructureBlockUpdatePacket(self.blockPos, true)

proc getBlockTypeIcon(self: StructureEditorScreenController): string {.impl: "structureeditorscreencontroller_getBlockTypeIcon".} =
  result = "textures/gui/newgui/"
  case int32(self.getStructureBlockMode())
  of 0: result.add "structure_block_data"
  of 1: result.add "structure_block_save"
  of 2: result.add "structure_block_load"
  of 3: result.add "structure_block_corner"
  of 4: result.add "structure_block"
  of 5: result.add "structure_block_export"
  else: discard

proc getStructureBlockMode(self: StructureEditorScreenController): uint8 {.impl: "structureeditorscreencontroller_getStructureBlockMode".} =
  let entity = self.getStructureBlockEntity()
  if entity == nil:
    return 4

  if int32(entity.getStructureType()) == 5 and self.unk1ba: 5 else: 4

proc getStructureBlockMirrorMode(self: StructureEditorScreenController): int32 {.impl: "structureeditorscreencontroller_getStructureBlockMirrorMode".} =
  let entity = self.getStructureBlockEntity()
  if entity == nil:
    return 0
  int32(entity.getStructureSettings().getMirror())

proc getStructureBlockRotationMode(self: StructureEditorScreenController): int16 {.impl: "structureeditorscreencontroller_getStructureBlockRotationMode".} =
  let entity = self.getStructureBlockEntity()
  if entity == nil:
    return 0
  int16(entity.getStructureSettings().getRotation())

proc showStructureRenderer(self: StructureEditorScreenController): bool {.impl: "structureeditorscreencontroller_showStructureRenderer".} =
  true

proc showExportProgress(self: StructureEditorScreenController): bool {.impl: "structureeditorscreencontroller_showExportProgress".} =
  false

proc getExportProgress(self: StructureEditorScreenController): float32 {.impl: "structureeditorscreencontroller_getExportProgress".} =
  0'f32
