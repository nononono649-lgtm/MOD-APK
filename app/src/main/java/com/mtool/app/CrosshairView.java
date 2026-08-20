package com.mtool.app;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.view.MotionEvent;
import android.view.View;

public class CrosshairView extends View {
    private float cx, cy;
    private final Paint linePaint = new Paint();
    private final Paint centerPaint = new Paint();
    private OnPositionChange listener;

    public interface OnPositionChange {
        void onPositionChange(int x, int y);
    }

    public CrosshairView(Context context) {
        super(context);
        linePaint.setColor(Color.WHITE);
        linePaint.setStrokeWidth(dp(2));
        linePaint.setStyle(Paint.Style.STROKE);
        centerPaint.setColor(Color.rgb(0, 255, 70));
        centerPaint.setStrokeWidth(dp(3));
    }

    public void setOnPositionChange(OnPositionChange l) {
        listener = l;
    }

    @Override
    protected void onSizeChanged(int w, int h, int oldw, int oldh) {
        super.onSizeChanged(w, h, oldw, oldh);
        cx = w / 2f;
        cy = h / 2f;
        notifyPos();
    }

    @Override
    protected void onDraw(Canvas canvas) {
        super.onDraw(canvas);
        float r = dp(26);
        canvas.drawCircle(cx, cy, r, linePaint);
        canvas.drawLine(cx - r, cy, cx + r, cy, linePaint);
        canvas.drawLine(cx, cy - r, cx, cy + r, linePaint);
        float ir = dp(4);
        canvas.drawCircle(cx, cy, ir, centerPaint);
    }

    @Override
    public boolean onTouchEvent(MotionEvent e) {
        switch (e.getAction()) {
            case MotionEvent.ACTION_DOWN:
            case MotionEvent.ACTION_MOVE:
                cx = e.getX();
                cy = e.getY();
                notifyPos();
                invalidate();
                return true;
        }
        return true;
    }

    private void notifyPos() {
        if (listener != null) listener.onPositionChange(Math.round(cx), Math.round(cy));
    }

    private int dp(int v) {
        return (int) (v * getResources().getDisplayMetrics().density + 0.5f);
    }
}