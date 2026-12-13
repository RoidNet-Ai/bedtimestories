#!/usr/bin/env python3
"""Read one message back out of a Telegram chat, and print what is really there.

The send step prints what the client reported. A send that was queued, or a run
that was killed after the upload, can still leave the log looking right, so the
record needs a second look from outside the sending process: this connects with
the same session, fetches the message by id from the chat, and states the chat
title, the message date, the file name, the file size and the caption that is
attached to it.

    scripts/telegram_verify.py --chat -5376832409 --message-id 27539

The session, the api id and the api hash arrive in the environment and are never
printed, written or passed on a command line.
"""
import argparse, os, sys

from telethon.sessions import StringSession
from telethon.sync import TelegramClient


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--chat', required=True)
    ap.add_argument('--message-id', required=True, type=int)
    a = ap.parse_args()

    # A StringSession, not a file-like object: current Telethon refuses anything
    # that is not a str or a Session instance, and that refusal is what stopped
    # the first send at the last step.
    client = TelegramClient(StringSession(os.environ['SESSION']),
                            int(os.environ['API_ID']), os.environ['API_HASH'])
    client.connect()
    try:
        if not client.is_user_authorized():
            sys.exit('refusing: the session is not authorised')
        entity = client.get_entity(int(a.chat))
        print('chat: %s (id %s, %s)' % (getattr(entity, 'title', ''),
                                        getattr(entity, 'id', ''),
                                        type(entity).__name__))
        messages = client.get_messages(entity, ids=[a.message_id])
        msg = messages[0] if isinstance(messages, list) else messages
        if msg is None:
            sys.exit('not found: no message %d in that chat' % a.message_id)
        print('message id: %d' % msg.id)
        print('date: %s' % msg.date.isoformat())
        doc = getattr(msg, 'document', None)
        if doc is not None:
            name = ''
            for attr in getattr(doc, 'attributes', []) or []:
                name = getattr(attr, 'file_name', '') or name
            print('file name: %s' % name)
            print('file size: %d' % doc.size)
        else:
            print('file: none attached to this message')
        print('caption: %s' % (msg.message or ''))
    finally:
        client.disconnect()


if __name__ == '__main__':
    main()
