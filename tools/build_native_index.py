"""Pack language-independent recipe links and localized sources from a stock-game export."""
import gzip
import hashlib
import json
import struct
import zlib
from collections import Counter
from itertools import chain
from pathlib import Path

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


def common_prefix(left, right):
    return next((i for i, (a, b) in enumerate(zip(left, right)) if a != b), min(len(left), len(right)))


def delta_bytes(base, target):
    # The zlib payload starts with four little-endian uint32 values:
    # full base size, unchanged prefix and suffix sizes, and new middle size.
    prefix = common_prefix(base, target)
    suffix = common_prefix(base[prefix:][::-1], target[prefix:][::-1])
    middle = target[prefix:len(target) - suffix]
    return struct.pack('<IIII', len(base), prefix, suffix, len(middle)) + middle


def unpack_delta(base, delta):
    length, prefix, suffix, middle = struct.unpack_from('<IIII', delta)
    if len(base) != length or prefix + suffix > length or len(delta) != 16 + middle:
        raise ValueError('Invalid reference-index delta')
    return base[:prefix] + delta[16:] + base[length - suffix:]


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


def decode_blocks(manifest, blob):
    decoded = []
    for number, part in enumerate(manifest['blocks']):
        start, size, digest = part[:3]
        packed = blob[start:start + size]
        if hashlib.sha1(packed).hexdigest() != digest:
            raise ValueError('Invalid reference-index block')
        raw = zlib.decompress(packed)
        if len(part) == 4:
            parent = part[3]
            if not 0 <= parent < number or len(manifest['blocks'][parent]) != 3:
                raise ValueError('Reference-index deltas require a full base block')
            raw = unpack_delta(decoded[parent], raw)
        decoded.append(raw)
    return decoded


def validate_link_targets(manifest, decoded):
    """Check the ordinal lists before build.py seals these blocks into the ZIP."""
    targets = {'byItem': 'allRecipes', 'byUses': 'allRecipes', 'acquisitions': 'sourceRows'}
    counts, checked = {}, set()
    for signature, selection in manifest['sets'].items():
        fields = dict(zip(manifest['fields'], selection, strict=True))
        for name, target in targets.items():
            source, destination = fields[name], fields[target]
            if destination not in counts:
                rows = json.loads(decoded[destination].removesuffix(b'\0'))
                if not isinstance(rows, list):
                    raise ValueError(f'{signature}: {target} is not an array')
                counts[destination] = len(rows)
            count = counts[destination]
            if (source, count) in checked:
                continue
            links = json.loads(decoded[source].removesuffix(b'\0'))
            if not isinstance(links, dict):
                raise ValueError(f'{signature}: {name} is not a link map')
            for item, ordinals in links.items():
                if not isinstance(ordinals, list) or any(
                    type(i) not in (int, float) or not 0 <= i < count or i != int(i) for i in ordinals
                ):
                    raise ValueError(f'{signature}: invalid {name} link list for item {item}')
            checked.add((source, count))


def stored_fields(base):
    manifest = json.loads((base / 'native-index.json').read_text())
    decoded = decode_blocks(manifest, read_blocks(base))
    for signature, selection in manifest['sets'].items():
        yield signature, {name: json.loads(decoded[index][:-1])
                          for name, index in zip(manifest['fields'], selection, strict=True)}


def order_sources(fields):
    # GameMaker can enumerate struct keys in different orders across launches.
    # First use breaks ties independently of the engine's enumeration order.
    rows, links = fields['sourceRows'], fields['acquisitions']
    old_names = fields.get('sourceLabels')
    ordered, names, row_ids, name_ids = [], [], {}, {}
    distinct = {}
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
                # The game can allocate separate objects for identical drops.
                # Match the disk writer: every field, including chance, is significant.
                record = encode(row)
                if record not in distinct:
                    distinct[record] = len(ordered)
                    ordered.append(row)
                row_ids[index] = distinct[record]
            selected.append(row_ids[index])
        links[key] = selected
    # Small ordinals cost fewer digits on disk. Only the shared table moves,
    # never the list of sources for an individual item.
    uses = Counter(chain.from_iterable(links.values()))
    order = sorted(range(len(ordered)), key=lambda i: -uses[i])
    remap = {previous: current for current, previous in enumerate(order)}
    fields['sourceRows'] = [ordered[i] for i in order]
    fields['sourceLabels'] = names
    fields['acquisitions'] = {key: [remap[i] for i in ids] for key, ids in links.items()}


def pack_fields(catalogs):
    # Keep one full block per family of similar fields. A delta directly
    # references that block, so loading never needs to replay a patch chain.
    field_names = sorted(next(iter(catalogs.values())))
    manifest = {'fields': field_names, 'sets': {}, 'blocks': []}
    blob, indices, full_blocks = bytearray(), {}, set()
    for field in field_names:
        variants = Counter(fields[field] for fields in catalogs.values())
        bases = []
        for raw, _ in sorted(variants.items(), key=lambda pair: (-pair[1], pair[0])):
            if raw in indices:
                if indices[raw] in full_blocks:
                    bases.append(raw)
                continue
            packed = zlib.compress(raw, level=9)
            max_delta_size = len(packed) - 1024
            parent = None
            if max_delta_size > 0:
                for base in bases:
                    delta = delta_bytes(base, raw)
                    candidate = zlib.compress(delta, level=9)
                    if len(candidate) <= max_delta_size and len(candidate) < len(packed):
                        assert unpack_delta(base, delta) == raw
                        packed, parent = candidate, indices[base]
            number = len(manifest['blocks'])
            part = [len(blob), len(packed), hashlib.sha1(packed).hexdigest()]
            if parent is None:
                bases.append(raw)
                full_blocks.add(number)
            else:
                part.append(parent)
            indices[raw] = number
            manifest['blocks'].append(part)
            blob.extend(packed)
    for signature, fields in catalogs.items():
        manifest['sets'][signature] = [indices[fields[name]] for name in field_names]
    return manifest, blob


def pack_index(directory, destination, languages, base=None):
    exported = (native_fields(directory, lang) for lang in languages)
    pack_catalogs(chain(stored_fields(base) if base else (), exported), destination)


def pack_catalogs(exports, destination):
    """Combine live or saved exports only when duplicate signatures agree."""
    catalogs = {}
    for signature, fields in exports:
        order_sources(fields)
        encoded = {name: encode(value) + b'\0' for name, value in fields.items()}
        if signature in catalogs:
            prior = catalogs[signature]
            changed = sorted(k for k in prior.keys() | encoded.keys() if prior.get(k) != encoded.get(k))
            if changed:
                raise ValueError(f'Different catalogs for the same game data {signature}: {", ".join(changed)}')
            continue
        catalogs[signature] = encoded
    destination.mkdir(parents=True, exist_ok=True)
    manifest, blob = pack_fields(catalogs)
    (destination / (MEMBER + '.gz')).write_bytes(gzip.compress(blob, mtime=0))
    (destination / 'native-index.json').write_bytes(encode(manifest) + b'\n')
