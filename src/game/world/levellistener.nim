import api

proc allChanged(self: LevelListener) {.impl: "levellistener_allChanged".} =
  discard

proc addParticle(self: LevelListener, particleType: ParticleType, pos: Vec3, dir: Vec3, data: int32): Particle {.impl: "levellistener_addParticle".} =
  nil

proc playMusic(self: LevelListener, name: string, pos: Vec3, volume: float32) {.impl: "levellistener_playMusic".} =
  discard

proc playStreamingMusic(self: LevelListener, name: string, x: int32, y: int32, z: int32) {.impl: "levellistener_playStreamingMusic".} =
  discard

proc onEntityAdded(self: LevelListener, entity: Entity) {.impl: "levellistener_onEntityAdded".} =
  discard

proc onEntityRemoved(self: LevelListener, entity: Entity) {.impl: "levellistener_onEntityRemoved".} =
  discard

proc onNewChunkFor(self: LevelListener, player: Player, chunk: LevelChunk) {.impl: "levellistener_onNewChunkFor".} =
  discard

proc onChunkLoaded(self: LevelListener, chunk: LevelChunk) {.impl: "levellistener_onChunkLoaded".} =
  discard

proc onChunkUnloaded(self: LevelListener, chunk: LevelChunk) {.impl: "levellistener_onChunkUnloaded".} =
  discard

proc onLevelDestruction(self: LevelListener) {.impl: "levellistener_onLevelDestruction".} =
  discard

proc levelEvent(self: LevelListener, event: LevelEvent, pos: Vec3, data: int32) {.impl: "levellistener_levelEvent".} =
  discard

proc levelSoundEvent(self: LevelListener, sound: LevelSoundEvent, pos: Vec3, data: int32, entityType: EntityType, isBabyMob: bool, isGlobal: bool) {.impl: "levellistener_levelSoundEvent".} =
  discard

proc levelSoundEvent(self: LevelListener, name: string, pos: Vec3, volume: float32, pitch: float32) {.impl: "levellistener_levelSoundEventV2".} =
  discard

proc stopSoundEvent(self: LevelListener, name: string) {.impl: "levellistener_stopSoundEvent".} =
  discard

proc stopAllSounds(self: LevelListener) {.impl: "levellistener_stopAllSounds".} =
  discard

proc takePicture(self: LevelListener, image: var MceImageBuffer, camera: Entity, target: Entity, options: ScreenshotOptions) {.impl: "levellistener_takePicture".} =
  discard

proc playerListChanged(self: LevelListener) {.impl: "levellistener_playerListChanged".} =
  discard

proc destruct(self: LevelListener) {.impl: "levellistener_destruct".} =
  discard
