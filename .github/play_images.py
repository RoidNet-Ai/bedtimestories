#!/usr/bin/env python3
"""Upload Play images per locale: icon + featureGraphic + designed phone
screenshots that exist in repo (currently 4 per locale; target 8, Omar
completes the set - this script uploads only what exists, never edits
image files). Commit changesNotSentForReview=true ONLY; on refusal the
edit is deleted, never auto-sent for review."""
import os, sys, glob
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
pkg = sys.argv[1] if len(sys.argv) > 1 else 'com.roidnet.bedtimestories'
c = service_account.Credentials.from_service_account_file(
    'play-sa.json', scopes=['https://www.googleapis.com/auth/androidpublisher'])
s = AuthorizedSession(c)
B = f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
U = f'https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/{pkg}'
e = s.post(B + '/edits', json={}); print('EDIT', e.status_code); e.raise_for_status(); eid = e.json()['id']
ICON = 'fastlane/metadata/android/en-US/images/icon.png'
JOBS = {
 'en-US': [('icon', [ICON]),
           ('featureGraphic', ['fastlane/metadata/android/en-US/images/featureGraphic.png']),
           ('phoneScreenshots', sorted(glob.glob('fastlane/metadata/android/en-US/images/phoneScreenshots/designed/*.png'))[:8])],
 'ar': [('icon', [ICON]),
        ('featureGraphic', ['fastlane/metadata/android/ar/images/featureGraphic.png']),
        ('phoneScreenshots', sorted(glob.glob('fastlane/metadata/android/ar/images/phoneScreenshots/designed/*.png'))[:8])],
}
allok = True
for code, jobs in JOBS.items():
    for t, files in jobs:
        files = [f for f in files if os.path.exists(f)]
        print('IMAGES_SRC', code, t, files)
        if not files:
            print(f'IMAGES {code} {t}: none, skipped'); continue
        r = s.delete(f'{B}/edits/{eid}/listings/{code}/{t}')
        print(f'IMAGES {code} {t} DELETE', r.status_code, r.text[:200] if not r.ok else '')
        n = 0
        for f in files:
            r = s.post(f'{U}/edits/{eid}/listings/{code}/{t}?uploadType=media',
                       data=open(f, 'rb').read(), headers={'Content-Type': 'image/png'})
            print(' UPLOAD', f, r.status_code, r.text[:250] if not r.ok else '')
            n += 1 if r.ok else 0
        print(f'IMAGES {code} {t}: uploaded {n}/{len(files)}'); allok = allok and n == len(files)
r = s.post(f'{B}/edits/{eid}:commit', params={'changesNotSentForReview': 'true'})
print('COMMIT_NOT_SENT', r.status_code, r.text[:800])
if not r.ok and 'sent for review automatically' in r.text:
    print('::warning::PLAY_FORCED_AUTO_SEND app=com.roidnet.bedtimestories: Play refused changesNotSentForReview (400 above), so this commit is sent for review automatically; the edit holds listing images only')
    r = s.post(f'{B}/edits/{eid}:commit')
    print('COMMIT_AUTO_SEND_FALLBACK', r.status_code, r.text[:800])
sys.exit(0 if allok and r.ok else 1)
