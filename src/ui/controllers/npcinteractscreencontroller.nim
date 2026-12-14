import std/strutils
import api
import game/components/componentstypes
import ui/components/controlhelpers
import ui/controllers/screenproperties

proc construct(self: NpcInteractScreenController, model: MinecraftScreenModel, player: Player, entity: Entity, a3: bool) {.impl: "npcinteractscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.player = player
  self.entityId = entity.getUniqueID()
  self.unk1b4 = a3
  self.registerEventHandlers()
  self.registerBindings()

proc matchesUriPattern*(text: string): bool =
  var k = 0
  while k < text.len and text[k] notin {':', '/', '?', '#'}:
    inc k
  if k == 0 or k >= text.len or text[k] != ':':
    return false
  let hash = text.find('#', k + 1)
  if hash < 0:
    return true
  for i in hash + 1 ..< text.len:
    if text[i] in {'\n', '\r'}:
      return false
  true

proc findSkinIndex(skinId: string): int =
  for i in 0 ..< Npc.Skins.len:
    if Npc.Skins[i].id == skinId:
      return i
  -1

proc registerEventHandlers(self: NpcInteractScreenController) {.impl: "npcinteractscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#interact_text_box")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    let entity = self.player.getRegion().getLevel().fetchEntity(self.entityId, false)
    if entity == nil:
      return UiViewRequest(8)
    let npc = entity.getNpcComponent()
    let bag = data.propertyBag()
    let field = bag.getString("#property_field", "")
    npc[].setInteractiveText(bag.getString(field, ""), false)
    UiViewRequest(1))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#name_text_box")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    let entity = self.player.getRegion().getLevel().fetchEntity(self.entityId, false)
    if entity == nil:
      return UiViewRequest(8)
    let npc = entity.getNpcComponent()
    let bag = data.propertyBag()
    let field = bag.getString("#property_field", "")
    npc[].setName(bag.getString(field, ""), false)
    UiViewRequest(1))
  self.registerTextEditChangedEventHandler(int16(self.getNameId("#url_text_box")), proc (data: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].} =
    let entity = self.player.getRegion().getLevel().fetchEntity(self.entityId, false)
    if entity == nil:
      return UiViewRequest(8)
    let npc = entity.getNpcComponent()
    let bag = data.propertyBag()
    let field = bag.getString("#property_field", "")
    npc[].setHyperLink(bag.getString(field, ""), false)
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.prev_skin")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.player.getRegion().getLevel().fetchEntity(self.entityId, false) == nil:
      return UiViewRequest(8)
    let npcEntity = Npc(self.player.getRegion().getLevel().fetchEntity(self.entityId, false))
    let count = Npc.Skins.len
    var index = findSkinIndex(npcEntity.getSkinId())
    if index <= 0:
      index = count
    if index > 0:
      Npc(self.player.getRegion().getLevel().fetchEntity(self.entityId, false)).setSkinId(Npc.Skins[index - 1].id, false)
      setBagInt(bag, "#skin_idx", int32(index - 1))
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.next_skin")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.player.getRegion().getLevel().fetchEntity(self.entityId, false) == nil:
      return UiViewRequest(8)
    let npcEntity = Npc(self.player.getRegion().getLevel().fetchEntity(self.entityId, false))
    let count = Npc.Skins.len
    var index = findSkinIndex(npcEntity.getSkinId()) + 1
    if index >= count:
      index = 0
    if count > 0:
      Npc(self.player.getRegion().getLevel().fetchEntity(self.entityId, false)).setSkinId(Npc.Skins[index].id, false)
    setBagInt(bag, "#skin_idx", int32(index))
    UiViewRequest(1))
  self.registerButtonClickHandler(int16(self.getNameId("button.npc_open_uri")), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    if self.player.getRegion().getLevel().fetchEntity(self.entityId, false) == nil:
      return UiViewRequest(8)
    var link = self.player.getRegion().getLevel().fetchEntity(self.entityId, false).getNpcComponent()[].getHyperLink()
    if not matchesUriPattern(link):
      link = "http://" & link
    self.model.openUriLink(link)
    UiViewRequest(8))

proc registerBindings(self: NpcInteractScreenController) {.impl: "npcinteractscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  let always = proc (): bool {.closure, raises: [].} = true
  self.bindString(StringHash(hash: 0x99e6efd2'u32), proc (): string {.closure, raises: [].} =
    let entity = self.player.getRegion().getLevel().fetchEntity(self.entityId, false)
    if entity != nil:
      let npc = entity.getNpcComponent()
      if npc != nil:
        return npc[].getInteractiveText()
    "", always)
  self.bindString(StringHash(hash: 0x79050af9'u32), proc (): string {.closure, raises: [].} =
    let entity = self.player.getRegion().getLevel().fetchEntity(self.entityId, false)
    if entity != nil:
      return entity.getNpcComponent()[].getName()
    "", always)
  self.bindString(StringHash(hash: 0xcba6c40b'u32), proc (): string {.closure, raises: [].} =
    let entity = self.player.getRegion().getLevel().fetchEntity(self.entityId, false)
    if entity != nil:
      return entity.getNpcComponent()[].getHyperLink()
    "", always)
  self.bindBool(StringHash(hash: 0xa83dd3f1'u32), proc (): bool {.closure, raises: [].} = self.unk1b4, always)
  self.bindForGlobal(StringHash(hash: 0x227cdc82'u32), proc (name: string, bag: UIPropertyBag) {.closure, raises: [].} =
    let entity = self.player.getRegion().getLevel().fetchEntity(self.entityId, false)
    if entity != nil:
      let skinId = Npc(entity).getSkinId()
      var index = -1'i32
      for i in 0 ..< Npc.Skins.len:
        if Npc.Skins[i].id == skinId:
          index = int32(i)
          break
      setBagInt(bag, "#skin_idx", index))

proc destruct(self: NpcInteractScreenController) {.impl: "npcinteractscreencontroller_destruct".} =
  let entity = self.player.getRegion().getLevel2().fetchEntity(self.entityId, false)
  if entity != nil:
    entity.setChanged()

proc getEntity(self: NpcInteractScreenController): Entity {.impl: "npcinteractscreencontroller_getEntity".} =
  self.player.getRegion().getLevel2().fetchEntity(self.entityId, false)

proc addStaticScreenVars(self: NpcInteractScreenController, vars: var JsonValue) {.impl: "npcinteractscreencontroller_addStaticScreenVars".} =
  vars.mget("$editable") = toJson(self.unk1b4)
  vars.mget("$not_editable") = toJson(not self.unk1b4)
  vars.mget("$show_skin_chooser") = toJson(self.unk1b4)
  let entity = self.player.getRegion().getLevel2().fetchEntity(self.entityId, false)
  if entity != nil:
    let npc = entity.getNpcComponent()
    var showUrl = true
    if not self.unk1b4:
      showUrl = npc[].getHyperLink().len != 0
    vars.mget("$show_url") = toJson(showUrl)

    ScreenController_addStaticScreenVars(self, vars)

proc onTerminate(self: NpcInteractScreenController) {.impl: "npcinteractscreencontroller_onTerminate".} =
  let entity = self.player.getRegion().getLevel2().fetchEntity(self.entityId, false)
  if entity != nil:

    discard

proc getNpcEntity(self: NpcInteractScreenController): Entity {.impl: "npcinteractscreencontroller_getNpcEntity".} =
  self.player.getRegion().getLevel2().fetchEntity(self.entityId, false)

proc skinPosition(skinId: string): int32 =
  for skin in Npc.Skins:
    if skin.id == skinId:
      return result
    inc result

proc getNextSkinId(self: NpcInteractScreenController, skinId: string): string {.impl: "npcinteractscreencontroller_getNextSkinId".} =
  let next = skinPosition(skinId) + 1
  if next < int32(Npc.Skins.len):
    Npc.Skins[next].id
  else:
    Npc.Skins[0].id

proc getPrevSkinId(self: NpcInteractScreenController, skinId: string): string {.impl: "npcinteractscreencontroller_getPrevSkinId".} =
  var index = skinPosition(skinId)
  if not (0 < index):
    index = int32(Npc.Skins.len)
  Npc.Skins[index - 1].id

proc getSkinIndex(self: NpcInteractScreenController, skinId: string): uint32 {.impl: "npcinteractscreencontroller_getSkinIndex".} =
  for i in 0 ..< Npc.Skins.len:
    if Npc.Skins[i].id == skinId:
      return uint32(i)
  0xffffffff'u32

proc isStillValid(self: NpcInteractScreenController): bool {.impl: "npcinteractscreencontroller_isStillValid".} =
  let entity = self.player.getRegion().getLevel2().fetchEntity(self.entityId, false)
  if entity == nil:
    return false
  let pickRange = self.model.getPickRange()
  let distSqr = self.player.distanceSqrToBlockPosCenter(initBlockPos(entity.getPos()))
  not (distSqr > pickRange * pickRange)
