package org.synonim.client;

import javax.microedition.khronos.egl.EGLConfig;
import javax.microedition.khronos.egl.EGLContext;
import javax.microedition.khronos.egl.EGLDisplay;
import javax.microedition.khronos.egl.EGLSurface;
import javax.microedition.khronos.egl.EGL10;
import android.view.SurfaceHolder;
import android.opengl.GLES20;
import android.util.Log;

import static javax.microedition.khronos.egl.EGL10.*;

final class LegacySurface extends DisplaySurface {
    private final EGL10 egl = (EGL10) EGLContext.getEGL();
    private static final int EGL_OPENGL_ES2_BIT = 4;
    private static final int EGL_CONTEXT_CLIENT_VERSION = 0x3098;
    private EGLDisplay display = EGL_NO_DISPLAY;
    private EGLContext context = EGL_NO_CONTEXT;
    private EGLSurface window = EGL_NO_SURFACE, idle = EGL_NO_SURFACE;
    private EGLConfig config;

    private void check(boolean success) {
        if (!success) throw new IllegalStateException("EGL 0x" + Integer.toHexString(egl.eglGetError()));
    }

    private EGLConfig choose(int red, int green, int blue, int stencil) {
        int[] attributes = {EGL_RENDERABLE_TYPE, EGL_OPENGL_ES2_BIT,
            EGL_SURFACE_TYPE, EGL_WINDOW_BIT | EGL_PBUFFER_BIT, EGL_RED_SIZE, red,
            EGL_GREEN_SIZE, green, EGL_BLUE_SIZE, blue, EGL_DEPTH_SIZE, 16, EGL_STENCIL_SIZE, stencil, EGL_NONE};
        EGLConfig[] configs = new EGLConfig[1];
        int[] count = new int[1];
        check(egl.eglChooseConfig(display, attributes, configs, 1, count));
        return count[0] > 0 ? configs[0] : null;
    }

    private void open() {
        display = egl.eglGetDisplay(EGL_DEFAULT_DISPLAY);
        check(display != EGL_NO_DISPLAY && egl.eglInitialize(display, new int[2]));
        config = choose(8, 8, 8, 8);
        if (config == null) config = choose(5, 6, 5, 0);
        if (config == null) throw new IllegalStateException("No compatible OpenGL ES 2.0 configuration");
        context = egl.eglCreateContext(display, config, EGL_NO_CONTEXT,
            new int[]{EGL_CONTEXT_CLIENT_VERSION, 2, EGL_NONE});
        check(context != EGL_NO_CONTEXT);
        idle = egl.eglCreatePbufferSurface(display, config, new int[]{EGL_WIDTH, 1, EGL_HEIGHT, 1, EGL_NONE});
        check(idle != EGL_NO_SURFACE);
    }

    boolean ready() { return window != EGL_NO_SURFACE; }

    void attach(SurfaceHolder holder) {
        if (display == EGL_NO_DISPLAY) open();
        detach();
        window = egl.eglCreateWindowSurface(display, config, holder, new int[]{EGL_NONE});
        check(ready() && egl.eglMakeCurrent(display, window, window, context));
        Log.i("synonim", GLES20.glGetString(GLES20.GL_RENDERER) + " " +
            GLES20.glGetString(GLES20.GL_VERSION));
    }

    void swap() {
        if (!egl.eglSwapBuffers(display, window)) {
            int error = egl.eglGetError();
            if (error == EGL_BAD_SURFACE || error == EGL_BAD_NATIVE_WINDOW) detach();
            else throw new IllegalStateException("EGL swap 0x" + Integer.toHexString(error));
        }
    }

    void detach() {
        if (!ready()) return;
        egl.eglMakeCurrent(display, idle, idle, context);
        egl.eglDestroySurface(display, window);
        window = EGL_NO_SURFACE;
    }

    void close() {
        if (display == EGL_NO_DISPLAY) return;
        detach();
        egl.eglMakeCurrent(display, EGL_NO_SURFACE, EGL_NO_SURFACE, EGL_NO_CONTEXT);
        if (idle != EGL_NO_SURFACE) egl.eglDestroySurface(display, idle);
        if (context != EGL_NO_CONTEXT) egl.eglDestroyContext(display, context);
        egl.eglTerminate(display);
    }
}
