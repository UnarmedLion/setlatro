import hashlib
import os
import struct
import subprocess
import zipfile
import zlib

TEMPLATE_APK = "overtrick_work/templates/android_release.apk"
PROJECT_DIR = "setlatro"
UNSIGNED_APK = "setlatro/Setlatro_unsigned.apk"
SIGNED_APK = "setlatro/Setlatro-Android.apk"
PFX_PATH = os.path.abspath("setlatro/setlatro_key.pfx")
CERT_PATH = os.path.abspath("setlatro/setlatro_cert.der")
SIGNED_DATA_TMP = os.path.abspath("setlatro/v2_signed_data.bin")
SIG_TMP = os.path.abspath("setlatro/v2_sig.bin")

PKG_NAME = "com.setlatro.android"
APP_LABEL = "Setlatro"
VERSION_NAME = "1.2.2"

ICON_REPLACEMENTS = {
    "res/drawable/splash_icon.webp": "setlatro/icons/splash_432.png",
    "res/mipmap-mdpi-v4/icon.webp": "setlatro/icons/icon_48.png",
    "res/mipmap-hdpi-v4/icon.webp": "setlatro/icons/icon_72.png",
    "res/mipmap-xhdpi-v4/icon.webp": "setlatro/icons/icon_96.png",
    "res/mipmap-xxhdpi-v4/icon.webp": "setlatro/icons/icon_144.png",
    "res/mipmap-xxxhdpi-v4/icon.webp": "setlatro/icons/icon_192.png",
    "res/mipmap/icon.webp": "setlatro/icons/icon_192.png",
    "res/mipmap-mdpi-v4/icon_foreground.webp": "setlatro/icons/fg_108.png",
    "res/mipmap-hdpi-v4/icon_foreground.webp": "setlatro/icons/fg_162.png",
    "res/mipmap-xhdpi-v4/icon_foreground.webp": "setlatro/icons/fg_216.png",
    "res/mipmap-xxhdpi-v4/icon_foreground.webp": "setlatro/icons/fg_324.png",
    "res/mipmap-xxxhdpi-v4/icon_foreground.webp": "setlatro/icons/fg_432.png",
    "res/mipmap/icon_foreground.webp": "setlatro/icons/fg_108.png",
    "res/mipmap-mdpi-v4/icon_background.webp": "setlatro/icons/bg_108.png",
    "res/mipmap-hdpi-v4/icon_background.webp": "setlatro/icons/bg_162.png",
    "res/mipmap-xhdpi-v4/icon_background.webp": "setlatro/icons/bg_216.png",
    "res/mipmap-xxhdpi-v4/icon_background.webp": "setlatro/icons/bg_324.png",
    "res/mipmap-xxxhdpi-v4/icon_background.webp": "setlatro/icons/bg_432.png",
    "res/mipmap/icon_background.webp": "setlatro/icons/bg_108.png",
    "res/mipmap-mdpi-v4/icon_monochrome.webp": "setlatro/icons/mono_108.png",
    "res/mipmap-hdpi-v4/icon_monochrome.webp": "setlatro/icons/mono_162.png",
    "res/mipmap-xhdpi-v4/icon_monochrome.webp": "setlatro/icons/mono_216.png",
    "res/mipmap-xxhdpi-v4/icon_monochrome.webp": "setlatro/icons/mono_324.png",
    "res/mipmap-xxxhdpi-v4/icon_monochrome.webp": "setlatro/icons/mono_432.png",
    "res/mipmap/icon_monochrome.webp": "setlatro/icons/mono_108.png",
}


def encode_ecfg_bool(val: bool) -> bytes:
    return struct.pack("<II", 1, 1 if val else 0)


def encode_ecfg_int(val: int) -> bytes:
    return struct.pack("<Ii", 2, val)


def encode_ecfg_string(val: str) -> bytes:
    b = val.encode("utf-8")
    pad = (4 - (len(b) % 4)) % 4
    return struct.pack("<II", 4, len(b)) + b + (b"\x00" * pad)


def encode_ecfg_color(r: float, g: float, b: float, a: float = 1.0) -> bytes:
    return struct.pack("<Iffff", 20, r, g, b, a)


def encode_ecfg_packed_string_array(items: list[str]) -> bytes:
    out = bytearray(struct.pack("<II", 34, len(items)))
    for s in items:
        b = s.encode("utf-8")
        pad = (4 - (len(b) % 4)) % 4
        out += struct.pack("<I", len(b)) + b + (b"\x00" * pad)
    return bytes(out)


def build_project_binary() -> bytes:
    entries = [
        ("application/config/name", encode_ecfg_string(APP_LABEL)),
        ("application/config/version", encode_ecfg_string(VERSION_NAME)),
        ("application/run/main_scene", encode_ecfg_string("res://main.tscn")),
        ("application/config/features", encode_ecfg_packed_string_array(["4.7", "GL Compatibility"])),
        ("application/boot_splash/bg_color", encode_ecfg_color(0.07, 0.08, 0.14, 1.0)),
        ("application/boot_splash/show_image", encode_ecfg_bool(False)),
        ("display/window/size/viewport_width", encode_ecfg_int(1280)),
        ("display/window/size/viewport_height", encode_ecfg_int(720)),
        ("display/window/size/mode", encode_ecfg_int(3)),
        ("display/window/stretch/mode", encode_ecfg_string("canvas_items")),
        ("display/window/stretch/aspect", encode_ecfg_string("expand")),
        ("display/window/handheld/orientation", encode_ecfg_int(4)),
        ("input_devices/pointing/emulate_mouse_from_touch", encode_ecfg_bool(True)),
        ("rendering/renderer/rendering_method", encode_ecfg_string("gl_compatibility")),
        ("rendering/renderer/rendering_method.mobile", encode_ecfg_string("gl_compatibility")),
    ]
    out = bytearray(b"ECFG")
    out += struct.pack("<I", len(entries))
    for k, v in entries:
        kb = k.encode("utf-8")
        out += struct.pack("<I", len(kb)) + kb
        out += struct.pack("<I", len(v)) + v
    return bytes(out)


def encode_utf16_str(s: str) -> bytes:
    u16 = s.encode("utf-16le")
    n = len(u16) // 2
    if n >= 0x8000:
        hdr = struct.pack("<HH", 0x8000 | ((n >> 16) & 0x7FFF), n & 0xFFFF)
    else:
        hdr = struct.pack("<H", n)
    return hdr + u16 + b"\x00\x00"


def patch_axml(axml: bytes) -> bytes:
    assert axml[:4] == b"\x03\x00\x08\x00", "Not AXML"
    pos = 8
    sp_type, sp_hdr_size, sp_size, str_count, style_count, flags, str_start, style_start = struct.unpack_from("<HHIIIIII", axml, pos)
    assert sp_type == 0x0001 and style_count == 0
    assert not bool(flags & (1 << 8)), "Expected UTF-16LE string pool"

    offsets = struct.unpack_from(f"<{str_count}I", axml, pos + sp_hdr_size)
    strings = []
    for off in offsets:
        p = pos + str_start + off
        ulen, = struct.unpack_from("<H", axml, p); p += 2
        if ulen & 0x8000:
            ulen2, = struct.unpack_from("<H", axml, p); p += 2
            ulen = ((ulen & 0x7FFF) << 16) | ulen2
        strings.append(axml[p:p + ulen * 2].decode("utf-16le"))

    repl = {
        "com.godot.game": PKG_NAME,
        "com.godot.game.fileprovider": f"{PKG_NAME}.fileprovider",
        "com.godot.game.androidx-startup": f"{PKG_NAME}.androidx-startup",
        "1.0": VERSION_NAME,
    }
    strings = [repl.get(s, s) for s in strings]

    def add_str(s):
        if s in strings:
            return strings.index(s)
        strings.append(s)
        return len(strings) - 1

    label_str_idx = add_str(APP_LABEL)
    uses_perm_str_idx = add_str("uses-permission")
    vibrate_perm_str_idx = add_str("android.permission.VIBRATE")

    pos += sp_size
    rm_type, rm_hdr, rm_size = struct.unpack_from("<HHI", axml, pos)
    assert rm_type == 0x0180
    rm_chunk = axml[pos:pos + rm_size]
    rm_count = (rm_size - rm_hdr) // 4
    rids = list(struct.unpack_from(f"<{rm_count}I", axml, pos + rm_hdr))
    pos += rm_size

    android_ns_idx = strings.index("http://schemas.android.com/apk/res/android")
    name_attr_idx = rids.index(0x01010003)

    new_offsets = []
    blob = bytearray()
    for s in strings:
        new_offsets.append(len(blob))
        blob += encode_utf16_str(s)
    while len(blob) % 4 != 0:
        blob += b"\x00"

    new_str_start = 28 + 4 * len(strings)
    new_sp_size = new_str_start + len(blob)
    new_sp = bytearray()
    new_sp += struct.pack("<HHIIIIII", 0x0001, 28, new_sp_size, len(strings), 0, flags, new_str_start, 0)
    new_sp += struct.pack(f"<{len(strings)}I", *new_offsets)
    new_sp += blob

    body = bytearray()
    injected_vibrate = False
    while pos < len(axml):
        ctype, chdr, csize = struct.unpack_from("<HHI", axml, pos)
        chunk = bytearray(axml[pos:pos + csize])

        if ctype == 0x0102:
            line, comment, ns, name, attr_start, attr_size, attr_count, id_idx, class_idx, style_idx = struct.unpack_from(
                "<IIIIHHHHHH", chunk, 8
            )
            tag = strings[name]

            if tag == "application" and not injected_vibrate:
                injected_vibrate = True
                perm_start = struct.pack(
                    "<HHIIIIIHHHHHH",
                    0x0102, 16, 56,
                    line, 0xFFFFFFFF, 0xFFFFFFFF, uses_perm_str_idx,
                    20, 20, 1, 0, 0, 0
                ) + struct.pack(
                    "<IIIHBBi",
                    android_ns_idx, name_attr_idx, vibrate_perm_str_idx,
                    8, 0, 3, vibrate_perm_str_idx
                )
                perm_end = struct.pack(
                    "<HHIIIII",
                    0x0103, 16, 24,
                    line, 0xFFFFFFFF, 0xFFFFFFFF, uses_perm_str_idx
                )
                body += perm_start + perm_end

            if tag == "application":
                for a in range(attr_count):
                    aoff = 16 + attr_start + a * attr_size
                    ans, aname, araw, asize, azero, atype, adata = struct.unpack_from("<IIIHBBi", chunk, aoff)
                    if aname < len(rids) and rids[aname] == 0x01010001:
                        struct.pack_into("<IIIHBBi", chunk, aoff, ans, aname, label_str_idx, 8, 0, 3, label_str_idx)

            elif tag == "activity":
                is_godot_app = False
                for a in range(attr_count):
                    aoff = 16 + attr_start + a * attr_size
                    ans, aname, araw, asize, azero, atype, adata = struct.unpack_from("<IIIHBBi", chunk, aoff)
                    if aname < len(rids) and rids[aname] == 0x01010003 and atype == 3 and strings[adata] == "com.godot.game.GodotApp":
                        is_godot_app = True
                if is_godot_app:
                    for a in range(attr_count):
                        aoff = 16 + attr_start + a * attr_size
                        ans, aname, araw, asize, azero, atype, adata = struct.unpack_from("<IIIHBBi", chunk, aoff)
                        if aname < len(rids) and rids[aname] == 0x0101001E:
                            struct.pack_into("<IIIHBBi", chunk, aoff, ans, aname, 0xFFFFFFFF, 8, 0, 16, 6)

        body += chunk
        pos += csize

    total_size = 8 + len(new_sp) + len(rm_chunk) + len(body)
    return struct.pack("<HHI", 0x0003, 8, total_size) + bytes(new_sp) + rm_chunk + bytes(body)


def collect_game_assets() -> list[tuple[str, bytes]]:
    entries = []
    entries.append(("project.binary", build_project_binary()))
    rel_files = [
        "project.godot",
        "main.tscn",
        ".godot/global_script_class_cache.cfg",
    ]
    scripts_dir = os.path.join(PROJECT_DIR, "scripts")
    for fn in sorted(os.listdir(scripts_dir)):
        if fn.endswith(".gd"):
            rel_files.append(f"scripts/{fn}")
    sprites_dir = os.path.join(PROJECT_DIR, "assets", "sprites")
    if os.path.isdir(sprites_dir):
        for root_dir, _, files in sorted(os.walk(sprites_dir)):
            for fn in sorted(files):
                if fn.endswith((".webp", ".png")):
                    abs_f = os.path.join(root_dir, fn)
                    rel_f = os.path.relpath(abs_f, PROJECT_DIR).replace("\\", "/")
                    rel_files.append(rel_f)
    for rf in rel_files:
        full = os.path.join(PROJECT_DIR, rf)
        with open(full, "rb") as f:
            entries.append((rf, f.read()))
    return entries


def build_apk_zip(dst_apk: str, patched_manifest: bytes, game_assets: list):
    zip_entries = []
    with zipfile.ZipFile(TEMPLATE_APK, "r") as zin:
        for info in zin.infolist():
            fn = info.filename
            if fn.startswith("META-INF/") and (
                fn == "META-INF/MANIFEST.MF"
                or fn.endswith((".SF", ".RSA", ".DSA", ".EC"))
            ):
                continue
            if fn.startswith("lib/") and not fn.startswith("lib/arm64-v8a/"):
                continue

            if fn == "AndroidManifest.xml":
                data = patched_manifest
                compress = zipfile.ZIP_DEFLATED
            elif fn in ICON_REPLACEMENTS:
                with open(ICON_REPLACEMENTS[fn], "rb") as f:
                    data = f.read()
                compress = zipfile.ZIP_STORED
            else:
                data = zin.read(fn)
                compress = info.compress_type
            zip_entries.append((fn, data, compress, info.date_time))

    dt = (2026, 12, 17, 18, 30, 0)
    for path, data in game_assets:
        zip_entries.append(("assets/" + path, data, zipfile.ZIP_DEFLATED, dt))

    cl_args = ["--fullscreen", "--edge_to_edge"]
    cl_buf = bytearray(struct.pack("<I", len(cl_args)))
    for arg in cl_args:
        ab = arg.encode("utf-8")
        cl_buf += struct.pack("<I", len(ab)) + ab
    zip_entries.append(("assets/_cl_", bytes(cl_buf), zipfile.ZIP_STORED, dt))

    cd_records = bytearray()
    with open(dst_apk, "wb") as fout:
        for fn, data, compress, dt_item in zip_entries:
            fn_bytes = fn.encode("utf-8")
            crc = zlib.crc32(data) & 0xFFFFFFFF
            if compress == zipfile.ZIP_DEFLATED:
                co = zlib.compressobj(6, zlib.DEFLATED, -15)
                comp_data = co.compress(data) + co.flush()
            else:
                comp_data = data

            extra = b""
            if compress == zipfile.ZIP_STORED:
                align = 4096 if fn.endswith(".so") else 4
                cur = fout.tell()
                data_start = cur + 30 + len(fn_bytes)
                rem = data_start % align
                if rem != 0:
                    extra = b"\x00" * (align - rem)

            dos_time = (dt_item[3] << 11) | (dt_item[4] << 5) | (dt_item[5] // 2)
            dos_date = ((max(dt_item[0], 1980) - 1980) << 9) | (dt_item[1] << 5) | dt_item[2]

            local_off = fout.tell()
            local_hdr = struct.pack(
                "<IHHHHHIIIHH",
                0x04034B50, 20, 0, compress, dos_time, dos_date,
                crc, len(comp_data), len(data), len(fn_bytes), len(extra),
            )
            fout.write(local_hdr)
            fout.write(fn_bytes)
            fout.write(extra)
            fout.write(comp_data)

            cd_hdr = struct.pack(
                "<IHHHHHHIIIHHHHHII",
                0x02014B50, 20, 20, 0, compress, dos_time, dos_date,
                crc, len(comp_data), len(data), len(fn_bytes), 0, 0, 0, 0, 0, local_off,
            )
            cd_records += cd_hdr + fn_bytes

        cd_offset = fout.tell()
        fout.write(cd_records)
        cd_size = len(cd_records)
        eocd = struct.pack(
            "<IHHHHIIH",
            0x06054B50, 0, 0, len(zip_entries), len(zip_entries), cd_size, cd_offset, 0,
        )
        fout.write(eocd)


def read_asn1_tlv(buf, pos):
    tag = buf[pos]; pos += 1
    first = buf[pos]; pos += 1
    if first < 0x80:
        length = first
    else:
        nbytes = first & 0x7F
        length = int.from_bytes(buf[pos:pos + nbytes], "big")
        pos += nbytes
    return tag, pos, pos + length


def extract_spki_from_cert(cert_der: bytes) -> bytes:
    _, s, _ = read_asn1_tlv(cert_der, 0)
    _, p, end = read_asn1_tlv(cert_der, s)
    fields = []
    while p < end:
        start = p
        tag, _, nxt = read_asn1_tlv(cert_der, p)
        fields.append((tag, cert_der[start:nxt]))
        p = nxt
    spki_idx = 6 if fields[0][0] == 0xA0 else 5
    return fields[spki_idx][1]


def lp(data: bytes) -> bytes:
    return struct.pack("<I", len(data)) + data


def chunked_sha256(sections):
    CHUNK = 1024 * 1024
    digests = []
    for sec in sections:
        off = 0
        n = len(sec)
        while off < n:
            part = sec[off:off + CHUNK]
            h = hashlib.sha256()
            h.update(b"\xa5")
            h.update(struct.pack("<I", len(part)))
            h.update(part)
            digests.append(h.digest())
            off += len(part)
    top = hashlib.sha256()
    top.update(b"\x5a")
    top.update(struct.pack("<I", len(digests)))
    for d in digests:
        top.update(d)
    return top.digest()


def sign_apk_v2(unsigned_apk: str, signed_apk: str):
    with open(unsigned_apk, "rb") as f:
        apk = f.read()

    eocd_off = len(apk) - 22
    sig, _, _, _, _, cd_size, cd_offset, comment_len = struct.unpack_from("<IHHHHIIH", apk, eocd_off)
    assert sig == 0x06054B50 and comment_len == 0
    assert cd_offset + cd_size == eocd_off

    sec1 = apk[:cd_offset]
    sec3 = apk[cd_offset:eocd_off]
    sec4_orig = apk[eocd_off:]
    digest = chunked_sha256([sec1, sec3, sec4_orig])

    subprocess.run(
        ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "setlatro/rsa_sign.ps1",
         "-PfxPath", PFX_PATH, "-CertOutPath", CERT_PATH],
        check=True,
    )
    with open(CERT_PATH, "rb") as f:
        cert_der = f.read()
    spki_der = extract_spki_from_cert(cert_der)

    SIG_ALGO = 0x0103
    digest_entry = struct.pack("<I", SIG_ALGO) + lp(digest)
    signed_data = lp(lp(digest_entry)) + lp(lp(cert_der)) + lp(b"")
    with open(SIGNED_DATA_TMP, "wb") as f:
        f.write(signed_data)

    subprocess.run(
        ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "setlatro/rsa_sign.ps1",
         "-PfxPath", PFX_PATH, "-CertOutPath", CERT_PATH,
         "-DataToSignPath", SIGNED_DATA_TMP, "-SigOutPath", SIG_TMP],
        check=True,
    )
    with open(SIG_TMP, "rb") as f:
        signature_bytes = f.read()

    sig_entry = struct.pack("<I", SIG_ALGO) + lp(signature_bytes)
    signer = lp(signed_data) + lp(lp(sig_entry)) + lp(spki_der)
    v2_block_value = lp(lp(signer))

    pair = struct.pack("<QI", 4 + len(v2_block_value), 0x7109871A) + v2_block_value
    base_total = 8 + len(pair) + 8 + 16
    rem = (cd_offset + base_total) % 4096
    pad_pair = b""
    if rem != 0:
        needed = 4096 - rem
        if needed < 12:
            needed += 4096
        pad_val = b"\x00" * (needed - 12)
        pad_pair = struct.pack("<QI", 4 + len(pad_val), 0x42726577) + pad_val

    pairs = pair + pad_pair
    size_of_block = len(pairs) + 8 + 16
    signing_block = struct.pack("<Q", size_of_block) + pairs + struct.pack("<Q", size_of_block) + b"APK Sig Block 42"

    new_cd_offset = cd_offset + len(signing_block)
    new_eocd = bytearray(sec4_orig)
    struct.pack_into("<I", new_eocd, 16, new_cd_offset)

    with open(signed_apk, "wb") as f:
        f.write(sec1)
        f.write(signing_block)
        f.write(sec3)
        f.write(new_eocd)

    total = len(sec1) + len(signing_block) + len(sec3) + len(new_eocd)
    print(f"Signed {signed_apk}: {total / 1e6:.2f} MB")


def main():
    if not os.path.exists("setlatro/icons/icon_192.png"):
        print("1. Generating Setlatro icons...")
        subprocess.run(
            ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "setlatro/make_icons.ps1"],
            check=True,
        )

    print("2. Collecting Setlatro assets...")
    game_assets = collect_game_assets()
    print(f"   Collected {len(game_assets)} files: {[p for p, _ in game_assets]}")

    print("3. Patching AndroidManifest.xml...")
    with zipfile.ZipFile(TEMPLATE_APK, "r") as z:
        orig_axml = z.read("AndroidManifest.xml")
    patched_axml = patch_axml(orig_axml)

    print("4. Building aligned APK...")
    build_apk_zip(UNSIGNED_APK, patched_axml, game_assets)

    print("5. Signing APK (v2)...")
    sign_apk_v2(UNSIGNED_APK, SIGNED_APK)
    print("BUILD COMPLETE!")


if __name__ == "__main__":
    main()
