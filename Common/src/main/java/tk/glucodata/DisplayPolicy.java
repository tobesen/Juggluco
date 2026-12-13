// SPDX-License-Identifier: GPL-3.0-or-later
package tk.glucodata;

/** Window dimensions are in dp. Kept independent of Android for JVM tests. */
public final class DisplayPolicy {
    private DisplayPolicy() {}

    public static boolean followsWindow(int smallestWidth, boolean multiWindow) {
        return smallestWidth >= 600 || multiWindow;
    }

    static boolean usePortrait(boolean followsWindow, boolean autoRotate) {
        return !followsWindow && !autoRotate;
    }

    static boolean useSquareCanvas(int width, int height) {
        int shortSide = Math.min(width, height);
        return shortSide >= 600 && Math.max(width, height) < 1.45f * shortSide;
    }

    static int menuColumns(float contentWidth, float fontScale) {
        // Leave more room for translated labels at larger text sizes.
        float minimum = 144f * Math.max(1f, fontScale);
        return Math.max(1, Math.min(4, (int) (contentWidth / minimum)));
    }
}
