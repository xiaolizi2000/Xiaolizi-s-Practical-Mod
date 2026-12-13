package com.xiaolizi.companion;

import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphics;
import net.minecraft.client.gui.screens.ChatScreen;

/**
 * 1.21.11 版：Java 21 下 java.lang.foreign 仍是预览 API，无法在普通游戏进程里安全使用，
 * 因此这一版关闭自绘候选词面板，输入法仍由原版处理。
 */
final class ImeCandidates {

    private ImeCandidates() {
    }

    static void render(GuiGraphics g, ChatScreen screen, Minecraft mc) {
    }

    static boolean click(double mx, double my) {
        return false;
    }

    static boolean hasCandidates() {
        return false;
    }

    static void clear() {
    }

    static void cancelComposition(Minecraft mc) {
    }

    static long detachIme(long hwnd) {
        return 0L;
    }

    static long ensureIme(long hwnd) {
        return 0L;
    }

    static void attachIme(long hwnd, long ctx) {
    }

    static void close() {
    }
}
