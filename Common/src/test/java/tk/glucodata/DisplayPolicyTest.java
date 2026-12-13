// SPDX-License-Identifier: GPL-3.0-or-later
package tk.glucodata;

/** Run with DisplayPolicy on a plain JVM. */
public final class DisplayPolicyTest {
    private static void check(boolean passed, String scenario) {
        if (!passed) throw new AssertionError(scenario);
    }

    public static void main(String[] args) {
        boolean phone = DisplayPolicy.followsWindow(360, false);
        check(DisplayPolicy.usePortrait(phone, false), "phone defaults to portrait");
        check(!DisplayPolicy.usePortrait(phone, true), "respect rotation preference");
        check(!DisplayPolicy.usePortrait(DisplayPolicy.followsWindow(320, true), false), "split screen");
        check(!DisplayPolicy.usePortrait(DisplayPolicy.followsWindow(600, false), false), "tablet");
        check(!DisplayPolicy.useSquareCanvas(360, 800), "readable portrait plot");
        check(!DisplayPolicy.useSquareCanvas(600, 960), "tall tablet");
        check(DisplayPolicy.useSquareCanvas(720, 768), "unfolded");
        check(DisplayPolicy.useSquareCanvas(768, 720), "rotated unfolded");
        check(DisplayPolicy.menuColumns(256, 1) == 1, "narrow window");
        check(DisplayPolicy.menuColumns(336, 1) == 2, "phone");
        check(DisplayPolicy.menuColumns(336, 2) == 1, "large font");
        check(DisplayPolicy.menuColumns(480, 1) == 3, "medium width");
        check(DisplayPolicy.menuColumns(1024, 1) == 4, "large window");
        for (int w = 0; w <= 1600; w++) {
            for (float scale : new float[]{0.85f, 1f, 1.3f, 1.5f, 2f}) {
                int n = DisplayPolicy.menuColumns(w, scale);
                check(n >= 1 && n <= 4, "column bounds");
                check(n == 1 || w / (float)n >= 144f * Math.max(1f, scale), "cell width");
            }
        }
        System.out.println("Display policy and menu column tests passed");
    }
}
