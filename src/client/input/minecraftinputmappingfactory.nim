import api
import clientinputactions

proc construct(self: MinecraftInputMappingFactory, a0: bool, eduMode: bool) {.impl: "minecraftinputmappingfactory_construct".} =
  self.sensitivity = 0
  let controllerType = AppPlatform.singleton().getControllerType()
  self.gamePadLayout = newGamePadRemappingLayout(controllerType, a0, eduMode, false)
  self.motionControllerLayout = newGamePadRemappingLayout(ControllerType(3), true, eduMode, true)
  self.keyboardLayout = newKeyboardRemappingLayout(a0, eduMode)
  var bedKeys, screenKeys, boatKeys, normalKeys, rideKeys: KeyboardInputMapping
  var bedMouse, screenMouse, boatMouse, normalMouse, rideMouse: MouseInputMapping
  self.createBedKeyboardAndMouseMapping(bedKeys, bedMouse)
  self.createScreenKeyboardAndMouseMapping(screenKeys, screenMouse)
  self.createBoatKeyboardAndMouseMapping(boatKeys, boatMouse)
  self.createNormalGamePlayKeyboardAndMouseMapping(normalKeys, normalMouse)
  self.createRideableKeyboardAndMouseMapping(rideKeys, rideMouse)
  var screenTouch = self.createScreenTouchMapping()
  var normalTouch = self.createNormalGamePlayTouchMapping()
  var flyingTouch = self.createFlyingTouchMapping()
  var boatTouch = self.createBoatTouchMapping()
  var minecartTouch = self.createMinecartTouchMapping()
  var bedTouch = self.createBedTouchMapping()
  var rideTouch = self.createRideableTouchMapping()
  let pad = MinecraftInputMappingFactoryMappingControllerType(0)
  let motion = MinecraftInputMappingFactoryMappingControllerType(1)
  var screenPad = self.createScreenGameControllerMapping(pad)
  var gazeMousePad = self.createGazeMouseControllerMapping(pad)
  var gazeScreenPad = self.createGazeScreenGameControllerMapping(pad)
  var boatPad = self.createBoatGameControllerMapping(pad)
  var normalPad = self.createNormalGamePlayGameControllerMapping(pad)
  var flyingPad = self.createFlyingGameControllerMapping(pad)
  var ridePad = self.createRideableGameControllerMapping(pad)
  var screenMotion = self.createScreenGameControllerMapping(motion)
  var gazeMouseMotion = self.createGazeMouseControllerMapping(motion)
  var gazeScreenMotion = self.createGazeScreenGameControllerMapping(motion)
  var boatMotion = self.createBoatGameControllerMapping(motion)
  var normalMotion = self.createNormalGamePlayGameControllerMapping(motion)
  var flyingMotion = self.createFlyingGameControllerMapping(motion)
  var rideMotion = self.createRideableGameControllerMapping(motion)
  var screenTest = self.createScreenTestAutoInputMapping()
  var normalTest = self.createNormalGamePlayTestAutoInputMapping()
  var boatTest = self.createBoatTestAutoInputMapping()
  var bedTest = TestAutoInputMapping(bindings: @[TestAutoInputBinding(name: "button.chat", action: 0x1f)])
  var screenChords = self.createScreenChordMapping()
  var normalChords = self.createNormalGamePlayChordMapping()
  var ggv = self.createGGVMapping()
  var screenDevice = self.createScreenDeviceButtonMapping()
  var normalDevice = self.createNormalGamePlayDeviceButtonMapping()
  template add(name: string, keys, mouse, touch, gamePad, motionPad, test, chords, device: untyped) =
    var m: InputMapping
    construct(m, keys, mouse, touch, gamePad, motionPad, ggv, test, chords, device)
    self.mappings.emplace(name, m)
  add("screen", screenKeys, screenMouse, screenTouch, screenPad, screenMotion, screenTest, screenChords, screenDevice)
  add("screenVRMouse", screenKeys, screenMouse, screenTouch, gazeMousePad, gazeMouseMotion, screenTest, screenChords, screenDevice)
  add("screenGazeController", screenKeys, screenMouse, screenTouch, gazeScreenPad, gazeScreenMotion, screenTest, screenChords, screenDevice)
  add("gamePlayNormal", normalKeys, normalMouse, normalTouch, normalPad, normalMotion, normalTest, normalChords, normalDevice)
  add("gamePlayFlying", normalKeys, normalMouse, flyingTouch, flyingPad, flyingMotion, normalTest, normalChords, normalDevice)
  add("gamePlayBoating", boatKeys, rideMouse, boatTouch, boatPad, boatMotion, boatTest, normalChords, normalDevice)
  add("gamePlayRiding", rideKeys, rideMouse, rideTouch, ridePad, rideMotion, boatTest, normalChords, normalDevice)
  add("screenBed", bedKeys, bedMouse, bedTouch, screenPad, screenMotion, bedTest, screenChords, screenDevice)
  add("gamePlayMinecart", rideKeys, rideMouse, minecartTouch, ridePad, rideMotion, normalTest, normalChords, normalDevice)

proc createBedKeyboardAndMouseMapping(self: MinecraftInputMappingFactory, keyboardMapping: var KeyboardInputMapping, mouseMapping: var MouseInputMapping) {.impl: "minecraftinputmappingfactory_createBedKeyboardAndMouseMapping".} =
  self.createScreenKeyboardAndMouseMapping(keyboardMapping, mouseMapping)
  self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, "button.chat", RemappingActionEnum(0x17), FocusImpact(0))
  self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, "button.console", RemappingActionEnum(0x21), FocusImpact(0))

proc createScreenKeyboardAndMouseMapping(self: MinecraftInputMappingFactory, keyboardMapping: var KeyboardInputMapping, mouseMapping: var MouseInputMapping) {.impl: "minecraftinputmappingfactory_createScreenKeyboardAndMouseMapping".} =
  keyboardMapping.keyBindings = self.createScreenKeyboardMapping().keyBindings
  mouseMapping = self.createScreenMouseMapping()
  self.addInvariantKeyboardControls(keyboardMapping, mouseMapping)
  self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, "button.menu_inventory_cancel", RemappingActionEnum(0xe), FocusImpact(0))
  self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, "button.menu_inventory_drop", RemappingActionEnum(3), FocusImpact(0))

proc createBoatKeyboardAndMouseMapping(self: MinecraftInputMappingFactory, keyboardMapping: var KeyboardInputMapping, mouseMapping: var MouseInputMapping) {.impl: "minecraftinputmappingfactory_createBoatKeyboardAndMouseMapping".} =
  self.addInvariantKeyboardControls(keyboardMapping, mouseMapping)
  self.addGameplayMouseControls(keyboardMapping, mouseMapping)
  keyboardMapping.keyBindings.add KeyboardKeyBinding(name: "button.pause", key: 0x1b, focusImpact: FocusImpact(0))
  for row in [("button.dismount", 0x10'i32), ("button.inventory", 0xe'i32), ("button.third_person_view", 0xf'i32),
      ("button.paddle_right", 0x14'i32), ("button.paddle_left", 0x13'i32), ("button.chat", 0x17'i32), ("button.console", 0x21'i32)]:
    self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, row[0], RemappingActionEnum(row[1]), FocusImpact(0))

proc createNormalGamePlayKeyboardAndMouseMapping(self: MinecraftInputMappingFactory, keyboardMapping: var KeyboardInputMapping, mouseMapping: var MouseInputMapping) {.impl: "minecraftinputmappingfactory_createNormalGamePlayKeyboardAndMouseMapping".} =
  self.createBaseNormalGamePlayKeyboardAndMouseMapping(keyboardMapping, mouseMapping)
  self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, "button.sneak", RemappingActionEnum(0x11), FocusImpact(0))

proc createRideableKeyboardAndMouseMapping(self: MinecraftInputMappingFactory, keyboardMapping: var KeyboardInputMapping, mouseMapping: var MouseInputMapping) {.impl: "minecraftinputmappingfactory_createRideableKeyboardAndMouseMapping".} =
  self.createBaseNormalGamePlayKeyboardAndMouseMapping(keyboardMapping, mouseMapping)
  self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, "button.dismount", RemappingActionEnum(0x11), FocusImpact(0))

const
  glyphScale = 0.85'f32
  sneakGlyphScale = 0.6'f32
  dimColor = [0.7529412508010864'f32, 0.7529412508010864'f32, 0.7529412508010864'f32, 0.49803924560546875'f32]
  litColor = [1'f32, 1'f32, 1'f32, 0.49803924560546875'f32]

proc colorPair(first, second: array[4, float32]): ButtonColors =
  for i in 0 ..< 4:
    result.unk0[i] = first[i]
    result.unk0[i + 4] = second[i]

proc buttonColors(): ButtonColors = colorPair(dimColor, litColor)

proc addGlyph(mapping: var TouchInputMapping, name, area, visible: string, a4, a5, a6, a7: int32, a8: bool,
    a9 = 3'i32, a10 = 1'f32, a11 = false, colors = buttonColors()) =
  mapping.glyphButtonBindings.add initTouchGlyphButtonBinding(name, area, visible, colors, a4, a5, a6, a7, a8, a9, a10, a11)

proc addDirectionButtons(mapping: var TouchInputMapping) =
  mapping.addGlyph("button.left", "binding.area.move_left", "binding.bool.true", 26, 107, 26, 26, false, a10 = glyphScale)
  mapping.addGlyph("button.right", "binding.area.move_right", "binding.bool.true", 78, 107, 26, 26, false, a10 = glyphScale)
  mapping.addGlyph("button.down", "binding.area.move_down", "binding.bool.true", 52, 107, 26, 26, false, a10 = glyphScale)

proc addDiagonalButtons(mapping: var TouchInputMapping) =
  mapping.addGlyph("button.upleft", "binding.area.move_up_left", "binding.bool.is_moving_forward", 0, 133, 26, 26, false, a10 = glyphScale)
  mapping.addGlyph("button.upright", "binding.area.move_up_right", "binding.bool.is_moving_forward", 26, 133, 26, 26, false, a10 = glyphScale)

proc addSneakButtons(mapping: var TouchInputMapping, name: string) =
  mapping.addGlyph(name, "binding.area.sneak", "binding.bool.sneaking", 218, 64, 18, 18, false, a9 = 4,
    a10 = sneakGlyphScale, colors = colorPair(dimColor, dimColor))
  mapping.addGlyph(name, "binding.area.sneak", "binding.bool.not_sneaking", 218, 82, 18, 18, false, a9 = 4,
    a10 = sneakGlyphScale, colors = colorPair(litColor, litColor))

proc addInteractTextButton(mapping: var TouchInputMapping) =
  mapping.textButtonBindings.add initTouchTextButtonBinding("button.interact", "binding.point.interact",
    "binding.bool.can_interact", "binding.string.interact_text", buttonColors(), 0, 164, 118, 20, false, 2)

proc addMobEffectsButton(mapping: var TouchInputMapping) =
  mapping.addGlyph("button.mobeffects", "binding.area.mobeffects", "binding.bool.mobeffects", 0, 0, 0, 0, false,
    a9 = 2, colors = colorPair(litColor, litColor))

proc setTurnInteract(mapping: var TouchInputMapping) =
  var binding: TouchTurnInteractBinding
  construct(binding, "button.turn_interact", "button.build_or_attack", "button.destroy_or_interact", "binding.area.turn_interact")
  mapping.turnInteractBinding = binding

proc createScreenTouchMapping(self: MinecraftInputMappingFactory): TouchInputMapping {.impl: "minecraftinputmappingfactory_createScreenTouchMapping".} =
  result = TouchInputMapping()
  result.unk2c = @["button.pointer_pressed", "button.menu_select"]

proc createNormalGamePlayTouchMapping(self: MinecraftInputMappingFactory): TouchInputMapping {.impl: "minecraftinputmappingfactory_createNormalGamePlayTouchMapping".} =
  result = TouchInputMapping()
  self.addInvariantGamePlayTouchControls(result)
  result.addDirectionButtons()
  result.addGlyph("button.up_ignore", "binding.area.move_up", "binding.bool.true", 0, 107, 26, 26, true, a10 = glyphScale)
  result.addSneakButtons("button.sneak_toggle")
  result.addDiagonalButtons()
  result.addGlyph("button.jump", "binding.area.jump", "binding.bool.show_jump_button", 104, 107, 26, 26, false)
  result.addGlyph("button.up", "binding.area.move_up_invisible", "binding.bool.true", 0, 0, 0, 0, true, a10 = glyphScale, a11 = true)
  result.addGlyph("button.hide_sneak_button", "binding.area.disable_sneak", "binding.bool.true", 0, 0, 0, 0, true)
  result.addGlyph("no_binding", "binding.area.dpad_no_turn_interact", "binding.bool.true", 0, 0, 0, 0, false)

proc createFlyingTouchMapping(self: MinecraftInputMappingFactory): TouchInputMapping {.impl: "minecraftinputmappingfactory_createFlyingTouchMapping".} =
  result = TouchInputMapping()
  self.addInvariantGamePlayTouchControls(result)
  result.addDirectionButtons()
  result.addGlyph("button.up", "binding.area.move_up", "binding.bool.true", 0, 107, 26, 26, false, a10 = glyphScale)
  result.addGlyph("button.change_flight_height", "binding.area.jump", "binding.bool.true", 104, 133, 26, 26, false)
  result.addDiagonalButtons()
  result.addGlyph("no_binding", "binding.area.dpad_no_turn_interact", "binding.bool.true", 0, 0, 0, 0, false)
  result.addGlyph("button.descend", "binding.area.descend", "binding.bool.true", 78, 133, 26, 26, false)
  result.addGlyph("button.ascend", "binding.area.ascend", "binding.bool.true", 52, 133, 26, 26, false)

proc createBoatTouchMapping(self: MinecraftInputMappingFactory): TouchInputMapping {.impl: "minecraftinputmappingfactory_createBoatTouchMapping".} =
  result = TouchInputMapping()
  result.addGlyph("button.pause", "binding.area.pause", "binding.bool.true", 200, 64, 18, 18, false)
  result.addGlyph("button.chat", "binding.area.chat", "binding.bool.true", 200, 82, 18, 18, false)
  result.textButtonBindings.add initTouchTextButtonBinding("button.dismount", "binding.point.interact",
    "binding.bool.show_boat_exit", "binding.string.boat_exit_text", buttonColors(), 0, 164, 118, 20, false, 2)
  result.addInteractTextButton()
  result.addGlyph("button.paddle_left", "binding.area.paddle_left", "binding.bool.can_paddle", 0, 107, 26, 26, false)
  result.addGlyph("button.paddle_right", "binding.area.paddle_right", "binding.bool.can_paddle", 0, 107, 26, 26, false)
  result.addGlyph("no_binding", "binding.area.paddle_left_border", "binding.bool.can_paddle", 0, 0, 0, 0, false)
  result.addGlyph("no_binding", "binding.area.paddle_right_border", "binding.bool.can_paddle", 0, 0, 0, 0, false)
  result.addMobEffectsButton()
  result.setTurnInteract()
  result.unk2c = @["button.pointer_pressed", "button.menu_select"]

proc createMinecartTouchMapping(self: MinecraftInputMappingFactory): TouchInputMapping {.impl: "minecraftinputmappingfactory_createMinecartTouchMapping".} =
  result = TouchInputMapping()
  self.addInvariantGamePlayTouchControls(result)
  result.addGlyph("button.up_ignore", "binding.area.move_up", "binding.bool.true", 0, 107, 26, 26, true, a10 = glyphScale)
  result.addGlyph("button.jump", "binding.area.jump", "binding.bool.show_jump_button", 104, 107, 26, 26, false)
  result.addGlyph("button.up", "binding.area.move_up_invisible", "binding.bool.true", 0, 0, 0, 0, true, a10 = glyphScale, a11 = true)
  result.addGlyph("button.hide_jump_button", "binding.area.disable_jump", "binding.bool.true", 0, 0, 0, 0, true)
  result.addGlyph("no_binding", "binding.area.dpad_no_turn_interact", "binding.bool.true", 0, 0, 0, 0, false)

proc createBedTouchMapping(self: MinecraftInputMappingFactory): TouchInputMapping {.impl: "minecraftinputmappingfactory_createBedTouchMapping".} =
  result = TouchInputMapping()
  result.addGlyph("button.chat", "binding.area.chat", "binding.bool.true", 200, 82, 18, 18, false)
  result.unk2c = @["button.pointer_pressed", "button.menu_select"]

proc createRideableTouchMapping(self: MinecraftInputMappingFactory): TouchInputMapping {.impl: "minecraftinputmappingfactory_createRideableTouchMapping".} =
  result = TouchInputMapping()
  self.addInvariantGamePlayTouchControls(result)
  result.addDirectionButtons()
  result.addGlyph("button.up_ignore", "binding.area.move_up", "binding.bool.true", 0, 107, 26, 26, true, a10 = glyphScale)
  result.addSneakButtons("button.dismount")
  result.addDiagonalButtons()
  result.addGlyph("button.jump", "binding.area.jump", "binding.bool.show_jump_button", 104, 107, 26, 26, false)
  result.addGlyph("button.up", "binding.area.move_up_invisible", "binding.bool.true", 0, 0, 0, 0, true, a10 = glyphScale, a11 = true)
  result.addGlyph("button.hide_jump_button", "binding.area.disable_jump", "binding.bool.true", 0, 0, 0, 0, true)
  result.addGlyph("no_binding", "binding.area.dpad_no_turn_interact", "binding.bool.true", 0, 0, 0, 0, false)

proc createScreenGameControllerMapping(self: MinecraftInputMappingFactory, controllerType: MinecraftInputMappingFactoryMappingControllerType): GameControllerInputMapping {.impl: "minecraftinputmappingfactory_createScreenGameControllerMapping".} =
  for row in [("button.menu_ok", 0'i32), ("button.menu_cancel", 1'i32), ("button.menu_clear", 2'i32),
      ("button.controller_select", 2'i32), ("button.controller_secondary_select", 3'i32), ("button.menu_vr_realign", 2'i32),
      ("button.menu_up", 4'i32), ("button.menu_down", 5'i32), ("button.menu_left", 6'i32), ("button.menu_right", 7'i32),
      ("button.menu_cancel", 0xd'i32)]:
    result.buttonBindings.add GameControllerButtonBinding(name: row[0], button: row[1])
  result.stickBindings.add GameControllerStickBinding(directionId: DirectionId(0), stick: 0, invertX: false, invertY: false)
  result.stickBindings.add GameControllerStickBinding(directionId: DirectionId(1), stick: 1, invertX: false, invertY: false)
  if int32(controllerType) == 0:
    for row in [("button.inventory_left", 10'i32), ("button.menu_tab_left", 10'i32), ("button.inventory_right", 0xb'i32),
        ("button.menu_tab_right", 0xb'i32), ("button.menu_select", 0xe'i32)]:
      result.buttonBindings.add GameControllerButtonBinding(name: row[0], button: row[1])
  else:
    result.buttonBindings.add GameControllerButtonBinding(name: "button.inventory_left", button: 10)
    result.buttonBindings.add GameControllerButtonBinding(name: "button.menu_tab_left", button: 10)
    for row in [("button.inventory_right", 0'i32), ("button.menu_tab_right", 0'i32), ("button.menu_select", 1'i32),
        ("button.pointer_pressed", 1'i32)]:
      result.triggerBindings.add GameControllerTriggerBinding(name: row[0], trigger: row[1], threshold: 0.5'f32)
    result.buttonBindings.add GameControllerButtonBinding(name: "button.controller_secondary_select", button: 9)
    result.buttonBindings.add GameControllerButtonBinding(name: "button.controller_select", button: 0xb)
  self.bindActionToGamePadOrMotionControllerInput(result, "button.interactwithtoast", RemappingActionEnum(0x20), controllerType, -1.0'f32)
  result.turnStick = 1

proc createGazeMouseControllerMapping(self: MinecraftInputMappingFactory, controllerType: MinecraftInputMappingFactoryMappingControllerType): GameControllerInputMapping {.impl: "minecraftinputmappingfactory_createGazeMouseControllerMapping".} =
  result = self.createScreenGameControllerMapping(controllerType)
  result.stickButtonBindings.add GameControllerStickButtonBinding(unk0: 0, stick: 0, name: "button.switch_to_controller", flag: true)
  let name = if int32(controllerType) == 0: "button.switch_to_controller" else: "button.switch_to_vr_controller"
  for button in 4'i32 .. 7'i32:
    result.buttonBindings.add GameControllerButtonBinding(name: name, button: button, unk8: true)

proc createGazeScreenGameControllerMapping(self: MinecraftInputMappingFactory, controllerType: MinecraftInputMappingFactoryMappingControllerType): GameControllerInputMapping {.impl: "minecraftinputmappingfactory_createGazeScreenGameControllerMapping".} =
  for row in [("button.menu_select", 0'i32), ("button.pointer_pressed", 0'i32), ("button.menu_cancel", 1'i32),
      ("button.menu_clear", 2'i32), ("button.controller_select", 2'i32), ("button.controller_secondary_select", 3'i32),
      ("button.menu_vr_realign", 2'i32)]:
    result.buttonBindings.add GameControllerButtonBinding(name: row[0], button: row[1])
  for row in [("button.menu_up", 4'i32), ("button.menu_down", 5'i32), ("button.menu_left", 6'i32), ("button.menu_right", 7'i32)]:
    result.buttonBindings.add GameControllerButtonBinding(name: row[0], button: row[1], unk8: true)
  result.buttonBindings.add GameControllerButtonBinding(name: "button.menu_cancel", button: 0xd)
  if int32(controllerType) == 0:
    for row in [("button.inventory_left", 10'i32), ("button.inventory_right", 0xb'i32), ("button.menu_tab_left", 10'i32),
        ("button.menu_tab_right", 0xb'i32), ("button.menu_select", 0xe'i32), ("button.pointer_pressed", 0xe'i32)]:
      result.buttonBindings.add GameControllerButtonBinding(name: row[0], button: row[1])
    result.stickButtonBindings.add GameControllerStickButtonBinding(unk0: 0, stick: 0, name: "button.switch_to_controller", flag: true)
  else:
    result.stickButtonBindings.add GameControllerStickButtonBinding(unk0: 0, stick: 0, name: "button.switch_to_vr_controller", flag: true)
    result.triggerBindings.add GameControllerTriggerBinding(name: "button.menu_select", trigger: 1, threshold: 0.5'f32)
    result.triggerBindings.add GameControllerTriggerBinding(name: "button.pointer_pressed", trigger: 1, threshold: 0.5'f32)
    result.buttonBindings.add GameControllerButtonBinding(name: "button.controller_secondary_select", button: 9)
    result.buttonBindings.add GameControllerButtonBinding(name: "button.menu_tab_left", button: 10)
    result.triggerBindings.add GameControllerTriggerBinding(name: "button.menu_tab_right", trigger: 0, threshold: 0.5'f32)
    result.buttonBindings.add GameControllerButtonBinding(name: "button.inventory_left", button: 10)
    result.triggerBindings.add GameControllerTriggerBinding(name: "button.inventory_right", trigger: 0, threshold: 0.5'f32)
    result.buttonBindings.add GameControllerButtonBinding(name: "button.controller_select", button: 0xb)
  result.stickBindings.add GameControllerStickBinding(directionId: DirectionId(1), stick: 1, invertX: false, invertY: false)
  result.turnStick = 1

proc createBoatGameControllerMapping(self: MinecraftInputMappingFactory, controllerType: MinecraftInputMappingFactoryMappingControllerType): GameControllerInputMapping {.impl: "minecraftinputmappingfactory_createBoatGameControllerMapping".} =
  self.addInvariantGamePlayGameControllerControls(result, controllerType)
  self.bindActionToGamePadOrMotionControllerInput(result, "button.dismount", RemappingActionEnum(0x10), controllerType, -1.0'f32)

proc createNormalGamePlayGameControllerMapping(self: MinecraftInputMappingFactory, controllerType: MinecraftInputMappingFactoryMappingControllerType): GameControllerInputMapping {.impl: "minecraftinputmappingfactory_createNormalGamePlayGameControllerMapping".} =
  self.addSharedGamePlayGameControllerControls(result, controllerType)
  self.bindActionToGamePadOrMotionControllerInput(result, "button.sneak_toggle", RemappingActionEnum(0x11), controllerType, -1.0'f32)
  self.bindActionToGamePadOrMotionControllerInput(result, "button.sneak_toggle", RemappingActionEnum(0x1d), controllerType, -1.0'f32)

proc createFlyingGameControllerMapping(self: MinecraftInputMappingFactory, controllerType: MinecraftInputMappingFactoryMappingControllerType): GameControllerInputMapping {.impl: "minecraftinputmappingfactory_createFlyingGameControllerMapping".} =
  self.addSharedGamePlayGameControllerControls(result, controllerType)
  self.bindActionToGamePadOrMotionControllerInput(result, "button.sneak", RemappingActionEnum(0x11), controllerType, -1.0'f32)
  self.bindActionToGamePadOrMotionControllerInput(result, "button.fly_down_slow", RemappingActionEnum(0x1d), controllerType, -1.0'f32)
  self.bindActionToGamePadOrMotionControllerInput(result, "button.fly_up_slow", RemappingActionEnum(0x1c), controllerType, -1.0'f32)

proc createRideableGameControllerMapping(self: MinecraftInputMappingFactory, controllerType: MinecraftInputMappingFactoryMappingControllerType): GameControllerInputMapping {.impl: "minecraftinputmappingfactory_createRideableGameControllerMapping".} =
  self.addSharedGamePlayGameControllerControls(result, controllerType)
  self.bindActionToGamePadOrMotionControllerInput(result, "button.dismount", RemappingActionEnum(0x11), controllerType, -1.0'f32)
  self.bindActionToGamePadOrMotionControllerInput(result, "button.dismount", RemappingActionEnum(0x1d), controllerType, -1.0'f32)

proc createScreenTestAutoInputMapping(self: MinecraftInputMappingFactory): TestAutoInputMapping {.impl: "minecraftinputmappingfactory_createScreenTestAutoInputMapping".} =
  for row in [("button.menu_ok", 0x68'i32), ("button.menu_cancel", 0x69'i32), ("button.menu_up", 100'i32),
      ("button.menu_down", 0x65'i32), ("button.menu_left", 0x66'i32), ("button.menu_right", 0x67'i32),
      ("button.menu_inventory_cancel", 0x6b'i32), ("button.menu_inventory_drop", 0x6a'i32)]:
    result.bindings.add TestAutoInputBinding(name: row[0], action: row[1])

proc createNormalGamePlayTestAutoInputMapping(self: MinecraftInputMappingFactory): TestAutoInputMapping {.impl: "minecraftinputmappingfactory_createNormalGamePlayTestAutoInputMapping".} =
  for row in [("button.down", 4'i32), ("button.right", 2'i32), ("button.up", 3'i32), ("button.left", 1'i32),
      ("button.ascend", 5'i32), ("button.descend", 6'i32), ("button.sneak", 10'i32), ("button.jump", 0xb'i32),
      ("button.sprint", 0xc'i32), ("button.mobeffects", 0x14'i32), ("button.drop", 0x15'i32), ("button.inventory", 0x16'i32),
      ("button.build_or_interact", 0x17'i32), ("button.destroy_or_attack", 0x18'i32), ("button.pause", 0x1e'i32),
      ("button.chat", 0x1f'i32), ("button.slot1", 0x33'i32), ("button.slot2", 0x34'i32), ("button.slot3", 0x35'i32),
      ("button.slot4", 0x36'i32), ("button.slot5", 0x37'i32), ("button.slot6", 0x38'i32), ("button.slot7", 0x39'i32),
      ("button.slot8", 0x3a'i32), ("button.slot9", 0x3b'i32), ("button.slot0", 0x32'i32)]:
    result.bindings.add TestAutoInputBinding(name: row[0], action: row[1])

proc createBoatTestAutoInputMapping(self: MinecraftInputMappingFactory): TestAutoInputMapping {.impl: "minecraftinputmappingfactory_createBoatTestAutoInputMapping".} =
  for row in [("button.pause", 0x1e'i32), ("button.dismount", 0xe'i32), ("button.inventory", 0x16'i32),
      ("button.third_person_view", 0x21'i32), ("button.chat", 0x1f'i32), ("button.console", 0x20'i32),
      ("button.paddle_left", 7'i32), ("button.paddle_right", 8'i32)]:
    result.bindings.add TestAutoInputBinding(name: row[0], action: row[1])

proc createBedTestAutoInputMapping(self: MinecraftInputMappingFactory): TestAutoInputMapping {.impl: "minecraftinputmappingfactory_createBedTestAutoInputMapping".} =
  result.bindings.add TestAutoInputBinding(name: "button.chat", action: 0x1f)

proc createScreenChordMapping(self: MinecraftInputMappingFactory): seq[ChordButtonMapping] {.impl: "minecraftinputmappingfactory_createScreenChordMapping".} =
  self.addInvariantChordControls(result)
  result.add ChordButtonMapping(name: "button.menu_auto_place", buttons: @["button.shift", "button.menu_select"])
  result.add ChordButtonMapping(name: "button.menu_auto_place", buttons: @["button.shift", "button.menu_secondary_select"])
  result.add ChordButtonMapping(name: "button.menu_inventory_drop_all", buttons: @["button.control", "button.menu_inventory_drop"])
  result.add ChordButtonMapping(name: "button.menu_autocomplete_back", buttons: @["button.shift", "button.menu_autocomplete"])

proc createNormalGamePlayChordMapping(self: MinecraftInputMappingFactory): seq[ChordButtonMapping] {.impl: "minecraftinputmappingfactory_createNormalGamePlayChordMapping".} =
  self.addInvariantChordControls(result)
  result.add ChordButtonMapping(name: "button.decrease_render_distance", buttons: @["button.debug", "button.render_distance"])
  result.add ChordButtonMapping(name: "button.increase_render_distance", buttons: @["button.shift", "button.debug", "button.render_distance"])
  result.add ChordButtonMapping(name: "button.show_chunk_map", buttons: @["button.debug", "button.debug_show_chunk_map"])
  result.add ChordButtonMapping(name: "button.show_worker_threads", buttons: @["button.debug", "button.debug_show_worker_threads"])
  result.add ChordButtonMapping(name: "button.show_render_chunks", buttons: @["button.debug", "button.debug_show_render_chunks"])
  result.add ChordButtonMapping(name: "button.show_debug_textures", buttons: @["button.debug", "button.debug_show_debug_textures"])
  result.add ChordButtonMapping(name: "button.hotbar_drop_all", buttons: @["button.control", "button.drop"])
  result.add ChordButtonMapping(name: "button.texel_aa", buttons: @["button.control", "button.debug_texel_aa"])
  result.add ChordButtonMapping(name: "button.enable_text_to_speech", buttons: @["button.control", "button.text_to_speech"])
  result.add ChordButtonMapping(name: "button.creative_select_with_data", buttons: @["button.control", "button.creative_select"])

proc createGGVMapping(self: MinecraftInputMappingFactory): GGVInputMapping {.impl: "minecraftinputmappingfactory_createGGVMapping".} =
  for row in [("gaze.rawPosition", 0'i32), ("gaze.rawDirection", 1'i32), ("gaze.holoscreenPosition", 4'i32),
      ("gaze.holoscreenDirection", 5'i32), ("gaze.holoviewerPosition", 6'i32), ("gaze.holoviewerDirection", 7'i32)]:
    result.vectorBindings.add GGVectorBinding(name: row[0], event: row[1])
  for row in [("hand1.worldPosition", 8'i32), ("hand1.worldDeltaPos", 9'i32), ("hand2.worldPosition", 10'i32),
      ("hand2.worldDeltaPos", 0xb'i32)]:
    result.unkc.add GGVectorBinding(name: row[0], event: row[1])
  for row in [("hand1.fingerPressed", 0xf'i32), ("hand1.fingerReleased", 0x10'i32), ("hand1.detected", 0xd'i32),
      ("hand1.lost", 0xe'i32), ("hand1.tap", 0x11'i32), ("hand1.circle", 0x12'i32), ("hand1.swipeLeft", 0x13'i32),
      ("hand1.swipeRight", 0x14'i32)]:
    result.eventBindings.add GGVEventBinding(name: row[0], event: row[1])

proc createScreenDeviceButtonMapping(self: MinecraftInputMappingFactory): seq[DeviceButtonMapping] {.impl: "minecraftinputmappingfactory_createScreenDeviceButtonMapping".} =
  result.add DeviceButtonMapping(name: "button.menu_cancel", button: 0)

proc createNormalGamePlayDeviceButtonMapping(self: MinecraftInputMappingFactory): seq[DeviceButtonMapping] {.impl: "minecraftinputmappingfactory_createNormalGamePlayDeviceButtonMapping".} =
  result.add DeviceButtonMapping(name: "button.pause", button: 0)

proc destruct(self: MinecraftInputMappingFactory) {.impl: "minecraftinputmappingfactory_destruct".} =
  self.activeMappings.clear()
  self.mappings.clear()
  self.gamePadLayout = nil
  self.motionControllerLayout = nil
  self.keyboardLayout = nil

proc registerNames(self: MinecraftInputMappingFactory, registry: var NameRegistry) {.impl: "minecraftinputmappingfactory_registerNames".} =
  for mapping in self.mappings.values:
    mapping.registerNames(registry)

proc getMapping(self: MinecraftInputMappingFactory, name: string): ptr InputMapping {.impl: "minecraftinputmappingfactory_getMapping".} =
  self.activateMapping(name)
  let m = self.activeMappings.getOrDefault(name)
  if m == nil:
    return nil
  addr m[]

proc activateMapping(self: MinecraftInputMappingFactory, name: string) {.impl: "minecraftinputmappingfactory_activateMapping".} =
  if name in self.activeMappings:
    return
  if name notin self.mappings:
    return
  var m: ref InputMapping
  new(m)
  m[] = self.mappings.getOrDefault(name)
  self.activeMappings.emplace(name, m)
  if name != "screen":
    m.mouseMapping.invertY = self.invertYAxis
    self.configureGameControllerMapping(m.gamePadMapping)
    self.configureGameControllerMapping(m.motionControllerMapping)
    if m.touchMapping.turnInteractBinding.unk0.len != 0 and m.touchMapping.turnInteractBinding.unk4.len != 0 and
        m.touchMapping.turnInteractBinding.unk8.len != 0 and m.touchMapping.turnInteractBinding.unkc.len != 0:
      m.touchMapping.unk38 = self.invertYAxis
      m.touchMapping.turnInteractBinding.unk10 = self.sensitivity

proc onConfigChanged(self: MinecraftInputMappingFactory, config: Config) {.impl: "minecraftinputmappingfactory_onConfigChanged".} =
  self.activeMappings.clear()
  let mode = config.getMinecraftGame().getCurrentInputMode()
  self.invertYAxis = config.getOptions().getInvertYMouse(mode)
  self.sensitivity = config.getOptions().getSensitivity(mode)
  let pad = config.getOptions().getGamePadRemappingByType(AppPlatform.singleton().getControllerType())
  self.gamePadLayout.keymappings = pad.keymappings
  self.gamePadLayout.defaultKeymappings = pad.defaultKeymappings
  self.gamePadLayout.controllerType = pad.controllerType
  let motion = Options.getMotionControllerRemapping()
  self.motionControllerLayout.keymappings = motion.keymappings
  self.motionControllerLayout.defaultKeymappings = motion.defaultKeymappings
  self.motionControllerLayout.controllerType = motion.controllerType
  let keys = Options.getKeyboardRemapping()
  self.keyboardLayout.keymappings = keys.keymappings
  self.keyboardLayout.defaultKeymappings = keys.defaultKeymappings
  self.updateGameControllerControls()
  self.updateKeyboardAndMouseControls()

proc updateGameControllerControls(self: MinecraftInputMappingFactory) {.impl: "minecraftinputmappingfactory_updateGameControllerControls".} =
  for index in 0'i32 .. 1'i32:
    let kind = MinecraftInputMappingFactoryMappingControllerType(index)
    var boat = self.createBoatGameControllerMapping(kind)
    var normal = self.createNormalGamePlayGameControllerMapping(kind)
    var flying = self.createFlyingGameControllerMapping(kind)
    var ride = self.createRideableGameControllerMapping(kind)
    let gaze = self.createGazeScreenGameControllerMapping(kind)
    if index == 0:
      self.configureGameControllerMapping(boat)
      self.configureGameControllerMapping(normal)
      self.configureGameControllerMapping(flying)
      self.configureGameControllerMapping(ride)
    template apply(name: string, source: GameControllerInputMapping) =
      let target = self.getMapping(name)
      if index == 0:
        target.gamePadMapping = source
      else:
        target.motionControllerMapping = source
    apply("gamePlayNormal", normal)
    apply("gamePlayFlying", flying)
    apply("gamePlayBoating", boat)
    apply("gamePlayRiding", ride)
    apply("screenGazeController", gaze)

proc updateKeyboardAndMouseControls(self: MinecraftInputMappingFactory) {.impl: "minecraftinputmappingfactory_updateKeyboardAndMouseControls".} =
  var bedKeys, screenKeys, boatKeys, normalKeys, rideKeys: KeyboardInputMapping
  var bedMouse, screenMouse, boatMouse, normalMouse, rideMouse: MouseInputMapping
  self.createBedKeyboardAndMouseMapping(bedKeys, bedMouse)
  self.createScreenKeyboardAndMouseMapping(screenKeys, screenMouse)
  self.createBoatKeyboardAndMouseMapping(boatKeys, boatMouse)
  self.createNormalGamePlayKeyboardAndMouseMapping(normalKeys, normalMouse)
  self.createRideableKeyboardAndMouseMapping(rideKeys, rideMouse)
  template apply(name: string, keys: KeyboardInputMapping, mouse: MouseInputMapping) =
    let target = self.getMapping(name)
    target.keyboardMapping = keys
    target.mouseMapping = mouse
  apply("screen", screenKeys, screenMouse)
  apply("gamePlayNormal", normalKeys, normalMouse)
  apply("gamePlayFlying", normalKeys, normalMouse)
  apply("gamePlayRiding", rideKeys, rideMouse)
  apply("gamePlayBoating", boatKeys, boatMouse)
  apply("screenBed", bedKeys, bedMouse)
  apply("gamePlayMinecart", rideKeys, rideMouse)

proc configureGameControllerMapping(self: MinecraftInputMappingFactory, mapping: var GameControllerInputMapping) {.impl: "minecraftinputmappingfactory_configureGameControllerMapping".} =
  for b in mapping.stickBindings.mitems:
    if b.stick == 1:
      b.invertY = self.invertYAxis

proc createScreenKeyboardMapping(self: MinecraftInputMappingFactory): KeyboardInputMapping {.impl: "minecraftinputmappingfactory_createScreenKeyboardMapping".} =
  for row in [("button.menu_ok", 0xd'i32, 1'i32), ("button.menu_cancel", 0x1b'i32, 0'i32), ("button.menu_up", 0x26'i32, 1'i32),
      ("button.menu_down", 0x28'i32, 1'i32), ("button.menu_left", 0x25'i32, 1'i32), ("button.menu_right", 0x27'i32, 1'i32),
      ("button.menu_right", 9'i32, 1'i32), ("button.menu_autocomplete", 9'i32, 0'i32), ("button.menu_textedit_up", 0x26'i32, 0'i32),
      ("button.menu_textedit_down", 0x28'i32, 0'i32), ("button.menu_textcursorleft", 0x25'i32, 0'i32),
      ("button.menu_textcursorright", 0x27'i32, 0'i32), ("button.dev_console", 0xc0'i32, 0'i32)]:
    result.keyBindings.add KeyboardKeyBinding(name: row[0], key: row[1], focusImpact: FocusImpact(row[2]))

proc createScreenMouseMapping(self: MinecraftInputMappingFactory): MouseInputMapping {.impl: "minecraftinputmappingfactory_createScreenMouseMapping".} =
  result.buttonBindings.add MouseButtonBinding(name: "button.pointer_pressed", button: 1)
  result.buttonBindings.add MouseButtonBinding(name: "button.menu_select", button: 1)
  result.buttonBindings.add MouseButtonBinding(name: "button.menu_secondary_select", button: 2)

proc addInvariantGamePlayTouchControls(self: MinecraftInputMappingFactory, mapping: var TouchInputMapping) {.impl: "minecraftinputmappingfactory_addInvariantGamePlayTouchControls".} =
  mapping.addGlyph("button.pause", "binding.area.pause", "binding.bool.true", 200, 64, 18, 18, false, a9 = 2)
  mapping.addGlyph("button.chat", "binding.area.chat", "binding.bool.true", 200, 82, 18, 18, false, a9 = 2)
  mapping.addInteractTextButton()
  mapping.addMobEffectsButton()
  mapping.setTurnInteract()
  mapping.unk2c = @["button.pointer_pressed", "button.menu_select"]

proc bindActionToGamePadOrMotionControllerInput(self: MinecraftInputMappingFactory, mapping: var GameControllerInputMapping, name: string, action: RemappingActionEnum, controllerType: MinecraftInputMappingFactoryMappingControllerType, threshold: float32) {.impl: "minecraftinputmappingfactory_bindActionToGamePadOrMotionControllerInput".} =
  if controllerType.int32 != 0:
    self.bindActionToGameControllerInput(mapping, self.motionControllerLayout, name, action, threshold)
  else:
    self.bindActionToGameControllerInput(mapping, self.gamePadLayout, name, action, threshold)

proc addInvariantGameControllerControls(self: MinecraftInputMappingFactory, mapping: var GameControllerInputMapping) {.impl: "minecraftinputmappingfactory_addInvariantGameControllerControls".} =
  discard

proc addInvariantGamePlayGameControllerControls(self: MinecraftInputMappingFactory, mapping: var GameControllerInputMapping, controllerType: MinecraftInputMappingFactoryMappingControllerType) {.impl: "minecraftinputmappingfactory_addInvariantGamePlayGameControllerControls".} =
  for row in [("button.inventory", 0xe'i32), ("button.inventory_left", 0x19'i32), ("button.inventory_right", 0x1a'i32),
      ("button.third_person_view", 0xf'i32), ("button.pause", 0x1b'i32), ("button.chat", 0x17'i32),
      ("button.toggle_livingroom", 0x1f'i32), ("button.mobeffects", 0x1e'i32), ("button.build_or_interact", 2'i32),
      ("button.destroy_or_attack", 0'i32)]:
    self.bindActionToGamePadOrMotionControllerInput(mapping, row[0], RemappingActionEnum(row[1]), controllerType, -1.0'f32)
  self.bindActionToGamePadOrMotionControllerInput(mapping, "button.stick_cursor", RemappingActionEnum(0), controllerType, 0.95'f32)
  for row in [("button.up", 0x16'i32), ("button.down", 0x15'i32), ("button.left", 0x13'i32), ("button.right", 0x14'i32),
      ("button.interactwithtoast", 0x20'i32), ("button.creative_select", 1'i32)]:
    self.bindActionToGamePadOrMotionControllerInput(mapping, row[0], RemappingActionEnum(row[1]), controllerType, -1.0'f32)
  mapping.stickBindings.add GameControllerStickBinding(directionId: DirectionId(0), stick: 0, invertX: true, invertY: false)
  mapping.stickBindings.add GameControllerStickBinding(directionId: DirectionId(1), stick: 1, invertX: false, invertY: false)
  mapping.turnStick = 1
  if int32(controllerType) == 1:
    mapping.triggerBindings.add GameControllerTriggerBinding(name: "button.menu_select", trigger: 1, threshold: 0.5'f32)
    mapping.triggerBindings.add GameControllerTriggerBinding(name: "button.pointer_pressed", trigger: 1, threshold: 0.5'f32)

proc addSharedGamePlayGameControllerControls(self: MinecraftInputMappingFactory, mapping: var GameControllerInputMapping, controllerType: MinecraftInputMappingFactoryMappingControllerType) {.impl: "minecraftinputmappingfactory_addSharedGamePlayGameControllerControls".} =
  self.addInvariantGamePlayGameControllerControls(mapping, controllerType)
  for row in [("button.jump", 0x10'i32), ("button.drop", 3'i32), ("button.open_crafting", 0x18'i32)]:
    self.bindActionToGamePadOrMotionControllerInput(mapping, row[0], RemappingActionEnum(row[1]), controllerType, -1.0'f32)

proc addInvariantChordControls(self: MinecraftInputMappingFactory, mappings: var seq[ChordButtonMapping]) {.impl: "minecraftinputmappingfactory_addInvariantChordControls".} =
  mappings.add ChordButtonMapping(name: "button.reload_resource_packs", buttons: @["button.debug", "button.chat"])

proc addInvariantKeyboardControls(self: MinecraftInputMappingFactory, keyboardMapping: var KeyboardInputMapping, mouseMapping: var MouseInputMapping) {.impl: "minecraftinputmappingfactory_addInvariantKeyboardControls".} =
  for slot in 1'i32 .. 9'i32:
    self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, "button.slot" & $slot, RemappingActionEnum(3 + slot), FocusImpact(0))
  self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, "button.slot0", RemappingActionEnum(0xd), FocusImpact(0))
  keyboardMapping.keyBindings.add KeyboardKeyBinding(name: "button.shift", key: 0x10, focusImpact: FocusImpact(0))
  keyboardMapping.keyBindings.add KeyboardKeyBinding(name: "button.control", key: 0x11, focusImpact: FocusImpact(0))
  self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, "button.mobeffects", RemappingActionEnum(0x1e), FocusImpact(0))
  keyboardMapping.keyBindings.add KeyboardKeyBinding(name: "button.toggle_livingroom", key: 0x43, focusImpact: FocusImpact(0))
  keyboardMapping.keyBindings.add KeyboardKeyBinding(name: "button.menu_vr_realign", key: 0x4e, focusImpact: FocusImpact(0))
  self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, "button.chat", RemappingActionEnum(0x17), FocusImpact(0))
  keyboardMapping.keyBindings.add KeyboardKeyBinding(name: "button.text_to_speech", key: 0x42, focusImpact: FocusImpact(0))

proc bindActionToKeyboardAndMouseInput(self: MinecraftInputMappingFactory, keyboardMapping: var KeyboardInputMapping, mouseMapping: var MouseInputMapping, name: string, action: RemappingActionEnum, focusImpact: FocusImpact) {.impl: "minecraftinputmappingfactory_bindActionToKeyboardAndMouseInput".} =
  if not hasRemappingAction(int32(action)):
    return
  let keymapping = self.keyboardLayout.getKeymappingByAction(remappingActionName(int32(action)))
  for key in keymapping.getKeys():
    let code = KeyboardRemappingLayout_getAdjustedKey(self.keyboardLayout, key)
    if keymapping.isAssigned():
      if not keymapping.isAltKey():
        keyboardMapping.keyBindings.add KeyboardKeyBinding(name: name, key: code, focusImpact: focusImpact)
      else:
        mouseMapping.buttonBindings.add MouseButtonBinding(name: name, button: code)

proc createBaseNormalGamePlayKeyboardAndMouseMapping(self: MinecraftInputMappingFactory, keyboardMapping: var KeyboardInputMapping, mouseMapping: var MouseInputMapping) {.impl: "minecraftinputmappingfactory_createBaseNormalGamePlayKeyboardAndMouseMapping".} =
  self.addInvariantKeyboardControls(keyboardMapping, mouseMapping)
  self.addGameplayMouseControls(keyboardMapping, mouseMapping)
  for row in [("button.mobeffects", 0x1e'i32, 0'i32), ("button.drop", 3'i32, 0'i32), ("button.inventory", 0xe'i32, 0'i32),
      ("button.chat", 0x17'i32, 0'i32), ("button.console", 0x21'i32, 0'i32), ("button.jump", 0x10'i32, 0'i32),
      ("button.sprint", 0x12'i32, 0'i32), ("button.left", 0x13'i32, 1'i32), ("button.up", 0x16'i32, 1'i32),
      ("button.down", 0x15'i32, 1'i32), ("button.right", 0x14'i32, 1'i32), ("button.third_person_view", 0xf'i32, 0'i32)]:
    self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, row[0], RemappingActionEnum(row[1]), FocusImpact(row[2]))
  keyboardMapping.keyBindings.add KeyboardKeyBinding(name: "button.pause", key: 0x1b, focusImpact: FocusImpact(0))
  when not defined(android):
    keyboardMapping.keyBindings.add KeyboardKeyBinding(name: "button.render_debug", key: 0x72, focusImpact: FocusImpact(0))
  keyboardMapping.keyBindings.add KeyboardKeyBinding(name: "button.hide_gui", key: 0x70, focusImpact: FocusImpact(0))

proc addGameplayMouseControls(self: MinecraftInputMappingFactory, keyboardMapping: var KeyboardInputMapping, mouseMapping: var MouseInputMapping) {.impl: "minecraftinputmappingfactory_addGameplayMouseControls".} =
  self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, "button.destroy_or_attack", RemappingActionEnum(0), FocusImpact(0))
  self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, "button.build_or_interact", RemappingActionEnum(2), FocusImpact(0))
  self.bindActionToKeyboardAndMouseInput(keyboardMapping, mouseMapping, "button.creative_select", RemappingActionEnum(1), FocusImpact(0))
  mouseMapping.buttonBindings.add MouseButtonBinding(name: "button.pointer_pressed", button: 1)
  mouseMapping.unkc = @["button.inventory_left"]
  mouseMapping.unk18 = @["button.inventory_right"]
  mouseMapping.invertY = self.invertYAxis

proc bindActionToGameControllerInput(self: MinecraftInputMappingFactory, mapping: var GameControllerInputMapping, layout: GamePadRemappingLayout, name: string, action: RemappingActionEnum, threshold: float32) {.impl: "minecraftinputmappingfactory_bindActionToGameControllerInput".} =
  if not hasRemappingAction(int32(action)):
    return
  let keymapping = layout.getKeymappingByAction(remappingActionName(int32(action)))
  for key in keymapping.getKeys():
    let code = layout.getAdjustedKey(key)
    if keymapping.isAssigned():
      if not keymapping.isAltKey():
        mapping.buttonBindings.add GameControllerButtonBinding(name: name, button: code)
      elif not (threshold > 0'f32):
        mapping.triggerBindings.add GameControllerTriggerBinding(name: name, trigger: code, threshold: 0.5'f32)
      else:
        mapping.triggerBindings.add GameControllerTriggerBinding(name: name, trigger: code, threshold: threshold)
