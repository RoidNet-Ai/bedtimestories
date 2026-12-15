#!/usr/bin/env python3
"""Upload Play listing text en-US/ar from fastlane metadata + app details
(contact email/phone/website, default language ar). Commit with
changesNotSentForReview=true ONLY: prepares, never submits for review.
If Play refuses a not-sent commit, the edit is deleted and we fail loudly
instead of auto-sending (owner gate: no review submission before his test)."""
import os, sys
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
pkg = sys.argv[1] if len(sys.argv) > 1 else 'com.roidnet.bedtimestories'
c = service_account.Credentials.from_service_account_file(
    'play-sa.json', scopes=['https://www.googleapis.com/auth/androidpublisher'])
s = AuthorizedSession(c)
B = f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
e = s.post(B + '/edits', json={}); print('EDIT', e.status_code, e.text[:500] if not e.ok else '')
e.raise_for_status(); eid = e.json()['id']
r = s.get(f'{B}/edits/{eid}/details'); details = r.json() if r.ok else {}
print('LIVE details', details)
details.update({'contactEmail': 'info@roidnet.com', 'contactPhone': '+905510185488',
                'contactWebsite': 'https://roidnet.com/', 'defaultLanguage': 'ar'})
r = s.put(f'{B}/edits/{eid}/details', json=details); print('DETAILS', r.status_code, r.text[:400])
ok = 0
for code, folder in (('en-US', 'en-US'), ('ar', 'ar')):
    M = f'fastlane/metadata/android/{folder}'
    rd = lambda f: open(f'{M}/{f}', encoding='utf-8').read().strip() if os.path.exists(f'{M}/{f}') else None
    body = {'language': code, 'title': rd('title.txt'),
            'shortDescription': rd('short_description.txt'),
            'fullDescription': rd('full_description.txt')}
    print('LOCALE_SRC', code, 'title=', repr(body['title']),
          'short_len=', len(body['shortDescription'] or ''),
          'full_len=', len(body['fullDescription'] or ''))
    r = s.put(f'{B}/edits/{eid}/listings/{code}', json=body)
    print(f'LOCALE {code}:', r.status_code, r.text[:400] if not r.ok else 'ACCEPTED')
    ok += 1 if r.ok else 0
r = s.post(f'{B}/edits/{eid}:commit', params={'changesNotSentForReview': 'true'})
print('COMMIT_NOT_SENT', r.status_code, r.text[:800])
if not r.ok:
    d = s.delete(f'{B}/edits/{eid}'); print('EDIT_DELETED_NO_AUTOSEND', d.status_code)
sys.exit(0 if ok == 2 and r.ok else 1)
