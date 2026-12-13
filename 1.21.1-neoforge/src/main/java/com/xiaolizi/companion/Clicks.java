package com.xiaolizi.companion;

/**
 * 鼠标键位：1.21.1 仍沿用 GLFW 的 0 起算（左 0、右 1、中 2）。
 */
public final class Clicks {

    public static final int LEFT = 0;
    public static final int MIDDLE = 2;
    public static final int RIGHT = 1;

    private Clicks() {
    }

    public static boolean isLeft(int button) {
        return button == LEFT;
    }

    public static boolean isRight(int button) {
        return button == RIGHT;
    }
}
