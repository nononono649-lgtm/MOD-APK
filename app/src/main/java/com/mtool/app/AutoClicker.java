package com.mtool.app;

import android.content.SharedPreferences;

import java.util.Random;

/**
 * マップ値を監視し、状態(ロビー/キルキャプ/その他)に応じたタップ位置セットを
 * マップ値が変わるまでループでタップするエンジン。
 * 検知回避のため、間隔・継続時間・座標ジッターをランダム化する。
 */
public class AutoClicker implements Runnable {
    public static final String PREFS = "clicker_prefs";

    public static final String P_LOBBY_0_X = "pos_lobby_0_x";
    public static final String P_LOBBY_0_Y = "pos_lobby_0_y";
    public static final String P_LOBBY_1_X = "pos_lobby_1_x";
    public static final String P_LOBBY_1_Y = "pos_lobby_1_y";
    public static final String P_KILL_0_X = "pos_kill_0_x";
    public static final String P_KILL_0_Y = "pos_kill_0_y";
    public static final String P_KILL_1_X = "pos_kill_1_x";
    public static final String P_KILL_1_Y = "pos_kill_1_y";
    public static final String P_OTHER_0_X = "pos_other_0_x";
    public static final String P_OTHER_0_Y = "pos_other_0_y";
    public static final String P_OTHER_1_X = "pos_other_1_x";
    public static final String P_OTHER_1_Y = "pos_other_1_y";
    public static final String P_OTHER_2_X = "pos_other_2_x";
    public static final String P_OTHER_2_Y = "pos_other_2_y";

    public static final String P_INTERVAL_MIN = "interval_min_ms";
    public static final String P_INTERVAL_MAX = "interval_max_ms";
    public static final String P_HOLD_MIN = "hold_min_ms";
    public static final String P_HOLD_MAX = "hold_max_ms";
    public static final String P_JITTER = "jitter_px";
    public static final String P_RANDOM_ORDER = "random_order";

    public static final String SAVED_PREFS = "clicker_prefs_saved";

    public static final String[] ALL_POS_KEYS = {
            P_LOBBY_0_X, P_LOBBY_0_Y,
            P_LOBBY_1_X, P_LOBBY_1_Y,
            P_KILL_0_X, P_KILL_0_Y,
            P_KILL_1_X, P_KILL_1_Y,
            P_OTHER_0_X, P_OTHER_0_Y,
            P_OTHER_1_X, P_OTHER_1_Y,
            P_OTHER_2_X, P_OTHER_2_Y
    };

    public static final String[] ALL_CONFIG_KEYS = {
            P_INTERVAL_MIN, P_INTERVAL_MAX,
            P_HOLD_MIN, P_HOLD_MAX,
            P_JITTER, P_RANDOM_ORDER
    };

    public interface Listener {
        void onTick(String status);
    }

    private final SharedPreferences prefs;
    private final Listener listener;
    private final Random random = new Random();

    private volatile boolean running = false;
    private Thread thread;

    private int currentState = MemOps.STATE_INVALID;
    private int tapCount = 0;

    public AutoClicker(SharedPreferences prefs, Listener listener) {
        this.prefs = prefs;
        this.listener = listener;
    }

    public void start() {
        if (running) return;
        running = true;
        thread = new Thread(this, "auto-clicker");
        thread.start();
    }

    public static void saveAll(SharedPreferences src, SharedPreferences dst) {
        SharedPreferences.Editor e = dst.edit();
        for (String k : ALL_POS_KEYS) e.putInt(k, src.getInt(k, 0));
        for (String k : ALL_CONFIG_KEYS) {
            if (k.equals(P_RANDOM_ORDER)) e.putBoolean(k, src.getBoolean(k, true));
            else e.putInt(k, src.getInt(k, k.equals(P_JITTER) ? 3 : k.equals(P_HOLD_MIN) ? 30 : k.equals(P_HOLD_MAX) ? 80 : 500));
        }
        e.apply();
    }

    public static void restoreAll(SharedPreferences src, SharedPreferences dst) {
        SharedPreferences.Editor e = dst.edit();
        for (String k : ALL_POS_KEYS) e.putInt(k, src.getInt(k, 0));
        for (String k : ALL_CONFIG_KEYS) {
            if (k.equals(P_RANDOM_ORDER)) e.putBoolean(k, src.getBoolean(k, true));
            else e.putInt(k, src.getInt(k, k.equals(P_JITTER) ? 3 : k.equals(P_HOLD_MIN) ? 30 : k.equals(P_HOLD_MAX) ? 80 : 500));
        }
        e.apply();
    }

    public void stop() {
        running = false;
        if (thread != null) {
            try { thread.join(1000); } catch (InterruptedException ignored) {}
            thread = null;
        }
        // 残留した接触点(ゴーストコンタクト)を確実に解放する
        MemOps.tapUp();
    }

    public boolean isRunning() {
        return running;
    }

    public int getTapCount() {
        return tapCount;
    }

    @Override
    public void run() {
        while (running) {
            int map = MemOps.getMapValue();
            int state = MemOps.getState();

            if (map < 0 || state == MemOps.STATE_INVALID) {
                safeSleep(500);
                continue;
            }

            if (state != currentState) {
                currentState = state;
                tapCount = 0;
            }

            int[][] positions = positionsFor(state);
            if (positions.length == 0) {
                safeSleep(500);
                continue;
            }

            int[] order = buildOrder(positions.length);
            boolean randomOrder = prefs.getBoolean(P_RANDOM_ORDER, true);

            for (int i = 0; i < order.length; i++) {
                if (!running) return;
                int idx = randomOrder ? order[i] : i;
                int px = positions[idx][0];
                int py = positions[idx][1];

                // 未設定(0,0)の座標はスキップして次の位置へ
                if (px == 0 && py == 0) {
                    continue;
                }

                int jitter = prefs.getInt(P_JITTER, 3);
                int jx = px + (random.nextInt(jitter * 2 + 1) - jitter);
                int jy = py + (random.nextInt(jitter * 2 + 1) - jitter);

                // 周期的スキップ: 5% の確率で1回分休止
                if (random.nextInt(100) < 5) {
                    safeSleep(intervalMs());
                    continue;
                }

                int holdMs = holdMs();
                MemOps.tapDown(jx, jy);
                safeSleep(holdMs);
                MemOps.tapUp();
                tapCount++;

                int interval = intervalMs();
                // 2% の確率で長めの休止を挿入
                if (random.nextInt(100) < 2) {
                    interval += 300 + random.nextInt(700);
                }
                safeSleep(interval);

                if (listener != null) {
                    listener.onTick("map=" + map + " taps=" + tapCount);
                }
            }
        }
    }

    private int intervalMs() {
        int min = prefs.getInt(P_INTERVAL_MIN, 500);
        int max = prefs.getInt(P_INTERVAL_MAX, 1500);
        if (max < min) max = min;
        return min + random.nextInt(max - min + 1);
    }

    private int holdMs() {
        int min = prefs.getInt(P_HOLD_MIN, 30);
        int max = prefs.getInt(P_HOLD_MAX, 80);
        if (max < min) max = min;
        return min + random.nextInt(max - min + 1);
    }

    private int[][] positionsFor(int state) {
        switch (state) {
            case MemOps.STATE_LOBBY:
                return new int[][] {
                    {prefs.getInt(P_LOBBY_0_X, 0), prefs.getInt(P_LOBBY_0_Y, 0)},
                    {prefs.getInt(P_LOBBY_1_X, 0), prefs.getInt(P_LOBBY_1_Y, 0)}
                };
            case MemOps.STATE_KILL:
                return new int[][] {
                    {prefs.getInt(P_KILL_0_X, 0), prefs.getInt(P_KILL_0_Y, 0)},
                    {prefs.getInt(P_KILL_1_X, 0), prefs.getInt(P_KILL_1_Y, 0)}
                };
            case MemOps.STATE_OTHER:
                return new int[][] {
                    {prefs.getInt(P_OTHER_0_X, 0), prefs.getInt(P_OTHER_0_Y, 0)},
                    {prefs.getInt(P_OTHER_1_X, 0), prefs.getInt(P_OTHER_1_Y, 0)},
                    {prefs.getInt(P_OTHER_2_X, 0), prefs.getInt(P_OTHER_2_Y, 0)}
                };
            default:
                return new int[0][];
        }
    }

    private int[] buildOrder(int n) {
        int[] arr = new int[n];
        for (int i = 0; i < n; i++) arr[i] = i;
        for (int i = n - 1; i > 0; i--) {
            int j = random.nextInt(i + 1);
            int tmp = arr[i];
            arr[i] = arr[j];
            arr[j] = tmp;
        }
        return arr;
    }

    private void safeSleep(long ms) {
        if (ms <= 0) return;
        try { Thread.sleep(ms); } catch (InterruptedException ignored) {}
    }
}