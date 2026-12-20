package org.synonim.client;

import android.content.Context;
import android.hardware.input.InputManager;
import android.os.Build;
import android.view.InputDevice;

import java.util.HashSet;
import java.util.Set;

final class GamepadMonitor implements InputManager.InputDeviceListener {
    interface Listener {
        void onGamepad(int deviceId, boolean connected, boolean crete);
    }

    private final InputManager manager;
    private final Listener listener;
    private final Set<Integer> connected = new HashSet<>();
    private final Set<Integer> creteDevices = new HashSet<>();

    GamepadMonitor(Context context, Listener listener) {
        this.manager = (InputManager)context.getSystemService(Context.INPUT_SERVICE);
        this.listener = listener;
        if (manager != null) manager.registerInputDeviceListener(this, null);
    }

    static boolean isGamepad(InputDevice device) {
        if (device == null) return false;
        int sources = device.getSources();
        return (sources & InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD ||
               (sources & InputDevice.SOURCE_JOYSTICK) == InputDevice.SOURCE_JOYSTICK;
    }

    static boolean isCrete(InputDevice device) {
        if (device == null || Build.VERSION.SDK_INT < 19) return false;
        return device.getVendorId() == 0x045e && device.getProductId() == 0x02e0;
    }

    synchronized boolean isCrete(int deviceId) {
        return creteDevices.contains(deviceId);
    }

    synchronized void scan() {
        if (manager == null) return;
        for (int id : manager.getInputDeviceIds()) update(id);
    }

    synchronized void close() {
        if (manager != null) manager.unregisterInputDeviceListener(this);
        connected.clear();
        creteDevices.clear();
    }

    private synchronized void update(int deviceId) {
        if (manager == null) return;
        InputDevice device = manager.getInputDevice(deviceId);
        if (isGamepad(device)) {
            boolean crete = isCrete(device);
            if (crete) creteDevices.add(deviceId);
            else creteDevices.remove(deviceId);
            if (connected.add(deviceId)) listener.onGamepad(deviceId, true, crete);
        } else if (connected.remove(deviceId)) {
            creteDevices.remove(deviceId);
            listener.onGamepad(deviceId, false, false);
        }
    }

    @Override public void onInputDeviceAdded(int deviceId) { update(deviceId); }
    @Override public void onInputDeviceChanged(int deviceId) { update(deviceId); }
    @Override public synchronized void onInputDeviceRemoved(int deviceId) {
        if (connected.remove(deviceId)) {
            creteDevices.remove(deviceId);
            listener.onGamepad(deviceId, false, false);
        }
    }
}
