#!/usr/bin/env python3
"""ASC metadata + screenshots for bedtimestories (en-US/ar-SA).

Modes: inspect | apply-metadata | apply-screenshots | apply-all
apply-metadata: version copyright (only if empty) + releaseType MANUAL,
appInfo primary category EDUCATION, appInfo localizations
(name/subtitle/privacyPolicyUrl) and version localizations
(description with labeled Terms of Use (EULA)+Privacy footer, keywords,
supportUrl, marketingUrl, promotionalText) from fastlane/metadata/ios.
apply-screenshots: upload existing designed sets only (4 per locale:
APP_IPHONE_67 from designed/, APP_IPHONE_61 from designed-1179x2556/);
missing slots toward 10 are reported, never generated here (Omar).
Never submits for review."""
import os, sys, time, json, glob, hashlib
import jwt, requests
MODE = sys.argv[1] if len(sys.argv) > 1 else 'inspect'
API = 'https://api.appstoreconnect.apple.com'
BUNDLE = os.environ.get('BUNDLE_ID', 'com.roidnet.bedtimestories')
COPYRIGHT = '2026 ROID GRUP E-TICARET LIMITED SIRKETI'
FOOTER = ("\n\nTerms of Use (EULA): https://roidnet.com/links/app-terms.html"
          "\nPrivacy Policy: https://roidnet.com/links/app-privacy.html")
def token():
    now = int(time.time())
    return jwt.encode({'iss': os.environ['ASC_ISSUER_ID'], 'iat': now, 'exp': now + 900,
                       'aud': 'appstoreconnect-v1'}, os.environ['ASC_KEY_P8'],
                      algorithm='ES256', headers={'kid': os.environ['ASC_KEY_ID'], 'typ': 'JWT'})
def call(method, path, body=None, **params):
    h = {'Authorization': 'Bearer ' + token()}
    if body is not None: h['Content-Type'] = 'application/json'
    r = requests.request(method, API + path, headers=h, params=params or None, json=body, timeout=120)
    d = r.json() if r.content else {}
    print(method, path, '->', r.status_code, flush=True)
    if r.status_code >= 300: print(json.dumps(d)[:1500], flush=True)
    return r.status_code, d
def getall(path, **params):
    out, url, first = [], path, True
    while url:
        if first: _, d = call('GET', url, **params); first = False
        else: d = requests.get(url, headers={'Authorization': 'Bearer ' + token()}, timeout=60).json()
        out += d.get('data', []); url = (d.get('links') or {}).get('next')
    return out
def app_version():
    app = getall('/v1/apps', **{'filter[bundleId]': BUNDLE})[0]
    vers = getall(f"/v1/apps/{app['id']}/appStoreVersions", **{'filter[platform]': 'IOS', 'limit': 20})
    ver = next((v for v in vers if v['attributes'].get('versionString') == '1.0'), vers[0] if vers else None)
    a = ver['attributes']
    print('APP', app['id'], app['attributes'].get('name'), 'primaryLocale=', app['attributes'].get('primaryLocale'),
          'contentRights=', app['attributes'].get('contentRightsDeclaration'))
    print('VERSION', a.get('versionString'), a.get('appStoreState'), 'releaseType=', a.get('releaseType'),
          'copyright=', repr(a.get('copyright')))
    return app, ver
def locs(ver):
    return {l['attributes']['locale']: l for l in
            getall(f"/v1/appStoreVersions/{ver['id']}/appStoreVersionLocalizations", **{'limit': 50})}
def sets(loc_id):
    out = {}
    for s in getall(f"/v1/appStoreVersionLocalizations/{loc_id}/appScreenshotSets", **{'limit': 50}):
        shots = getall(f"/v1/appScreenshotSets/{s['id']}/appScreenshots", **{'limit': 50})
        out[s['attributes'].get('screenshotDisplayType')] = (s, shots)
    return out
def inspect(app, ver):
    for info in getall(f"/v1/apps/{app['id']}/appInfos"):
        print('APPINFO', info['id'], info['attributes'],
              'rels=', {k: (v.get('data') or {}).get('id') for k, v in (info.get('relationships') or {}).items()})
        for loc in getall(f"/v1/appInfos/{info['id']}/appInfoLocalizations"):
            print(' APPINFO_LOC', loc['attributes'])
    for locale, loc in sorted(locs(ver).items()):
        a = loc['attributes']; desc = a.get('description') or ''
        print('LOC', locale, 'desc_len=', len(desc), 'terms=', 'app-terms' in desc,
              'privacy=', 'app-privacy' in desc, 'keywords=', a.get('keywords'),
              'support=', a.get('supportUrl'), 'marketing=', a.get('marketingUrl'),
              'promo_len=', len(a.get('promotionalText') or ''), 'whatsNew=', repr(a.get('whatsNew'))[:80])
        ss = sets(loc['id'])
        print(' SCREENSHOTS', locale, {k: (len(v[1]), sorted({(sh['attributes'].get('assetDeliveryState') or {}).get('state') for sh in v[1]}),
              [sh['attributes'].get('fileName') for sh in v[1]]) for k, v in ss.items()} or 'NO_SETS')
        pls = getall(f"/v1/appStoreVersionLocalizations/{loc['id']}/placements", **{'limit': 50})
        print(' PLACEMENTS', locale, [(p['attributes'].get('placementType'), p['attributes'].get('placementGroup')) for p in pls])
def read_meta(folder, name):
    p = f'fastlane/metadata/ios/{folder}/{name}'
    return open(p, encoding='utf-8').read().strip() if os.path.exists(p) else None
def apply_metadata(app, ver):
    ok = True
    a = ver['attributes']; attrs = {}
    if not a.get('copyright'): attrs['copyright'] = COPYRIGHT
    if a.get('releaseType') != 'MANUAL': attrs['releaseType'] = 'MANUAL'
    if attrs:
        st, _ = call('PATCH', f"/v1/appStoreVersions/{ver['id']}",
                     {'data': {'type': 'appStoreVersions', 'id': ver['id'], 'attributes': attrs}})
        print('VERSION_PATCH', attrs, st); ok = ok and st < 300
    else:
        print('VERSION_PATCH skipped (copyright present, MANUAL)')
    for info in getall(f"/v1/apps/{app['id']}/appInfos"):
        rels = info.get('relationships') or {}
        primary = (rels.get('primaryCategory') or {}).get('data') or {}
        print('APPINFO', info['id'], 'primaryCategory=', primary.get('id'),
              'secondary=', ((rels.get('secondaryCategory') or {}).get('data') or {}).get('id'))
        if primary.get('id') != 'EDUCATION':
            st, _ = call('PATCH', f"/v1/appInfos/{info['id']}", {'data': {
                'type': 'appInfos', 'id': info['id'],
                'relationships': {'primaryCategory': {'data': {'type': 'appCategories', 'id': 'EDUCATION'}}}}})
            print(' PRIMARY_CATEGORY EDUCATION', st); ok = ok and st < 300
        st, ard = call('GET', f"/v1/appInfos/{info['id']}/ageRatingDeclaration")
        decl = ard.get('data') or {}
        print(' AGE_RATING advertising=', (decl.get('attributes') or {}).get('advertising'))
        if decl.get('id') and not (decl.get('attributes') or {}).get('advertising'):
            st, _ = call('PATCH', f"/v1/ageRatingDeclarations/{decl['id']}", {'data': {
                'type': 'ageRatingDeclarations', 'id': decl['id'],
                'attributes': {'advertising': True}}})
            print(' AGE_RATING advertising=True', st); ok = ok and st < 300
        il = {l['attributes']['locale']: l for l in getall(f"/v1/appInfos/{info['id']}/appInfoLocalizations")}
        for locale in ('en-US', 'ar-SA'):
            want = {'name': read_meta(locale, 'name.txt'),
                    'subtitle': read_meta(locale, 'subtitle.txt'),
                    'privacyPolicyUrl': 'https://roidnet.com/links/app-privacy.html',
                    'privacyChoicesUrl': 'https://roidnet.com/links/app-privacy.html'}
            if locale in il:
                st, _ = call('PATCH', f"/v1/appInfoLocalizations/{il[locale]['id']}", {'data': {
                    'type': 'appInfoLocalizations', 'id': il[locale]['id'], 'attributes': want}})
            else:
                st, _ = call('POST', '/v1/appInfoLocalizations', {'data': {
                    'type': 'appInfoLocalizations', 'attributes': dict(want, locale=locale),
                    'relationships': {'appInfo': {'data': {'type': 'appInfos', 'id': info['id']}}}}})
            print(' APPINFO_LOC', locale, st, want); ok = ok and st < 300
    L = locs(ver)
    for locale in ('en-US', 'ar-SA'):
        if locale not in L:
            print('META missing loc', locale); ok = False; continue
        desc = read_meta(locale, 'description.txt') or ''
        if 'app-terms' not in desc or 'app-privacy' not in desc: desc = desc.rstrip() + FOOTER
        attrs = {'description': desc, 'keywords': read_meta(locale, 'keywords.txt'),
                 'supportUrl': 'https://roidnet.com/', 'marketingUrl': 'https://roidnet.com/'}
        promo = read_meta(locale, 'promotional_text.txt')
        if promo: attrs['promotionalText'] = promo[:170]
        st, _ = call('PATCH', f"/v1/appStoreVersionLocalizations/{L[locale]['id']}",
                     {'data': {'type': 'appStoreVersionLocalizations', 'id': L[locale]['id'],
                               'attributes': attrs}})
        print('META_PATCH', locale, st, 'desc_len=', len(desc), 'promo_len=', len(attrs.get('promotionalText') or ''))
        ok = ok and st < 300
    return 0 if ok else 1
def upload_shot(set_id, filename, data):
    st, d = call('POST', '/v1/appScreenshots', {'data': {'type': 'appScreenshots',
        'attributes': {'fileName': filename, 'fileSize': len(data)},
        'relationships': {'appScreenshotSet': {'data': {'type': 'appScreenshotSets', 'id': set_id}}}}})
    if st >= 300: return False
    shot = d['data']
    for op in shot['attributes'].get('uploadOperations', []):
        off, ln = op['offset'], op['length']
        headers = {h['name']: h['value'] for h in op.get('requestHeaders', [])}
        r = requests.request(op['method'], op['url'], headers=headers, data=data[off:off + ln], timeout=300)
        print(' chunk', off, ln, '->', r.status_code)
        if r.status_code >= 300: print(r.text[:500]); return False
    st, _ = call('PATCH', f"/v1/appScreenshots/{shot['id']}", {'data': {'type': 'appScreenshots',
        'id': shot['id'], 'attributes': {'uploaded': True,
        'sourceFileChecksum': hashlib.md5(data).hexdigest()}}})
    return st < 300
def apply_screenshots(app, ver):
    ok = True
    plan = {'APP_IPHONE_67': 'designed', 'APP_IPHONE_61': 'designed-1179x2556'}
    for locale, loc in sorted(locs(ver).items()):
        ss = sets(loc['id'])
        for dtype, sub in plan.items():
            files = sorted(f for f in glob.glob(f'fastlane/screenshots/{locale}/{sub}/*.png')
                           if os.path.basename(f)[0].isdigit())[:10]
            have = len(ss[dtype][1]) if dtype in ss else 0
            print('SHOTS', locale, dtype, 'live=', have, 'repo=', len(files), 'target=10 gap=', 10 - max(have, len(files)))
            if have >= len(files) or not files: continue
            if dtype in ss: set_id = ss[dtype][0]['id']
            else:
                st, d = call('POST', '/v1/appScreenshotSets', {'data': {'type': 'appScreenshotSets',
                    'attributes': {'screenshotDisplayType': dtype},
                    'relationships': {'appStoreVersionLocalization': {
                        'data': {'type': 'appStoreVersionLocalizations', 'id': loc['id']}}}}})
                if st >= 300: ok = False; continue
                set_id = d['data']['id']
            for f in files[have:]:
                print(' UPLOAD', locale, dtype, f)
                ok = upload_shot(set_id, os.path.basename(f), open(f, 'rb').read()) and ok
    return 0 if ok else 1
def main():
    app, ver = app_version()
    inspect(app, ver)
    if MODE == 'inspect': return 0
    if MODE == 'apply-metadata': rc = apply_metadata(app, ver)
    elif MODE == 'apply-screenshots': rc = apply_screenshots(app, ver)
    elif MODE == 'apply-all':
        rc = apply_metadata(app, ver); rc = apply_screenshots(app, ver) or rc
    else:
        print('unknown mode', MODE); return 2
    print('--- AFTER ---')
    app, ver = app_version(); inspect(app, ver)
    return rc
if __name__ == '__main__': sys.exit(main())
