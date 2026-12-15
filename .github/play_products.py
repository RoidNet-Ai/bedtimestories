#!/usr/bin/env python3
"""Inspect/create/reprice/activate Play products for bedtimestories.

Six products, US base prices (decision 2026-12-15): weekly 2.99,
monthly 4.99, yearly 19.99, yearly_discount 14.99, lifetime 34.99,
lifetime_discount 24.99. Regional prices via pricing:convertRegionPrices.
Modes: inspect|apply. Product APIs only; never submits for review or
touches tracks/production.
"""
import sys
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
pkg = sys.argv[1] if len(sys.argv) > 1 else 'com.roidnet.bedtimestories'
mode = sys.argv[2] if len(sys.argv) > 2 else 'inspect'
c = service_account.Credentials.from_service_account_file(
    'play-sa.json', scopes=['https://www.googleapis.com/auth/androidpublisher'])
s = AuthorizedSession(c)
B = f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
TARGETS = {'pro_weekly': 2.99, 'pro_monthly': 4.99, 'pro_yearly': 19.99,
           'pro_yearly_discount': 14.99, 'pro_lifetime': 34.99,
           'pro_lifetime_discount': 24.99}
PERIODS = {'pro_weekly': 'P1W', 'pro_monthly': 'P1M', 'pro_yearly': 'P1Y',
           'pro_yearly_discount': 'P1Y'}
BASE_PLANS = {'pro_weekly': 'weekly', 'pro_monthly': 'monthly',
              'pro_yearly': 'yearly', 'pro_yearly_discount': 'yearly-discount'}
# Play rejects the long yearly-discount subscription id as malformed
# (45 chars); the fleet convention is pro_yrdisc on Play (Apple keeps
# pro_yearly_discount; billing.dart kindOf maps the alias).
PLAY_SUFFIX = {'pro_yearly_discount': 'pro_yrdisc'}
# (en title, en desc, ar title, ar desc)
TITLES = {
 'pro_weekly': ('Pro Weekly', 'Unlock all 70 stories for a week',
                'Pro أسبوعي', 'افتح كل الحكايات السبعين لأسبوع'),
 'pro_monthly': ('Pro Monthly', 'Unlock all 70 stories for a month',
                 'Pro شهري', 'افتح كل الحكايات السبعين لشهر'),
 'pro_yearly': ('Pro Yearly', 'Unlock all 70 stories for a year',
                'Pro سنوي', 'افتح كل الحكايات السبعين لسنة'),
 'pro_yearly_discount': ('Pro Yearly Offer', 'Unlock all 70 stories for a year',
                         'Pro سنوي بعرض', 'افتح كل الحكايات السبعين لسنة'),
 'pro_lifetime': ('Pro Lifetime', 'Unlock all 70 stories forever',
                  'Pro مدى الحياة', 'افتح كل الحكايات السبعين للأبد'),
 'pro_lifetime_discount': ('Pro Lifetime Offer', 'Unlock all 70 stories forever',
                           'Pro مدى الحياة بعرض', 'افتح كل الحكايات السبعين للأبد'),
}
def money(v, cur='USD'):
    u = int(v); n = int(round((v - u) * 1e9))
    q = {'currencyCode': cur, 'units': str(u)}
    if n: q['nanos'] = n
    return q
def val(p): return int(p.get('units', '0')) + p.get('nanos', 0) / 1e9 if p else None
def convert(usd):
    r = s.post(B + '/pricing:convertRegionPrices', json={'price': money(usd)})
    print('CONVERT', usd, r.status_code, r.text[:500] if not r.ok else '')
    if not r.ok: return {}, None
    d = r.json(); return d.get('convertedRegionPrices', {}), d.get('convertedOtherRegionsPrice', {})
def listings(suf, benefits=False):
    en_t, en_d, ar_t, ar_d = TITLES[suf]
    out = [{'languageCode': 'en-US', 'title': en_t, 'description': en_d},
           {'languageCode': 'ar', 'title': ar_t, 'description': ar_d}]
    if benefits:
        out[0]['benefits'] = ['Unlock all 70 stories and narration']
        out[1]['benefits'] = ['افتح كل الحكايات السبعين والسرد']
    return out
def inspect():
    r = s.get(B + '/subscriptions'); print('SUBS', r.status_code, r.text[:400] if not r.ok else '')
    subs = {x['productId']: x for x in (r.json().get('subscriptions', []) if r.text else [])} if r.ok else {}
    for pid, x in sorted(subs.items()):
        print('SUB', pid, 'listings=', [(l.get('languageCode'), l.get('title')) for l in x.get('listings', [])])
        for bp in x.get('basePlans', []):
            us = [val(c2.get('price')) for c2 in bp.get('regionalConfigs', []) if c2['regionCode'] == 'US']
            print(' BASEPLAN', bp['basePlanId'], bp.get('state'), 'US=', us, 'regions=', len(bp.get('regionalConfigs', [])),
                  'otherUSD=', val((bp.get('otherRegionsConfig') or {}).get('usdPrice')))
    r = s.get(B + '/oneTimeProducts'); print('OTPS', r.status_code, r.text[:400] if not r.ok else '')
    otps = {x['productId']: x for x in (r.json().get('oneTimeProducts', []) if r.text else [])} if r.ok else {}
    for pid, x in sorted(otps.items()):
        print('OTP', pid, 'listings=', [(l.get('languageCode'), l.get('title')) for l in x.get('listings', [])])
        for po in x.get('purchaseOptions', []):
            us = [val(c2.get('price')) for c2 in po.get('regionalPricingAndAvailabilityConfigs', []) if c2['regionCode'] == 'US']
            print(' PURCHASE_OPTION', po.get('purchaseOptionId'), po.get('state'), 'US=', us,
                  'regions=', len(po.get('regionalPricingAndAvailabilityConfigs', [])),
                  'newUSD=', val((po.get('newRegionsConfig') or {}).get('usdPrice')))
    return subs, otps
subs, otps = inspect()
if mode != 'apply': sys.exit(0)
ok = True
for suf in ('pro_weekly', 'pro_monthly', 'pro_yearly', 'pro_yearly_discount'):
    pid = f"{pkg}.{PLAY_SUFFIX.get(suf, suf)}"
    conv, other = convert(TARGETS[suf])
    regional = [{'regionCode': rc, 'newSubscriberAvailability': True,
                 'price': (p.get('price') if isinstance(p, dict) and 'price' in p else p)}
                for rc, p in conv.items()]
    if not any(x['regionCode'] == 'US' for x in regional):
        regional.append({'regionCode': 'US', 'newSubscriberAvailability': True, 'price': money(TARGETS[suf])})
    other_cfg = {'usdPrice': (other or {}).get('usdPrice', money(TARGETS[suf])),
                 'eurPrice': (other or {}).get('eurPrice', money(round(TARGETS[suf] * 0.92, 2), 'EUR')),
                 'newSubscriberAvailability': True}
    if pid in subs:
        x = subs[pid]
        us_now = None
        for bp in x.get('basePlans', []):
            for c2 in bp.get('regionalConfigs', []):
                if c2['regionCode'] == 'US': us_now = val(c2.get('price'))
        print(suf, 'exists US=', us_now, 'target=', TARGETS[suf])
        if us_now is None or abs(us_now - TARGETS[suf]) > 0.005 or len(x.get('listings', [])) < 2:
            for bp in x.get('basePlans', []):
                bp['regionalConfigs'] = regional
                bp['otherRegionsConfig'] = other_cfg
                bp.pop('state', None)
            x['listings'] = listings(suf, benefits=True)
            rv = (x.get('regionsVersion') or {}).get('version', '2026/01')
            r = s.patch(f'{B}/subscriptions/{pid}',
                        params={'updateMask': 'basePlans,listings', 'regionsVersion.version': rv}, json=x)
            print(' PATCH_SUB', pid, r.status_code, r.text[:800] if not r.ok else ''); ok = ok and r.ok
        for bp in subs[pid].get('basePlans', []):
            if bp.get('state') != 'ACTIVE':
                r = s.post(f"{B}/subscriptions/{pid}/basePlans/{bp['basePlanId']}:activate", json={})
                print(' ACTIVATE', bp['basePlanId'], r.status_code, r.text[:500]); ok = ok and r.ok
        continue
    body = {'productId': pid, 'listings': listings(suf, benefits=True),
            'basePlans': [{'basePlanId': BASE_PLANS[suf],
                           'autoRenewingBasePlanType': {'billingPeriodDuration': PERIODS[suf],
                                                        'gracePeriodDuration': 'P3D',
                                                        'resubscribeState': 'RESUBSCRIBE_STATE_ACTIVE'},
                           'regionalConfigs': regional, 'otherRegionsConfig': other_cfg}]}
    r = s.post(B + '/subscriptions', params={'productId': pid, 'regionsVersion.version': '2026/01'}, json=body)
    print('CREATE_SUB', pid, r.status_code, r.text[:1000]); ok = ok and r.ok
    if r.ok:
        r = s.post(f"{B}/subscriptions/{pid}/basePlans/{BASE_PLANS[suf]}:activate", json={})
        print(' ACTIVATE', BASE_PLANS[suf], r.status_code, r.text[:500]); ok = ok and r.ok
ZERO_DECIMAL = ('JPY', 'KRW', 'VND', 'IDR', 'CLP', 'COP', 'HUF', 'TWD',
                'XOF', 'XAF', 'ISK', 'UGX', 'PYG', 'KHR', 'LAK', 'MMK')
def snap(p, f):
    if f == 1.0: return p
    cur = p['currencyCode']; v = val(p) * f
    if cur in ZERO_DECIMAL:
        v = round(v / 100) * 100 if v >= 10000 else round(v / 10) * 10 if v >= 1000 else round(v)
    elif v >= 10: v = round(v) - 0.01
    else: v = round(v, 2)
    return money(max(v, 0.01), cur)
def scale_otp(x, target):
    """Reprice in place: US exact, other regions scaled+snap, availability
    values preserved verbatim from the live product (the enum Play returns
    is not the one its create docs suggest)."""
    for po in x.get('purchaseOptions', []):
        rc = {c2['regionCode']: c2 for c2 in po.get('regionalPricingAndAvailabilityConfigs', [])}
        old_us = val(rc['US']['price']) if 'US' in rc else None
        f = target / old_us if old_us else 1.0
        for code, cfg in rc.items():
            cfg['price'] = money(target) if code == 'US' else snap(cfg['price'], f)
        n = po.get('newRegionsConfig') or {}
        n['usdPrice'] = money(target)
        n['eurPrice'] = snap(n['eurPrice'], f) if n.get('eurPrice') else money(round(target * 0.92, 2), 'EUR')
        n.setdefault('availability', 'AVAILABLE')
        po['newRegionsConfig'] = n
        po.pop('state', None)
    return x
import copy
for suf in ('pro_lifetime', 'pro_lifetime_discount'):
    pid = f'{pkg}.{suf}'
    if pid in otps:
        x = otps[pid]
        us_now = None
        for po in x.get('purchaseOptions', []):
            for c2 in po.get('regionalPricingAndAvailabilityConfigs', []):
                if c2['regionCode'] == 'US': us_now = val(c2.get('price'))
            print(suf, 'availability sample=', [c2.get('availability') for c2 in po.get('regionalPricingAndAvailabilityConfigs', [])[:2]],
                  'newRegions availability=', (po.get('newRegionsConfig') or {}).get('availability'))
        print(suf, 'exists US=', us_now, 'target=', TARGETS[suf])
        if us_now is None or abs(us_now - TARGETS[suf]) > 0.005 or len(x.get('listings', [])) < 2 or not (x['purchaseOptions'][0].get('newRegionsConfig') or {}).get('usdPrice'):
            scale_otp(x, TARGETS[suf])
            x['listings'] = listings(suf)
            rv = (x.get('regionsVersion') or {}).get('version', '2026/01')
            r = s.post(B + '/oneTimeProducts:batchUpdate', json={'requests': [{
                'oneTimeProduct': x, 'updateMask': 'purchaseOptions,listings',
                'regionsVersion': {'version': rv},
                'latencyTolerance': 'PRODUCT_UPDATE_LATENCY_TOLERANCE_LATENCY_TOLERANT'}]})
            print(' BATCHUPDATE_OTP', pid, r.status_code, r.text[:800] if not r.ok else ''); ok = ok and r.ok
        for po in otps[pid].get('purchaseOptions', []):
            if po.get('state') != 'ACTIVE':
                r = s.post(f"{B}/oneTimeProducts/{pid}/purchaseOptions:batchUpdateStates",
                           json={'requests': [{'activatePurchaseOptionRequest': {
                               'packageName': pkg, 'productId': pid,
                               'purchaseOptionId': po['purchaseOptionId']}}]})
                print(' ACTIVATE_OTP', po['purchaseOptionId'], r.status_code, r.text[:800]); ok = ok and r.ok
        continue
    # Create via batchUpdate allowMissing, cloned from the live lifetime
    # product so regional availability values are exactly Play's own.
    template = otps.get(f'{pkg}.pro_lifetime')
    if not template:
        print('CREATE_OTP', pid, 'no lifetime template to clone'); ok = False; continue
    x = copy.deepcopy(template)
    x['productId'] = pid
    x['listings'] = listings(suf)
    scale_otp(x, TARGETS[suf])
    rv = (x.get('regionsVersion') or {}).get('version', '2026/01')
    r = s.post(B + '/oneTimeProducts:batchUpdate', json={'requests': [{
        'oneTimeProduct': x, 'updateMask': 'listings,purchaseOptions',
        'regionsVersion': {'version': rv}, 'allowMissing': True,
        'latencyTolerance': 'PRODUCT_UPDATE_LATENCY_TOLERANCE_LATENCY_TOLERANT'}]})
    print('CREATE_OTP batchUpdate allowMissing', pid, r.status_code, r.text[:800] if not r.ok else ''); ok = ok and r.ok
    if r.ok:
        po_id = x['purchaseOptions'][0]['purchaseOptionId']
        r = s.post(f"{B}/oneTimeProducts/{pid}/purchaseOptions:batchUpdateStates",
                   json={'requests': [{'activatePurchaseOptionRequest': {
                       'packageName': pkg, 'productId': pid, 'purchaseOptionId': po_id}}]})
        print(' ACTIVATE_OTP', po_id, r.status_code, r.text[:800]); ok = ok and r.ok
print('--- AFTER ---'); inspect()
sys.exit(0 if ok else 1)
