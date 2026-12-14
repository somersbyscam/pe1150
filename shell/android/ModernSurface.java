package org.synonim.client;

import android.opengl.EGLConfig;
import android.opengl.EGLContext;
import android.opengl.EGLDisplay;
import android.opengl.EGLSurface;
import android.view.SurfaceHolder;
import android.opengl.GLES20;
import android.util.Log;

import static android.opengl.EGL14.*;

final class ModernSurface extends DisplaySurface {
    private EGLDisplay display = EGL_NO_DISPLAY;
    private EGLContext context = EGL_NO_CONTEXT;
    private EGLSurface window = EGL_NO_SURFACE, idle = EGL_NO_SURFACE;
    private EGLConfig config;

    private static void check(boolean success) {
        if (!success) throw new IllegalStateException("EGL 0x" + Integer.toHexString(eglGetError()));
    }

    private void open() {
        display = eglGetDisplay(EGL_DEFAULT_DISPLAY);
        check(display != EGL_NO_DISPLAY && eglInitialize(display, null, 0, null, 0));
        int[] attributes = {EGL_RENDERABLE_TYPE, EGL_OPENGL_ES2_BIT,
            EGL_SURFACE_TYPE, EGL_WINDOW_BIT | EGL_PBUFFER_BIT, EGL_RED_SIZE, 8,
            EGL_GREEN_SIZE, 8, EGL_BLUE_SIZE, 8, EGL_DEPTH_SIZE, 16, EGL_STENCIL_SIZE, 8, EGL_NONE};
        EGLConfig[] configs = new EGLConfig[1];
        int[] count = new int[1];
        check(eglChooseConfig(display, attributes, 0, configs, 0, 1, count, 0) && count[0] > 0);
        config = configs[0];
        context = eglCreateContext(display, config, EGL_NO_CONTEXT,
            new int[]{EGL_CONTEXT_CLIENT_VERSION, 2, EGL_NONE}, 0);
        check(context != EGL_NO_CONTEXT);
        idle = eglCreatePbufferSurface(display, config, new int[]{EGL_WIDTH, 1, EGL_HEIGHT, 1, EGL_NONE}, 0);
        check(idle != EGL_NO_SURFACE);
    }

    boolean ready() { return window != EGL_NO_SURFACE; }

    void attach(SurfaceHolder holder) {
        if (display == EGL_NO_DISPLAY) open();
        detach();
        window = eglCreateWindowSurface(display, config, holder.getSurface(), new int[]{EGL_NONE}, 0);
        check(ready() && eglMakeCurrent(display, window, window, context));
        eglSwapInterval(display, 1);
        Log.i("synonim", GLES20.glGetString(GLES20.GL_RENDERER) + " " +
            GLES20.glGetString(GLES20.GL_VERSION));
    }

    void swap() {
        if (!eglSwapBuffers(display, window)) {
            int error = eglGetError();
            if (error == EGL_BAD_SURFACE || error == EGL_BAD_NATIVE_WINDOW) detach();
            else throw new IllegalStateException("EGL swap 0x" + Integer.toHexString(error));
        }
    }

    void detach() {
        if (!ready()) return;
        eglMakeCurrent(display, idle, idle, context);
        eglDestroySurface(display, window);
        window = EGL_NO_SURFACE;
    }

    void close() {
        if (display == EGL_NO_DISPLAY) return;
        detach();
        eglMakeCurrent(display, EGL_NO_SURFACE, EGL_NO_SURFACE, EGL_NO_CONTEXT);
        if (idle != EGL_NO_SURFACE) eglDestroySurface(display, idle);
        if (context != EGL_NO_CONTEXT) eglDestroyContext(display, context);
        eglTerminate(display);
        eglReleaseThread();
    }
}
