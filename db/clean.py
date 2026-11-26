#clean the raw dataset and split it into one CSV file per table (the 8 tables in create.sql)

import csv
import os
import re
import sys
from collections import Counter, defaultdict

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)

with open(src, newline='', encoding='utf-8-sig') as f:
    raw = list(csv.DictReader(f))
print(f"raw rows: {len(raw)}")

def to_iso(date):
    if re.fullmatch(r'\d{2}/\d{2}/\d{4}', date or ''):
        month, day, year = date.split('/')
        return f"{year}-{month}-{day}"
    return date

raw = [{name.strip().lower().replace(' ', '_'): value for name, value in r.items()} for r in raw]
for r in raw:
    for col in ('inspection_date', 'grade_date'):
        r[col] = to_iso(r[col])

counts = Counter()   # how many times each cleaning rule was used


def blank_to_none(value):
    """Empty strings become None (written as an empty field, loaded as NULL)."""
    value = (value or '').strip()
    return value if value else None

def fix_spaces(value):
    value = blank_to_none(value)
    return re.sub(r'\s+', ' ', value) if value else None

# Rule: remove exact duplicate rows.
seen, rows = set(), []
for r in raw:
    key = tuple(r.values())
    if key in seen:
        counts['1. exact duplicate rows removed'] += 1
    else:
        seen.add(key)
        rows.append(r)

for r in rows:
    # Rule: inspection date 1900-01-01 means "not inspected yet".
    r['date'] = r['inspection_date'][:10]
    r['not_inspected'] = r['date'] == '1900-01-01'
    if r['not_inspected']:
        counts['2. rows dated 1900-01-01 (no inspection yet)'] += 1

    # Rule: latitude/longitude of 0 is placeholder -> NULL.
    if blank_to_none(r['latitude']) and float(r['latitude']) == 0:
        counts['3. latitude/longitude 0 set to NULL'] += 1
        r['latitude'] = r['longitude'] = None
    else:
        r['latitude'] = blank_to_none(r['latitude'])
        r['longitude'] = blank_to_none(r['longitude'])

    # Rule:borough '0' means NULL.
    if r['boro'] == '0':
        counts["4. boro '0' set to NULL"] += 1
        r['boro'] = None

    # Rule: phone '__________'  -> NULL.
    phone = blank_to_none(r['phone'])
    if phone and set(phone) == {'_'}:
        counts['5. placeholder phone set to NULL'] += 1
        phone = None
    r['phone'] = phone

    # Rule: extra spaces in addresses.
    for col in ('building', 'street'):
        cleaned = fix_spaces(r[col])
        if cleaned != blank_to_none(r[col]):
            counts['6. extra spaces removed from building/street'] += 1
        r[col] = cleaned
        
    r['zipcode'] = blank_to_none(r['zipcode'])
    r['nta'] = blank_to_none(r['nta'])
    r['council_district'] = blank_to_none(r['council_district'])

# Neighborhood Administration (nta, boro) 
# Rule: a few NTAs appear with two boroughs. keep the borough seen most often.
boro_votes = defaultdict(Counter)
for r in rows:
    if r['nta'] and r['boro']:
        boro_votes[r['nta']][r['boro']] += 1
neighborhood = {}

for nta, votes in boro_votes.items():
    if len(votes) > 1:
        counts['7. NTAs with more than one borough'] += 1
    neighborhood[nta] = votes.most_common(1)[0][0]

# Building 
building_id = {}
building = []
for r in rows:
    address = (r['building'], r['street'], r['zipcode'])
    if address not in building_id:
        building_id[address] = len(building_id) + 1
        nta = r['nta'] if r['nta'] in neighborhood else None
        
        building.append((building_id[address], r['building'], r['street'], r['zipcode'], r['latitude'], r['longitude'], r['council_district'], nta))
    r['building_id'] = building_id[address]

#Cuisine and Enforcement Action
cuisine_names = sorted({r['cuisine_description'] for r in rows if blank_to_none(r['cuisine_description'])})
cuisine_id = {name: i for i, name in enumerate(cuisine_names, start=1)}
action_names = sorted({r['action'] for r in rows if blank_to_none(r['action'])})
action_id = {name: i for i, name in enumerate(action_names, start=1)}

# Restaurant
restaurant = {}
for r in rows:
    if r['camis'] not in restaurant:
        restaurant[r['camis']] = (r['camis'], blank_to_none(r['dba']), r['phone'], cuisine_id.get(r['cuisine_description']), r['building_id'])

# Violation
wordings = defaultdict(set)
newest = {}

for r in rows:
    code = blank_to_none(r['violation_code'])
    if not code:
        continue
    
    wordings[code].add(r['violation_description'])
    if code not in newest or r['date'] > newest[code][0]:
        newest[code] = (r['date'], r['violation_description'])
counts['8. violation codes with more than one wording (kept newest)'] = \
    sum(1 for w in wordings.values() if len(w) > 1)
    
violation_id = {code: i for i, code in enumerate(sorted(newest), start=1)}
violation = [(violation_id[c], c, newest[c][1]) for c in sorted(newest)]

# Inspection and Citation
inspection_id = {}
inspection = []
citation = {}

for r in rows:
    if r['not_inspected']:
        continue
    key = (r['camis'], r['date'], r['inspection_type'])
    
    if key not in inspection_id:
        inspection_id[key] = len(inspection_id) + 1
        grade_date = r['grade_date'][:10] if r['grade_date'] else None
        inspection.append((inspection_id[key], r['camis'], r['date'], r['inspection_type'], action_id[r['action']], blank_to_none(r['score']), blank_to_none(r['grade']), grade_date))
    code = blank_to_none(r['violation_code'])
    
    if code:   # inspections with no violation have no citation row
        citation.setdefault((inspection_id[key], violation_id[code]), r['critical_flag'])


def write_csv(name, header, data):
    with open(os.path.join(out, name + '.csv'), 'w', newline='', encoding='utf-8') as f:
        w = csv.writer(f)
        w.writerow(header)
        for row in data:
            w.writerow(['' if v is None else v for v in row])
    print(f"  {name:28s} {len(data):7,d}")
    return len(data)


print("\ncleaning rules used:")
for rule in sorted(counts):
    print(f"  {rule}: {counts[rule]:,}")

print("\nrows written per table:")
total = 0

total += write_csv('neighborhood_administration', ['nta', 'boro'], sorted(neighborhood.items()))

total += write_csv('building', ['building_id', 'building', 'street', 'zip_code', 'latitude', 'longitude', 'council_district', 'nta'], building)

total += write_csv('cuisine', ['cuisine_id', 'cuisine_description'], [(i, name) for name, i in cuisine_id.items()])

total += write_csv('enforcement_action', ['action_id', 'action'], [(i, name) for name, i in action_id.items()])

total += write_csv('restaurant', ['camis', 'dba', 'phone', 'cuisine_id', 'building_id'], list(restaurant.values()))

total += write_csv('violation', ['violation_id', 'violation_code', 'violation_description'], violation)

total += write_csv('inspection', ['inspection_id', 'camis', 'inspection_date', 'inspection_type', 'action_id', 'score', 'grade', 'grade_date'], inspection)

total += write_csv('citation', ['inspection_id', 'violation_id', 'critical_flag'], [k + (flag,) for k, flag in citation.items()])

print(f"  {'TOTAL':28s} {total:7,d}")
