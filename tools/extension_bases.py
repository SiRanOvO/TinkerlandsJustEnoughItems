"""Match fixed tables to a verified index. No runtime Mod names are special-cased."""
import argparse
import json
from pathlib import Path

VIRTUAL_BASE = 1_000_000_000  # JEI_VirtualBase, before the blueprint range


def collect(directory):
    result = {}
    for path in sorted(directory.glob('**/extension-signatures*.log')):
        report = json.loads(path.with_suffix('.json').read_text(encoding='utf-8'))
        if not (report['complete'] and report['exit_code'] == 0 and not report['failures']
                and report['original_game_mods_saves_unchanged']):
            raise ValueError(f'Incomplete export: {path}')
        for line in path.read_text(encoding='utf-8-sig').splitlines():
            if line.startswith('JEIQ_BASE '):
                base, signature, *counts = json.loads(line[10:])
                result.setdefault(base, {})[signature] = [int(n) for n in counts]
    if not result:
        raise ValueError('No verified JEIQ_BASE observations')
    return result


def template_keys(read, signature, first, recipes):
    # Moving item rows can only be rebound by key. Recipes in a reference
    # must be independent of those positions, including station uses.
    tail = sorted((pos, key) for key, pos in read('itemKeys').items() if pos >= first)
    for expected, (pos, key) in enumerate(tail, first):
        if pos != expected or '@' not in key:
            raise ValueError(f'{signature}: ambiguous item suffix')
    for row in read('allRecipes'):
        if row.get('nativeRecipeIndex', 0) >= recipes or row['provider'] not in ('craft', 'cooking', 'cube'):
            raise ValueError(f'{signature}: unexpected template recipe')
        if any(first <= item < VIRTUAL_BASE for group in row['groups'] for item in group['ids']):
            raise ValueError(f'{signature}: template ingredient depends on a mod row')
    for field in ('byItem', 'byUses'):
        if any(first <= int(k) < VIRTUAL_BASE for k in read(field)):
            raise ValueError(f'{signature}: recipe links to a mod row')
    return [key for _, key in tail]


def extension_bases(manifest, decoded, records):
    """Check each projection before build.py opens the destination ZIP."""
    bases, identities = {}, {}
    for base, variants in records.items():
        previous = None
        for signature, counts in sorted(variants.items()):
            if signature not in manifest['sets']:
                raise ValueError(f'Unknown reference {signature}, export the matching index first')
            fields = dict(zip(manifest['fields'], manifest['sets'][signature], strict=True))

            def read(key):
                return json.loads(decoded[fields[key]][:-1])

            first, recipes, npcs = counts
            keys = template_keys(read, signature, first, recipes)
            if len(variants) > 1:
                # A mod can bind its sprites after the initial load. Verify that
                # each ordered source (including chance) is still identical even
                # if the exporter shared a different number of row objects.
                links, rows = read('acquisitions'), read('sourceRows')
                expanded = {key: [rows[int(i)] for i in ids] for key, ids in links.items()}
                fixed = {k: i for k, i in fields.items() if k not in ('acquisitions', 'sourceRows')}
                catalog = (counts, expanded, fixed)
                if previous is not None and previous != catalog:
                    raise ValueError(f'Inconsistent catalogs for base {base}')
                previous = catalog
            if signature in identities:
                raise ValueError(f'Duplicate reference {signature}')
            bases[base] = [signature, first, recipes, npcs, keys]
            identities[signature] = base
    return bases, identities


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('reports', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    result = collect(args.reports)
    args.output.write_text(json.dumps(result, indent=2, sort_keys=True) + '\n', encoding='utf8')
    print('Exported', len(result), 'base signatures')
