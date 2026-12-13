// SPDX-License-Identifier: GPL-3.0-or-later
package tk.glucodata;

import android.content.Context;
import android.util.AttributeSet;
import android.view.View;
import android.view.ViewGroup;

/** A row-major group of menu controls. The parent ScrollView handles overflow. */
public final class MenuSection extends ViewGroup {
    private int columns;
    private int cellWidth;

    public MenuSection(Context context, AttributeSet attrs) {
        super(context, attrs);
    }

    @Override protected void onMeasure(int widthSpec, int heightSpec) {
        int width = MeasureSpec.getSize(widthSpec);
        float density = getResources().getDisplayMetrics().density;
        columns = DisplayPolicy.menuColumns(width / density, getResources().getConfiguration().fontScale);
        cellWidth = width / columns;

        int height = 0;
        for (int first = 0; first < getChildCount(); first += columns) {
            int end = Math.min(first + columns, getChildCount());
            int rowHeight = 0;
            int cellSpec = MeasureSpec.makeMeasureSpec(cellWidth, MeasureSpec.EXACTLY);
            for (int i = first; i < end; i++) {
                View child = getChildAt(i);
                child.measure(cellSpec, MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED));
                rowHeight = Math.max(rowHeight, child.getMeasuredHeight());
            }
            for (int i = first; i < end; i++) {
                View child = getChildAt(i);
                if (child.getMeasuredHeight() != rowHeight)
                    child.measure(cellSpec, MeasureSpec.makeMeasureSpec(rowHeight, MeasureSpec.EXACTLY));
            }
            height += rowHeight;
        }
        setMeasuredDimension(width, resolveSize(height, heightSpec));
    }

    @Override protected void onLayout(boolean changed, int left, int top, int right, int bottom) {
        boolean rtl = getLayoutDirection() == LAYOUT_DIRECTION_RTL;
        int y = 0;
        for (int i = 0; i < getChildCount(); i++) {
            View child = getChildAt(i);
            int column = i % columns;
            int x = rtl ? getWidth() - (column + 1) * cellWidth : column * cellWidth;
            int nextY = y + child.getMeasuredHeight();
            child.layout(x, y, x + cellWidth, nextY);
            if (column == columns - 1)
                y = nextY;
        }
    }
}
