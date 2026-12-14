package org.synonim.client;

import android.os.Build;
import android.opengl.GLES20;
import android.util.Log;
import android.view.SurfaceHolder;
import java.nio.ByteBuffer;

abstract class DisplaySurface {
    static DisplaySurface create() {
        return Build.VERSION.SDK_INT >= 17 ? new ModernSurface() : new LegacySurface();
    }

    abstract boolean ready();
    abstract void attach(SurfaceHolder holder);
    abstract void swap();
    abstract void detach();
    abstract void close();

    void reportFrame() {
        int[] viewport = new int[4], fbo = new int[1], program = new int[1];
        int error = GLES20.glGetError();
        GLES20.glGetIntegerv(GLES20.GL_VIEWPORT, viewport, 0);
        GLES20.glGetIntegerv(GLES20.GL_FRAMEBUFFER_BINDING, fbo, 0);
        GLES20.glGetIntegerv(GLES20.GL_CURRENT_PROGRAM, program, 0);
        ByteBuffer pixel = ByteBuffer.allocateDirect(4);
        GLES20.glReadPixels(viewport[2] / 2, viewport[3] / 2, 1, 1,
            GLES20.GL_RGBA, GLES20.GL_UNSIGNED_BYTE, pixel);
        Log.i("synonim", "viewport " + viewport[2] + "x" + viewport[3] + " fbo " + fbo[0] +
            " program " + program[0] + " rgba " + Integer.toHexString(pixel.getInt(0)) +
            " error 0x" + Integer.toHexString(error) + " read 0x" + Integer.toHexString(GLES20.glGetError()));
    }
}
