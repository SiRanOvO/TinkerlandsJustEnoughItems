"""Build Just Enough Items for Tinkerlands with native mod script encoding."""
import argparse
import hashlib
import json
from pathlib import Path
from siranlib import LANGUAGES, check_version, script_record, verify_package
import zipfile
import zlib
from tools.build_native_index import MEMBER, decode_blocks, read_blocks, validate_link_targets
from tools.extension_bases import attach_projections, extension_bases
from tools.search_plans import attach_search_plans

ROOT = Path(__file__).resolve().parent
VERSION = '1.12.1'
PACKAGE_NAME = f'Just_Enough_Items_{VERSION}.zip'
SCRIPTS = [('JEI@cs_jei_main', 5005, 'jei.gml'),
           ('JEI@cs_jei_on_mod_load', 5003, 'load.gml'),
           ('JEI@cs_jei_on_mod_update', 5006, 'events.gml')]


def build(destination=None, suite=None, live_only=False, index_dir=None):
    check_version(VERSION)
    destination = Path(destination or ROOT / PACKAGE_NAME)
    if not live_only:
        index_dir = index_dir or ROOT / 'data'
        manifest = json.loads((index_dir / 'native-index.json').read_text(encoding='utf-8'))
        data = read_blocks(index_dir)
        decoded = decode_blocks(manifest, data)
        validate_link_targets(manifest, decoded)
        bases = index_dir / 'extension-bases.json'
        if bases.exists():
            manifest['bases'], manifest['identities'] = extension_bases(
                manifest, decoded, json.loads(bases.read_text(encoding='utf-8')))
            attach_projections(index_dir, manifest)
            data = attach_search_plans(index_dir, manifest, decoded, data)
        header = zlib.compress(json.dumps(manifest, separators=(',', ':')).encode() + b'\0')
    destination.parent.mkdir(parents=True, exist_ok=True)
    expected = {}
    with zipfile.ZipFile(destination, 'w') as archive:
        def write(name, value, method=zipfile.ZIP_DEFLATED):
            # Fixed metadata makes a rebuild from the same inputs reproducible.
            entry = zipfile.ZipInfo(name)
            entry.create_system = 0
            archive.writestr(entry, value, compress_type=method)

        archive.comment = f'Just Enough Items for Tinkerlands {VERSION}'.encode()
        index_info = 'undefined'
        if not live_only:
            write(MEMBER, header + data, zipfile.ZIP_STORED)
            offset = archive.start_dir - len(header) - len(data)
            index_info = json.dumps([offset, len(header), hashlib.sha1(header).hexdigest()])
        for key, ident, filename in SCRIPTS:
            source = (ROOT / 'src' / filename).read_text(encoding='utf-8').replace('@VERSION@', VERSION)
            if filename == 'jei.gml':
                source = '\n'.join((ROOT / 'src' / name).read_text(encoding='utf-8')
                                   for name in ('siranlib.gml', 'adapters.gml', 'recipe_providers.gml', 'storage_adapter.gml',
                                                'catalog_adapter.gml', 'acquisition_adapter.gml', 'acquisition_scripted.gml',
                                                'input_adapter.gml', 'runtime_adapter.gml', 'cooking_adapter.gml', 'text.gml', 'pinyin_data.gml', 'pinyin.gml',
                                                'search_metadata.gml', 'search.gml',
                                                'settings.gml', 'layout_helpers.gml', 'overlay.gml', 'overlay_input.gml',
                                                'catalog_draw.gml', 'overlay_draw.gml', 'detail_draw.gml', 'overlay_tooltip.gml',
                                                'catalog_jobs.gml', 'catalog_cache.gml', 'catalog_writer.gml', 'native_index.gml', 'catalog_extensions.gml', 'catalog_order.gml',
                                                'search_jobs.gml', 'search_exclusions.gml')) + '\n' + source
                # Parse the bilingual table once on first use instead of compiling hundreds of literals.
                ui = json.loads((ROOT / 'src/text.json').read_text(encoding='utf-8'))
                packed = json.dumps(ui, ensure_ascii=False, separators=(',', ':'))
                source = source.replace('@JEI_TEXT@', json.dumps(packed, ensure_ascii=False))
            if suite and filename == 'events.gml':
                source += '\n' + suite
            source = source.replace('@VERSION@', VERSION).replace('@NATIVE_INDEX@', index_info)
            record = script_record(key, ident, source)
            name = 'scripts/' + key + '.json'
            expected[name] = source
            write(name, json.dumps(record, ensure_ascii=False, indent=2))
        for language in LANGUAGES:
            write(language, '{}')
        # Keep this ZIP member identical with either LF or CRLF checkouts.
        license_text = (ROOT / 'third_party/LICENSE-pypinyin.txt').read_text(encoding='utf-8')
        write('LICENSE-pypinyin.txt', license_text.encode('utf-8'))
    with zipfile.ZipFile(destination) as archive:
        assert len(archive.namelist()) == len(SCRIPTS) + len(LANGUAGES) + 1 + int(not live_only)
        verify_package(archive, expected)
    return destination


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--out', type=Path)
    parser.add_argument('--index-dir', type=Path, help='Use the index from an isolated export')
    parser.add_argument('--live-only', action='store_true', help='Build the live reference used to regenerate the stock index')
    args = parser.parse_args()
    print(build(args.out, live_only=args.live_only, index_dir=args.index_dir))
