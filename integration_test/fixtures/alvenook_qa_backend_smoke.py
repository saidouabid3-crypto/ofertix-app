"""Exercise networked Auth, FastAPI, Firestore and local media from the host."""
import sys
from pathlib import Path
from uuid import uuid4

import requests

api = 'http://127.0.0.1:8765'
auth = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts'
fixture = Path(sys.argv[1]).read_bytes()
assert fixture[4:8] == b'ftyp'
timeout = 20


def account(email):
    session = requests.Session()
    payload = {'email': email, 'password': 'local-fixture-Password1', 'returnSecureToken': True}
    created = session.post(f'{auth}:signUp?key=fixture', json=payload, timeout=timeout)
    if not (created.ok or created.json()['error']['message'] == 'EMAIL_EXISTS'):
        created.raise_for_status()
    response = session.post(f'{auth}:signInWithPassword?key=fixture', json=payload, timeout=timeout)
    response.raise_for_status()
    session.headers['Authorization'] = f'Bearer {response.json()["idToken"]}'
    session.qa_uid = response.json()["localId"]
    return session


def expect(resp, status):
    if resp.status_code != status:
        raise AssertionError(f'{resp.request.method} {resp.url}: expected {status}, got {resp.status_code}')
    return resp


owner = account('owner@qa.invalid')
member = account(f'member-{uuid4().hex[:8]}@qa.invalid')
expect(requests.get(f'{api}/setup/admin', timeout=timeout), 401)
expect(member.get(f'{api}/setup/admin', timeout=timeout), 403)
expect(owner.get(f'{api}/setup/admin', timeout=timeout), 200)
contributor = f'{api}/api/account/community-acceptance'
status = expect(member.get(contributor, timeout=timeout), 200).json()['data']
assert not status['accepted']


def upload():
    return member.post(
        f'{api}/smart-reels/upload',
        data={'title': 'QA MP4', 'store': 'QA Store', 'current_price': '10', 'currency': 'EUR'},
        files={'video': ('fixture.mp4', fixture, 'video/mp4')},
        timeout=timeout,
    )


expect(upload(), 428)
expect(member.post(contributor, json={'version': status['version']}, timeout=timeout), 200)
reel = expect(upload(), 200).json()['data']
assert reel['status'] == 'pending'
reel_id = reel['id']


def public_item():
    items = expect(
        requests.get(f'{api}/smart-reels/feed', timeout=timeout), 200
    ).json()['data']['items']
    return next((row for row in items if row['id'] == reel_id), None)


assert not public_item()
moderation = f'{api}/admin/moderation/reels/{reel_id}'
expect(member.post(f'{moderation}/approve', json={}, timeout=timeout), 403)
expect(owner.post(f'{moderation}/approve', json={}, timeout=timeout), 200)
published = public_item()
assert published and published['status'] == 'approved'
expect(owner.post(f'{api}/smart-reels/{reel_id}/report', timeout=timeout), 200)
queue = expect(owner.get(f'{api}/admin/reports', timeout=timeout), 200).json()['data']['reports']
assert any(row['targetId'] == reel_id and row['reporterId'] == owner.qa_uid for row in queue)

url = published['video_mp4_url'].replace('10.0.2.2', '127.0.0.1')
assert url.startswith(f'{api}/qa-media/')
media_response = expect(requests.get(url, timeout=timeout), 200)
assert media_response.content == fixture
reel_dm = f'{api}/smart-reels/{reel_id}/message'
dm = expect(owner.post(reel_dm, json={'text': 'Test chat before block'}, timeout=timeout), 200).json()['data']
chat = f'{api}/messages/conversations/{dm["id"]}'
blocks = f'{api}/api/moderation/blocks'
expect(member.post(blocks, json={'userId': owner.qa_uid, 'reason': 'conversation'}, timeout=timeout), 200)
expect(owner.post(reel_dm, json={'text': 'Blocked reel DM'}, timeout=timeout), 403)
for participant in (owner, member):
    expect(participant.post(f'{chat}/send', json={'text': 'Blocked chat'}, timeout=timeout), 403)
    history = expect(participant.get(chat, timeout=timeout), 200).json()['data']['items']
    assert [row['text'] for row in history] == ['Test chat before block']
expect(member.delete(f'{blocks}/{owner.qa_uid}', timeout=timeout), 200)
expect(owner.post(f'{chat}/send', json={'text': 'After unblock'}, timeout=timeout), 200)
print('PASS: isolated Reel messages, bidirectional blocks, chat history and unblock')
expect(owner.post(f'{moderation}/hide', json={}, timeout=timeout), 200)
assert not public_item()
print('PASS: Firebase emulator sign-in, role checks, upload, approve, exact media bytes, hide')
