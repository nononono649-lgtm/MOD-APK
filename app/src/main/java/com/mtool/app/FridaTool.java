package com.mtool.app;

import android.content.Context;

import java.io.BufferedReader;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;

public final class FridaTool {
    private static final String TARGET = "Milkchoco";
    private static final String BINARY_NAME = "mtool_inj";
    private static final String ASSET_BINARY = BINARY_NAME;
    private static final long SOFT_TIMEOUT_MS = 10000;
    private static final long HARD_TIMEOUT_MS = 60000;

    private static final ExecutorService EXECUTOR = Executors.newSingleThreadExecutor();
    private static final ScheduledExecutorService WATCHDOG = Executors.newSingleThreadScheduledExecutor();

    private static File binDir;
    private static volatile boolean prepared = false;
    private static volatile boolean prepareFailed = false;

    public interface Callback {
        void onResult(boolean ok, String message);
    }

    private FridaTool() {
    }

    public static void init(Context context) {
        if (prepared || prepareFailed || context == null) return;
        synchronized (FridaTool.class) {
            if (prepared || prepareFailed) return;
            try {
                File base = new File(context.getFilesDir(), "frida");
                if (!base.exists()) base.mkdirs();
                extractBinary(context, base);
                binDir = base;
                prepared = true;
            } catch (Throwable t) {
                prepareFailed = true;
            }
        }
    }

    private static void extractBinary(Context context, File base) throws Exception {
        File legacy = new File(base, "frida-inject");
        if (legacy.exists()) legacy.delete();

        File out = new File(base, BINARY_NAME);
        long expectedSize;
        InputStream probe = null;
        try {
            probe = context.getAssets().open(ASSET_BINARY);
            expectedSize = probe.available();
        } finally {
            if (probe != null) probe.close();
        }
        boolean needExtract = !out.exists() || out.length() != expectedSize || !out.canExecute();
        if (!needExtract) return;

        File tmp = new File(base, BINARY_NAME + ".tmp");
        InputStream in = null;
        OutputStream os = null;
        try {
            in = context.getAssets().open(ASSET_BINARY);
            os = new FileOutputStream(tmp);
            byte[] buf = new byte[65536];
            int n;
            while ((n = in.read(buf)) > 0) os.write(buf, 0, n);
            os.flush();
        } finally {
            if (in != null) in.close();
            if (os != null) os.close();
        }
        if (!tmp.renameTo(out)) {
            out.delete();
            if (!tmp.renameTo(out)) throw new Exception("failed to place " + BINARY_NAME);
        }
        if (!out.setExecutable(true, false)) throw new Exception("chmod failed for " + BINARY_NAME);
    }

    public static void run(final String action, final String arg, final Callback cb) {
        EXECUTOR.execute(new Runnable() {
            @Override public void run() {
                Result r = prepareFailed || binDir == null
                        ? Result.fail(-1)
                        : execute(action, arg);
                if (cb != null) cb.onResult(r.ok, r.message);
            }
        });
    }

    private static final class Result {
        final boolean ok;
        final String message;

        Result(boolean ok, String message) {
            this.ok = ok;
            this.message = message;
        }

        static Result fail(int code) {
            return new Result(false, "MSG:FRIDA_FAILED:" + code);
        }
    }

    private static Result execute(String action, String arg) {
        try {
            File scriptFile = new File(binDir, "action.js");
            FileOutputStream fos = new FileOutputStream(scriptFile);
            fos.write(payloadFor(action, arg).getBytes(StandardCharsets.UTF_8));
            fos.flush();
            fos.close();

            String cmd = new File(binDir, BINARY_NAME).getAbsolutePath()
                    + " -n " + TARGET + " -s " + scriptFile.getAbsolutePath() + " --runtime=qjs";
            ProcessBuilder pb = new ProcessBuilder("su", "-c", cmd);
            pb.redirectErrorStream(true);
            final Process p = pb.start();

            final AtomicBoolean finished = new AtomicBoolean(false);
            final AtomicBoolean killScheduled = new AtomicBoolean(false);
            final AtomicBoolean killed = new AtomicBoolean(false);

            WATCHDOG.schedule(new Runnable() {
                @Override public void run() {
                    if (!finished.get() && killed.compareAndSet(false, true)) doKill();
                }
            }, SOFT_TIMEOUT_MS, TimeUnit.MILLISECONDS);
            WATCHDOG.schedule(new Runnable() {
                @Override public void run() {
                    if (!finished.get()) {
                        try { p.destroy(); } catch (Throwable ignored) {}
                    }
                }
            }, HARD_TIMEOUT_MS, TimeUnit.MILLISECONDS);

            StringBuilder output = new StringBuilder();
            String msg = null;
            BufferedReader reader = new BufferedReader(
                    new InputStreamReader(p.getInputStream(), StandardCharsets.UTF_8));
            String line;
            while ((line = reader.readLine()) != null) {
                output.append(line).append('\n');
                String t = line.trim();
                if (t.startsWith("MSG:")) {
                    msg = t;
                    if (killScheduled.compareAndSet(false, true)) {
                        WATCHDOG.schedule(new Runnable() {
                            @Override public void run() {
                                if (killed.compareAndSet(false, true)) doKill();
                            }
                        }, 500, TimeUnit.MILLISECONDS);
                    }
                }
            }
            int code = p.waitFor();
            finished.set(true);
            try { p.destroy(); } catch (Throwable ignored) {}

            if (msg == null) {
                String trimmed = output.toString().trim();
                if (!trimmed.isEmpty()) {
                    String[] lines = trimmed.split("\n");
                    msg = lines[lines.length - 1].trim();
                }
            }
            boolean ok = msg != null && (msg.endsWith("_OK") || msg.endsWith("_DONE"));
            if (msg == null) return Result.fail(code);
            return new Result(ok, msg);
        } catch (Throwable t) {
            String m = t.getMessage();
            if (m == null || m.isEmpty()) m = t.toString();
            return new Result(false, m.startsWith("MSG:") ? m : "MSG:FRIDA_FAILED:-2");
        }
    }

    private static void doKill() {
        try {
            Process k = new ProcessBuilder("su", "-c",
                    "kill -TERM $(pidof " + BINARY_NAME + ") 2>/dev/null").start();
            k.waitFor();
        } catch (Throwable ignored) {}
    }

    private static String payloadFor(String action, String arg) {
        if ("enemyKick".equals(action)) return ENEMY_KICK_JS.replace("__SKIP_SLOTS__", skipSlots(arg));
        if ("allKick".equals(action)) return ALL_KICK_JS.replace("__SKIP_SLOTS__", skipSlots(arg));
        if ("esco".equals(action)) return ESCO_JS;
        if ("botKick".equals(action)) return BOT_KICK_JS;
        if ("matchReset".equals(action)) return MATCH_RESET_JS;
        if ("nickChange".equals(action)) {
            String name = arg == null ? "" : arg;
            return NICK_CHANGE_JS.replace("__NICK__", jsEscape(name));
        }
        return "";
    }

    private static String skipSlots(String arg) {
        StringBuilder sb = new StringBuilder("[");
        boolean first = true;
        if (arg != null && !arg.isEmpty()) {
            for (String part : arg.split(",")) {
                String t = part.trim();
                if (t.isEmpty()) continue;
                try {
                    int slot = Integer.parseInt(t);
                    if (!first) sb.append(',');
                    sb.append(slot);
                    first = false;
                } catch (NumberFormatException ignored) {}
            }
        }
        sb.append(']');
        return sb.toString();
    }

    private static String jsEscape(String s) {
        StringBuilder sb = new StringBuilder(s.length());
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case '\\': sb.append("\\\\"); break;
                case '\'': sb.append("\\'"); break;
                case '\n': sb.append("\\n"); break;
                case '\r': sb.append("\\r"); break;
                case '\t': sb.append("\\t"); break;
                default: sb.append(c);
            }
        }
        return sb.toString();
    }

    private static final String ENEMY_KICK_JS = """
            (function(){
            var lib = Process.findModuleByName('libMyGame.so');
            if (!lib) { console.log('MSG:MODULE_NOT_FOUND'); return; }

            var getCamUser = lib.findExportByName('_ZN5Cloud10CameraData24GetCameraUserInformationEv');
            if (!getCamUser) { console.log('MSG:EXPORT_NOT_FOUND:GetCameraUserInformation'); return; }

            var fnGetUser = new NativeFunction(getCamUser, 'pointer', []);
            var myPtr = fnGetUser();
            if (!myPtr || myPtr.isNull()) { console.log('MSG:SELF_INFO_NULL'); return; }
            var mySlot = myPtr.add(0xC8).readU8();

            var kickAddr = lib.findExportByName('_ZN16SystemPacketSend18FMatchKickUserSlotEh');
            if (!kickAddr) { console.log('MSG:EXPORT_NOT_FOUND:FMatchKickUserSlot'); return; }
            var kick = new NativeFunction(kickAddr, 'void', ['uint8']);

            var myTeam = mySlot % 2;
            var skipSlots = __SKIP_SLOTS__;
            var count = 0;
            for (var i = 0; i <= 100; i++) {
                if (i % 2 !== myTeam) {
                    if (skipSlots.indexOf(i) >= 0) continue;
                    try {
                        kick(i);
                        count++;
                    } catch(e) {}
                }
            }
            console.log('MSG:ENEMY_KICK_OK');
            })();
            """;

    private static final String ALL_KICK_JS = """
            (function(){
            var lib = Process.findModuleByName('libMyGame.so');
            if (!lib) { console.log('MSG:MODULE_NOT_FOUND'); return; }

            var getCamUser = lib.findExportByName('_ZN5Cloud10CameraData24GetCameraUserInformationEv');
            if (!getCamUser) { console.log('MSG:EXPORT_NOT_FOUND:GetCameraUserInformation'); return; }

            var fnGetUser = new NativeFunction(getCamUser, 'pointer', []);
            var myPtr = fnGetUser();
            if (!myPtr || myPtr.isNull()) { console.log('MSG:SELF_INFO_NULL'); return; }
            var mySlot = myPtr.add(0xC8).readU8();

            var kickAddr = lib.findExportByName('_ZN16SystemPacketSend18FMatchKickUserSlotEh');
            if (!kickAddr) { console.log('MSG:EXPORT_NOT_FOUND:FMatchKickUserSlot'); return; }
            var kick = new NativeFunction(kickAddr, 'void', ['uint8']);

            var skipSlots = __SKIP_SLOTS__;
            var count = 0;
            for (var i = 0; i <= 100; i++) {
                if (i !== mySlot) {
                    if (skipSlots.indexOf(i) >= 0) continue;
                    try {
                        kick(i);
                        count++;
                    } catch(e) {}
                }
            }
            console.log('MSG:ALL_KICK_OK');
            })();
            """;

    private static final String ESCO_JS = """
            (function(){
            var lib = Process.findModuleByName('libMyGame.so');
            if (!lib) { console.log('MSG:MODULE_NOT_FOUND'); return; }

            var getCamUser = lib.findExportByName('_ZN5Cloud10CameraData24GetCameraUserInformationEv');
            if (!getCamUser) { console.log('MSG:EXPORT_NOT_FOUND:GetCameraUserInformation'); return; }

            var fnGetUser = new NativeFunction(getCamUser, 'pointer', []);
            var userInfoPtr = fnGetUser();
            if (!userInfoPtr || userInfoPtr.isNull()) { console.log('MSG:SELF_INFO_NULL'); return; }

            var hitAddr = lib.findExportByName('_ZN16SystemPacketSend8HitSnailERK9UserInforhRKN7cocos2d4Vec3Esf');
            var healAddr = lib.findExportByName('_ZN16SystemPacketSend9HealSnailERK9UserInforhRKN7cocos2d4Vec3Esf');

            if (hitAddr) {
                var hitType = 1;
                var vec3Hit = Memory.alloc(12);
                vec3Hit.writeFloat(0.74249267578125);
                vec3Hit.add(4).writeFloat(3.1789627075195313);
                vec3Hit.add(8).writeFloat(-0.34249114990234375);
                var damage = 18688;
                var flag = 0;
                var fnHit = new NativeFunction(hitAddr, 'void', ['pointer', 'uint8', 'pointer', 'int16', 'float']);
                fnHit(userInfoPtr, hitType, vec3Hit, damage, flag);
            } else {
                console.log('MSG:EXPORT_NOT_FOUND:HitSnail');
            }

            if (healAddr) {
                var healType = 12;
                var vec3Heal = Memory.alloc(12);
                vec3Heal.writeFloat(-2.5789337158203125);
                vec3Heal.add(4).writeFloat(0.06841754913330078);
                vec3Heal.add(8).writeFloat(-1.5102081298828125);
                var healAmount = -18688;
                var flag = 0;
                var fnHeal = new NativeFunction(healAddr, 'void', ['pointer', 'uint8', 'pointer', 'int16', 'float']);
                fnHeal(userInfoPtr, healType, vec3Heal, healAmount, flag);
            } else {
                console.log('MSG:EXPORT_NOT_FOUND:HealSnail');
            }

            console.log('MSG:ESCO_DONE');
            })();
            """;

    private static final String BOT_KICK_JS = """
            (function(){
            var lib = Process.findModuleByName('libMyGame.so');
            if (!lib) { console.log('MSG:MODULE_NOT_FOUND'); return; }

            var clearAddr = lib.findExportByName('_ZN16SystemPacketSend15FMatchClearSlotEh');
            if (!clearAddr) {
                console.log('MSG:EXPORT_NOT_FOUND:FMatchClearSlot');
                return;
            }

            var clearFunc = new NativeFunction(clearAddr, 'void', ['uint8']);

            var count = 0;
            for (var i = 0; i <= 100; i++) {
                try {
                    clearFunc(i);
                    count++;
                } catch(e) {}
            }
            console.log('MSG:BOT_KICK_OK');
            })();
            """;

    private static final String MATCH_RESET_JS = """
            (function(){
            var lib=Process.findModuleByName('libMyGame.so');
            if(!lib){console.log('MSG:MODULE_NOT_FOUND');return;}
            var addr=lib.findExportByName('_ZN16SystemPacketSend11FMatchStartEv');
            if(addr){
                var fn=new NativeFunction(addr,'void',[]);
                fn();
                console.log('MSG:MATCH_RESET_OK');
            }else{console.log('MSG:EXPORT_NOT_FOUND:FMatchStart');}
            })();
            """;

    private static final String NICK_CHANGE_JS = """
            (function(){
            var lib=Process.findModuleByName('libMyGame.so');
            if(!lib){console.log('MSG:MODULE_NOT_FOUND');return;}
            var addr=lib.findExportByName('_ZN16SystemPacketSend14ChangeNicknameEhPKch');
            if(addr){
                var name = '__NICK__';
                var strPtr = Memory.allocUtf8String(name);
                var fn=new NativeFunction(addr,'void',['uint8','pointer','uint8']);
                fn(1, strPtr, 0);
                console.log('MSG:NICK_CHANGE_OK');
            }else{console.log('MSG:EXPORT_NOT_FOUND:ChangeNickname');}
            })();
            """;
}