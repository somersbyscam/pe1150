import api
import game/components/componentstypes

proc construct(self: MobEffectScreenController, model: MinecraftScreenModel) {.impl: "mobeffectscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.effectCount = 0
  self.panes = @[]
  self.dirty = false
  self.registerBindings()
  self.registerEventHandlers()

proc registerBindings(self: MobEffectScreenController) {.impl: "mobeffectscreencontroller_registerBindings".} =
  let self {.cursor.} = self
  let always = proc (): bool {.closure, raises: [].} = true
  let alwaysAt = proc (a0: int32): bool {.closure, raises: [].} = true
  self.bindGridSize(StringHash(hash: 0xc93c298b'u32), proc (): (int32, int32) {.closure, raises: [].} =
    if self.effectCount > 0:
      (1'i32, self.effectCount)
    else:
      (0'i32, 0'i32), always)
  self.bindStringForCollection(initStringHash("mob_effects_collection"), StringHash(hash: 0x6ae20c6e'u32), proc (a0: int32): string {.closure, raises: [].} =
    if a0 >= 0 and a0 < int32(self.panes.len):
      self.panes[a0].name
    else:
      "Effect Name Index Invalid.", alwaysAt)
  self.bindStringForCollection(initStringHash("mob_effects_collection"), StringHash(hash: 0x560382fa'u32), proc (a0: int32): string {.closure, raises: [].} =
    if a0 >= 0 and a0 < int32(self.panes.len):
      self.panes[a0].duration
    else:
      "Effect Timer Index Invalid.", alwaysAt)
  self.bindStringForCollection(initStringHash("mob_effects_collection"), StringHash(hash: 0x43227fe5'u32), proc (a0: int32): string {.closure, raises: [].} =
    if a0 >= 0 and a0 < int32(self.panes.len):
      "textures/gui/newgui/mob_effects/" & MobEffect.mMobEffects[self.panes[a0].id].getResourceName() & "_effect"
    else:
      "textures/gui/newgui/redX1", alwaysAt)

proc registerEventHandlers(self: MobEffectScreenController) {.impl: "mobeffectscreencontroller_registerEventHandlers".} =
  let self {.cursor.} = self
  self.registerButtonEventHandler(int16(self.getNameId("button.menu_continue")), ButtonState(0), ScreenControllerPreviousButtonStateRequirement(1), proc (bag: UIPropertyBag): UiViewRequest {.closure, raises: [].} =
    self.model.leaveScreen()
    UiViewRequest(8))

proc destruct(self: MobEffectScreenController) {.impl: "mobeffectscreencontroller_destruct".} =
  MinecraftScreenController_destruct(self)

proc tick(self: MobEffectScreenController): uint32 {.impl: "mobeffectscreencontroller_tick".} =
  self.panes.setLen(0)
  var count = 0'i32
  let wasDirty = self.dirty
  if wasDirty:
    self.dirty = false
  let effects = addr self.model.getAllPlayerEffects()
  for effect in effects[].mitems:
    if effect != MobEffectInstance.NO_EFFECT:
      if MobEffect.mMobEffects[effect.getId()].hasIcon():
        if effect.getDuration() > 0:
          self.panes.add(MobEffectScreenControllerPane())
          self.panes[^1].id = effect.getId()
          self.panes[^1].duration = MobEffect.formatDuration(addr effect)
          self.panes[^1].name = effect.getDisplayName()
          inc count
  if count != self.effectCount:
    self.dirty = true
    self.effectCount = count
  let base = MinecraftScreenController_tick(self)
  base or uint32(wasDirty)

proc isEffectRenderable(self: MobEffectScreenController, effect: MobEffectInstance): bool {.impl: "mobeffectscreencontroller_isEffectRenderable".} =
  if not (effect != MobEffectInstance.NO_EFFECT):
    return false
  if not MobEffect.mMobEffects[effect.getId()].hasIcon():
    return false
  effect.getDuration() > 0

proc addStaticScreenVars(self: MobEffectScreenController, vars: var JsonValue) {.impl: "mobeffectscreencontroller_addStaticScreenVars".} =
  vars.mget("$is_left_handed") = toJson(self.model.isLeftHanded())
  ScreenController_addStaticScreenVars(self, vars)

proc isValidCollectionIndex(self: MobEffectScreenController, index: int32): bool {.impl: "mobeffectscreencontroller_isValidCollectionIndex".} =
  if index < 0:
    return false
  index < int32(self.panes.len)
