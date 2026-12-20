"""iOS izin pencerelerindeki cümleleri üç dilde Xcode projesine ekler (telefonun diline göre çıkar).
Kullanım: python3 tools/ios_izin_dilleri.py <project.pbxproj> <Info.plist'in klasörü>"""
import pathlib
import sys

TRACK, LAN = "NSUserTrackingUsageDescription", "NSLocalNetworkUsageDescription"
TEXTS = {
    "en": {TRACK: "If you allow it, the ads you see can match your interests. Your gameplay is not affected.",
           LAN: "Used to play online matches directly with friends on the same Wi-Fi."},
    "tr": {TRACK: "İzin verirsen gördüğün reklamlar ilgi alanlarına daha uygun olur. Oyunun değişmez.",
           LAN: "Aynı Wi-Fi'daki arkadaşlarınla online maçta doğrudan bağlanmak için kullanılır."},
    "es": {TRACK: "Si lo permites, los anuncios que veas se ajustarán más a tus intereses. Tu partida no cambia.",
           LAN: "Se usa para jugar partidas online directamente con amigos en la misma red Wi-Fi."},
}
IDS = {"tr": "E3A1B0000000000000000001", "es": "E3A1B0000000000000000002"}
EN = "D0BCFE4518AEBDA2004A7AAE /* en */"   # Godot şablonundaki İngilizce kayıt


def put(s: str, old: str, new: str) -> str:
    if s.count(old) != 1:
        sys.exit(f"Xcode projesi beklenen gibi değil ({s.count(old)} kez): {old!r}")
    return s.replace(old, new)


proj, folder = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
if not (folder / "en.lproj").is_dir():
    sys.exit(f"en.lproj yok: {folder}")
s = proj.read_text(encoding="utf-8")
for lang, i in IDS.items():
    if i in s:
        sys.exit("Diller zaten eklenmiş")
    s = put(s, f"\t\t{EN} = {{", f"\t\t{i} /* {lang} */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.strings; "
            f"name = {lang}; path = {lang}.lproj/InfoPlist.strings; sourceTree = \"<group>\"; }};\n\t\t{EN} = {{")
    s = put(s, f"\t\t\t\t{EN},\n", f"\t\t\t\t{EN},\n\t\t\t\t{i} /* {lang} */,\n")
    s = put(s, "\t\t\t\tBase,\n", f"\t\t\t\tBase,\n\t\t\t\t{lang},\n")
for lang, texts in TEXTS.items():
    d = folder / f"{lang}.lproj"
    d.mkdir(exist_ok=True)
    (d / "InfoPlist.strings").write_text("".join(f'{k} = "{v}";\n' for k, v in texts.items()), encoding="utf-8")
proj.write_text(s, encoding="utf-8")
print("İzin cümleleri eklendi:", ", ".join(TEXTS))
