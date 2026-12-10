"""Loopback-only test harness. Runs unmodified API routes with emulated Firebase.

Only the external Cloudinary uploader is replaced; no production credentials,
projects, records or media are accepted. Run from the isolated API checkout.
"""
import os
from pathlib import Path
from uuid import uuid4

import firebase_admin
from firebase_admin import credentials
from google.auth.credentials import AnonymousCredentials

PROJECT = 'demo-alvenook-smoke'
assert os.environ.get('FIREBASE_AUTH_EMULATOR_HOST') == '127.0.0.1:9099'
assert os.environ.get('FIRESTORE_EMULATOR_HOST') == '127.0.0.1:8080'
assert os.environ.get('GCLOUD_PROJECT') == PROJECT
assert os.environ.get('ENABLE_PRODUCT_SYNC_WORKER') == 'false'
assert all(not os.environ.get(key) for key in (
    'GOOGLE_APPLICATION_CREDENTIALS', 'FIREBASE_CREDENTIALS',
    'FIREBASE_CREDENTIALS_JSON', 'CLOUDINARY_URL', 'CLOUDINARY_CLOUD_NAME',
    'CLOUDINARY_API_KEY', 'CLOUDINARY_API_SECRET', 'REDIS_URL', 'SENTRY_DSN',
))


class EmulatorCredentials(credentials.Base):
    def get_credential(self):
        return AnonymousCredentials()


firebase_admin.initialize_app(EmulatorCredentials(), {'projectId': PROJECT})

from fastapi.staticfiles import StaticFiles
from core.firebase import db
from main import app
from services.cloudinary_upload_service import cloudinary_upload_service

media = Path(os.environ['ALVENOOK_QA_MEDIA'])
media.mkdir(parents=True, exist_ok=True)
media_base = os.environ.get('ALVENOOK_QA_MEDIA_BASE', 'http://10.0.2.2:8765')
assert media_base in ('http://10.0.2.2:8765', 'http://127.0.0.1:8765')


def store_fixture(video):
    video.file.seek(0)
    data = video.file.read(2_000_001)
    if len(data) > 2_000_000 or data[4:8] != b'ftyp':
        raise ValueError('QA accepts only its small MP4 fixture')
    name = f'{uuid4().hex}.mp4'
    (media / name).write_bytes(data)
    return {'secure_url': f'{media_base}/qa-media/{name}'}


cloudinary_upload_service.upload_reel_video = store_fixture
db.collection('products').document('qa-catalog-a').set({
    'name': 'QA wireless headset', 'currency': 'EUR', 'newPrice': 29.5,
    'gtin': '3017620422003', 'country': 'es', 'countryCode': 'es',
    'availableCountries': ['es'], 'status': 'active', 'visibleToUsers': True,
    'affiliateUrl': 'https://example.invalid/deal', 'qualityScore': 90,
    'trustStatus': 'trusted', 'admissionStatus': 'approved',
    'image': 'https://example.invalid/headset.jpg', 'store': 'QA Store',
})
app.mount('/qa-media', StaticFiles(directory=media), name='qa-media')
