import api

proc construct(self: SoundComponent, owner: UIControl) {.impl: "soundcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.soundPlayer = nil
  self.volume = 1.0'f32
  self.pitch = 1.0'f32
  self.soundName = ""

proc destruct(self: SoundComponent) {.impl: "soundcomponent_destruct".} = discard

proc clone(self: SoundComponent, owner: UIControl): UIComponent {.impl: "soundcomponent_clone".} =
  let copy = newSoundComponent(owner)
  copy.volume = self.volume
  copy.pitch = self.pitch
  copy.soundName = self.soundName
  copy.soundPlayer = self.soundPlayer
  copy

proc getVolume(self: SoundComponent): float32 {.impl: "soundcomponent_getVolume".} = self.volume

proc setVolume(self: SoundComponent, volume: float32) {.impl: "soundcomponent_setVolume".} = self.volume = volume

proc getPitch(self: SoundComponent): float32 {.impl: "soundcomponent_getPitch".} = self.pitch

proc setPitch(self: SoundComponent, pitch: float32) {.impl: "soundcomponent_setPitch".} = self.pitch = pitch

proc getSoundName(self: SoundComponent): string {.impl: "soundcomponent_getSoundName".} = self.soundName

proc setSoundName(self: SoundComponent, name: string) {.impl: "soundcomponent_setSoundName".} = self.soundName = name

proc setSoundPlayer(self: SoundComponent, player: UISoundPlayer) {.impl: "soundcomponent_setSoundPlayer".} = self.soundPlayer = player

proc receive(self: SoundComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "soundcomponent_receive".} =
  if self.soundPlayer != nil and event.kind == 1 and event.data[5] == 0 and event.data[4] == 1:
    self.soundPlayer.play(self.soundName, self.volume, self.pitch)
  ComponentReceiveActionType(0)
