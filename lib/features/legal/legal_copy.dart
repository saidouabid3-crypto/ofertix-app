import '../../core/config/environment.dart';

/// Short in-app copy. The full pages are on alvenook.com.
class LegalCopy {
  LegalCopy._();

  static const privacy = '''
Alvenook privacy

The app uses Firebase Authentication, Firestore, Firebase Analytics, and Crashlytics. On Android, Firebase Analytics can read the advertising ID. Sponsored banners come from the Alvenook API, not from AdMob.

The app stores your profile, saved products, price alerts, marketplace listings, reels, chat, and a push token. Voice search uses the phone's speech recognizer. A photo you submit for visual search, a listing, or a reel is uploaded. Text answers use Groq by default, with OpenAI as the fallback. Photo identification uses Gemini when that key is set, otherwise OpenAI.

Some store links include an affiliate code. The store completes the purchase. We do not sell your account.

From Profile you can download the copy the server returns, and you can delete the account. Deletion removes the profile, marketplace listings, reels, chat messages, and AI usage logs.

The full privacy page is https://alvenook.com/en/privacy/.
Account deletion: https://alvenook.com/en/delete-account/.
Support: ${Environment.defaultSupportEmail}
''';

  static const terms = '''
Alvenook terms

Alvenook shows offers from other stores and from people using the marketplace. Prices can change. A listing is not a promise from Alvenook that the item is still available.

You must not post scams, prohibited goods, or someone else's private information. You can report a reel or a listing and block the person who posted it.

Buying happens on the store's own site. Affiliate links may earn Alvenook a fee, which does not raise the price you pay.

The full terms page is https://alvenook.com/en/terms/.
Support: ${Environment.defaultSupportEmail}
''';

  static const communityRules = '''
Community rules

Be honest about the price, the condition, and who you are.
Do not sell prohibited or stolen goods.
Do not harass other people.
Report a reel or a listing that breaks these rules, and block the person if you do not want to see them again.
Alvenook can remove content that breaks these rules.

Account deletion is explained at https://alvenook.com/en/delete-account/.
Support: ${Environment.defaultSupportEmail}
''';

  static const about = '''
Alvenook finds deals, compares prices, and lets you list things nearby.

Purchases on store links are completed by that store. Marketplace messages stay between you and the other person.

Questions: ${Environment.defaultSupportEmail}
''';
}
