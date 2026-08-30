// Mtool resident agent (loaded once via mtool_inj -e, lives until game dies)
// Channel: TCP 127.0.0.1:<PORT> - no filesystem artifacts in the game sandbox.
var PORT = 39613;
var TOKEN = 'mtool-zx91';

var myBase = null;   // 自分の UserInfor ベース (ネイティブから通知、死亡時も有効)

function getMyPtr(lib) {
  if (myBase !== null) {
    var h = (myBase.indexOf('0x') !== 0) ? ('0x' + myBase) : myBase;
    try {
      var p = ptr(h);
      if (!p.isNull()) return p;
    } catch (e) {}
  }
  return getMyUserInfo(lib);
}
function findLib() {
  // ① ARM64 端末: 従来通り
  var m = Process.findModuleByName('libMyGame.so');
  if (m) return m;
  // ② x86_64 翻訳環境: ARMライブラリは APK split のマッピングとして見える
  m = Process.findModuleByName('split_config.arm64_v8a.apk');
  if (m) return m;
  // ③ 全モジュール列挙で探索
  var mods = Process.enumerateModules();
  for (var i = 0; i < mods.length; i++) {
    var n = mods[i].name;
    if (n.indexOf('arm64_v8a') >= 0 || n.indexOf('libMyGame') >= 0) return mods[i];
  }
  return null;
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

function actEnemyKick(arg) {
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND';
  var kickAddr = lib.findExportByName('_ZN16SystemPacketSend18FMatchKickUserSlotEh');
  if (!kickAddr) return 'MSG:EXPORT_NOT_FOUND:FMatchKickUserSlot';
  var mySlot = getMySlot();
  if (mySlot < 0) return 'MSG:SELF_INFO_NULL';
  var kick = new NativeFunction(kickAddr, 'void', ['uint8']);
  var myTeam = mySlot % 2;
  send('99999 EK mySlot=' + mySlot + ' myBase=' + myBase);
  for (var i = 0; i <= 9; i++) {
    if ((i % 2) !== myTeam) {
      try { kick(i); } catch (e) {}
    }
  }
  return 'MSG:ENEMY_KICK_OK';
}

function actAllKick(arg) {
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND';
  var kickAddr = lib.findExportByName('_ZN16SystemPacketSend18FMatchKickUserSlotEh');
  if (!kickAddr) return 'MSG:EXPORT_NOT_FOUND:FMatchKickUserSlot';
  var mySlot = getMySlot();
  if (mySlot < 0) return 'MSG:SELF_INFO_NULL';
  var kick = new NativeFunction(kickAddr, 'void', ['uint8']);
  for (var i = 0; i <= 99; i++) {
    if (i !== mySlot) {
      try { kick(i); } catch (e) {}
    }
  }
  return 'MSG:ALL_KICK_OK';
}

function actEsco() {
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND';
  var userInfoPtr = getMyPtr(lib);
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

// ---- 全装飾解放 (ClassPackage::GetBonusCostumeInClassPackage) ----
var classIdMap = {
  1: 'アサルト', 2: 'メディ', 3: 'ボマー', 4: 'リーコン',
  5: 'ゴースト', 6: 'シールド', 7: 'ランチャー', 8: 'インビ',
  9: 'フック', 10: 'デスペ', 11: 'ネコ', 12: 'アイアン',
  13: 'カエル', 14: 'ホイレ', 15: 'ウンコ', 16: 'エアー',
  17: 'エレキ', 18: 'ブレード', 19: 'うさぎ', 20: 'マゴ',
  21: 'プラグ', 22: 'チュチュ', 23: 'ビベリ', 24: 'クッカー',
  25: 'ババ', 26: 'マッシュ', 27: 'べべ', 28: 'メカ',
  29: 'カオス', 30: 'オクトーバー'
};

function actGetAllCostumes(arg) {
  var cid = parseInt(arg, 10);
  if (!classIdMap[cid]) return 'MSG:NO_CLASS(' + (arg === undefined ? '' : arg) + ')';
  var lib = findLib();
  if (!lib) return 'MSG:MODULE_NOT_FOUND';
  var sym = '_ZN16SystemPacketSend12ClassPackage29GetBonusCostumeInClassPackageEhi';
  var addr = lib.findExportByName(sym);
  if (!addr) {
    try { addr = Module.findExportByName(null, sym); } catch (e) {}
  }
  if (!addr) return 'MSG:EXPORT_NOT_FOUND:GetBonusCostumeInClassPackage';
  var fn = new NativeFunction(addr, 'void', ['uchar', 'int']);
  for (var i = 2; i <= 7000; i++) {
    try { fn(cid & 0xff, i); } catch (e) { return 'MSG:COSTUMES_CALL_ERR(' + i + ')'; }
  }
  console.log('[成功] ' + classIdMap[cid] + ' の全装飾解放完了');
  return 'MSG:COSTUMES_ALL_UNLOCKED_OK';
}

// ---- ロスター走査 (Manager::User デコード → UserInfoManager 列挙) ----
// 失敗はキャッシュしない (ゲーム起動直後はシンボル/メモリが読めないことがあるため)
var _slotMgrResolved = false;
var _slotMgrAddr = null;
var _slotMgrErr = '';

function resolveSlotMgrAddr(lib) {
  if (_slotMgrResolved) return _slotMgrAddr;
  try {
    var f = lib.findExportByName('_ZN7Manager4UserEv');
    if (!f) { _slotMgrErr = 'no-export'; return null; }
    var insn0 = f.readU32();
    var insn1 = f.add(4).readU32();
    var insn2 = f.add(8).readU32();
    var insn3 = f.add(12).readU32();
    if (((insn0 & 0x9F000000) >>> 0) !== 0x90000000) { _slotMgrErr = 'not-adrp:' + (insn0 >>> 0).toString(16); return null; }
    var imm = ((insn0 >>> 5) & 0x7FFFF) << 2 | ((insn0 >>> 29) & 0x3);
    if (imm & 0x100000) imm -= 0x200000;
    if (((insn1 & 0xFFC00000) >>> 0) !== 0xF9400000) { _slotMgrErr = 'not-ldr:' + (insn1 >>> 0).toString(16); return null; }
    if ((insn2 >>> 0) !== 0xF9400000 || (insn3 >>> 0) !== 0xD65F03C0) { _slotMgrErr = 'tail:' + (insn2 >>> 0).toString(16) + '/' + (insn3 >>> 0).toString(16); return null; }
    var off = ((insn1 >>> 10) & 0xFFF) * 8;
    // NativePointer.and/sub は環境により非対応のため文字列でページ計算
    var fstr = f.toString();
    if (fstr.indexOf('0x') === 0) fstr = fstr.substring(2);
    while (fstr.length < 4) fstr = '0' + fstr;
    var pageStr = '0x' + fstr.substring(0, fstr.length - 3) + '000';
    var page = ptr(pageStr);
    var delta = imm * 4096 + off;
    var addr = (imm >= 0) ? page.add(delta) : page.sub(-delta);
    _slotMgrAddr = addr;
    _slotMgrResolved = true;
    _slotMgrErr = '';
    return addr;
  } catch (e) {
    _slotMgrErr = 'exc:' + e;
    return null;
  }
}

function collectRosterUsers() {
  var lib = findLib();
  if (!lib) return { err: 'MSG:MODULE_NOT_FOUND', users: [] };
  var slotMgr = resolveSlotMgrAddr(lib);
  if (!slotMgr) return { err: 'MSG:SLOT_MGR_NOT_FOUND(' + _slotMgrErr + ')', users: [] };
  // ネイティブ同様に2段デリファレンス: global -> P1 -> UserInfoManager*
  var p1 = slotMgr.readPointer();
  if (p1.isNull()) return { err: 'MSG:P1_NULL', users: [] };
  var mgr = p1.readPointer();
  if (mgr.isNull()) return { err: 'MSG:MGR_NULL', users: [] };
  var modulus = mgr.add(8).readU32();
  var bucketArr = mgr.readPointer();
  if (modulus === 0 || modulus > 4096 || bucketArr.isNull()) {
    return { err: 'MSG:MGR_INVALID(sm=' + slotMgr + ' p1=' + p1 + ' mgr=' + mgr + ' mod=' + modulus + ')', users: [] };
  }
  var users = [];
  for (var b = 0; b < modulus; b++) {
    var node = bucketArr.add(b * 8).readPointer();
    var guard = 0;
    while (!node.isNull() && guard < 512 && users.length < 64) {
      try {
        users.push({
          ui: node.add(0x10).readPointer(),
          seq: node.add(8).readU32()
        });
        node = node.readPointer();
        guard++;
      } catch (e) { break; }
    }
  }
  return { users: users };
}

// UserInfoManager は画面遷移でインスタンスが差し替わり、一瞬 modulus=0 の
// 窓ができる。有効な状態になるまで最大 timeoutMs まで同期的に再試行する。
function collectRosterUsersRetry(timeoutMs) {
  var deadline = Date.now() + (timeoutMs || 1500);
  var last = null;
  do {
    last = collectRosterUsers();
    if (!last.err) return last;
  } while (Date.now() < deadline);
  return last;
}


// arg 形式: 有効スロットの CSV ("3,7" 等)。空なら対象なし。
function parseSlotList(arg) {
  var slots = [];
  if (!arg || !arg.length) return slots;
  var ss = arg.split(',');
  for (var i = 0; i < ss.length; i++) {
    var n = parseInt(ss[i], 10);
    if (!isNaN(n)) slots.push(n);
  }
  return slots;
}

function actElectric(arg) {
  var argEcho = (arg === undefined ? 'undef' : arg);
  var slots = parseSlotList(arg);
  if (slots.length === 0) return 'MSG:NO_TARGETS(u=?,s=0,arg=[' + argEcho + '])';
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND(arg=' + argEcho + ')';
  var addr = lib.findExportByName('_ZN16SystemPacketSend15BuffHitElectricERK9UserInforjj');
  if (!addr) return 'MSG:EXPORT_NOT_FOUND:BuffHitElectric(arg=' + argEcho + ')';
  var myPtr = getMyPtr(lib); if (!myPtr) return 'MSG:SELF_INFO_NULL(arg=' + argEcho + ')';
  var myNum = myPtr.readS32();
  var r = collectRosterUsersRetry(1500); if (r.err) return r.err;
  var fn = new NativeFunction(addr, 'void', ['pointer', 'uint', 'uint']);
  var count = 0;
  for (var i = 0; i < r.users.length; i++) {
    var u = r.users[i];
    if (u.ui.isNull()) continue;
    try {
      var slotByte = u.ui.add(0xC8).readU8();
      if (slots.indexOf(slotByte) < 0) continue;
      if (u.ui.add(0x134).readS32() === 16) continue;
      fn(u.ui, myNum >>> 0, myNum >>> 0);
      count++;
    } catch (e) {}
  }
  if (count === 0) return 'MSG:NO_TARGETS(u=' + r.users.length + ',s=' + slots.length + ')';
  return 'MSG:ELECTRIC_OK';
}

function actMago(arg) {
  var argEcho = (arg === undefined ? 'undef' : arg);
  var slots = parseSlotList(arg);
  if (slots.length === 0) return 'MSG:NO_TARGETS(u=?,s=0,arg=[' + argEcho + '])';
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND(arg=' + argEcho + ')';
  var addr = lib.findExportByName('_ZN16SystemPacketSend20DeBuffSkillMagoTotemEjj');
  if (!addr) return 'MSG:EXPORT_NOT_FOUND:DeBuffSkillMagoTotem(arg=' + argEcho + ')';
  var myPtr = getMyPtr(lib); if (!myPtr) return 'MSG:SELF_INFO_NULL(arg=' + argEcho + ')';
  var myNum = myPtr.readS32();
  var r = collectRosterUsersRetry(1500); if (r.err) return r.err;
  var fn = new NativeFunction(addr, 'void', ['uint', 'uint']);
  var count = 0, m = 0, sl = 0, dd = 0, sf = 0, fe = 0, ferr = '';
  for (var i = 0; i < r.users.length; i++) {
    var u = r.users[i];
    try {
      var slotByte = u.ui.add(0xC8).readU8();
      if (slots.indexOf(slotByte) < 0) continue;
      sl++;
      if (u.seq === myNum) { sf++; continue; }
      if (u.ui.add(0x134).readS32() === 16) { dd++; continue; }
      fn(myNum, u.seq);
      count++;
    } catch (e) { fe++; if (!ferr) ferr = '' + e; }
  }
  if (count === 0) return 'MSG:NO_TARGETS(u=' + r.users.length + ',s=' + slots.length + ',sl=' + sl + ',dd=' + dd + ',sf=' + sf + ',fe=' + fe + ',err=' + ferr + ')';
  return 'MSG:MAGO_OK';
}

// BuffOnKhaos - Electric と同じ対象 (自分+敵)
function actBuffOnKhaos(arg) {
  var argEcho = (arg === undefined ? 'undef' : arg);
  var slots = parseSlotList(arg);
  if (slots.length === 0) return 'MSG:NO_TARGETS(u=?,s=0,arg=[' + argEcho + '])';
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND(arg=' + argEcho + ')';
  var addr = lib.findExportByName('_ZN16SystemPacketSend11BuffOnKhaosERK9UserInforS2_');
  if (!addr) return 'MSG:EXPORT_NOT_FOUND:BuffOnKhaos(arg=' + argEcho + ')';
  var myPtr = getMyPtr(lib); if (!myPtr) return 'MSG:SELF_INFO_NULL(arg=' + argEcho + ')';
  var myNum = myPtr.readS32();
  var r = collectRosterUsersRetry(1500); if (r.err) return r.err;
  var fn = new NativeFunction(addr, 'void', ['pointer', 'pointer']);
  var count = 0;
  for (var i = 0; i < r.users.length; i++) {
    var u = r.users[i];
    try {
      var slotByte = u.ui.add(0xC8).readU8();
      if (slots.indexOf(slotByte) < 0) continue;
      if (u.ui.add(0x134).readS32() === 16) continue;
      fn(myPtr, u.ui);
      count++;
    } catch (e) {}
  }
  if (count === 0) return 'MSG:NO_TARGETS(u=' + r.users.length + ',s=' + slots.length + ')';
  return 'MSG:BUFF_ON_KHAOS_OK';
}

// CreateChooChooBuff - Electric と同じ対象 (敵)
function actCreateChooChooBuff(arg) {
  var argEcho = (arg === undefined ? 'undef' : arg);
  var slots = parseSlotList(arg);
  if (slots.length === 0) return 'MSG:NO_TARGETS(u=?,s=0,arg=[' + argEcho + '])';
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND(arg=' + argEcho + ')';
  var addr = lib.findExportByName('_ZN16SystemPacketSend18CreateChooChooBuffERK9UserInfor');
  if (!addr) return 'MSG:EXPORT_NOT_FOUND:CreateChooChooBuff(arg=' + argEcho + ')';
  var r = collectRosterUsersRetry(1500); if (r.err) return r.err;
  var fn = new NativeFunction(addr, 'void', ['pointer']);
  var count = 0;
  for (var i = 0; i < r.users.length; i++) {
    var u = r.users[i];
    try {
      var slotByte = u.ui.add(0xC8).readU8();
      if (slots.indexOf(slotByte) < 0) continue;
      if (u.ui.add(0x134).readS32() === 16) continue;
      fn(u.ui);
      count++;
    } catch (e) {}
  }
  if (count === 0) return 'MSG:NO_TARGETS(u=' + r.users.length + ',s=' + slots.length + ')';
  return 'MSG:CHOO_CHOO_BUFF_OK';
}

// BuffOnWheelleg - Electric と同じ対象 (敵)
function actBuffOnWheelleg(arg) {
  var argEcho = (arg === undefined ? 'undef' : arg);
  var slots = parseSlotList(arg);
  if (slots.length === 0) return 'MSG:NO_TARGETS(u=?,s=0,arg=[' + argEcho + '])';
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND(arg=' + argEcho + ')';
  var addr = lib.findExportByName('_ZN16SystemPacketSend14BuffOnWheellegERK9UserInfor');
  if (!addr) return 'MSG:EXPORT_NOT_FOUND:BuffOnWheelleg(arg=' + argEcho + ')';
  var r = collectRosterUsersRetry(1500); if (r.err) return r.err;
  var fn = new NativeFunction(addr, 'void', ['pointer']);
  var count = 0;
  for (var i = 0; i < r.users.length; i++) {
    var u = r.users[i];
    try {
      var slotByte = u.ui.add(0xC8).readU8();
      if (slots.indexOf(slotByte) < 0) continue;
      if (u.ui.add(0x134).readS32() === 16) continue;
      fn(u.ui);
      count++;
    } catch (e) {}
  }
  if (count === 0) return 'MSG:NO_TARGETS(u=' + r.users.length + ',s=' + slots.length + ')';
  return 'MSG:BUFF_ON_WHEELLEG_OK';
}

// Mix - Electric/Mago/Khaos/ChooChoo/WheelLeg を同時発火
function actMix(arg) {
  var argEcho = (arg === undefined ? 'undef' : arg);
  var slots = parseSlotList(arg);
  if (slots.length === 0) return 'MSG:NO_TARGETS(u=?,s=0,arg=[' + argEcho + '])';
  var lib = findLib(); if (!lib) return 'MSG:MODULE_NOT_FOUND';
  var myPtr = getMyPtr(lib); if (!myPtr) return 'MSG:SELF_INFO_NULL';
  var myNum = myPtr.readS32();
  var r = collectRosterUsersRetry(1500); if (r.err) return r.err;

  var addrElec = lib.findExportByName('_ZN16SystemPacketSend15BuffHitElectricERK9UserInforjj');
  var fnElec = addrElec ? new NativeFunction(addrElec, 'void', ['pointer', 'uint', 'uint']) : null;
  var addrMago = lib.findExportByName('_ZN16SystemPacketSend20DeBuffSkillMagoTotemEjj');
  var fnMago = addrMago ? new NativeFunction(addrMago, 'void', ['uint', 'uint']) : null;
  var addrKhaos = lib.findExportByName('_ZN16SystemPacketSend11BuffOnKhaosERK9UserInforS2_');
  var fnKhaos = addrKhaos ? new NativeFunction(addrKhaos, 'void', ['pointer', 'pointer']) : null;
  var addrChoo = lib.findExportByName('_ZN16SystemPacketSend18CreateChooChooBuffERK9UserInfor');
  var fnChoo = addrChoo ? new NativeFunction(addrChoo, 'void', ['pointer']) : null;
  var addrWheel = lib.findExportByName('_ZN16SystemPacketSend14BuffOnWheellegERK9UserInfor');
  var fnWheel = addrWheel ? new NativeFunction(addrWheel, 'void', ['pointer']) : null;

  var count = 0;
  for (var i = 0; i < r.users.length; i++) {
    var u = r.users[i];
    try {
      var slotByte = u.ui.add(0xC8).readU8();
      if (slots.indexOf(slotByte) < 0) continue; // 敵リストの有効スロットのみ
      if (u.seq === myNum) continue; // 自分はスキップ
      if (u.ui.add(0x134).readS32() === 16) continue; // 死亡者スキップ
      try { if (fnElec) fnElec(u.ui, myNum >>> 0, myNum >>> 0); } catch (e) {}
      try { if (fnMago) fnMago(myNum >>> 0, u.seq); } catch (e) {}
      try { if (fnKhaos) fnKhaos(myPtr, u.ui); } catch (e) {}
      try { if (fnChoo) fnChoo(u.ui); } catch (e) {}
      try { if (fnWheel) fnWheel(u.ui); } catch (e) {}
      count++;
    } catch (e) {}
  }
  if (count === 0) return 'MSG:NO_TARGETS(u=' + r.users.length + ',s=' + slots.length + ')';
  return 'MSG:MIX_OK';
}

function getMySlot() {
  try {
    if (myBase !== null) return ptr(myBase).add(0xC8).readU8();
  } catch (e) {}
  try {
    var lib = findLib();
    var f = lib.findExportByName('_ZN5Cloud10CameraData24GetCameraUserInformationEv');
    var p = new NativeFunction(f, 'pointer', [])();
    if (!p || p.isNull()) return -1;
    return p.add(0xC8).readU8();
  } catch (e) { return -1; }
}

function getMyUserInfo(lib) {
  var f = lib.findExportByName('_ZN5Cloud10CameraData24GetCameraUserInformationEv');
  if (!f) return null;
  var fn = new NativeFunction(f, 'pointer', []);
  var p = fn();
  if (!p || p.isNull()) return null;
  return p;
}

function dispatch(action, arg) {
  try {
    if (action === 'ping') return 'pong';
    if (action === 'enemyKick') return actEnemyKick(arg);
    if (action === 'allKick') return actAllKick(arg);
    if (action === 'esco') return actEsco();
    if (action === 'botKick') return actBotKick();
    if (action === 'matchReset') return actMatchReset();
    if (action === 'electric') return actElectric(arg);
    if (action === 'mago') return actMago(arg);
    if (action === 'buffOnKhaos') return actBuffOnKhaos(arg);
    if (action === 'createChooChooBuff') return actCreateChooChooBuff(arg);
    if (action === 'buffOnWheelleg') return actBuffOnWheelleg(arg);
    if (action === 'mix') return actMix(arg);
    if (action === 'setbase') {
      myBase = (arg && arg.indexOf('0x') !== 0) ? ('0x' + arg) : (arg || null);
      return 'ok';
    }
    if (action === 'nickChange') return actNickChange(arg === undefined ? '' : arg);
    if (action === 'getAllCostumes') return actGetAllCostumes(arg);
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
  // 書き込みは前回完了後に逐次実行 (同時 write の Promise 棄却防止)
  var writeQueue = Promise.resolve();
  function send(s) {
    var u8 = new Uint8Array(s.length + 1);
    for (var i = 0; i < s.length; i++) u8[i] = s.charCodeAt(i) & 0xff;
    u8[s.length] = 10;
    writeQueue = writeQueue.then(function () {
      try { return output.write(u8.buffer); } catch (e) {}
    }, function () {});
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
      // DEBUG: 認証後の行のみエコー (先頭 99999 はアプリ側で無視される)
      try {
        var hx = '';
        for (var q = 0; q < lineBytes.length && q < 64; q++) {
          var h2 = lineBytes[q].toString(16);
          while (h2.length < 2) h2 = '0' + h2;
          hx += h2;
        }
        send('99999 L:' + lineBytes.length + ':' + hx);
      } catch (e) {}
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
