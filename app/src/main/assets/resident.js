// Mtool resident agent (loaded once via mtool_inj -e, lives until game dies)
// Channel: TCP 127.0.0.1:<PORT> - no filesystem artifacts in the game sandbox.
var PORT = 39613;
var TOKEN = 'mtool-zx91';

function findLib() {
  return Process.findModuleByName('libMyGame.so');
}

function parseSlots(s) {
  var arr = [];
  if (!s) return arr;
  var parts = s.split(',');
  for (var i = 0; i < parts.length; i++) {
    var t = parts[i].trim();
    if (t.length) arr.push(parseInt(t, 10));
  }
  return arr;
}

function actEnemyKick(skipStr) {
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND';
  var getCamUser = lib.findExportByName('_ZN5Cloud10CameraData24GetCameraUserInformationEv');
  if (!getCamUser) return 'MSG:EXPORT_NOT_FOUND:GetCameraUserInformation';
  var fnGetUser = new NativeFunction(getCamUser, 'pointer', []);
  var myPtr = fnGetUser();
  if (!myPtr || myPtr.isNull()) return 'MSG:SELF_INFO_NULL';
  var mySlot = myPtr.add(0xC8).readU8();
  var kickAddr = lib.findExportByName('_ZN16SystemPacketSend18FMatchKickUserSlotEh');
  if (!kickAddr) return 'MSG:EXPORT_NOT_FOUND:FMatchKickUserSlot';
  var kick = new NativeFunction(kickAddr, 'void', ['uint8']);
  var myTeam = mySlot % 2;
  var skipSlots = parseSlots(skipStr);
  for (var i = 0; i <= 100; i++) {
    if (i % 2 !== myTeam) {
      if (skipSlots.indexOf(i) >= 0) continue;
      try { kick(i); } catch (e) {}
    }
  }
  return 'MSG:ENEMY_KICK_OK';
}

function actAllKick(skipStr) {
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND';
  var getCamUser = lib.findExportByName('_ZN5Cloud10CameraData24GetCameraUserInformationEv');
  if (!getCamUser) return 'MSG:EXPORT_NOT_FOUND:GetCameraUserInformation';
  var fnGetUser = new NativeFunction(getCamUser, 'pointer', []);
  var myPtr = fnGetUser();
  if (!myPtr || myPtr.isNull()) return 'MSG:SELF_INFO_NULL';
  var mySlot = myPtr.add(0xC8).readU8();
  var kickAddr = lib.findExportByName('_ZN16SystemPacketSend18FMatchKickUserSlotEh');
  if (!kickAddr) return 'MSG:EXPORT_NOT_FOUND:FMatchKickUserSlot';
  var kick = new NativeFunction(kickAddr, 'void', ['uint8']);
  var skipSlots = parseSlots(skipStr);
  for (var i = 0; i <= 100; i++) {
    if (i !== mySlot) {
      if (skipSlots.indexOf(i) >= 0) continue;
      try { kick(i); } catch (e) {}
    }
  }
  return 'MSG:ALL_KICK_OK';
}

function actEsco() {
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND';
  var getCamUser = lib.findExportByName('_ZN5Cloud10CameraData24GetCameraUserInformationEv');
  if (!getCamUser) return 'MSG:EXPORT_NOT_FOUND:GetCameraUserInformation';
  var fnGetUser = new NativeFunction(getCamUser, 'pointer', []);
  var userInfoPtr = fnGetUser();
  if (!userInfoPtr || userInfoPtr.isNull()) return 'MSG:SELF_INFO_NULL';

  var hitAddr = lib.findExportByName('_ZN16SystemPacketSend8HitSnailERK9UserInforhRKN7cocos2d4Vec3Esf');
  var healAddr = lib.findExportByName('_ZN16SystemPacketSend9HealSnailERK9UserInforhRKN7cocos2d4Vec3Esf');

  if (hitAddr) {
    var vec3Hit = Memory.alloc(12);
    vec3Hit.writeFloat(0.74249267578125);
    vec3Hit.add(4).writeFloat(3.1789627075195313);
    vec3Hit.add(8).writeFloat(-0.34249114990234375);
    var fnHit = new NativeFunction(hitAddr, 'void', ['pointer', 'uint8', 'pointer', 'int16', 'float']);
    fnHit(userInfoPtr, 1, vec3Hit, 18688, 0);
  }
  if (healAddr) {
    var vec3Heal = Memory.alloc(12);
    vec3Heal.writeFloat(-2.5789337158203125);
    vec3Heal.add(4).writeFloat(0.06841754913330078);
    vec3Heal.add(8).writeFloat(-1.5102081298828125);
    var fnHeal = new NativeFunction(healAddr, 'void', ['pointer', 'uint8', 'pointer', 'int16', 'float']);
    fnHeal(userInfoPtr, 12, vec3Heal, -18688, 0);
  }
  if (!hitAddr && !healAddr) return 'MSG:EXPORT_NOT_FOUND:HitSnail';
  return 'MSG:ESCO_DONE';
}

function actBotKick() {
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND';
  var clearAddr = lib.findExportByName('_ZN16SystemPacketSend15FMatchClearSlotEh');
  if (!clearAddr) return 'MSG:EXPORT_NOT_FOUND:FMatchClearSlot';
  var clearFunc = new NativeFunction(clearAddr, 'void', ['uint8']);
  for (var i = 0; i <= 100; i++) {
    try { clearFunc(i); } catch (e) {}
  }
  return 'MSG:BOT_KICK_OK';
}

function actMatchReset() {
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND';
  var addr = lib.findExportByName('_ZN16SystemPacketSend11FMatchStartEv');
  if (!addr) return 'MSG:EXPORT_NOT_FOUND:FMatchStart';
  var fn = new NativeFunction(addr, 'void', []);
  fn();
  return 'MSG:MATCH_RESET_OK';
}

function actNickChange(name) {
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND';
  var addr = lib.findExportByName('_ZN16SystemPacketSend14ChangeNicknameEhPKch');
  if (!addr) return 'MSG:EXPORT_NOT_FOUND:ChangeNickname';
  var strPtr = Memory.allocUtf8String(name);
  var fn = new NativeFunction(addr, 'void', ['uint8', 'pointer', 'uint8']);
  fn(1, strPtr, 0);
  return 'MSG:NICK_CHANGE_OK';
}

function dispatch(action, arg) {
  try {
    if (action === 'ping') return 'pong';
    if (action === 'enemyKick') return actEnemyKick(arg);
    if (action === 'allKick') return actAllKick(arg);
    if (action === 'esco') return actEsco();
    if (action === 'botKick') return actBotKick();
    if (action === 'matchReset') return actMatchReset();
    if (action === 'nickChange') return actNickChange(arg === undefined ? '' : arg);
    return 'MSG:UNKNOWN_ACTION';
  } catch (e) {
    return 'MSG:SCRIPT_ERR:' + e;
  }
}

console.log('MSG:RESIDENT_READY');

function utf8Decode(bytes) {
  if (!bytes || bytes.length === 0) return '';
  var out = '';
  var i = 0;
  while (i < bytes.length) {
    var b = bytes[i];
    if (b < 0x80) {
      out += String.fromCharCode(b);
      i += 1;
    } else if (b < 0xE0) {
      out += String.fromCharCode(((b & 0x1F) << 6) | (bytes[i + 1] & 0x3F));
      i += 2;
    } else if (b < 0xF0) {
      out += String.fromCharCode(
        ((b & 0x0F) << 12) | ((bytes[i + 1] & 0x3F) << 6) | (bytes[i + 2] & 0x3F)
      );
      i += 3;
    } else {
      var cp = ((b & 0x07) << 18) | ((bytes[i + 1] & 0x3F) << 12) |
               ((bytes[i + 2] & 0x3F) << 6) | (bytes[i + 3] & 0x3F);
      cp -= 0x10000;
      out += String.fromCharCode(0xD800 + (cp >> 10), 0xDC00 + (cp & 0x3FF));
      i += 4;
    }
  }
  return out;
}

function handleConnection(conn) {
  var authed = false;
  var byteBuf = [];
  var input = conn.input;
  var output = conn.output;
  function send(s) {
    try {
      var u8 = new Uint8Array(s.length + 1);
      for (var i = 0; i < s.length; i++) u8[i] = s.charCodeAt(i) & 0xff;
      u8[s.length] = 10;
      output.write(u8.buffer);
    } catch (e) {}
  }
  function pump() {
    var idx = byteBuf.indexOf(10);
    while (idx >= 0) {
      var lineBytes = byteBuf.slice(0, idx);
      byteBuf = byteBuf.slice(idx + 1);
      var line = utf8Decode(lineBytes).trim();
      if (!line.length) { idx = byteBuf.indexOf(10); continue; }
      if (!authed) {
        if (line === TOKEN) {
          authed = true;
          send('hello');
        } else {
          conn.close();
        }
        idx = byteBuf.indexOf(10);
        continue;
      }
      var sp = line.indexOf(' ');
      var seq, rest;
      if (sp < 0) { seq = line; rest = ''; } else { seq = line.substring(0, sp); rest = line.substring(sp + 1); }
      var action = rest, arg;
      var sp2 = rest.indexOf(' ');
      if (sp2 >= 0) { action = rest.substring(0, sp2); arg = rest.substring(sp2 + 1); }
      else { action = rest; arg = undefined; }
      var result = dispatch(action, arg);
      send(seq + ' ' + result);
      idx = byteBuf.indexOf(10);
    }
  }
  function readMore() {
    input.read(4096).then(function (data) {
      if (!data || data.byteLength === 0) { conn.close(); return; }
      var u8 = new Uint8Array(data);
      for (var i = 0; i < u8.length; i++) byteBuf.push(u8[i]);
      pump();
      readMore();
    }, function () { conn.close(); });
  }
  readMore();
}

Socket.listen({ host: '127.0.0.1', port: PORT }).then(function (listener) {
  function acceptLoop() {
    listener.accept().then(function (conn) {
      try { handleConnection(conn); } catch (e) {}
      acceptLoop();
    }, function () {});
  }
  acceptLoop();
}, function () {});
