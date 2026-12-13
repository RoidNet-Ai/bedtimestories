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
import argparse, io, os, sys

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
    ap.add_argument('--allow-group', action='store_true')
    a = ap.parse_args()

    chat = os.environ.get('CHAT', '')
    kind = classify(chat)
    print('telegram destination: %s' % kind)
    if a.allow_group and kind not in ('basic group', 'channel or supergroup'):
        sys.exit('refusing: this step sends to a group and the destination is not one')
    if not a.allow_group and kind != 'private chat':
        sys.exit('refusing: this step sends to a private chat only and the destination is %s' % kind)

    size = os.path.getsize(a.file)
    from telethon.sync import TelegramClient
    client = TelegramClient(io.StringIO(os.environ['SESSION']),
                            int(os.environ['API_ID']), os.environ['API_HASH'])
    client.connect()
    try:
        if not client.is_user_authorized():
            sys.exit('refusing: the session is not authorised')
        entity = client.get_entity(int(chat))
        print('destination entity: %s' % type(entity).__name__)
        msg = client.send_file(entity, a.file, caption='bedtimestories, %d bytes' % size)
        print('message id: %s' % msg.id)
        print('bytes sent: %d' % size)
    finally:
        client.disconnect()

if __name__ == '__main__':
    main()
