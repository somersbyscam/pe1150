import api
import game/components/componentstypes
import ui/core/uicoretypes

proc addedAnim(component: AnimationComponent, kind: UiAnimationType, def: UIResolvedDef, nameRegistry: var NameRegistry): UIAnim =
  discard component.addAnimation(kind, def, nameRegistry)
  if component.animations.len != 0:
    result = component.animations[^1]

proc resolveAnimatedProperty[T](self: UIControlFactory, def: UIResolvedDef, control: UIControl, name: string, getAs: proc (d: UIResolvedDef, key: string): T {.closure, raises: [].}): T =
  let value = def.getValue(name, false)
  if isString(value[]):
    let text = asString(value[], "")
    if text.len != 0 and text[0] == '@':
      var animDef = UIResolvedDef.create(self.defRepository[], addr self.variableStack, self.nameRegistry[], self.currentNamespace, text)
      let anim = self.addAnimToComponent(animDef, control)
      if anim != nil:
        result = getAs(animDef, anim.getInitialValueKey())
        destruct(animDef)
        return
      destruct(animDef)
  if isObject(value[]):

    if not isNull(jsonGet(value[], "anim_type")[]):
      var animDef: UIResolvedDef
      construct(animDef, addr self.variableStack, self.nameRegistry, "", "", value, value)
      let anim = self.addAnimToComponent(animDef, control)
      if anim != nil:
        result = getAs(animDef, anim.getInitialValueKey())
        destruct(animDef)
        return
      destruct(animDef)
  getAs(def, name)

proc resolveAnimatedFloat(self: UIControlFactory, def: UIResolvedDef, control: UIControl, name: string): float32 =
  resolveAnimatedProperty[float32](self, def, control, name, proc (d: UIResolvedDef, key: string): float32 {.closure, raises: [].} = d.getAsFloat(key, 1.0'f32))

proc resolveAnimatedLayoutOffset(self: UIControlFactory, def: UIResolvedDef, control: UIControl, name: string): UiLayoutOffset =
  resolveAnimatedProperty[UiLayoutOffset](self, def, control, name, proc (d: UIResolvedDef, key: string): UiLayoutOffset {.closure, raises: [].} = d.getAsLayoutSize(key, initUiLayoutOffset()))

proc resolveAnimatedColor(self: UIControlFactory, def: UIResolvedDef, control: UIControl, name: string): Color =
  resolveAnimatedProperty[Color](self, def, control, name, proc (d: UIResolvedDef, key: string): Color {.closure, raises: [].} = d.getAsColor(key, cast[Color](Color.WHITE)))

proc construct(self: UIControlFactory, defRepository: var UIDefRepository, globalVars: var JsonValue, nameRegistry: var NameRegistry, soundPlayer: UISoundPlayer, font0: Font, font1: Font, font2: Font, font3: Font, textures: MceTextureGroup) {.impl: "uicontrolfactory_construct".} =
  self.defRepository = addr defRepository
  self.nameRegistry = addr nameRegistry
  self.soundPlayer = soundPlayer
  self.globalVars = globalVars
  self.fonts = [unowned(font0), unowned(font1), unowned(font2), unowned(font3)]
  self.variableStack.add addr self.globalVars

proc destruct(self: UIControlFactory) {.impl: "uicontrolfactory_destruct".} = discard

proc createControlTree(self: UIControlFactory, name: string, screenAction: ControlScreenAction, parent: UIControl, insertPosition: ChildInsertPosition, variables: ptr JsonValue): UIControl {.impl: "uicontrolfactory_createControlTree".} =
  if variables != nil:
    for member in getMemberNames(variables[]):
      self.globalVars[member] = variables[][member]
  var resolved = UIResolvedDef.create(self.defRepository[], addr self.variableStack, self.nameRegistry[], self.currentNamespace, name)
  self.currentNamespace = resolved.getNamespace()
  result = self.createFromResolvedDef(resolved, parent, screenAction, insertPosition)
  if result != nil:
    var root = result
    if parent != nil:
      root = parent
      var up = root.getParent()
      while up != nil:
        root = up
        up = root.getParent()
    result.resolveControlNames(root)
    result.resolvePostCreate()
  destruct(resolved)

proc createFromResolvedDef(self: UIControlFactory, def: UIResolvedDef, parent: UIControl, screenAction: ControlScreenAction, insertPosition: ChildInsertPosition): UIControl {.impl: "uicontrolfactory_createFromResolvedDef".} =
  let control = newUIControl(screenAction)
  if parent != nil:
    parent.addChild(control, insertPosition)
  case def.getDefType()
  of 0: self.createButton(control, def)
  of 1: self.createCustom(control, def)
  of 2: self.createDropdown(control, def)
  of 3: self.createEditBox(control, def)
  of 4: self.createFactory(control, def)
  of 5: self.createGrid(control, def)
  of 6: self.createImage(control, def)
  of 7: self.createInputPanel(control, def)
  of 8: self.createLabel(control, def)
  of 9: self.createPanel(control, def)
  of 10: self.createScreen(control, def)
  of 0xb: self.createScrollbarBox(control, def)
  of 0xc: self.createScrollTrack(control, def)
  of 0xd: self.createScrollView(control, def)
  of 0xe: self.createSlider(control, def)
  of 0xf: self.createSliderBox(control, def)
  of 0x10: self.createStackPanel(control, def)
  of 0x11: self.createToggle(control, def)
  else: return nil
  let controls = def.getValue("controls", false)
  for item in controls[].items:
    var childDef = UIResolvedDef.create(self.defRepository[], addr self.variableStack, self.nameRegistry[], def.getNamespace(), unsafeAddr item)
    if not childDef.isIgnored():
      discard self.createFromResolvedDef(childDef, control, screenAction, ChildInsertPosition(1))
    destruct(childDef)
  self.postCreate(control, def)
  result = control

proc createControlTree(self: UIControlFactory, source: UIControl, parent: UIControl, insertPosition: ChildInsertPosition): UIControl {.impl: "uicontrolfactory_createControlTreeV2".} =
  result = source.clone(parent)
  var root = result
  if parent != nil:
    parent.addChild(result, insertPosition)
    root = parent
    var up = root.getParent()
    while up != nil:
      root = up
      up = root.getParent()
  result.resolveControlNames(root)
  result.resolvePostCreate()

proc addAnimRefToControl(self: UIControlFactory, control: UIControl, animName: string): UIAnim {.impl: "uicontrolfactory_addAnimRefToControl".} =
  if animName.len != 0:
    var def = UIResolvedDef.create(self.defRepository[], addr self.variableStack, self.nameRegistry[], self.currentNamespace, animName)
    result = self.addAnimToComponent(def, control)
    destruct(def)

proc addAnimToComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl): UIAnim {.impl: "uicontrolfactory_addAnimToComponent".} =
  if not def.isValid():
    return nil
  let animType = def.getAsAnimationType("anim_type", UiAnimationType.None)
  if animType == UiAnimationType.None:
    return nil
  var component = control.getComponent(AnimationComponent)
  if component == nil:
    control.setComponent(newAnimationComponent(control, self))
    component = control.getComponent(AnimationComponent)
  result = component.addedAnim(animType, def, self.nameRegistry[])

proc getInitSelectedControl(self: UIControlFactory): WeakRef[UIControl] {.impl: "uicontrolfactory_getInitSelectedControl".} = self.initSelectedControl

proc createButton(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createButton".} =
  if not def.isNamed():
    control.setName("{button}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateButtonComponent(def, control)
  self.populateDataBindingComponent(def, control)
  self.populateFocusComponent(def, control)
  self.populateInputComponent(def, control)
  self.populateLayoutComponent(def, control)
  self.populateSoundComponent(def, control)

proc createCustom(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createCustom".} =
  if not def.isNamed():
    control.setName("{custom_renderer}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateCustomRenderComponent(def, control)
  self.populateDataBindingComponent(def, control)
  self.populateLayoutComponent(def, control)

proc createDropdown(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createDropdown".} =
  if not def.isNamed():
    control.setName("{dropdown}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateDataBindingComponent(def, control)
  self.populateFocusComponent(def, control)
  self.populateInputComponent(def, control)
  self.populateLayoutComponent(def, control)
  self.populateSoundComponent(def, control)
  self.populateToggleComponent(def, control)
  self.populateDropdownComponent(def, control)

proc createEditBox(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createEditBox".} =
  if not def.isNamed():
    control.setName("{edit_box}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateButtonComponent(def, control)
  self.populateDataBindingComponent(def, control)
  self.populateFocusComponent(def, control)
  self.populateInputComponent(def, control)
  self.populateLayoutComponent(def, control)
  self.populateTextEditComponent(def, control)

proc createFactory(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createFactory".} =
  if not def.isNamed():
    control.setName("{factory}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateLayoutComponent(def, control)

proc createGrid(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createGrid".} =
  if not def.isNamed():
    control.setName("{grid}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateFocusComponent(def, control)
  self.populateGridComponent(def, control)
  self.populateLayoutComponent(def, control)
  self.populateDataBindingComponent(def, control)

proc createImage(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createImage".} =
  if not def.isNamed():
    control.setName("{image}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateDataBindingComponent(def, control)
  self.populateLayoutComponent(def, control)
  self.populateSpriteComponent(def, control)

proc createInputPanel(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createInputPanel".} =
  if not def.isNamed():
    control.setName("{input_panel}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateDataBindingComponent(def, control)
  self.populateFocusComponent(def, control)
  self.populateInputComponent(def, control)
  self.populateLayoutComponent(def, control)
  self.populateGestureComponent(def, control)

proc createLabel(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createLabel".} =
  if not def.isNamed():
    control.setName("{label}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateDataBindingComponent(def, control)
  self.populateLayoutComponent(def, control)
  self.populateTextComponent(def, control)

proc createPanel(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createPanel".} =
  if not def.isNamed():
    control.setName("{panel}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateDataBindingComponent(def, control)
  self.populateLayoutComponent(def, control)

proc createScreen(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createScreen".} =
  if not def.isNamed():
    control.setName("{root}")
  else:
    control.setName(def.getName())
  control.setZOrder(-1)
  control.setRenderOnlyWhenTopmost(def.getAsBool("render_only_when_topmost", true))
  self.populateDataBindingComponent(def, control)
  self.populateInputComponent(def, control)
  self.populateLayoutComponent(def, control)
  self.populateScreenComponent(def, control)

proc createScrollTrack(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createScrollTrack".} =
  if not def.isNamed():
    control.setName("{scroll_track}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateInputComponent(def, control)
  self.populateLayoutComponent(def, control)
  control.setComponent(newScrollTrackComponent(control))

proc createScrollbarBox(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createScrollbarBox".} =
  if not def.isNamed():
    control.setName("{scrollbar_box}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateInputComponent(def, control)
  self.populateLayoutComponent(def, control)
  control.setComponent(newScrollbarBoxComponent(control))

proc createScrollView(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createScrollView".} =
  if not def.isNamed():
    control.setName("{scroll_view}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateDataBindingComponent(def, control)
  self.populateInputComponent(def, control)
  self.populateLayoutComponent(def, control)
  self.populateScrollViewComponent(def, control)

proc createSlider(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createSlider".} =
  if not def.isNamed():
    control.setName("{slider}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateFocusComponent(def, control)
  self.populateInputComponent(def, control)
  self.populateLayoutComponent(def, control)
  self.populateSliderComponent(def, control)
  self.populateDataBindingComponent(def, control)

proc createSliderBox(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createSliderBox".} =
  if not def.isNamed():
    control.setName("{slider_box}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateLayoutComponent(def, control)
  self.populateSliderBoxComponent(def, control)
  self.populateDataBindingComponent(def, control)

proc createStackPanel(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createStackPanel".} =
  if not def.isNamed():
    control.setName("{stack_panel}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateCollectionComponent(def, control)
  self.populateDataBindingComponent(def, control)
  self.populateLayoutComponent(def, control)
  self.populateStackPanelComponent(def, control)

proc createToggle(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_createToggle".} =
  if not def.isNamed():
    control.setName("{toggle}")
  else:
    control.setName(def.getName())
  self.populateControl(def, control)
  self.populateDataBindingComponent(def, control)
  self.populateFocusComponent(def, control)
  self.populateInputComponent(def, control)
  self.populateLayoutComponent(def, control)
  self.populateSoundComponent(def, control)
  self.populateToggleComponent(def, control)

proc postCreate(self: UIControlFactory, control: UIControl, def: UIResolvedDef) {.impl: "uicontrolfactory_postCreate".} =
  if def.getDefType() == 5:
    let grid = control.getComponent(GridComponent)
    if grid != nil:
      grid.refreshGridItems()
  self.populateAnimations(def, control)
  self.populateDebugRendererComponent(def, control)
  self.populateFactoryComponent(def, control)
  self.populateGridItemComponent(def, control)
  self.populateCollectionItemComponent(def, control)
  self.populateToggleGroupManagerComponent(def, control)
  self.populateSliderGroupManagerComponent(def, control)
  self.populateAnchoredOffsetComponent(def, control)

proc populateAnimations(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateAnimations".} =
  var component: AnimationComponent
  if def.hasValue("anims"):
    component = control.getComponent(AnimationComponent)
    if component == nil:
      control.setComponent(newAnimationComponent(control, self))
      component = control.getComponent(AnimationComponent)
    let anims = def.getValue("anims", false)
    for item in anims[].items:
      if not isString(item):
        var animDef = UIResolvedDef.create(self.defRepository[], addr self.variableStack, self.nameRegistry[], self.currentNamespace, unsafeAddr item)
        discard component.addedAnim(animDef.getAsAnimationType("anim_type", UiAnimationType.None), animDef, self.nameRegistry[])
        destruct(animDef)
      else:
        let animName = asString(item, "")
        if animName.len != 0:
          var animDef = UIResolvedDef.create(self.defRepository[], addr self.variableStack, self.nameRegistry[], self.currentNamespace, animName)
          discard self.addAnimToComponent(animDef, control)
          destruct(animDef)
  component = control.getComponent(AnimationComponent)
  if component != nil:
    component.disableFastForward(def.getAsBool("disable_anim_fast_forward", false))

proc populateControl(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateControl".} =
  let parent = control.getParent()
  control.setVisible(def.getAsBool("visible", true), true, true)
  control.setEnabled(def.getAsBool("enabled", true), true)
  control.setLayer(def.getAsInt("layer", 0))
  control.setAlpha(self.resolveAnimatedFloat(def, control, "alpha"))
  control.setPropagateAlpha(def.getAsBool("propagate_alpha", false))
  control.setClipsChildren(def.getAsBool("clips_children", false))
  control.setClipOffset(def.getAsClipOffset("clip_offset", Vec2()))
  let allowClipping = if parent != nil: parent.getAllowClipping() else: true
  control.setAllowClipping(def.getAsBool("allow_clipping", allowClipping))
  control.setEnableClippingScissorTest(def.getAsBool("enable_scissor_test", false))
  control.createPropertyBag(def.getAsPropertyBag("property_bag", nil))
  if def.getAsBool("selected", false):
    self.initSelectedControl = weak(control.weakRef())

proc populateButtonComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateButtonComponent".} =
  control.setComponent(newButtonComponent(control))
  control.registerControlNameResolver(def.getAsString("default_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let button = owner.getComponent(ButtonComponent)
      if button != nil:
        button.setDefaultStateControl(weak(target)))
  control.registerControlNameResolver(def.getAsString("hover_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let button = owner.getComponent(ButtonComponent)
      if button != nil:
        button.setHoverStateControl(weak(target)))
  control.registerControlNameResolver(def.getAsString("pressed_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let button = owner.getComponent(ButtonComponent)
      if button != nil:
        button.setPressedStateControl(weak(target)))
  control.registerControlNameResolver(def.getAsString("locked_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let button = owner.getComponent(ButtonComponent)
      if button != nil:
        button.setLockedStateControl(weak(target)))

proc populateCollectionComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateCollectionComponent".} =
  control.setComponent(newCollectionComponent(control))
  let collection = control.getComponent(CollectionComponent)
  collection.setCollectionName(def.getAsString("collection_name", ""))

proc populateCollectionItemComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateCollectionItemComponent".} =
  let parent = control.getParent()
  if parent != nil:
    let collection = parent.getComponent(CollectionComponent)
    if collection != nil:
      if collection.getCollectionName().len != 0:
        control.setComponent(newCollectionItemComponent(control))

proc populateCustomRenderComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateCustomRenderComponent".} =
  control.setComponent(newCustomRenderComponent(control))
  let render = control.getComponent(CustomRenderComponent)
  let rendererName = def.getAsString("renderer", "")
  if rendererName == "inventory_item_renderer":
    render.setRenderer(newInventoryItemRenderer())
  elif rendererName == "background_renderer":
    render.setRenderer(newBackgroundRenderer())
  elif rendererName == "trial_time_renderer":
    render.setRenderer(newTrialTimerTextRenderer())
  elif rendererName == "live_horse_renderer":
    render.setRenderer(newLiveHorseRenderer())
  elif rendererName == "live_player_renderer":
    render.setRenderer(newLivePlayerRenderer())
  elif rendererName == "name_tag_renderer":
    render.setRenderer(newNameTagRenderer())
  elif rendererName == "paper_doll_renderer":
    render.setRenderer(newPaperDollRenderer(def))
  elif rendererName == "splash_text_renderer":
    render.setRenderer(newSplashTextRenderer())
  elif rendererName == "debug_screen_renderer":
    render.setRenderer(DebugScreenRenderer())
  elif rendererName == "ui_holo_cursor":
    render.setRenderer(UIHoloCursorRenderer())
  elif rendererName == "holographic_postrenderer":
    render.setRenderer(newHolographicPostRenderer())
  elif rendererName == "progress_bar_renderer":
    let renderer = newProgressBarRenderer()
    if def.hasValue("primary_color"):
      renderer.setPrimaryColor(def.getAsColor("primary_color", cast[Color](Color.WHITE)))
    if def.hasValue("secondary_color"):
      renderer.setSecondaryColor(def.getAsColor("secondary_color", cast[Color](Color.WHITE)))
    render.setRenderer(renderer)
  elif rendererName == "hover_text_renderer":
    render.setRenderer(newHoverTextRenderer())
  elif rendererName == "enchanting_book_renderer":
    render.setRenderer(newEnchantingBookRenderer())
  elif rendererName == "hotbar_renderer":
    render.setRenderer(newHotBarDropRenderer())
  elif rendererName == "hotbar_cooldown_renderer":
    render.setRenderer(newHotBarCooldownRenderer())
  elif rendererName == "slider_renderer":
    render.setRenderer(self.createSliderRenderer(def))
  elif rendererName == "flying_item_renderer":
    render.setRenderer(newFlyingItemRenderer())
  elif rendererName == "heart_renderer":
    render.setRenderer(newHudHeartRenderer())
  elif rendererName == "horse_heart_renderer":
    render.setRenderer(newHudHorseHeartRenderer())
  elif rendererName == "armor_renderer":
    render.setRenderer(newHudArmorRenderer())
  elif rendererName == "horse_jump_renderer":
    render.setRenderer(newHudHorseJumpRenderer())
  elif rendererName == "hunger_renderer":
    render.setRenderer(newHudHungerRenderer())
  elif rendererName == "bubbles_renderer":
    render.setRenderer(newHudBubblesRenderer())
  elif rendererName == "vignette_renderer":
    render.setRenderer(newHudVignetteRenderer())
  elif rendererName == "cursor_renderer":
    render.setRenderer(newHudCursorRenderer())
  elif rendererName == "progress_indicator_renderer":
    render.setRenderer(newHudProgressRenderer())
  elif rendererName == "mob_effects_renderer":
    render.setRenderer(newHudMobEffectsRenderer())
  elif rendererName == "debug_overlay_renderer":
    render.setRenderer(newHudDebugOverlayRenderer())
  elif rendererName == "player_position_renderer":
    render.setRenderer(newHudPlayerPositionRenderer())
  elif rendererName == "gradient_renderer":
    self.createGradientRenderer(render, def)
  elif rendererName == "panorama_renderer":
    self.populateSpriteComponent(def, control)
    self.populateGestureComponent(def, control)
    render.setRenderer(newPanoramaRenderer(def))
  elif rendererName == "3d_structure_renderer":
    render.setRenderer(newStructureVolumeRenderer())

proc createSliderRenderer(self: UIControlFactory, def: UIResolvedDef): UICustomRenderer {.impl: "uicontrolfactory_createSliderRenderer".} =
  let renderer = newSliderRenderer()
  let white = cast[Color](Color.WHITE)
  var background = def.getAsColor("slider_render_bar_background_color", white)
  var progress = def.getAsColor("slider_render_bar_progress_color", white)
  var outline = def.getAsColor("slider_render_bar_outline_color", cast[Color](Color.BLACK))
  renderer.setProgressBarBackgroundColor(background)
  renderer.setProgressBarProgressColor(progress)
  renderer.setProgressBarOutlineColor(outline)
  renderer.setProgressBarBackgroundHoverColor(def.getAsColor("slider_render_bar_background_hover_color", background))
  renderer.setProgressBarProgressHoverColor(def.getAsColor("slider_render_bar_progress_hover_color", progress))
  renderer.setProgressBarOutlineHoverColor(def.getAsColor("slider_render_bar_outline_hover_color", white))
  background.a = background.a * 0.5'f32
  progress.a = progress.a * 0.5'f32
  outline.a = outline.a * 0.5'f32
  renderer.setProgressBarBackgroundLockedColor(def.getAsColor("slider_render_bar_background_locked_color", background))
  renderer.setProgressBarProgressLockedColor(def.getAsColor("slider_render_bar_progress_locked_color", progress))
  renderer.setProgressBarOutlineLockedColor(def.getAsColor("slider_render_bar_outline_locked_color", outline))
  result = renderer

proc createGradientRenderer(self: UIControlFactory, component: CustomRenderComponent, def: UIResolvedDef) {.impl: "uicontrolfactory_createGradientRenderer".} =
  let renderer = GradientRenderer()
  if def.getAsString("gradient_direction", "vertical") == "horizontal":
    renderer.setGradientDirection(GradientRendererGradientDirection(1))
  else:
    renderer.setGradientDirection(GradientRendererGradientDirection(0))
  let white = cast[Color](Color.WHITE)
  let color1 = def.getAsColor("color1", white)
  let color2 = def.getAsColor("color2", white)
  renderer.setGradientColors(color1, color2)
  component.setRenderer(renderer)

proc populateSpriteComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateSpriteComponent".} =
  control.setComponent(newSpriteComponent(control))
  let sprite = control.getComponent(SpriteComponent)
  sprite.setUV(resolveAnimatedProperty[GlmVec2](self, def, control, "uv",
    proc (d: UIResolvedDef, key: string): GlmVec2 {.closure, raises: [].} = d.getAsUV(key, GlmVec2())))
  let fileSystemName = def.getAsString("texture_file_system", "")
  var fileSystem = ResourceFileSystem(0)
  if fileSystemName.len != 0:
    fileSystem = ResourceUtil.pathFromString(fileSystemName)
  sprite.setResourceLocation(ResourceLocation(path: def.getAsString("texture", ""), fileSystem: fileSystem))
  sprite.setUVSize(def.getAsUVSize("uv_size", GlmVec2()))
  sprite.setColor(self.resolveAnimatedColor(def, control, "color"))
  sprite.setNineSliceSize(def.getAsSliceSize("nineslice_size", UiSliceSize()))
  sprite.setTiled(def.getAsBool("tiled", false))
  sprite.setTiledScale(def.getAsSize("tiled_scale", GlmVec2(x: 1.0'f32, y: 1.0'f32)))
  sprite.setClipDirection(def.getAsClipDirection("clip_direction", UiClipDirection.None))
  sprite.setClipRatio(self.resolveAnimatedFloat(def, control, "clip_ratio"))
  sprite.setClipPixelPerfect(def.getAsBool("clip_pixelperfect", true))
  sprite.setPixelPerfect(def.getAsBool("pixel_perfect", true))
  sprite.setKeepRatio(def.getAsBool("keep_ratio", true))
  sprite.setZipFolder(def.getAsString("zip_folder", ""))
  sprite.setGrayscaleEnabled(def.getAsBool("grayscale", false))
  sprite.setForceReloadTexture(def.getAsBool("force_texture_reload", false))

proc populateGestureComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateGestureComponent".} =
  control.setComponent(newGestureComponent(control))
  let gesture = control.getComponent(GestureComponent)
  gesture.setTrackpadButtonId(def.getAsButtonId("gesture_tracking_button", -1))

proc populateDataBindingComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateDataBindingComponent".} =
  if def.hasValue("bindings"):
    control.setComponent(newDataBindingComponent(control))
    let component = control.getComponent(DataBindingComponent)
    let bindings = def.getValue("bindings", false)
    if isArray(bindings[]):
      for item in bindings[].items:
        if not isObject(item):
          continue
        var binding: UIResolvedDef
        construct(binding, addr self.variableStack, unsafeAddr item)
        let bindingType = binding.getAsBindingType("binding_type", BindingType.Global)
        let expression = binding.getAsPropetyEvaluation("binding_name", UiExpression(isStaticFlag: true))
        let nameOverride = binding.getAsString("binding_name_override", "")
        let collectionName = binding.getAsString("binding_collection_name", "")
        let collectionPrefix = binding.getAsString("binding_collection_prefix", "")
        let condition = binding.getAsBindingCondition("binding_condition", BindingCondition.None)
        case bindingType
        of BindingType.Global:
          component.addGlobalBinding(expression, nameOverride, condition)
        of BindingType.Collection:
          component.addCollectionBinding(collectionName, expression, nameOverride, condition)
        of BindingType.CollectionDetails:
          component.addCollectionDetailsBinding(collectionName, collectionPrefix, condition)
        of BindingType.View:

          closureScope:
            let sourceName = binding.getAsString("source_control_name", "")
            let sourceExpression = binding.getAsPropetyEvaluation("source_property_name", UiExpression(isStaticFlag: true))
            let targetName = binding.getAsString("target_property_name", "")
            let siblingScope = binding.getAsBool("resolve_sibling_scope", false)
            control.registerControlNameResolver(sourceName, NameResolutionScope(int32(siblingScope) * 2),
              proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
                let bound = owner.getComponent(DataBindingComponent)
                if bound != nil:
                  var view = target
                  bound.addViewBinding(view, sourceExpression, targetName))
        else: discard
        destruct(binding)

proc fillFactoryComponent(self: UIControlFactory, control: UIControl, def: UIResolvedDef, isChild: bool) =
  control.setComponent(newFactoryComponent(control, self))
  let factory = control.getComponent(FactoryComponent)
  factory.setFactoryIsChild(isChild)
  if not isChild:
    factory.setFactoryName(def.getAsString("name", ""))
  let controlName = def.getAsString("control_name", "")
  if controlName.len != 0:
    let controlTemplate = self.createControlTree(controlName, control.getScreenAction(), control, ChildInsertPosition(1), nil)
    control.children.setLen(0)
    factory.setControlTemplate(controlTemplate)
  else:
    let ids = def.getValue("control_ids", false)
    if isObject(ids[]):
      for (controlId, templateName) in jsonMembers(ids[]):
        factory.addControlIdToTemplateName(controlId, asString(templateName, ""))
  factory.setMaxSize(def.getAsInt("max_children_size", 0))
  if def.getAsString("insert_location", "back") == "front":
    factory.setInsertPosition(ChildInsertPosition(0))
  else:
    factory.setInsertPosition(ChildInsertPosition(1))

proc populateFactoryComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateFactoryComponent".} =
  if def.getDefType() == 4:
    if def.hasValue("control_name") or def.hasValue("control_ids"):
      self.fillFactoryComponent(control, def, true)
      return
  if def.hasValue("factory"):
    let value = def.getValue("factory", false)
    if isObject(value[]):
      var factoryDef: UIResolvedDef
      construct(factoryDef, addr self.variableStack, value)
      self.fillFactoryComponent(control, factoryDef, false)
      destruct(factoryDef)

proc populateFocusComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateFocusComponent".} =
  control.setComponent(newFocusComponent(control))
  let focus = control.getComponent(FocusComponent)
  focus.setDefaultFocusPrecedence(def.getAsInt("default_focus_precedence", 0))
  focus.setFocusEnabled(def.getAsBool("focus_enabled", false))
  focus.setFocusIdentifier(def.getAsString("focus_identifier", ""))
  focus.setFocusChangeOverride(UiCardinalDirection(2), def.getAsString("focus_change_down", ""))
  focus.setFocusChangeOverride(UiCardinalDirection(1), def.getAsString("focus_change_up", ""))
  focus.setFocusChangeOverride(UiCardinalDirection(3), def.getAsString("focus_change_left", ""))
  focus.setFocusChangeOverride(UiCardinalDirection(4), def.getAsString("focus_change_right", ""))

proc populateDebugRendererComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateDebugRendererComponent".} =
  let debug = def.getAsString("debug", "")
  if debug.len != 0:
    var color = Color(r: 1.0'f32, g: 0.0'f32, b: 0.0'f32, a: 1.0'f32)
    case debug
    of "black": color = Color(r: 0.0'f32, g: 0.0'f32, b: 0.0'f32, a: 1.0'f32)
    of "white": color = Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: 1.0'f32)
    of "gray": color = Color(r: 0.5'f32, g: 0.5'f32, b: 0.5'f32, a: 1.0'f32)
    of "red": discard
    of "blue": color = Color(r: 0.0'f32, g: 0.0'f32, b: 1.0'f32, a: 1.0'f32)
    of "green": color = Color(r: 0.0'f32, g: 1.0'f32, b: 0.0'f32, a: 1.0'f32)
    of "yellow": color = Color(r: 1.0'f32, g: 1.0'f32, b: 0.0'f32, a: 1.0'f32)
    of "purple": color = Color(r: 0.5'f32, g: 0.0'f32, b: 0.5'f32, a: 1.0'f32)
    else: discard
    control.setComponent(newDebugComponent(control))
    let component = control.getComponent(DebugComponent)
    component.setDescription("debug " & debug)
    control.setComponent(newSpriteComponent(control))
    let sprite = control.getComponent(SpriteComponent)
    sprite.setResourceLocation(ResourceLocation(path: "textures/gui/gui2", fileSystem: ResourceFileSystem(0)))
    sprite.setUV(GlmVec2(x: 253.0'f32, y: 253.0'f32))
    sprite.setUVSize(GlmVec2(x: 1.0'f32, y: 1.0'f32))
    sprite.setNineSliceSize(initUiSliceSize(1.0'f32))
    sprite.setColor(color)
    control.setAlpha(0.2'f32)

proc populateDropdownComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateDropdownComponent".} =
  control.setComponent(newDropdownComponent(control))
  let dropdown = control.getComponent(DropdownComponent)
  let dropdownName = def.getAsString("dropdown_name", "")
  self.nameRegistry[].registerName(dropdownName)
  dropdown.setDropdownNameId(self.nameRegistry[].getNameId(dropdownName))
  control.registerControlNameResolver(def.getAsString("dropdown_content_control", ""), NameResolutionScope(2),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(DropdownComponent)
      if component != nil:
        component.setDropdownContentControl(weak(target)))
  control.registerControlNameResolver(def.getAsString("dropdown_area", ""), NameResolutionScope(0),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(DropdownComponent)
      if component != nil:
        component.setDropdownAreaControl(weak(target)))

proc populateGridComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateGridComponent".} =
  var grid: GridComponent
  control.setComponent(newGridComponent(control, self))
  grid = control.getComponent(GridComponent)
  grid.setGridDimensions(def.getAsGridSize("grid_dimensions", GlmIVec2()))
  grid.setGridDimensionBinding(def.getAsString("grid_dimension_binding", ""))
  grid.setCollectionName(def.getAsString("collection_name", ""))
  grid.setGridRescalingType(def.getAsOrientation("grid_rescaling_type", UiOrientationType.None))
  grid.setGridFillDirection(def.getAsOrientation("grid_fill_direction", UiOrientationType.None))
  grid.setMaximumGridItems(def.getAsInt("maximum_grid_items", 0))
  let templateName = def.getAsString("grid_item_template", "")
  if templateName.len != 0:
    let gridTemplate = self.createControlTree(templateName, control.getScreenAction(), control, ChildInsertPosition(1), nil)
    control.children.setLen(0)
    grid.setGridItemTemplate(gridTemplate)

proc populateGridItemComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateGridItemComponent".} =
  let parent = control.getParent()
  if parent != nil:
    if parent.getComponent(GridComponent) != nil:
      control.setComponent(newGridItemComponent(control))
      let item = control.getComponent(GridItemComponent)
      item.setGridPosition(def.getAsGridSize("grid_position", GlmIVec2()))

proc populateInputComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateInputComponent".} =
  control.setComponent(newInputComponent(control))
  let input = control.getComponent(InputComponent)
  let mappings = def.getValue("button_mappings", false)
  if isArray(mappings[]):
    for item in mappings[].items:
      if isObject(item):
        var mapping: UIResolvedDef
        construct(mapping, addr self.variableStack, unsafeAddr item)
        if not mapping.isIgnored():
          let fromName = mapping.getAsString("from_button_id", "")
          let toName = mapping.getAsString("to_button_id", "")
          let typeName = mapping.getAsString("mapping_type", "")
          let scopeName = mapping.getAsString("scope", "")
          let upRight = mapping.getAsBool("button_up_right_of_first_refusal", false)
          let handleSelect = mapping.getAsBool("handle_select", true)
          let handleDeselect = mapping.getAsBool("handle_deselect", true)
          let alternateScope = mapping.getAsBool("alternate_input_scope", false)
          var mappingType = 0'i32
          if typeName != "global":
            mappingType = 1
            if typeName != "double_pressed":
              mappingType = 2
              if typeName != "pressed":
                mappingType = if typeName == "focused": 3 else: 2
          var scope = false
          if scopeName != "controller":
            scope = scopeName == "view"
          if fromName == "any":
            input.addRemappingMapping(ScreenEventScope(int32(scope)))
          elif fromName.len == 0:
            if mappingType == 2 and toName.len != 0:
              self.nameRegistry[].registerName(toName)
              input.addHoverButtonMapping(self.nameRegistry[].getNameId(toName), ScreenEventScope(int32(scope)))
          elif toName.len != 0:
            self.nameRegistry[].registerName(toName)
            let fromId = self.nameRegistry[].getNameId(fromName)
            let toId = self.nameRegistry[].getNameId(toName)
            input.addButtonMapping(fromId, toId, ButtonMappingType(mappingType), ScreenEventScope(int32(scope)), upRight, handleSelect, handleDeselect, alternateScope)
        destruct(mapping)
  input.setModal(def.getAsBool("modal", false))
  input.setInlineModal(def.getAsBool("inline_modal", false))
  input.setAlwaysListensToInput(def.getAsBool("always_listen_to_input", false))
  input.setAlwaysHandlePointer(def.getAsBool("always_handle_pointer", false))

proc populateLayoutComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateLayoutComponent".} =
  control.setComponent(newLayoutComponent(control))
  let layout = control.getComponent(LayoutComponent)
  layout.setAnchorFrom(def.getAsAnchorPoint("anchor_from", UiAnchorPoint.Center))
  layout.setAnchorTo(def.getAsAnchorPoint("anchor_to", UiAnchorPoint.Center))
  layout.setContained(def.getAsBool("contained", false))
  layout.setDraggable(def.getAsDraggable("draggable", UiDraggable.NotDraggable))
  layout.setFollowsCursor(def.getAsBool("follows_cursor", false))
  layout.setOffset(self.resolveAnimatedLayoutOffset(def, control, "offset"))
  layout.setSize(self.resolveAnimatedLayoutOffset(def, control, "size"))
  layout.setMinSize(self.resolveAnimatedLayoutOffset(def, control, "min_size"))
  layout.setMaxSize(self.resolveAnimatedLayoutOffset(def, control, "max_size"))

proc populateScrollbarComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateScrollbarComponent".} =
  control.setComponent(newScrollTrackComponent(control))

proc populateScrollbarBoxComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateScrollbarBoxComponent".} =
  control.setComponent(newScrollbarBoxComponent(control))

proc populateScrollViewComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateScrollViewComponent".} =
  control.setComponent(newScrollViewComponent(control))
  let scroll = control.getComponent(ScrollViewComponent)
  let trackButton = def.getAsString("scrollbar_track_button", "")
  let touchButton = def.getAsString("scrollbar_touch_button", "")
  let activeEvent = "scrollbar.active"
  let releasedEvent = "scrollbar.released"
  let hitBottomEvent = "scrollbar.hitBottom"
  self.nameRegistry[].registerName(trackButton)
  self.nameRegistry[].registerName(touchButton)
  self.nameRegistry[].registerName(activeEvent)
  self.nameRegistry[].registerName(releasedEvent)
  self.nameRegistry[].registerName(hitBottomEvent)
  scroll.setScrollbarActiveEventId(self.nameRegistry[].getNameId(activeEvent))
  scroll.setScrollbarReleasedEventId(self.nameRegistry[].getNameId(releasedEvent))
  scroll.setScrollbarBoxTrackButton(self.nameRegistry[].getNameId(trackButton))
  scroll.setScrollbarTouchButton(self.nameRegistry[].getNameId(touchButton))
  scroll.setScrollBarBottomEventId(self.nameRegistry[].getNameId(hitBottomEvent))
  scroll.setScrollSpeed(def.getAsFloat("scroll_speed", 1.0'f32))
  scroll.setGestureControlMode(def.getAsBool("gesture_control_enabled", false))
  scroll.setTouchMode(def.getAsBool("touch_mode", false))
  control.registerControlNameResolver(def.getAsString("scrollbar_box", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(ScrollViewComponent)
      if component != nil:
        component.setScrollBox(weak(target))

      let box = target.getComponent(ScrollbarBoxComponent)
      if box != nil:
        box.setScrollView(weak(owner.weakRef())))
  control.registerControlNameResolver(def.getAsString("scrollbar_track", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(ScrollViewComponent)
      if component != nil:
        component.setScrollTrack(weak(target))

      let track = target.getComponent(ScrollTrackComponent)
      if track != nil:
        track.setScrollView(weak(owner.weakRef())))
  control.registerControlNameResolver(def.getAsString("scroll_view_port", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(ScrollViewComponent)
      if component != nil:
        component.setScrollViewPort(weak(target)))
  control.registerControlNameResolver(def.getAsString("scroll_content", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(ScrollViewComponent)
      if component != nil:
        component.setScrollContent(weak(target)))
  control.registerControlNameResolver(def.getAsString("scroll_box_and_track_panel", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(ScrollViewComponent)
      if component != nil:
        component.setBoxAndTrackPanel(weak(target)))
  scroll.setJumpToBottomOnUpdate(def.getAsBool("jump_to_bottom_on_update", false))

proc populateSliderComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateSliderComponent".} =
  control.setComponent(newSliderComponent(control))
  let slider = control.getComponent(SliderComponent)
  let trackButton = def.getAsString("slider_track_button", "")
  self.nameRegistry[].registerName(trackButton)
  slider.setSliderBoxTrackButton(self.nameRegistry[].getNameId(trackButton))
  slider.setNumberSteps(def.getAsInt("slider_steps", 1))
  slider.setSliderDirection(def.getAsOrientation("slider_direction", UiOrientationType.Horizontal))
  slider.setSliderSpeed(def.getAsFloat("slider_speed", 0.75'f32))
  slider.setSliderTimeout(def.getAsFloat("slider_timeout", 0.25'f32))
  slider.setSliderCollectionName(def.getAsString("slider_collection_name", ""))
  let sliderName = def.getAsString("slider_name", "")
  self.nameRegistry[].registerName(sliderName)
  slider.setSliderNameId(self.nameRegistry[].getNameId(sliderName))
  control.registerControlNameResolver(def.getAsString("slider_box_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(SliderComponent)
      if component != nil:
        component.setSliderBoxControl(weak(target))

        let box = target.getComponent(SliderBoxComponent)
        if box != nil:
          box.setSliderControl(weak(component.getOwner().weakRef())))
  control.setComponent(newCustomRenderComponent(control))
  let render = control.getComponent(CustomRenderComponent)
  render.setRenderer(self.createSliderRenderer(def))

proc populateSliderBoxComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateSliderBoxComponent".} =
  control.setComponent(newSliderBoxComponent(control))
  control.registerControlNameResolver(def.getAsString("default_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let box = owner.getComponent(SliderBoxComponent)
      if box != nil:
        box.setDefaultControl(weak(target)))
  control.registerControlNameResolver(def.getAsString("hover_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let box = owner.getComponent(SliderBoxComponent)
      if box != nil:
        box.setHoverControl(weak(target)))
  control.registerControlNameResolver(def.getAsString("locked_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let box = owner.getComponent(SliderBoxComponent)
      if box != nil:
        box.setLockedControl(weak(target)))

proc populateSoundComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateSoundComponent".} =
  control.setComponent(newSoundComponent(control))
  let sound = control.getComponent(SoundComponent)
  sound.setSoundPlayer(self.soundPlayer)
  sound.setSoundName(def.getAsString("sound_name", ""))
  sound.setVolume(def.getAsFloat("sound_volume", 1.0'f32))
  sound.setPitch(def.getAsFloat("sound_pitch", 1.0'f32))

proc populateScreenComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateScreenComponent".} =
  control.setComponent(newScreenComponent(control))
  let screen = control.getComponent(ScreenComponent)
  screen.setScreenIsNotFlushable(def.getAsBool("screen_not_flushable", false))
  screen.setRenderGameBehind(def.getAsBool("render_game_behind", true))
  screen.setAbsorbsInput(def.getAsBool("absorbs_input", true))
  screen.setIsShowingMenu(def.getAsBool("is_showing_menu", true))
  screen.setIsModal(def.getAsBool("is_modal", false))
  screen.setShouldStealMouse(def.getAsBool("should_steal_mouse", false))
  screen.setLowFreqRendering(def.getAsBool("low_frequency_rendering", false))
  screen.setScreenDrawsLast(def.getAsBool("screen_draws_last", false))
  screen.setIsVRMode(def.getAsBool("vr_mode", false))
  screen.setForceRenderBelow(def.getAsBool("force_render_below", false))
  screen.setSendEvents(def.getAsBool("send_telemetry", true))
  screen.setCloseOnPlayerHurt(def.getAsBool("close_on_player_hurt", false))

proc populateStackPanelComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateStackPanelComponent".} =
  control.setComponent(newStackPanelComponent(control))
  let panel = control.getComponent(StackPanelComponent)
  panel.setOrientation(def.getAsOrientation("orientation", UiOrientationType.Vertical))

proc populateTextComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateTextComponent".} =
  control.setComponent(newTextComponent(control))
  let text = control.getComponent(TextComponent)
  text.setText(def.getAsString("text", ""))
  let color = def.getAsColor("color", cast[Color](Color.WHITE))
  text.setColor(color)
  text.setLockedColor(def.getAsColor("locked_color", color))
  text.setShadow(def.getAsBool("shadow", false))
  text.setLockedAlpha(def.getAsFloat("locked_alpha", 1.0'f32))
  text.setFontSize(def.getAsFontSize("font_size", UiFontSize.Normal))
  text.setFontScaleFactor(def.getAsFloat("font_scale_factor", 1.0'f32))
  text.setLocalize(def.getAsBool("localize", true))
  var fontIndex = 0
  let fontType = def.getValue("font_type", false)
  if isString(fontType[]):
    let fontName = asString(fontType[], "")
    if fontName != "default":
      if fontName == "rune":
        fontIndex = 1
      elif fontName == "unicode":
        fontIndex = 2
      elif fontName == "smooth":
        fontIndex = 3
  text.setFont(self.fonts[fontIndex])
  text.setAlignment(def.getAsTextAlignment("text_alignment", UiTextAlignment.Left))

proc populateTextEditComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateTextEditComponent".} =
  control.setComponent(newTextEditComponent(control))
  let edit = control.getComponent(TextEditComponent)
  edit.setFont(self.fonts[0])
  let boxName = def.getAsString("text_box_name", "")
  self.nameRegistry[].registerName(boxName)
  edit.setTextEditComponentId(self.nameRegistry[].getNameId(boxName))
  edit.setGridCollectionName(def.getAsString("text_edit_box_grid_collection_name", ""))
  edit.setConstrainedToRect(def.getAsBool("constrain_to_rect", false))
  edit.setEnabledNewline(def.getAsBool("enabled_newline", false))
  let textType = def.getAsString("text_type", "")
  if textType == "ExtendedASCII":
    edit.setTextType(TextType(0))
  elif textType == "IdentifierChars":
    edit.setTextType(TextType(1))
  elif textType == "NumberChars":
    edit.setTextType(TextType(2))
  edit.setMaxLength(uint32(def.getAsInt("max_length", 0)))
  control.registerControlNameResolver(def.getAsString("text_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(TextEditComponent)
      if component != nil:
        component.setLabelControl(weak(target)))
  control.registerControlNameResolver(def.getAsString("place_holder_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(TextEditComponent)
      if component != nil:
        component.setPlaceHolderControl(weak(target)))
  edit.setCanBeDeselected(def.getAsBool("can_be_deselected", true))

proc populateToggleComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateToggleComponent".} =
  control.setComponent(newToggleComponent(control))
  let toggle = control.getComponent(ToggleComponent)
  toggle.setRadioToggleGroup(def.getAsBool("radio_toggle_group", false))
  let toggleName = def.getAsString("toggle_name", "")
  self.nameRegistry[].registerName(toggleName)
  toggle.setToggleNameId(self.nameRegistry[].getNameId(toggleName))
  toggle.setDefaultState(def.getAsBool("toggle_default_state", false))
  toggle.setForcedGroupIndex(def.getAsInt("toggle_group_forced_index", -1))
  toggle.setDefaultGroupSelectedIndex(def.getAsInt("toggle_group_default_selected", 0))
  toggle.setToggleOnHover(def.getAsBool("toggle_on_hover", false))
  toggle.setGridCollectionName(def.getAsString("toggle_grid_collection_name", ""))
  control.registerControlNameResolver(def.getAsString("checked_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(ToggleComponent)
      if component != nil:
        component.setCheckedStateControl(weak(target)))
  control.registerControlNameResolver(def.getAsString("unchecked_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(ToggleComponent)
      if component != nil:
        component.setUncheckedStateControl(weak(target)))
  control.registerControlNameResolver(def.getAsString("checked_hover_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(ToggleComponent)
      if component != nil:
        component.setCheckedHoverStateControl(weak(target)))
  control.registerControlNameResolver(def.getAsString("unchecked_hover_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(ToggleComponent)
      if component != nil:
        component.setUncheckedHoverStateControl(weak(target)))
  control.registerControlNameResolver(def.getAsString("checked_locked_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(ToggleComponent)
      if component != nil:
        component.setCheckedLockedStateControl(weak(target)))
  control.registerControlNameResolver(def.getAsString("checked_locked_hover_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(ToggleComponent)
      if component != nil:
        component.setCheckedLockedHoverStateControl(weak(target)))
  control.registerControlNameResolver(def.getAsString("unchecked_locked_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(ToggleComponent)
      if component != nil:
        component.setUncheckedLockedStateControl(weak(target)))
  control.registerControlNameResolver(def.getAsString("unchecked_locked_hover_control", ""), NameResolutionScope(1),
    proc (owner: UIControl, target: UIControl) {.closure, raises: [].} =
      let component = owner.getComponent(ToggleComponent)
      if component != nil:
        component.setUncheckedLockedHoverStateControl(weak(target)))
  control.registerPostCreateCallback(proc (owner: UIControl) {.closure, raises: [].} =
    let component = owner.getComponent(ToggleComponent)
    if component != nil:
      component.resetDefaultState())

proc populateToggleGroupManagerComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateToggleGroupManagerComponent".} =
  if def.hasValue("toggle_manager_behavior"):
    control.setComponent(newToggleManagerComponent(control))
    let manager = control.getComponent(ToggleManagerComponent)
    manager.setBehavior(def.getAsToggleManagerBehavior("toggle_manager_behavior", ToggleManagerBehavior.Gather))
    let groups = def.getAsStringVector("toggle_manage_groups", @[])
    let registry = self.nameRegistry
    control.registerPostCreateCallback(proc (owner: UIControl) {.closure, raises: [].} =
      var ids: seq[int16]
      for name in groups:
        ids.add registry[].getNameId(name)
      let component = owner.getComponent(ToggleManagerComponent)
      if component != nil:
        component.setGroupNames(ids))

proc populateSliderGroupManagerComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateSliderGroupManagerComponent".} =
  if def.hasValue("slider_manager_behavior"):
    control.setComponent(newSliderManagerComponent(control))
    let manager = control.getComponent(SliderManagerComponent)
    manager.setBehavior(def.getAsSliderManagerBehavior("slider_manager_behavior", SliderManagerBehavior(0)))
    let groups = def.getAsStringVector("slider_manage_groups", @[])
    let registry = self.nameRegistry
    control.registerPostCreateCallback(proc (owner: UIControl) {.closure, raises: [].} =
      var ids: seq[int16]
      for name in groups:
        ids.add registry[].getNameId(name)
      let component = owner.getComponent(SliderManagerComponent)
      if component != nil:
        component.setGroupNames(ids))

proc populateAnchoredOffsetComponent(self: UIControlFactory, def: UIResolvedDef, control: UIControl) {.impl: "uicontrolfactory_populateAnchoredOffsetComponent".} =
  if def.getAsBool("use_anchored_offset", false):
    control.setComponent(newAnchoredOffsetComponent(control))

proc setName(self: UIControlFactory, control: UIControl, def: UIResolvedDef, defaultName: string) {.impl: "uicontrolfactory_setName".} =
  if def.isNamed():
    control.setName(def.getName())
  else:
    control.setName(defaultName)

proc postCreateGrid(self: UIControlFactory, control: UIControl) {.impl: "uicontrolfactory_postCreateGrid".} =
  let grid = control.getComponent(GridComponent)
  if grid != nil:
    grid.refreshGridItems()
