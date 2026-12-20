package org.synonim.client;

import android.app.Activity;
import android.Manifest;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Rect;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Environment;
import android.provider.Settings;
import android.text.InputFilter;
import android.text.InputType;
import android.util.Log;
import android.view.*;
import android.view.inputmethod.EditorInfo;
import android.view.inputmethod.InputMethodManager;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.Toast;

import java.io.*;
import java.nio.charset.Charset;
import java.util.*;
import java.util.concurrent.*;
import java.util.zip.*;

@SuppressWarnings("deprecation")
public final class GameActivity extends Activity implements SurfaceHolder.Callback {
    static final Charset UTF8 = Charset.forName("UTF-8");
    private static final int STORAGE = 41;
    private static final int IMAGE = 42;
    static { System.loadLibrary("synonim"); }

    private static String deviceModel() {
        String manufacturer = Build.MANUFACTURER;
        String model = Build.MODEL;
        if (model.startsWith(manufacturer)) return model.toUpperCase();
        return manufacturer.toUpperCase() + " " + model;
    }

    private native void start(String root, String external, String assets, String locale, String id, String model, int w, int h, int dpi);
    private native void resize(int w, int h, int dpi);
    private native void storageResult(boolean granted);
    private native void imageResult(String path);
    private native int frame();
    private native boolean networkTick();
    private native boolean importFile(String path, byte[] name);
    private final ContentImports imports = new ContentImports(this);
    private native void lost();
    private native void stop();
    private native void focus(boolean value);
    private native void pauseGame();
    private native void resumeGame();
    private native void trim();
    private native void key(int code, boolean down);
    private native void touch(int id, int action, int x, int y);
    private native void edit(byte[] text, int caret);
    private native void gamepadDevice(int id, boolean connected, boolean crete);
    private native void gamepadKey(int id, int code, boolean down);
    private native void gamepadMotion(int id, float lx, float ly, float rx, float ry, float lt, float rt, float hx, float hy);

    private final BlockingQueue<Runnable> commands = new LinkedBlockingQueue<>();
    private final DisplaySurface display = DisplaySurface.create();
    private Object gamepads;
    private SurfaceView screen;
    private EditText editor;
    private boolean changing, pickingImage;
    private volatile int keyboardHeight;
    private boolean running = true, resumed, started, focused;
    private volatile boolean loading = true, destroyed;
    private volatile boolean multiplayer;
    private boolean serviceStarted;
    private String data, profile;
    private Thread thread;

    @Override protected void onCreate(Bundle state) {
        super.onCreate(state);
        screen = new SurfaceView(this);
        screen.getHolder().addCallback(this);
        screen.setKeepScreenOn(true);
        screen.setFocusableInTouchMode(true);
        screen.setOnTouchListener((v, e) -> {
            int action = e.getActionMasked();
            if (action == MotionEvent.ACTION_CANCEL) {
                commands.offer(() -> { if (started) touch(0, 3, 0, 0); });
            } else if (action == MotionEvent.ACTION_MOVE) {
                for (int i = 0; i < e.getPointerCount(); i++) pointer(e, i, 2);
            } else if (action == MotionEvent.ACTION_DOWN || action == MotionEvent.ACTION_POINTER_DOWN) {
                pointer(e, e.getActionIndex(), 0);
            } else if (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_POINTER_UP) {
                pointer(e, e.getActionIndex(), 1);
            }
            return true;
        });
        FrameLayout layout = new FrameLayout(this);
        layout.addView(screen);
        editor = new EditText(this) {
            @Override protected void onSelectionChanged(int start, int end) {
                super.onSelectionChanged(start, end);
                if (!changing && hasFocus() && end >= 0) {
                    int pos = Character.codePointCount(getText(), 0, end);
                    commands.offer(() -> edit(null, pos));
                }
            }
            @Override protected void onTextChanged(CharSequence text, int start, int before, int count) {
                if (!changing && hasFocus()) {
                    byte[] bytes = text.toString().getBytes(UTF8);
                    int pos = Character.codePointCount(text, 0, start + count);
                    commands.offer(() -> edit(bytes, pos));
                }
            }
            @Override public boolean onKeyPreIme(int code, KeyEvent event) {
                if (code == KeyEvent.KEYCODE_BACK && event.getAction() == KeyEvent.ACTION_UP)
                    commands.offer(() -> { if (started) key(4, true); });
                return super.onKeyPreIme(code, event);
            }
        };
        if (Build.VERSION.SDK_INT >= 11) editor.setAlpha(0);
        else {
            editor.setBackgroundDrawable(null);
            editor.setTextColor(0);
            editor.setCursorVisible(false);
        }
        editor.setVisibility(View.GONE);
        editor.setOnEditorActionListener((v, action, event) -> {
            if (event == null || event.getAction() == KeyEvent.ACTION_DOWN)
                commands.offer(() -> { key(66, true); key(66, false); });
            return true;
        });
        layout.addView(editor, 1, 1);
        layout.getViewTreeObserver().addOnGlobalLayoutListener(() -> {
            Rect bounds = new Rect();
            layout.getWindowVisibleDisplayFrame(bounds);
            keyboardHeight = editor.hasFocus() ? Math.max(0, layout.getRootView().getHeight() - bounds.bottom) : 0;
        });
        setContentView(layout);
        if (Build.VERSION.SDK_INT >= 16) {
            gamepads = new GamepadMonitor(this, (id, connected, crete) ->
                commands.offer(() -> { if (started) gamepadDevice(id, connected, crete); }));
        }
        thread = new Thread(null, this::gameLoop, "game", 16 * 1024 * 1024);
        thread.start();
        if (state == null) imports.receive(getIntent());
    }

    @Override protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        imports.receive(intent);
    }

    private void pointer(MotionEvent e, int i, int action) {
        int id = e.getPointerId(i), x = (int)e.getX(i), y = (int)e.getY(i);
        commands.offer(() -> { if (started) touch(id, action, x, y); });
    }

    private void keyboard(int mode, byte[] bytes, int limit, int flags) {
        runOnUiThread(() -> {
            if (destroyed) return;
            InputMethodManager input = (InputMethodManager)getSystemService(INPUT_METHOD_SERVICE);
            if (mode == 0) {
                input.hideSoftInputFromWindow(editor.getWindowToken(), 0);
                editor.setVisibility(View.GONE);
                screen.requestFocus();
                keyboardHeight = 0;
                fullscreen();
                return;
            }
            changing = true;
            if (mode == 1) {
                editor.setVisibility(View.VISIBLE);
                editor.setInputType((flags & 1) != 0 ? InputType.TYPE_CLASS_NUMBER :
                    InputType.TYPE_CLASS_TEXT | ((flags & 2) != 0 ? InputType.TYPE_TEXT_FLAG_MULTI_LINE : 0));
                editor.setImeOptions(EditorInfo.IME_FLAG_NO_EXTRACT_UI | EditorInfo.IME_ACTION_DONE);
                editor.setFilters(limit > 0 ? new InputFilter[]{new InputFilter.LengthFilter(limit)} : new InputFilter[0]);
            }
            String text = new String(bytes, UTF8);
            if (!text.contentEquals(editor.getText())) {
                editor.setText(text);
                editor.setSelection(editor.length());
            }
            if (mode == 1) {
                editor.requestFocus();
                editor.setSelection(editor.length());
            }
            changing = false;
            if (mode == 1) input.showSoftInput(editor, InputMethodManager.SHOW_IMPLICIT);
        });
    }

    private static boolean isGamepadKey(int code) {
        return (code >= KeyEvent.KEYCODE_BUTTON_A && code <= KeyEvent.KEYCODE_BUTTON_MODE) ||
               (code >= KeyEvent.KEYCODE_BUTTON_1 && code <= KeyEvent.KEYCODE_BUTTON_16);
    }

    @Override public boolean dispatchKeyEvent(KeyEvent event) {
        int code = event.getKeyCode();
        if (editor == null || editor.hasFocus() || code == KeyEvent.KEYCODE_VOLUME_UP ||
                code == KeyEvent.KEYCODE_VOLUME_DOWN || code == KeyEvent.KEYCODE_VOLUME_MUTE)
            return super.dispatchKeyEvent(event);
        int source = event.getSource();
        boolean fromGamepad = (source & InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD ||
                              (source & InputDevice.SOURCE_JOYSTICK) == InputDevice.SOURCE_JOYSTICK ||
                              isGamepadKey(code);
        if (fromGamepad) {
            if (event.getRepeatCount() > 0) return true;
            int id = event.getDeviceId();
            boolean down = event.getAction() == KeyEvent.ACTION_DOWN;
            commands.offer(() -> { if (started) gamepadKey(id, code, down); });
            return true;
        }
        boolean down = event.getAction() == KeyEvent.ACTION_DOWN;
        commands.offer(() -> { if (started) key(code, down); });
        return true;
    }

    @Override public boolean dispatchGenericMotionEvent(MotionEvent event) {
        if (Build.VERSION.SDK_INT >= 12 &&
                (event.getSource() & InputDevice.SOURCE_JOYSTICK) == InputDevice.SOURCE_JOYSTICK &&
                event.getAction() == MotionEvent.ACTION_MOVE) {
            int id = event.getDeviceId();
            boolean crete = Build.VERSION.SDK_INT >= 16 && gamepads != null && ((GamepadMonitor)gamepads).isCrete(id);
            float lx = event.getAxisValue(MotionEvent.AXIS_X);
            float ly = event.getAxisValue(MotionEvent.AXIS_Y);
            float hx = event.getAxisValue(MotionEvent.AXIS_HAT_X);
            float hy = event.getAxisValue(MotionEvent.AXIS_HAT_Y);
            float rx = crete ? event.getAxisValue(MotionEvent.AXIS_RX)
                             : event.getAxisValue(MotionEvent.AXIS_Z) + event.getAxisValue(MotionEvent.AXIS_RX);
            float ry = crete ? event.getAxisValue(MotionEvent.AXIS_RY)
                             : event.getAxisValue(MotionEvent.AXIS_RZ) + event.getAxisValue(MotionEvent.AXIS_RY);
            float lt = crete ? event.getAxisValue(MotionEvent.AXIS_Z)
                             : Math.max(event.getAxisValue(MotionEvent.AXIS_LTRIGGER), event.getAxisValue(MotionEvent.AXIS_BRAKE));
            float rt = crete ? event.getAxisValue(MotionEvent.AXIS_RZ)
                             : Math.max(event.getAxisValue(MotionEvent.AXIS_RTRIGGER), event.getAxisValue(MotionEvent.AXIS_GAS));
            commands.offer(() -> { if (started) gamepadMotion(id, lx, ly, rx, ry, lt, rt, hx, hy); });
            return true;
        }
        return super.dispatchGenericMotionEvent(event);
    }

    @Override public void onBackPressed() { commands.offer(() -> { if (started) key(4, true); }); }

    private void fullscreen() {
        if (Build.VERSION.SDK_INT < 14) return;
        getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_FULLSCREEN |
            View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY);
    }

    @Override public void onWindowFocusChanged(boolean value) {
        super.onWindowFocusChanged(value);
        if (value) fullscreen();
        commands.offer(() -> { focused = value; if (started) focus(value); });
    }

    @Override public void surfaceCreated(SurfaceHolder holder) {}

    @Override public void surfaceChanged(SurfaceHolder holder, int format, int w, int h) {
        Surface surface = holder.getSurface();
        int dpi = getResources().getDisplayMetrics().densityDpi;
        commands.offer(() -> {
            if (!surface.isValid() || w <= 0 || h <= 0) return;
            display.attach(holder);
            if (!started) {
                Log.i("synonim", "starting " + getPackageName() + " " + w + "x" + h + " dpi " + dpi);
                start(profile, Environment.getExternalStorageDirectory().getAbsolutePath(), data,
                    Locale.getDefault().toString(), getPackageName(), deviceModel(), w, h, dpi);
                Log.i("synonim", "game initialized");
                started = true;
                if (Build.VERSION.SDK_INT >= 16 && gamepads != null) ((GamepadMonitor)gamepads).scan();
                focus(focused);
                if (!resumed) pauseGame();
            } else {
                resize(w, h, dpi);
            }
        });
    }

    private void sync(Runnable task) {
        CountDownLatch done = new CountDownLatch(1);
        commands.offer(() -> {
            try { task.run(); } finally { done.countDown(); }
        });
        try {
            while (thread.isAlive() && !done.await(50, TimeUnit.MILLISECONDS)) {}
        } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
    }

    @Override public void surfaceDestroyed(SurfaceHolder holder) {
        if (loading) commands.offer(display::detach);
        else sync(display::detach);
    }
    @Override protected void onResume() {
        super.onResume();
        stopMultiplayerService();
        commands.offer(() -> { resumed = true; if (started) resumeGame(); });
    }

    private void stopMultiplayerService() {
        if (!serviceStarted) return;
        stopService(new Intent(this, MultiplayerService.class));
        serviceStarted = false;
    }

    @Override protected void onPause() {
        if (multiplayer && !isFinishing() && !serviceStarted) {
            try {
                Intent service = new Intent(this, MultiplayerService.class);
                if (Build.VERSION.SDK_INT >= 26) startForegroundService(service);
                else startService(service);
                serviceStarted = true;
            } catch (RuntimeException e) {
                Log.w("synonim", "cannot start multiplayer service", e);
            }
        }
        commands.offer(() -> { resumed = false; if (started) pauseGame(); });
        super.onPause();
    }
    @Override protected void onDestroy() {
        destroyed = true;
        if (Build.VERSION.SDK_INT >= 16 && gamepads != null) {
            ((GamepadMonitor)gamepads).close();
            gamepads = null;
        }
        stopMultiplayerService();
        if (!loading) sync(() -> running = false);
        super.onDestroy();
    }
    @Override public void onLowMemory() { commands.offer(() -> { if (started) trim(); }); }

    private boolean hasStorageAccess() {
        if (Build.VERSION.SDK_INT >= 30) return Environment.isExternalStorageManager();
        return checkCallingOrSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED;
    }

    private void pickImage() {
        runOnUiThread(() -> {
            if (destroyed) return;
            Intent picker = new Intent(Intent.ACTION_GET_CONTENT)
                .addCategory(Intent.CATEGORY_OPENABLE).setType("image/png");
            pickingImage = true;
            try {
                startActivityForResult(picker, IMAGE);
            } catch (RuntimeException e) {
                pickingImage = false;
                Log.w("synonim", "cannot open image picker", e);
                imports.receiveImage(null);
            }
        });
    }

    private void requestStorage() {
        runOnUiThread(() -> {
            if (destroyed) return;
            try {
                if (Build.VERSION.SDK_INT < 23) {
                    finishStorageRequest();
                } else if (Build.VERSION.SDK_INT < 30) {
                    requestPermissions(new String[]{Manifest.permission.WRITE_EXTERNAL_STORAGE}, STORAGE);
                } else {
                    try {
                        startActivityForResult(new Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                            Uri.fromParts("package", getPackageName(), null)), STORAGE);
                    } catch (ActivityNotFoundException e) {
                        startActivityForResult(new Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION), STORAGE);
                    }
                }
            } catch (ActivityNotFoundException | SecurityException e) {
                Log.w("synonim", "cannot request shared storage", e);
                finishStorageRequest();
            }
        });
    }

    private void finishStorageRequest() {
        commands.offer(() -> {
            if (started) storageResult(hasStorageAccess());
        });
    }

    @Override public void onRequestPermissionsResult(int code, String[] permissions, int[] results) {
        super.onRequestPermissionsResult(code, permissions, results);
        if (code == STORAGE) finishStorageRequest();
    }

    @Override protected void onActivityResult(int code, int result, Intent intent) {
        super.onActivityResult(code, result, intent);
        if (code == STORAGE) finishStorageRequest();
        if (code == IMAGE && pickingImage) {
            pickingImage = false;
            imports.receiveImage(result == RESULT_OK && intent != null ? intent.getData() : null);
        }
    }

    private boolean checkStorage() {
        if (!hasStorageAccess()) return false;
        try {
            File worlds = directory(new File(Environment.getExternalStorageDirectory(), "games/com.mojang/minecraftWorlds"));
            File probe = File.createTempFile(".write", ".tmp", worlds);
            return probe.delete();
        } catch (IOException | SecurityException e) {
            Log.w("synonim", "external storage unavailable", e);
            return false;
        }
    }

    private void gameLoop() {
        try {
            profile = directory(new File(getFilesDir(), "profile")).getPath();
            Log.i("synonim", "preparing game data");
            data = GameData.prepare(this);
            loading = false;
            int frames = 0;
            while (running && !destroyed) {
                if (!resumed || !display.ready()) {
                    if (started && multiplayer) {
                        Runnable next = commands.poll(50, TimeUnit.MILLISECONDS);
                        if (next != null) next.run();
                        else if (!networkTick()) {
                            multiplayer = false;
                            runOnUiThread(this::stopMultiplayerService);
                        }
                    } else {
                        commands.take().run();
                    }
                    continue;
                }
                Runnable command;
                while ((command = commands.poll()) != null) command.run();
                if (!running || !resumed || !display.ready()) continue;
                int state = frame();
                if (state == 0) break;
                multiplayer = state == 2;
                ContentImports.Image image = imports.images.poll();
                if (image != null) {
                    try {
                        imageResult(image.path);
                    } finally {
                        image.delete();
                    }
                }
                ContentImports.Entry item = imports.ready.peek();
                if (item != null && importFile(item.path, item.name)) imports.ready.poll();
                if (++frames == 120) display.reportFrame();
                display.swap();
            }
        } catch (Exception e) {
            Log.e("synonim", "game loop", e);
            runOnUiThread(() -> Toast.makeText(this, e.toString(), Toast.LENGTH_LONG).show());
        } finally {
            imports.close();
            if (started) stop();
            display.close();
            runOnUiThread(this::finish);
        }
    }

    static File directory(File path) throws IOException {
        if (!path.isDirectory() && !path.mkdirs()) throw new IOException("Cannot create " + path);
        return path;
    }
}
