#!/usr/bin/env python3
"""Stealth-patch a frida-inject binary for resident use.

Renames every externally visible 'frida' identifier (memfd names, thread
names, socket prefixes, internal composed names) with same-length neutral
substitutes so that a resident agent cannot be fingerprinted through:

  /proc/self/maps          (/memfd:frida-agent-64.so -> mtool-agent-64.so)
  /proc/<pid>/task/*/comm  (gum-js-loop / gmain / gdbus / pool-frida ...)
  /proc/net/unix           (@/frida-zymbiote-<uuid>   -> mtool-zymbiote-...)

Only lowercase standalone tokens are touched; GLib/GObject type names
("Frida.AgentContainer") never appear in maps/comm and are left intact.

Usage:
    patch_frida_stealth.py <input-binary> <output-binary>

Exits non-zero if any detection-relevant token survives the patch.
"""
import re
import sys


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    src_path, dst_path = sys.argv[1], sys.argv[2]

    data = bytearray(open(src_path, "rb").read())
    report = []

    def replace_all(old: bytes, new: bytes, nul_prefix: bool = False) -> None:
        assert len(old) == len(new), f"length mismatch: {old!r} vs {new!r}"
        count = 0
        i = data.find(old)
        while i >= 0:
            ok = True
            if nul_prefix:
                pre = data[i - 1] if i > 0 else 0x00
                ok = pre == 0x00
            if ok:
                data[i : i + len(old)] = new
                count += 1
            i = data.find(old, i + len(new))
        report.append((old.decode(), new.decode(), count))

    # 1) memfd name shown in /proc/<pid>/maps (injector side + agent side)
    replace_all(b"frida-agent-64.so", b"mtool-agent-64.so")
    replace_all(b"frida-agent-32.so", b"mtool-agent-32.so")
    replace_all(b"libfrida-", b"libmtool-")

    # 2) socket prefix visible in /proc/net/unix (followed by '-<uuid>')
    replace_all(b"frida-zymbiote", b"mtool-zymbiote")

    # 3) gum runtime thread name visible in /proc/<pid>/task/*/comm
    replace_all(b"gum-js-loop", b"auxworker01")

    # 4) glib thread names (NUL-bounded exact tokens only, never symbol text)
    replace_all(b"\x00gmain\x00", b"\x00uloop\x00")
    replace_all(b"\x00gdbus\x00", b"\x00dloop\x00")

    # 5) generic swap: every NUL-bounded lowercase 'frida...' token
    #    ('frida-helper-64', 'frida-main-loop', the bare 'frida-' composition
    #    prefix, ...) -> same-length 'mtool...' twin.
    #    EXCEPTION: the dlsym entry-point symbol 'frida_agent_main' must keep
    #    its exact name (its ELF hash table is baked into the embedded agent;
    #    renaming breaks symbol lookup). It is never externally visible.
    rx_tok = re.compile(rb"(?<=\x00)(frida[\x21-\x7e]*)(?=\x00)")
    n = 0
    for m in reversed(list(rx_tok.finditer(bytes(data)))):
        tok = m.group(1)
        if tok == b"frida_agent_main":
            continue
        data[m.start() : m.end()] = b"mtool" + tok[5:]
        n += 1
    report.append(("\\x00frida<token>*", "\\x00mtool<token>*", n))

    open(dst_path, "wb").write(bytes(data))
    import os

    os.chmod(dst_path, 0o755)

    print(f"{'pattern':<28} {'replacement':<28} count")
    print("-" * 66)
    for old, new, cnt in report:
        print(f"{old:<28} {new:<28} {cnt}")

    # verification gate
    problems = []
    for pat in (b"frida-agent-", b"frida-zymbiote", b"gum-js-loop"):
        if pat in data:
            problems.append(pat.decode())
    leftover = [
        x for x in re.findall(rb"(?<=\x00)frida[\x21-\x7e]*(?=\x00)", bytes(data))
        if x != b"frida_agent_main"
    ]
    if leftover:
        problems.extend(x.decode(errors="replace") for x in leftover[:10])
    if problems:
        print("\nFAILED: detection-relevant tokens remain:", problems)
        return 1
    print("\nOK: no externally visible 'frida' tokens remain.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
