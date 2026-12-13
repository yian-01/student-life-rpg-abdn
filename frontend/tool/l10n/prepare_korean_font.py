"""Build the offline UI font from the OFL Noto Serif KR variable font."""
import sys
from pathlib import Path
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

root = Path(__file__).resolve().parents[2]
messages = (root / "tool/l10n/translations.tsv").read_text()
messages += "".join(
    path.read_text() for path in (root / "lib").rglob("*.dart")
)
font = TTFont(sys.argv[1])
options = subset.Options()
options.hinting = False
subsetter = subset.Subsetter(options=options)
subsetter.populate(
    unicodes={ord(char) for char in messages if "\uac00" <= char <= "\ud7a3"},
)
subsetter.subset(font)
font = instantiateVariableFont(font, {"wght": 400}, inplace=True)
names = {
    1: "Keyu Garden Korean",
    2: "Regular",
    4: "Keyu Garden Korean Regular",
    6: "KeyuGardenKorean-Regular",
    16: "Keyu Garden Korean",
    17: "Regular",
}
for record in font["name"].names:
    if record.nameID in names:
        record.string = names[record.nameID].encode(record.getEncoding())
font.save(root / "assets/fonts/GardenKorean-Regular.ttf")
