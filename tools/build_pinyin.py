"""Generate the bundled offline pinyin dictionary; requires pypinyin==0.55.0."""
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent / 'python_deps'))
from pypinyin import lazy_pinyin, Style, __version__
from pypinyin.constants import PINYIN_DICT


def ascii_alias(text, style=Style.NORMAL):
    return re.sub('[^a-z0-9]', '', ''.join(lazy_pinyin(text, style=style)).lower())


def main():
    chars = {chr(cp): lazy_pinyin(chr(cp))[0] for cp in sorted(PINYIN_DICT) if 0x3400 <= cp <= 0x9fff}
    # Keep the shipped phrases reproducible across local game/translation updates.
    names = Path(__file__).with_name('pinyin_phrase_names.txt').read_text(encoding='utf-8').splitlines()
    words = {name: ascii_alias(name) + ' ' + ascii_alias(name, Style.FIRST_LETTER) for name in names}
    def literal(value):
        return json.dumps(json.dumps(value, ensure_ascii=False, separators=(',', ':')), ensure_ascii=False)
    # Each Unicode position stores a reading number as two printable base-32
    # digits. Zero denotes an unassigned character. Pages bound string seeks.
    readings = sorted(set(chars.values()))
    assert len(readings) < 32 * 32
    numbers = {reading: number for number, reading in enumerate(readings, 1)}
    pages = []
    for first in range(0x3400, 0xa000, 256):
        page = []
        for cp in range(first, first + 256):
            number = numbers[chars[chr(cp)]] if chr(cp) in chars else 0
            hi, lo = divmod(number, 32)
            page.append(chr(48 + hi) + chr(48 + lo))
        pages.append('"' + ''.join(page) + '"')
    page_array = ',\n            '.join(pages)
    source = (
        f'// Generated with pypinyin {__version__}; see third_party/LICENSE-pypinyin.txt.\n'
        'function JEI_PinyinData() {\n'
        '    if (!variable_global_exists("__JEI_PinyinData")) {\n'
        f'        var _readings = string_split("{"|".join(readings)}", "|");\n'
        f'        var _pages = [\n            {page_array}\n        ];\n'
        f'        variable_global_set("__JEI_PinyinData", {{readings:_readings, pages:_pages, words:json_parse({literal(words)})}});\n'
        '    }\n'
        '    return variable_global_get("__JEI_PinyinData");\n'
        '}\n'
    )
    (ROOT / 'src/pinyin_data.gml').write_text(source, encoding='utf-8')
    licenses = [p for p in (ROOT / 'tools/python_deps').glob('pypinyin-*.dist-info/**/LICENSE*') if p.is_file()]
    if not licenses:
        raise RuntimeError('pypinyin license not found')
    license_dir = ROOT / 'third_party'
    license_dir.mkdir(exist_ok=True)
    (license_dir / 'LICENSE-pypinyin.txt').write_bytes(licenses[0].read_bytes())
    print(json.dumps({'pypinyin': __version__, 'characters': len(chars), 'phrase_overrides': len(words),
                      'source_bytes': len(source.encode()), 'fengmi': ascii_alias('蜂蜜')}, ensure_ascii=False))


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    main()
