import api

proc construct(self: VoiceSystem) {.impl: "voicesystem_construct".} =
  self.voiceDevice = newVoiceDevice()

proc destruct(self: VoiceSystem) {.impl: "voicesystem_destruct".} =
  self.voiceDevice = nil

proc isActive(self: VoiceSystem): bool {.impl: "voicesystem_isActive".} =
  false

proc init(self: VoiceSystem, language: string) {.impl: "voicesystem_init".} =
  discard

proc update(self: VoiceSystem) {.impl: "voicesystem_update".} =
  discard

proc reset(self: VoiceSystem) {.impl: "voicesystem_reset".} =
  discard

proc addCommand(self: VoiceSystem, grammar: MCGrammar, buttonId: int16, phrase: string, confidence: float32) {.impl: "voicesystem_addCommand".} =
  discard

proc finalizeCommands(self: VoiceSystem) {.impl: "voicesystem_finalizeCommands".} =
  discard

proc switchToGrammar(self: VoiceSystem, grammar: MCGrammar) {.impl: "voicesystem_switchToGrammar".} =
  discard

proc getCurrentGrammar(self: VoiceSystem): MCGrammar {.impl: "voicesystem_getCurrentGrammar".} =
  MCGrammar(6)

proc setTranslationLanguage(self: VoiceSystem, language: string) {.impl: "voicesystem_setTranslationLanguage".} =
  discard

proc getDictationStr(self: VoiceSystem): string {.impl: "voicesystem_getDictationStr".} =
  self.voiceDevice.getDictationStr()

proc setVoiceDevice(self: VoiceSystem, device: VoiceDevice) {.impl: "voicesystem_setVoiceDevice".} =
  self.voiceDevice = device
