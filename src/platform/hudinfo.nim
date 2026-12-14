import api
from std/strutils import contains

{.compile: "hudinfo.c".}

proc hudCpu(): cstring {.importc, cdecl, raises: [].}
when defined(windows):
  proc hudVideoMemory(renderer: cstring): int64 {.importc, cdecl, raises: [].}
  proc hudDisplay(width, height: ptr int32) {.importc, cdecl, raises: [].}

proc initDevice(self: HudDebugOverlayRenderer) =
  let renderer = glGetString(0x1f01)
  self.deviceName = if renderer == nil: "N/A" else: $renderer
  let vendor = $hudCpu()
  const arch = when defined(amd64): "x64" elif defined(i386): "x86" else: hostCPU
  self.cpuName = if vendor.len == 0: arch else: vendor & " (" & arch & ")"
  var bytes = -1'i64
  when defined(windows):
    bytes = hudVideoMemory(self.deviceName.cstring)
  else:
    let extensions = glGetString(0x1f03)
    if extensions != nil and "GL_NVX_gpu_memory_info" in $extensions:
      var kb: int32
      glGetIntegerv(0x9047, addr kb)
      bytes = int64(kb) * 1024
  self.videoMemory = if bytes < 0: "N/A" else: $(bytes div 1048576) & " MB"

proc sampleHardware*(self: HudDebugOverlayRenderer, client: ClientInstance) =
  if self.cpuName.len == 0:
    self.initDevice()
  let platform = AppPlatform.singleton()
  let used = platform.getUsedMemory() div 1048576
  let total = platform.getTotalMemory() div 1048576
  var memory = "N/A"
  if used >= 0 and total > 0:
    memory = $(used * 100 div total) & "% " & $used & "/" & $total & " MB"
  var width = client.getUIWidth()
  var height = client.getUIHeight()
  when defined(windows):
    hudDisplay(addr width, addr height)
  var samples: int32
  glGetIntegerv(0x80a9, addr samples)
  const osName = when defined(windows): "Win32" elif defined(android): "Android" else: hostOS
  self.hardwareLines = @["OS: " & osName, "Mem: " & memory, "CPU: " & self.cpuName, "",
    "Display: " & $width & "x" & $height, "GPU: " & self.deviceName,
    "GPU Dedicated Memory: " & self.videoMemory, "MSAA: " & $samples,
    "Render Distance: " & $client.getOptions().getViewDistanceChunks()]
