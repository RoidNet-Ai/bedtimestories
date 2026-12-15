#!/usr/bin/env python3
"""Send one file to the owner's Telegram, as him, with a guard on the destination.

The session, the api id and the api hash arrive in the environment and are never
printed, written or passed on a command line. The destination is classified and
printed before anything is sent, and the two modes are deliberate:

    --private-only   refuse anything that is not a private chat (the default)
    --allow-group    refuse anything that is not a group

Posting the owner's own app into a group as him is a different act from handing
it to him, so which of the two runs is his decision, expressed as a repository
variable, not a default.
"""
import argparse, json, os, sys

from telethon.sessions import StringSession
from telethon.sync import TelegramClient

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def latin_digits(value):
    """Latin digits (0-9) always, the owner's rule for every app surface."""
    return str(value)


def story_count():
    """How many stories are in the bank, read from the bank rather than typed."""
    try:
        with open(os.path.join(ROOT, 'assets', 'stories', 'stories.json'),
                  encoding='utf-8') as f:
            return len(json.load(f).get('stories', []))
    except Exception:
        return 0


def caption(path):
    """The caption the group reads. Arabic, the story count, the commit.

    A mechanical caption ("bedtimestories, 172454244 bytes") makes the app read
    as though it fell out of a pipeline rather than came from him, and the
    group is his own. This is the voice the owner used for the same file.
    """
    count = story_count()
    sha = (os.environ.get('GITHUB_SHA') or '')[:7]
    size_mb = os.path.getsize(path) / (1024 * 1024)
    parts = ['قصص ما قبل النوم — %s قصة' % latin_digits(count) if count else
             'قصص ما قبل النوم']
    version = ''
    try:
        with open(os.path.join(ROOT, 'pubspec.yaml'), encoding='utf-8') as f:
            for line in f:
                if line.startswith('version:'):
                    version = line.split(':', 1)[1].strip()
                    break
    except Exception:
        pass
    if version:
        parts.append('الإصدار %s' % latin_digits(version))
    note = os.environ.get('NOTE', '').strip()
    if note:
        parts.append(note)
    parts.append('نسخة تجريبية أندرويد فقط (arm64)')
    if sha:
        parts.append('مبنية من الإصدار %s' % sha)
    parts.append('حجمها %s ميغابايت' % latin_digits('%.1f' % size_mb))
    parts.append('ليست نسخة متجر ولا منشورة في أي متجر')
    return '، '.join(parts) + '.'

def classify(chat):
    if not chat:
        return 'none'
    if chat.startswith('-100'):
        return 'channel or supergroup'
    if chat.startswith('-'):
        return 'basic group'
    if not chat.lstrip('-').isdigit():
        return 'not a numeric id'
    return 'private chat'

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--file', required=True)
    ap.add_argument('--private-only', action='store_true')
    ap.add_argument('--print-caption', action='store_true',
                    help='print the caption and exit; sends nothing')
    ap.add_argument('--allow-group', action='store_true')
    a = ap.parse_args()

    if a.print_caption:
        print(caption(a.file))
        return

    chat = os.environ.get('CHAT', '')
    kind = classify(chat)
    print('telegram destination: %s' % kind)
    if a.allow_group and kind not in ('basic group', 'channel or supergroup'):
        sys.exit('refusing: this step sends to a group and the destination is not one')
    if not a.allow_group and kind != 'private chat':
        sys.exit('refusing: this step sends to a private chat only and the destination is %s' % kind)

    size = os.path.getsize(a.file)
    # A StringSession, not a file-like object: current Telethon refuses anything
    # that is not a str or a Session instance, and that refusal is what stopped
    # the first send at the last step.
    client = TelegramClient(StringSession(os.environ['SESSION']),
                            int(os.environ['API_ID']), os.environ['API_HASH'])
    client.connect()
    try:
        if not client.is_user_authorized():
            sys.exit('refusing: the session is not authorised')
        entity = client.get_entity(int(chat))
        print('destination entity: %s' % type(entity).__name__)
        msg = client.send_file(entity, a.file, caption=caption(a.file))
        print('message id: %s' % msg.id)
        print('bytes sent: %d' % size)
    finally:
        client.disconnect()

if __name__ == '__main__':
    main()
