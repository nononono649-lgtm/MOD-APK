package com.mtool.app;

import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

public final class FridaTool {
    private static final String PREFIX = "/data/data/com.termux/files/usr";
    private static final String FRIDA_HOST = "127.0.0.1:27042";
    private static final String TARGET = "Milkchoco";
    private static final long TIMEOUT_MS = 60000;

    private static final ExecutorService EXECUTOR = Executors.newSingleThreadExecutor();

    public interface Callback {
        void onResult(boolean ok, String message);
    }

    private FridaTool() {
    }

    public static void run(final String action, final String arg, final Callback cb) {
        EXECUTOR.execute(new Runnable() {
            @Override public void run() {
                String script = buildScript(payloadFor(action, arg));
                boolean ok = false;
                String message;
                try {
                    ProcessBuilder pb = new ProcessBuilder("su", "-c", "sh");
                    pb.redirectErrorStream(true);
                    final Process p = pb.start();
                    final Future<?> killer = EXECUTOR.submit(new Runnable() {
                        @Override public void run() {
                            try {
                                Thread.sleep(TIMEOUT_MS);
                                try { p.destroy(); } catch (Throwable ignored) {}
                            } catch (InterruptedException ignored) {}
                        }
                    });
                    OutputStream in = p.getOutputStream();
                    in.write(script.getBytes(StandardCharsets.UTF_8));
                    in.flush();
                    in.close();
                    String output = readAll(p.getInputStream());
                    int code = p.waitFor();
                    killer.cancel(true);
                    ok = code == 0;
                    message = lastLine(output);
                    if (message == null || message.isEmpty()) {
                        message = ok ? "MSG:FRIDA_EXECUTED" : "MSG:FRIDA_FAILED:" + code;
                    } else if (!ok && !message.startsWith("MSG:")) {
                        message = "MSG:FRIDA_FAILED:" + code;
                    }
                } catch (Throwable t) {
                    message = t.getMessage();
                    if (message == null || message.isEmpty()) message = t.toString();
                }
                if (cb != null) cb.onResult(ok, message);
            }
        });
    }

    private static String readAll(InputStream stream) throws Exception {
        StringBuilder sb = new StringBuilder();
        BufferedReader reader = new BufferedReader(new InputStreamReader(stream, StandardCharsets.UTF_8));
        String line;
        while ((line = reader.readLine()) != null) {
            sb.append(line).append('\n');
        }
        return sb.toString();
    }

    private static String lastLine(String output) {
        if (output == null) return null;
        String trimmed = output.trim();
        if (trimmed.isEmpty()) return null;
        String[] lines = trimmed.split("\n");
        return lines[lines.length - 1].trim();
    }

    private static String buildScript(String js) {
        String escaped = js.replace("'", "'\\''");
        return "export PREFIX=" + PREFIX + "\n"
                + "export PATH=$PREFIX/bin:$PATH\n"
                + "export LD_LIBRARY_PATH=$PREFIX/lib\n"
                + "frida -H " + FRIDA_HOST + " -n " + TARGET + " -q --runtime=qjs -e '" + escaped + "'\n";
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
            var lib = Process.findModuleByName('libMyGame.so');
            if (!lib) { console.log('MSG:MODULE_NOT_FOUND'); quit(); }

            var getCamUser = lib.findExportByName('_ZN5Cloud10CameraData24GetCameraUserInformationEv');
            if (!getCamUser) { console.log('MSG:EXPORT_NOT_FOUND:GetCameraUserInformation'); quit(); }

            var fnGetUser = new NativeFunction(getCamUser, 'pointer', []);
            var myPtr = fnGetUser();
            if (!myPtr || myPtr.isNull()) { console.log('MSG:SELF_INFO_NULL'); quit(); }
            var mySlot = myPtr.add(0xC8).readU8();

            var kickAddr = lib.findExportByName('_ZN16SystemPacketSend18FMatchKickUserSlotEh');
            if (!kickAddr) { console.log('MSG:EXPORT_NOT_FOUND:FMatchKickUserSlot'); quit(); }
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
            """;

    private static final String ALL_KICK_JS = """
            var lib = Process.findModuleByName('libMyGame.so');
            if (!lib) { console.log('MSG:MODULE_NOT_FOUND'); quit(); }

            var getCamUser = lib.findExportByName('_ZN5Cloud10CameraData24GetCameraUserInformationEv');
            if (!getCamUser) { console.log('MSG:EXPORT_NOT_FOUND:GetCameraUserInformation'); quit(); }

            var fnGetUser = new NativeFunction(getCamUser, 'pointer', []);
            var myPtr = fnGetUser();
            if (!myPtr || myPtr.isNull()) { console.log('MSG:SELF_INFO_NULL'); quit(); }
            var mySlot = myPtr.add(0xC8).readU8();

            var kickAddr = lib.findExportByName('_ZN16SystemPacketSend18FMatchKickUserSlotEh');
            if (!kickAddr) { console.log('MSG:EXPORT_NOT_FOUND:FMatchKickUserSlot'); quit(); }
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
            """;

    private static final String ESCO_JS = """
            var lib = Process.findModuleByName('libMyGame.so');
            if (!lib) { console.log('MSG:MODULE_NOT_FOUND'); quit(); }

            var getCamUser = lib.findExportByName('_ZN5Cloud10CameraData24GetCameraUserInformationEv');
            if (!getCamUser) { console.log('MSG:EXPORT_NOT_FOUND:GetCameraUserInformation'); quit(); }

            var fnGetUser = new NativeFunction(getCamUser, 'pointer', []);
            var userInfoPtr = fnGetUser();
            if (!userInfoPtr || userInfoPtr.isNull()) { console.log('MSG:SELF_INFO_NULL'); quit(); }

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
            """;

    private static final String BOT_KICK_JS = """
            var lib = Process.findModuleByName('libMyGame.so');
            if (!lib) { console.log('MSG:MODULE_NOT_FOUND'); quit(); }

            var clearAddr = lib.findExportByName('_ZN16SystemPacketSend15FMatchClearSlotEh');
            if (!clearAddr) {
                console.log('MSG:EXPORT_NOT_FOUND:FMatchClearSlot');
                quit();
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
            """;

    private static final String MATCH_RESET_JS = """
            var lib=Process.findModuleByName('libMyGame.so');
            if(!lib){console.log('MSG:MODULE_NOT_FOUND');quit();}
            var addr=lib.findExportByName('_ZN16SystemPacketSend11FMatchStartEv');
            if(addr){
                var fn=new NativeFunction(addr,'void',[]);
                fn();
                console.log('MSG:MATCH_RESET_OK');
            }else{console.log('MSG:EXPORT_NOT_FOUND:FMatchStart');}
            """;

    private static final String NICK_CHANGE_JS = """
            var lib=Process.findModuleByName('libMyGame.so');
            if(!lib){console.log('MSG:MODULE_NOT_FOUND');quit();}
            var addr=lib.findExportByName('_ZN16SystemPacketSend14ChangeNicknameEhPKch');
            if(addr){
                var name = '__NICK__';
                var strPtr = Memory.allocUtf8String(name);
                var fn=new NativeFunction(addr,'void',['uint8','pointer','uint8']);
                fn(1, strPtr, 0);
                console.log('MSG:NICK_CHANGE_OK');
            }else{console.log('MSG:EXPORT_NOT_FOUND:ChangeNickname');}
            """;
}
