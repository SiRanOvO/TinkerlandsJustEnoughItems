"""Pack language-independent recipe links and localized sources from a stock-game export."""
import gzip
import hashlib
import json
from pathlib import Path
from itertools import chain
import zlib

MEMBER = 'jei-native-index.bin'
FIELDS = ('meta', 'items', 'normalItems', 'itemKeys', 'allRecipes', 'byItem', 'byUses',
          'sources', 'development', 'scriptKeys', 'searchRows')


def read_blocks(directory):
    compressed = directory / (MEMBER + '.gz')
    if compressed.is_file():
        return gzip.decompress(compressed.read_bytes())
    # Earlier stock exports are also valid inputs for merging language sets.
    return (directory / MEMBER).read_bytes()


def encode(value):
    return json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(',', ':')).encode()


def packets(path):
    with path.open(encoding='utf-8-sig') as stream:
        header = next(stream).strip()
        checksum = header.split(':')[1]
        for line in stream:
            line = line.rstrip('\r\n')
            if line == 'END:' + checksum:
                return
            digest, data = line.split(':', 1)
            if hashlib.md5(data.encode()).hexdigest() != digest:
                raise ValueError(f'Invalid packet in {path.name}')
            checksum = hashlib.md5((checksum + digest).encode()).hexdigest()
            yield json.loads(data)
    raise ValueError(f'Incomplete export in {path.name}')


def native_fields(directory, lang):
    prefix = 'native-' + lang + '-'
    header = json.loads((directory / (prefix + 'signature.json')).read_text(encoding='utf-8-sig'))
    fields = {'callbacks': header['callbacks']}
    for index, _, value in packets(directory / (prefix + 'core.cache')):
        if index >= len(FIELDS) or FIELDS[int(index)] in ('normalItems', 'scriptKeys', 'searchRows'):
            continue
        name = FIELDS[int(index)]
        dest = fields.setdefault(name, type(value)())
        if isinstance(dest, dict):
            dest.update(value)
        else:
            dest.extend(value)
    definitions, links = [], {}
    for _, _, (rows, by_item) in packets(directory / (prefix + 'sources.cache')):
        definitions.extend(rows)
        links.update(by_item)
    fields['sourceRows'] = definitions
    fields['acquisitions'] = links
    return header['signature'], fields


def stored_fields(base):
    manifest = json.loads((base / 'native-index.json').read_text())
    blob = read_blocks(base)
    for signature, selection in manifest['sets'].items():
        fields = {}
        for name, index in zip(manifest['fields'], selection, strict=True):
            start, size, digest = manifest['blocks'][index]
            part = blob[start:start + size]
            if hashlib.sha1(part).hexdigest() != digest:
                raise ValueError('Invalid reference-index block')
            fields[name] = json.loads(zlib.decompress(part)[:-1])
        yield signature, fields


def order_sources(fields):
    # GameMaker can enumerate struct keys in different orders across launches.
    # Number shared records by first use, without changing any item's display order.
    rows, links = fields['sourceRows'], fields['acquisitions']
    old_names = fields.get('sourceLabels')
    ordered, names, row_ids, name_ids = [], [], {}, {}
    for key in sorted(links, key=int):
        selected = []
        for index in links[key]:
            if index not in row_ids:
                row = dict(rows[int(index)])
                label = old_names[int(row['name'])] if old_names is not None else row['name']
                identity = (row['table'], row['key'], label)
                if identity not in name_ids:
                    name_ids[identity] = len(names)
                    names.append(label)
                row['name'] = name_ids[identity]
                row_ids[index] = len(ordered)
                ordered.append(row)
            selected.append(row_ids[index])
        links[key] = selected
    fields['sourceRows'], fields['sourceLabels'] = ordered, names


def pack_index(directory, destination, languages, base=None):
    # Content-address whole fields so languages and mod sets share identical recipe data.
    blocks, indices, sets = [], {}, {}
    field_names = None
    exported = (native_fields(directory, lang) for lang in languages)
    for signature, fields in chain(stored_fields(base) if base else (), exported):
        order_sources(fields)
        field_names = sorted(fields)
        selected = []
        for name in field_names:
            block = zlib.compress(encode(fields[name]) + b'\0', level=9)
            digest = hashlib.sha1(block).hexdigest()
            if digest not in indices:
                indices[digest] = len(blocks)
                blocks.append(block)
            selected.append(indices[digest])
        if signature in sets and sets[signature] != selected:
            raise ValueError(f'Different catalogs for the same game data {signature}')
        sets[signature] = selected
    destination.mkdir(parents=True, exist_ok=True)
    manifest = {'fields': field_names, 'sets': sets, 'blocks': []}
    blob = bytearray()
    for block in blocks:
        manifest['blocks'].append([len(blob), len(block), hashlib.sha1(block).hexdigest()])
        blob.extend(block)
    (destination / (MEMBER + '.gz')).write_bytes(gzip.compress(blob, mtime=0))
    (destination / 'native-index.json').write_bytes(encode(manifest) + b'\n')
