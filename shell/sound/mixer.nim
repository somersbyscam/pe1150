import system/ansi_c
import fsb
export fsb

{.push stackTrace: off, raises: [].}

const
  maxGroups = 16
  maxFades = 16
  rampFrames = 64
  subBlock = 256
  scratchFrames = 2048
  streamFrames = 4096
  soundMagic = 0x646e736e'u32

  modeLoopOff* = 0x1'u32
  modeLoopNormal* = 0x2'u32
  modeLoopBidi* = 0x4'u32
  mode2D* = 0x8'u32
  mode3D* = 0x10'u32
  mode3DHeadRelative* = 0x40000'u32
  mode3DLinearRolloff* = 0x200000'u32
  mode3DLinearSquareRolloff* = 0x400000'u32

  resOk* = 0'i32
  resChannelAlloc* = 2'i32
  resFileBad* = 13'i32
  resFileNotFound* = 18'i32
  resFormat* = 19'i32
  resInvalidHandle* = 30'i32
  resInvalidParam* = 31'i32
  resInvalidVector* = 36'i32
  resMemory* = 38'i32
  resNeeds3D* = 40'i32
  resTooManyChannels* = 68'i32

type
  Vec3f* = object
    x*, y*, z*: float32

  StreamOps* = object

    open*: proc (user: pointer): bool {.cdecl, gcsafe, raises: [].}
    read*: proc (user: pointer, dst: ptr UncheckedArray[float32], frames: int32): int32 {.cdecl, gcsafe, raises: [].}
    rewind*: proc (user: pointer) {.cdecl, gcsafe, raises: [].}
    close*: proc (user: pointer) {.cdecl, gcsafe, raises: [].}
    release*: proc (user: pointer) {.cdecl, gcsafe, raises: [].}

  Sound* = object
    magic: uint32
    mixer: ptr Mixer
    parent: ptr Sound
    next, prev: ptr Sound
    subCount: int32
    subs: ptr UncheckedArray[Sound]
    bank: Bytes
    bankLen: int
    info: SampleInfo
    data: Bytes
    mode: uint32
    tag: int32
    minDistance, maxDistance: float32
    ops: StreamOps
    user: pointer
    opened: bool
    playing: bool
    atEnd: bool
    bufStart: int64
    bufLen: int32
    buf: ptr UncheckedArray[float32]

  FadePoint = object
    clock: uint64
    volume: float32

  Group = object
    used: bool
    parent: int32
    volume: float32
    mute: bool

  Channel = object
    active: bool
    paused, mute, is3D, loop, ended, held: bool
    sounded: bool
    endStage: int32
    generation: uint32
    sound: ptr Sound
    group: int32
    volume, pitch: float32
    position, velocity: Vec3f
    minDistance, maxDistance: float32
    priority: int32
    order: uint64
    cursor: int64
    frac: float64
    length, loopStart, loopEnd: int64
    matrix, target: array[4, float32]
    rampLeft: int32
    doppler: float32
    audible: float32
    delayStart, delayEnd: uint64
    delayStop: bool
    fadeCount: int32
    fades: array[maxFades, FadePoint]
    cacheBlock: int32
    cache: array[fsbMaxChannels, array[fadpcmBlockFrames, int16]]

  MixerStats* = object
    sounds*: int32
    bankBytes*: int64
    streamsOpen*: int32
    channels*: int32
    peakChannels*: int32
    played*: uint64
    stolen*: uint64
    clock*: uint64
    renderNs*: uint64
    renders*: uint64

  Mixer* = object
    lock: int
    rate: int32
    maxChannels: int32
    channels: ptr UncheckedArray[Channel]
    groups: array[maxGroups, Group]
    clock: uint64
    suspended: bool
    order: uint64
    generation: uint32
    listenerPos, listenerVel, listenerForward, listenerUp: Vec3f
    pendingPos, pendingVel, pendingForward, pendingUp: Vec3f
    dopplerScale, distanceFactor, rolloffScale: float32
    sounds: ptr Sound
    stats: MixerStats
    yieldProc*: proc () {.nimcall, gcsafe, raises: [].}
    clockProc*: proc (): uint64 {.nimcall, gcsafe, raises: [].}

proc lockGame(m: ptr Mixer) {.inline.} =
  var spins = 0
  while not cas(addr m.lock, 0, 1):
    inc spins
    if spins > 2000 and m.yieldProc != nil:
      m.yieldProc()
    else:
      cpuRelax()

proc lockRender(m: ptr Mixer) {.inline.} =
  while not cas(addr m.lock, 0, 1):
    cpuRelax()

proc unlock(m: ptr Mixer) {.inline.} =
  discard cas(addr m.lock, 1, 0)

func dot(a, b: Vec3f): float32 {.inline.} = a.x * b.x + a.y * b.y + a.z * b.z
func cross(a, b: Vec3f): Vec3f {.inline.} =
  Vec3f(x: a.y * b.z - a.z * b.y, y: a.z * b.x - a.x * b.z, z: a.x * b.y - a.y * b.x)

proc csqrt(x: float64): float64 {.importc: "sqrt", header: "<math.h>".}

proc alloc0(size: int): pointer =
  result = c_malloc(csize_t(size))
  if result != nil:
    zeroMem(result, size)

func channelHandle(index: int, generation: uint32): pointer =
  cast[pointer]((uint(generation and 0xffffff) shl 8) or (uint(index) shl 1) or 1'u)

proc channelOf(m: ptr Mixer, handle: pointer): ptr Channel =
  let raw = cast[uint](handle)
  if (raw and 1) == 0:
    return nil
  let index = int((raw shr 1) and 0x7f)
  if index >= int(m.maxChannels):
    return nil
  let ch = addr m.channels[index]
  if not ch.active or (ch.generation and 0xffffff) != uint32((raw shr 8) and 0xffffff):
    return nil
  ch

proc groupOf(m: ptr Mixer, handle: pointer): int =
  let raw = cast[uint](handle)
  let first = cast[uint](addr m.groups[0])
  if raw < first or (raw and 1) != 0:
    return -1
  let index = int((raw - first) div uint(sizeof(Group)))
  if index >= maxGroups or cast[uint](addr m.groups[index]) != raw or not m.groups[index].used:
    return -1
  index

func valid(s: ptr Sound): bool {.inline.} = s != nil and s.magic == soundMagic

proc groupGain(m: ptr Mixer, group: int32): float32 =
  result = 1'f32
  var at = group
  var depth = 0
  while at >= 0 and depth < maxGroups:
    if m.groups[at].mute:
      return 0'f32
    result *= m.groups[at].volume
    at = m.groups[at].parent
    inc depth

proc refresh(m: ptr Mixer, ch: ptr Channel) =
  var gain = ch.volume * m.groupGain(ch.group)
  if ch.mute:
    gain = 0'f32
  let stereo = ch.sound.info.channels == 2
  var left, right: float32
  ch.doppler = 1'f32
  if ch.is3D:
    var delta = Vec3f(x: ch.position.x - m.listenerPos.x, y: ch.position.y - m.listenerPos.y, z: ch.position.z - m.listenerPos.z)
    if (ch.sound.mode and mode3DHeadRelative) != 0:
      delta = ch.position
    let distance = float32(csqrt(float64(dot(delta, delta))))

    var d = distance
    if d > ch.maxDistance: d = ch.maxDistance
    if d < ch.minDistance: d = ch.minDistance
    let minimum = ch.minDistance
    if (ch.sound.mode and (mode3DLinearRolloff or mode3DLinearSquareRolloff)) != 0:
      var level = if ch.maxDistance > minimum: (ch.maxDistance - d) / (ch.maxDistance - minimum) else: 1'f32
      if (ch.sound.mode and mode3DLinearSquareRolloff) != 0:
        level = level * level
      gain *= level
    else:
      let below = minimum + m.rolloffScale * (d - minimum)
      if below > 0'f32:
        gain *= minimum / below

    var side = 0'f32
    if distance > 1e-6'f32:
      let rightward = cross(m.listenerForward, m.listenerUp)
      let length = float32(csqrt(float64(dot(rightward, rightward))))
      if length > 1e-6'f32:
        side = dot(delta, rightward) / (distance * length)
      if side > 1'f32: side = 1'f32
      if side < -1'f32: side = -1'f32
      if m.dopplerScale > 0'f32:

        let sound = 340'f32 * m.distanceFactor
        let closing = (dot(m.listenerVel, delta) - dot(ch.velocity, delta)) / distance * m.dopplerScale
        ch.doppler = (sound + closing) / sound
        if ch.doppler < 0'f32: ch.doppler = 0'f32

    let across = float32(csqrt(float64(2'f32 - side * side)))
    left = (across - side) * 0.5'f32
    right = (across + side) * 0.5'f32
    if stereo:

      ch.target = [left * gain, left * gain, right * gain, right * gain]
    else:
      ch.target = [left * gain, 0'f32, right * gain, 0'f32]
  elif stereo:
    ch.target = [gain, 0'f32, 0'f32, gain]
  else:
    let centre = 0.70710678'f32 * gain
    ch.target = [centre, 0'f32, centre, 0'f32]
  ch.audible = gain
  if ch.sounded:
    ch.rampLeft = rampFrames
  else:

    ch.matrix = ch.target
    ch.rampLeft = 0

proc refreshAll(m: ptr Mixer) =
  for i in 0 ..< int(m.maxChannels):
    if m.channels[i].active:
      m.refresh(addr m.channels[i])

proc fadeAt(ch: ptr Channel, clock: uint64): float32 =
  if ch.fadeCount == 0 or clock < ch.fades[0].clock:
    return 1'f32
  for i in 1 ..< int(ch.fadeCount):
    if clock < ch.fades[i].clock:
      let a = ch.fades[i - 1]
      let b = ch.fades[i]
      return a.volume + (b.volume - a.volume) * float32(float64(clock - a.clock) / float64(b.clock - a.clock))
  ch.fades[ch.fadeCount - 1].volume

proc endChannel(m: ptr Mixer, ch: ptr Channel) =
  if ch.active:
    ch.active = false
    dec m.stats.channels
    if ch.sound != nil and ch.sound.ops.read != nil:
      ch.sound.playing = false
    ch.sound = nil

proc streamFetch(s: ptr Sound, start: int64, count: int, dst: ptr UncheckedArray[float32], loop: bool) =
  let channels = int(s.info.channels)
  if start < s.bufStart:
    zeroMem(addr dst[0], count * channels * sizeof(float32))
    return
  if start > s.bufStart:

    let drop = int(min(start - s.bufStart, int64(s.bufLen)))
    if drop < int(s.bufLen):
      moveMem(addr s.buf[0], addr s.buf[drop * channels], (int(s.bufLen) - drop) * channels * sizeof(float32))
    s.bufLen -= int32(drop)
    s.bufStart = start
  var rewinds = 0
  while int(s.bufLen) < streamFrames and not s.atEnd:
    let got = s.ops.read(s.user, cast[ptr UncheckedArray[float32]](addr s.buf[int(s.bufLen) * channels]), int32(streamFrames - int(s.bufLen)))
    if got > 0:
      s.bufLen += got
    elif loop and rewinds == 0 and s.ops.rewind != nil:
      s.ops.rewind(s.user)
      inc rewinds
    else:
      s.atEnd = true
  let have = max(0, min(count, int(s.bufLen) - int(start - s.bufStart)))
  if have > 0:
    copyMem(addr dst[0], addr s.buf[int(start - s.bufStart) * channels], have * channels * sizeof(float32))
  if have < count:
    zeroMem(addr dst[have * channels], (count - have) * channels * sizeof(float32))

proc readFrames(ch: ptr Channel, frame: int64, count: int, dst: ptr UncheckedArray[float32]) =
  let s = ch.sound
  let channels = int(s.info.channels)
  if s.info.codec == scFadpcm:
    var at = frame
    var written = 0
    while written < count:
      let index = int32(at div fadpcmBlockFrames)
      if ch.cacheBlock != index:
        for c in 0 ..< channels:
          fadpcmDecodeBlock(cast[Bytes](addr s.data[(int(index) * channels + c) * fadpcmBlockBytes]),
            cast[ptr UncheckedArray[int16]](addr ch.cache[c][0]))
        ch.cacheBlock = index
      let inside = int(at mod fadpcmBlockFrames)
      let run = min(count - written, fadpcmBlockFrames - inside)
      for c in 0 ..< channels:
        for i in 0 ..< run:
          dst[(written + i) * channels + c] = float32(ch.cache[c][inside + i]) * (1'f32 / 32768'f32)
      at += run
      written += run
  else:
    pcmRead(s.info, s.data, int(frame), count, dst)

proc fetch(ch: ptr Channel, start: int64, count: int, dst: ptr UncheckedArray[float32]) =
  let s = ch.sound
  let channels = int(s.info.channels)
  if s.ops.read != nil:
    streamFetch(s, start, count, dst, ch.loop)
    return
  var at = start
  var written = 0
  while written < count:
    var run = count - written
    if ch.loop:
      if at >= ch.loopEnd:
        at = ch.loopStart + (at - ch.loopStart) mod (ch.loopEnd - ch.loopStart)
      run = min(run, int(ch.loopEnd - at))
    else:
      if at >= ch.length:
        zeroMem(addr dst[written * channels], run * channels * sizeof(float32))
        return
      run = min(run, int(ch.length - at))
    readFrames(ch, at, run, cast[ptr UncheckedArray[float32]](addr dst[written * channels]))
    at += run
    written += run

proc stepOf(frequency: float32, rate: int32): float64 =
  if frequency >= 0'f32 and frequency < 1e9'f32 and frequency == float32(int32(frequency)):
    var below = int64(rate)
    let whole = int64(frequency)

    var a = whole
    var b = below
    while b != 0:
      let r = a mod b
      a = b
      b = r
    if a > 0: below = below div a
    while below mod 2 == 0: below = below div 2
    while below mod 5 == 0: below = below div 5
    if below == 1:
      return float64(frequency) / float64(rate)
  float64(frequency / float32(rate))

proc mixChannel(m: ptr Mixer, ch: ptr Channel, dst: ptr UncheckedArray[float32], frames: int) =
  var scratch {.noinit.}: array[(scratchFrames + 4) * fsbMaxChannels, float32]
  let src = cast[ptr UncheckedArray[float32]](addr scratch[0])
  let s = ch.sound
  let stereo = s.info.channels == 2
  var done = 0
  var limit = frames
  var reachesEnd = false
  if ch.held:
    return
  if ch.delayStart > m.clock:
    if ch.delayStart - m.clock >= uint64(frames):
      return
    done = int(ch.delayStart - m.clock)
  if ch.delayEnd != 0 and ch.delayEnd <= m.clock + uint64(frames):
    limit = if ch.delayEnd > m.clock: int(ch.delayEnd - m.clock) else: 0
    reachesEnd = true
  let frequency = float32(s.info.rate) * ch.pitch * ch.doppler

  var step = if s.info.codec == scFadpcm: float64(frequency / float32(m.rate)) else: stepOf(frequency, m.rate)
  if step > 1024.0: step = 1024.0
  if step > 0.0:
    if done < limit:
      ch.sounded = true
    while done < limit and not ch.ended:
      var n = min(limit - done, subBlock)
      if step * float64(n) > float64(scratchFrames):
        n = max(1, int(float64(scratchFrames) / step))
      if ch.rampLeft > 0:
        n = min(n, int(ch.rampLeft))
      let now = m.clock + uint64(done)
      for i in 0 ..< int(ch.fadeCount):

        if ch.fades[i].clock > now and ch.fades[i].clock < now + uint64(n):
          n = int(ch.fades[i].clock - now)
          break
      var first, last: array[4, float32]

      let fadeFirst = fadeAt(ch, now)
      let fadeLast = if n > 1: fadeFirst + (fadeAt(ch, now + uint64(n - 1)) - fadeFirst) * (float32(n) / float32(n - 1)) else: fadeFirst
      var audible = false
      for k in 0 ..< 4:
        first[k] = ch.matrix[k] * fadeFirst
        var next = ch.matrix[k]
        if ch.rampLeft > 0:
          next += (ch.target[k] - ch.matrix[k]) * (float32(n) / float32(ch.rampLeft))
        ch.matrix[k] = next
        last[k] = next * fadeLast
        if first[k] != 0'f32 or last[k] != 0'f32:
          audible = true
      if ch.rampLeft > 0:
        ch.rampLeft -= int32(n)
        if ch.rampLeft == 0:
          ch.matrix = ch.target
      let span = ch.frac + step * float64(n)
      if audible or s.ops.read != nil:

        fetch(ch, ch.cursor, int(span) + 2, src)
      if audible:
        let scale = 1'f32 / float32(n)
        let out0 = cast[ptr UncheckedArray[float32]](addr dst[done * 2])
        if stereo:
          let d0 = (last[0] - first[0]) * scale
          let d1 = (last[1] - first[1]) * scale
          let d2 = (last[2] - first[2]) * scale
          let d3 = (last[3] - first[3]) * scale
          var g0 = first[0]
          var g1 = first[1]
          var g2 = first[2]
          var g3 = first[3]
          for i in 0 ..< n:
            let p = ch.frac + step * float64(i)
            let k = int(p)
            let t = float32(p - float64(k))
            let a = src[k * 2] + (src[k * 2 + 2] - src[k * 2]) * t
            let b = src[k * 2 + 1] + (src[k * 2 + 3] - src[k * 2 + 1]) * t
            out0[i * 2] += a * g0 + b * g1
            out0[i * 2 + 1] += a * g2 + b * g3
            g0 += d0
            g1 += d1
            g2 += d2
            g3 += d3
        else:
          let d0 = (last[0] - first[0]) * scale
          let d2 = (last[2] - first[2]) * scale
          var g0 = first[0]
          var g2 = first[2]
          for i in 0 ..< n:
            let p = ch.frac + step * float64(i)
            let k = int(p)
            let a = src[k] + (src[k + 1] - src[k]) * float32(p - float64(k))
            out0[i * 2] += a * g0
            out0[i * 2 + 1] += a * g2
            g0 += d0
            g2 += d2
      let whole = int64(span)
      ch.cursor += whole
      ch.frac = span - float64(whole)

      if s.ops.read != nil:
        if s.atEnd and ch.cursor >= s.bufStart + int64(s.bufLen):
          ch.ended = true
          ch.endStage = 1
      elif ch.loop:
        if ch.cursor >= ch.loopEnd:
          ch.cursor = ch.loopStart + (ch.cursor - ch.loopStart) mod (ch.loopEnd - ch.loopStart)
      elif ch.cursor >= ch.length:
        ch.ended = true
        ch.endStage = 1
      done += n

  if reachesEnd and not ch.ended:
    if ch.delayStop:
      ch.ended = true
    else:
      ch.held = true

proc mixerRender*(m: ptr Mixer, dst: ptr UncheckedArray[float32], frames: int) =
  zeroMem(dst, frames * 2 * sizeof(float32))
  let started = if m.clockProc != nil: m.clockProc() else: 0'u64
  m.lockRender()
  if not m.suspended:
    for i in 0 ..< int(m.maxChannels):
      let ch = addr m.channels[i]
      if ch.active and not ch.paused and not ch.ended:
        m.mixChannel(ch, dst, frames)
    m.clock += uint64(frames)
  inc m.stats.renders
  if m.clockProc != nil:
    m.stats.renderNs += m.clockProc() - started
  m.unlock()
  for i in 0 ..< frames * 2:
    if dst[i] > 1'f32: dst[i] = 1'f32
    elif dst[i] < -1'f32: dst[i] = -1'f32

proc mixerCreate*(maxChannels: int32, rate: int32): ptr Mixer =
  let count = max(1'i32, min(maxChannels, 127'i32))
  result = cast[ptr Mixer](alloc0(sizeof(Mixer)))
  if result == nil:
    return nil
  result.channels = cast[ptr UncheckedArray[Channel]](alloc0(sizeof(Channel) * int(count)))
  if result.channels == nil:
    c_free(result)
    return nil
  result.maxChannels = count
  result.rate = rate
  result.groups[0] = Group(used: true, parent: -1, volume: 1'f32)
  result.dopplerScale = 1'f32
  result.distanceFactor = 1'f32
  result.rolloffScale = 1'f32
  result.listenerForward = Vec3f(z: 1'f32)
  result.listenerUp = Vec3f(y: 1'f32)
  result.pendingForward = result.listenerForward
  result.pendingUp = result.listenerUp

proc mixerRate*(m: ptr Mixer): int32 = m.rate

proc freeSound(s: ptr Sound) =
  if s.ops.read != nil:
    if s.opened and s.ops.close != nil:
      s.ops.close(s.user)
    if s.ops.release != nil:
      s.ops.release(s.user)
  if s.subs != nil:
    for i in 0 ..< int(s.subCount):
      s.subs[i].magic = 0
    c_free(s.subs)
  if s.buf != nil:
    c_free(s.buf)
  if s.bank != nil:
    c_free(s.bank)
  s.magic = 0
  c_free(s)

proc unlinkSound(m: ptr Mixer, s: ptr Sound) =
  for i in 0 ..< int(m.maxChannels):
    let ch = addr m.channels[i]
    if ch.active and (ch.sound == s or ch.sound.parent == s):
      m.endChannel(ch)
  if s.prev != nil: s.prev.next = s.next
  else: m.sounds = s.next
  if s.next != nil: s.next.prev = s.prev
  dec m.stats.sounds
  m.stats.bankBytes -= int64(s.bankLen)
  if s.opened:
    dec m.stats.streamsOpen

proc mixerDestroy*(m: ptr Mixer) =
  m.lockGame()
  var list = m.sounds
  while m.sounds != nil:
    m.unlinkSound(m.sounds)
  m.unlock()
  while list != nil:
    let next = list.next
    freeSound(list)
    list = next
  c_free(m.channels)
  c_free(m)

proc mixerSuspend*(m: ptr Mixer, suspended: bool) =
  m.lockGame()
  m.suspended = suspended
  m.unlock()

proc mixerStats*(m: ptr Mixer): MixerStats =
  m.lockGame()
  result = m.stats
  result.clock = m.clock
  m.unlock()

proc mixerClock*(m: ptr Mixer): uint64 =
  m.lockGame()
  result = m.clock
  m.unlock()

proc mixerSet3DSettings*(m: ptr Mixer, dopplerScale, distanceFactor, rolloffScale: float32) =
  m.lockGame()
  m.dopplerScale = dopplerScale
  m.distanceFactor = distanceFactor
  m.rolloffScale = rolloffScale
  m.unlock()

proc mixerSetListener*(m: ptr Mixer, pos, vel, forward, up: Vec3f): int32 {.discardable.} =
  let across = dot(forward, up)
  if abs(dot(forward, forward) - 1'f32) > 0.05'f32 or abs(dot(up, up) - 1'f32) > 0.05'f32 or abs(across) > 0.015'f32:
    return resInvalidVector
  m.lockGame()
  m.pendingPos = pos
  m.pendingVel = vel
  m.pendingForward = forward
  m.pendingUp = up
  m.unlock()

proc mixerListener*(m: ptr Mixer, pos, forward, up: var Vec3f) =
  m.lockGame()
  pos = m.pendingPos
  forward = m.pendingForward
  up = m.pendingUp
  m.unlock()

proc mixerUpdate*(m: ptr Mixer) =
  var closing: array[8, ptr Sound]
  var count = 0
  m.lockGame()
  m.listenerPos = m.pendingPos
  m.listenerVel = m.pendingVel
  m.listenerForward = m.pendingForward
  m.listenerUp = m.pendingUp
  for i in 0 ..< int(m.maxChannels):
    let ch = addr m.channels[i]
    if ch.active and ch.ended:

      inc ch.endStage
      if ch.endStage >= 3:
        m.endChannel(ch)
  m.refreshAll()
  var s = m.sounds
  while s != nil:
    if s.opened and not s.playing and count < closing.len:
      s.opened = false
      dec m.stats.streamsOpen
      closing[count] = s
      inc count
    s = s.next
  m.unlock()
  for i in 0 ..< count:
    if closing[i].ops.close != nil:
      closing[i].ops.close(closing[i].user)

proc mixerMasterGroup*(m: ptr Mixer): pointer = addr m.groups[0]

proc mixerCreateGroup*(m: ptr Mixer): pointer =
  m.lockGame()
  for i in 1 ..< maxGroups:
    if not m.groups[i].used:
      m.groups[i] = Group(used: true, parent: 0, volume: 1'f32)
      result = addr m.groups[i]
      break
  m.unlock()

proc mixerAddGroup*(m: ptr Mixer, parent, child: pointer): int32 =
  m.lockGame()
  let p = m.groupOf(parent)
  let c = m.groupOf(child)
  if p < 0 or c <= 0 or p == c:
    result = resInvalidParam
  else:
    m.groups[c].parent = int32(p)
    m.refreshAll()
  m.unlock()

proc defaults(s: ptr Sound, m: ptr Mixer, mode: uint32) =
  s.magic = soundMagic
  s.mixer = m
  s.mode = mode
  s.minDistance = 1'f32
  s.maxDistance = 10000'f32

proc link(m: ptr Mixer, s: ptr Sound) =
  m.lockGame()
  s.next = m.sounds
  if m.sounds != nil:
    m.sounds.prev = s
  m.sounds = s
  inc m.stats.sounds
  m.stats.bankBytes += int64(s.bankLen)
  m.unlock()

proc mixerCreateSound*(m: ptr Mixer, data: pointer, len: int, mode: uint32, sound: var ptr Sound): int32 =
  sound = nil
  if data == nil or len <= 0:
    return resInvalidParam
  let source = cast[Bytes](data)
  var infos: array[64, SampleInfo]
  var count = 0
  var whole = false
  if isFsb5(source, len):
    count = fsbParse(source, len, infos)
  elif isWave(source, len):
    count = waveParse(source, len, infos[0])
    whole = true
  else:
    return resFormat
  if count <= 0 or count > infos.len:
    return (if count == -3: resFileBad else: resFormat)
  let s = cast[ptr Sound](alloc0(sizeof(Sound)))
  if s == nil:
    return resMemory
  s.defaults(m, mode)
  s.bank = cast[Bytes](c_malloc(csize_t(len)))
  if s.bank == nil:
    c_free(s)
    return resMemory
  copyMem(s.bank, data, len)
  s.bankLen = len
  if whole:
    s.info = infos[0]
    s.data = cast[Bytes](addr s.bank[int(infos[0].dataOffset)])
  else:
    s.subs = cast[ptr UncheckedArray[Sound]](alloc0(sizeof(Sound) * count))
    if s.subs == nil:
      c_free(s.bank)
      c_free(s)
      return resMemory
    s.subCount = int32(count)
    for i in 0 ..< count:
      let sub = addr s.subs[i]
      sub.defaults(m, mode)
      sub.parent = s
      sub.info = infos[i]
      sub.data = cast[Bytes](addr s.bank[int(infos[i].dataOffset)])
  m.link(s)
  sound = s
  resOk

proc mixerCreatePcm*(m: ptr Mixer, samples: pointer, frames: int, channels, rate: int32, mode: uint32, sound: var ptr Sound): int32 =
  sound = nil
  if samples == nil or frames <= 0 or channels < 1 or channels > fsbMaxChannels or rate <= 0:
    return resInvalidParam
  let s = cast[ptr Sound](alloc0(sizeof(Sound)))
  if s == nil:
    return resMemory
  s.defaults(m, mode)
  s.bankLen = frames * int(channels) * 2
  s.bank = cast[Bytes](c_malloc(csize_t(s.bankLen)))
  if s.bank == nil:
    c_free(s)
    return resMemory
  copyMem(s.bank, samples, s.bankLen)
  s.info = SampleInfo(codec: scPcm16, channels: channels, rate: rate, frames: int32(frames), dataSize: int32(s.bankLen))
  s.data = s.bank
  m.link(s)
  sound = s
  resOk

proc mixerCreateStream*(m: ptr Mixer, ops: StreamOps, user: pointer, info: SampleInfo, mode: uint32, sound: var ptr Sound): int32 =
  sound = nil
  if ops.read == nil or info.channels < 1 or info.channels > fsbMaxChannels or info.rate <= 0:
    return resInvalidParam
  let s = cast[ptr Sound](alloc0(sizeof(Sound)))
  if s == nil:
    return resMemory
  s.defaults(m, mode)
  s.buf = cast[ptr UncheckedArray[float32]](alloc0(streamFrames * int(info.channels) * sizeof(float32)))
  if s.buf == nil:
    c_free(s)
    return resMemory
  s.info = info
  s.info.codec = scStream
  s.ops = ops
  s.user = user
  m.link(s)
  sound = s
  resOk

proc soundRelease*(s: ptr Sound): int32 =
  if not valid(s):
    return resInvalidHandle
  if s.parent != nil:
    return resOk
  let m = s.mixer
  m.lockGame()
  m.unlinkSound(s)
  m.unlock()
  freeSound(s)
  resOk

proc soundSubCount*(s: ptr Sound): int32 =
  if valid(s): s.subCount else: 0

proc soundSub*(s: ptr Sound, index: int32): ptr Sound =
  if valid(s) and index >= 0 and index < s.subCount: addr s.subs[index] else: nil

proc soundInfo*(s: ptr Sound, info: var SampleInfo): bool =
  if not valid(s):
    return false
  info = s.info
  true

proc soundSetTag*(s: ptr Sound, tag: int32) =
  if valid(s): s.tag = tag

proc soundTag*(s: ptr Sound): int32 =
  if not valid(s): 0
  elif s.parent != nil: s.parent.tag
  else: s.tag

proc soundSetMode*(s: ptr Sound, mode: uint32): int32 =
  if not valid(s):
    return resInvalidHandle
  const changed = modeLoopOff or modeLoopNormal or modeLoopBidi or mode2D or mode3D
  s.mixer.lockGame()
  var bits = mode and changed
  if (bits and (mode2D or mode3D)) == 0:
    bits = bits or (s.mode and (mode2D or mode3D))
  s.mode = (s.mode and not changed) or bits
  s.mixer.unlock()
  resOk

proc soundSetMinMax*(s: ptr Sound, minDistance, maxDistance: float32): int32 =
  if not valid(s):
    return resInvalidHandle
  if minDistance < 0'f32 or maxDistance < minDistance:
    return resInvalidParam
  s.mixer.lockGame()
  s.minDistance = minDistance
  s.maxDistance = maxDistance
  s.mixer.unlock()
  resOk

proc mixerPlay*(m: ptr Mixer, sound: ptr Sound, group: pointer, paused: bool, channel: var pointer): int32 =
  channel = nil
  if not valid(sound):
    return resInvalidHandle
  var s = sound
  if s.subCount > 0:

    s = addr s.subs[0]
  if s.info.codec == scNone or s.info.frames < 0:
    return resFormat
  let stream = s.ops.read != nil
  if stream:
    m.lockGame()
    for i in 0 ..< int(m.maxChannels):
      if m.channels[i].active and m.channels[i].sound == s:
        m.endChannel(addr m.channels[i])
    let opened = s.opened
    m.unlock()
    if opened:
      if s.ops.rewind != nil:
        s.ops.rewind(s.user)
    elif s.ops.open != nil and not s.ops.open(s.user):
      return resFileBad
  m.lockGame()
  if stream:
    if not s.opened:
      s.opened = true
      inc m.stats.streamsOpen
    s.playing = true
    s.atEnd = false
    s.bufStart = 0
    s.bufLen = 0
  var g = m.groupOf(group)
  if g < 0:
    g = 0
  var slot = -1
  for i in 0 ..< int(m.maxChannels):
    if not m.channels[i].active:
      slot = i
      break
  if slot < 0:
    for i in 0 ..< int(m.maxChannels):
      if m.channels[i].ended:
        slot = i
        m.endChannel(addr m.channels[i])
        break
  if slot < 0:
    for i in 0 ..< int(m.maxChannels):
      let ch = addr m.channels[i]
      if slot < 0:
        slot = i
        continue
      let best = addr m.channels[slot]
      if ch.priority != best.priority:
        if ch.priority > best.priority: slot = i
      elif ch.audible != best.audible:
        if ch.audible < best.audible: slot = i
      elif ch.order > best.order:
        slot = i
    m.endChannel(addr m.channels[slot])
    inc m.stats.stolen
  let ch = addr m.channels[slot]
  inc m.generation
  inc m.order
  zeroMem(ch, sizeof(Channel) - sizeof(ch.cache))
  ch.active = true
  ch.generation = m.generation
  ch.order = m.order
  ch.sound = s
  ch.group = int32(g)
  ch.paused = paused
  ch.volume = 1'f32
  ch.pitch = 1'f32
  ch.priority = 128
  ch.is3D = (s.mode and mode3D) != 0
  ch.minDistance = s.minDistance
  ch.maxDistance = s.maxDistance
  ch.length = int64(s.info.frames)
  ch.loop = (s.mode and (modeLoopNormal or modeLoopBidi)) != 0 and (stream or ch.length > 0)
  ch.loopStart = 0
  ch.loopEnd = ch.length
  if s.info.hasLoop:
    ch.loopStart = int64(s.info.loopStart)
    ch.loopEnd = int64(s.info.loopEnd) + 1
  if not stream and ch.loopEnd <= ch.loopStart:
    ch.loop = false
  ch.cacheBlock = -1
  m.refresh(ch)
  inc m.stats.channels
  inc m.stats.played
  if m.stats.channels > m.stats.peakChannels:
    m.stats.peakChannels = m.stats.channels
  channel = channelHandle(slot, ch.generation)
  m.unlock()
  resOk

template onControl(m: ptr Mixer, handle: pointer, forChannel, forGroup: untyped) =
  result = resOk
  m.lockGame()
  let ch {.inject.} = m.channelOf(handle)
  if ch != nil:
    forChannel
  else:
    let g {.inject.} = m.groupOf(handle)
    if g >= 0:
      forGroup
    else:
      result = resInvalidHandle
  m.unlock()

proc settle(m: ptr Mixer, ch: ptr Channel) =
  m.refresh(ch)

proc controlSetVolume*(m: ptr Mixer, handle: pointer, volume: float32): int32 =
  onControl(m, handle):
    ch.volume = volume
    m.settle(ch)
  do:
    m.groups[g].volume = volume
    m.refreshAll()

proc controlSetMute*(m: ptr Mixer, handle: pointer, mute: bool): int32 =
  onControl(m, handle):
    ch.mute = mute
    m.settle(ch)
  do:
    m.groups[g].mute = mute
    m.refreshAll()

proc controlSetPitch*(m: ptr Mixer, handle: pointer, pitch: float32): int32 =
  onControl(m, handle):
    ch.pitch = if pitch > 0'f32: pitch else: 0'f32
  do:
    discard

proc controlSetPaused*(m: ptr Mixer, handle: pointer, paused: bool): int32 =
  onControl(m, handle):
    if ch.paused and not paused:
      m.settle(ch)
    ch.paused = paused
  do:
    discard

proc controlStop*(m: ptr Mixer, handle: pointer): int32 =
  onControl(m, handle):
    m.endChannel(ch)
  do:
    for i in 0 ..< int(m.maxChannels):
      if m.channels[i].active and m.channels[i].group == int32(g):
        m.endChannel(addr m.channels[i])

proc controlSet3D*(m: ptr Mixer, handle: pointer, position, velocity: Vec3f): int32 =
  onControl(m, handle):
    if ch.is3D:
      ch.position = position
      ch.velocity = velocity
      m.settle(ch)
    else:
      result = resNeeds3D
  do:
    discard

proc controlIsPlaying*(m: ptr Mixer, handle: pointer, playing: var bool): int32 =
  playing = false
  onControl(m, handle):
    playing = not (ch.ended and ch.endStage >= 2)
  do:
    for i in 0 ..< int(m.maxChannels):
      if m.channels[i].active and m.channels[i].group == int32(g):
        playing = true

proc controlClock*(m: ptr Mixer, handle: pointer, own, parent: ptr uint64): int32 =
  onControl(m, handle):
    if own != nil: own[] = m.clock
    if parent != nil: parent[] = m.clock
  do:
    if own != nil: own[] = m.clock
    if parent != nil: parent[] = m.clock

proc controlAddFade*(m: ptr Mixer, handle: pointer, clock: uint64, volume: float32): int32 =
  onControl(m, handle):
    var at = 0
    while at < int(ch.fadeCount) and ch.fades[at].clock < clock:
      inc at
    if at < int(ch.fadeCount) and ch.fades[at].clock == clock:
      ch.fades[at].volume = volume
    elif ch.fadeCount >= maxFades:
      result = resInvalidParam
    else:
      for i in countdown(int(ch.fadeCount), at + 1):
        ch.fades[i] = ch.fades[i - 1]
      ch.fades[at] = FadePoint(clock: clock, volume: volume)
      inc ch.fadeCount
  do:
    discard

proc controlSetDelay*(m: ptr Mixer, handle: pointer, startClock, endClock: uint64, stop: bool): int32 =
  onControl(m, handle):
    ch.delayStart = startClock
    ch.delayEnd = endClock
    ch.delayStop = stop
    ch.held = false
  do:
    discard

proc controlAudible*(m: ptr Mixer, handle: pointer, left, right: var float32): int32 =
  onControl(m, handle):
    left = ch.target[0] + ch.target[1]
    right = ch.target[2] + ch.target[3]
  do:
    left = m.groupGain(int32(g))
    right = left

{.pop.}
