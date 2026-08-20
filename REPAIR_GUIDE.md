# Mtool 修復ガイド (敵スキャン / ロスター)

ゲーム (com.gameparadiso.milkchoco) のアップデートで敵スキャンが壊れたときに、
これを読んで修復する手順。2026-08 に実際に行った作業を元にしている。

## 前提知識

敵スキャンは `Manager::User()` が返す `UserInfoManager*` からプレイヤー一覧を歩く。

```
xa_start + SLOT_MGR  (グローバル変数: UserInfoManager* を保持するスロット)
        ↓ mem_read_u64
   slot (UserInfoManager*)
        ↓ さらに deref (mem_read_u64)
   mgr  (実体)
        ↓ bucket[ui_id % modulus] を辿る
   UserInfor*
```

`SLOT_MGR` は `Manager::User()` の逆アセンブルから求まる **vaddr (xa_start からのオフセット)**。

## 自動修復の仕組み (正常系)

- `hacks_resolve_roster(GameState*)` (hacks.c)
  - `.dynsym` から `_ZN7Manager4UserEv` を探し、関数先頭の
    `adrp` + `ldr x0,[x0,#imm]` をデコードして SLOT_MGR を算出。
  - 検証: `ldr x0,[x0]` + `ret` が続くこと。
  - 成功時のみ `/data/data/com.mtool.app/roster_slot.bin` に保存。
- `roster_load_persisted(GameState*)` (hacks.c)
  - アプリ起動時 (hacks_discover_regions 内) に保存済み SLOT_MGR を復元。
  - ファイルが無ければ `SLOT_MGR` 定数 (defs.h) にフォールバック。
- 実行タイミング: **バージョン変更時のみ** (Java の checkGameVersionChanged →
  nativeRepairXa → hacks_resolve_roster)。通常起動では解決しない。
- 構造オフセット (bucket@0 / modulus@8 / size@0x18 / node+0x10 など) は
  `verify_roster_offsets()` が検証し、ズレたらログ警告のみ。

## 診断手順

### 1. ログを確認する

```bash
adb -s 127.0.0.1:5555 shell "su -c 'grep -E \"roster|resolve_roster|nativeRepairXa\" /data/data/com.mtool.app/mtool_debug.log | tail -30'"
```

- `roster: found=N` が出ていれば正常。
- `roster: slot null` が出ていれば SLOT_MGR が不正。
- `resolve_roster: ... fallback SLOT_MGR=0x...` はシンボル or パターン不一致。
- `roster_save_persisted: wrote 8 bytes` は保存成功。
- `roster_load_persisted: restored SLOT_MGR=0x...` は復元成功。

### 2. APK から .so を取り出す

```bash
# インストール済み APK から抜く場合
adb -s 127.0.0.1:5555 shell "su -c 'cp /data/app/*/com.mtool.app*/base.apk /data/local/tmp/mtool.apk'"
adb -s 127.0.0.1:5555 pull /data/local/tmp/mtool.apk /tmp/game_extract/
```

対象 .so は **ゲームのライブラリ**:
`lib/arm64-v8a/libMyGame.so` (一部環境では別名)。

```bash
mkdir -p /tmp/game_extract && cd /tmp/game_extract
unzip -o /path/to/game.apk 'lib/arm64-v8a/*' -d .
```

## SLOT_MGR の手動再導出 (自動修復が失敗した時)

### 3. シンボルを見つける

`.so` は stripped だが **.dynsym は残っている**。llvm-readelf を使う。

```bash
llvm-readelf --dyn-syms --wide libMyGame.so | grep '_ZN7Manager4UserEv'
#  例: 0x296f834  16 FUNC ... _ZN7Manager4UserEv
```

### 4. 関数を逆アセンブルする

```bash
llvm-objdump -d --start-address=0x296f834 --stop-address=0x296f850 libMyGame.so
```

期待する形 (v1.57.3):

```asm
296f834: 90007060  adrp x0, 0x377b000
296f838: f9477400  ldr  x0, [x0, #0xee8]
296f83c: f9400000  ldr  x0, [x0]
296f840: d65f03c0  ret
```

- SLOT_MGR = adrp 先ページ + ldr オフセット = **0x377b000 + 0xee8 = 0x377bee8**
- 別レジスタ (x1 等) でも同じ。`ldr x0,[x0]` + `ret` で終わること。

### 5. リロケーション表と突き合わせる (任意だが推奨)

```bash
llvm-readelf --relocations --wide libMyGame.so | grep -iE "377bee8|377b000|377aee8|37757c8"
```

実測:
- `0x377bee8 -> 0x4507ed0` (UserInfoManager* のスロット)
- `0x377aee8 -> 0x41b9c40` (別物。注意)
- `0x37757c8 -> 0x410f208` (MyClient, シンボル _ZN15UserInfoManager8MyClientE)

リロケーションの R_*_RELATIVE ターゲットが期待シンボルと一致すれば正解。

### 6. defs.h の SLOT_MGR を更新

`app/src/main/native/defs.h:80`

```c
static const uint64_t SLOT_MGR = 0x377bee8;  // ← 新値に書き換え
```

コメントに根拠 (disasm 行 + リロケーション先) を残す。

### 7. 構造オフセットも確認する

`defs.h:82-88` の `ROSTER_*` / `NODE_*` が今の .so と一致するか。

```bash
llvm-objdump -d --start-address=<GetUserByUserSeq アドレス> libMyGame.so
```

- `ldr x4,[x0,#imm]` → modulus オフセット (imm を size スケールで)
- `ldr x2,[x0]` → bucket オフセット (0 のはず)
- `ldr x2,[x0,#imm]` がリスト先頭 → GetUserByOrder の list_off
- `_ZNK15UserInfoManager4SizeEv`: `ldr w0,[x0,#0x18]` → size=0x18

実測値: bucket=0x00, modulus=0x08, size=0x18, node_next=0x00, node_seq=0x08, node_ui=0x10

## ビルドと再インストール

```bash
JAVA_HOME="/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home" \
ANDROID_HOME="$HOME/Library/Android/sdk" \
bash "scripts/build-apk.sh"
adb -s 127.0.0.1:5555 install -r "dist/Mtool.apk"
```

## 保存済み SLOT_MGR のリセット

自動修復が失敗して定数フォールバックも誤っている場合、古い保存値が残っていると
起動時に誤値を復元してしまう。デバイス上で消す:

```bash
adb -s 127.0.0.1:5555 shell "su -c 'rm -f /data/data/com.mtool.app/roster_slot.bin'"
adb -s 127.0.0.1:5555 shell "su -c 'rm -f /data/data/com.mtool.app/mtool_debug.log'"
```

## 実測値の記録 (v1.57.3, 2026-08)

| 項目 | 値 |
|---|---|
| xa_start (ELF base) | 0x7a8540d000 (実行時) |
| SLOT_MGR | 0x377bee8 |
| Manager::User | 0x296f834 (16 bytes) |
| GetUserByUserSeq | 0x28dcba4 |
| Size | 0x28dcb9c |
| GetUserByOrder | 0x28dcc14 |
| MyClient | 0x410f208 (OBJECT/bss) |
| roster 検証OK | bucket=0 modulus=8 size=18 list_off=10 |