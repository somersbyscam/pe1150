import api

proc getGGDevice(T: typedesc[GGVDeviceManager], index: int32): ref GGDevice {.impl: "ggvdevicemanager_getGGDevice".} =
  if index < 0:
    return GGVDeviceManager.sGGDevices[0]
  if index < int32(GGVDeviceManager.sGGDevices.len):
    return GGVDeviceManager.sGGDevices[index]
  GGVDeviceManager.sGGDevices[0]

proc getVoiceDevice(T: typedesc[GGVDeviceManager]): VoiceDevice {.impl: "ggvdevicemanager_getVoiceDevice".} =
  GGVDeviceManager.sVoiceDevice
