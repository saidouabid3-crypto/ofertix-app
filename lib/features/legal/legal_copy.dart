import '../../core/config/environment.dart';

/// Short in-app copy. The full pages are hosted on the API.
class LegalCopy {
  LegalCopy._();

  static const privacy = '''
Alvenook privacy

Alvenook helps you compare offers. To do that the app stores:
- the email and user id from your account
- your country, language, and notification preference
- products you save, alerts you create, and messages you send
- a push token so price-drop alerts can reach this phone
- photos you choose to upload for visual search

The app opens store links that may include an affiliate code. The store, not Alvenook, completes the purchase.

We do not sell your account. You can export or delete it from Profile.

The full privacy page is ${Environment.defaultPrivacyPolicyUrl}.
Support: ${Environment.defaultSupportEmail}
''';

  static const terms = '''
Alvenook terms

Alvenook shows offers from other stores and from people using the marketplace. Prices can change. A listing is not a promise from Alvenook that the item is still available.

You must not post scams, prohibited goods, or someone else's private information. You can report a reel or a listing and block the person who posted it.

Buying happens on the store's own site. Affiliate links may earn Alvenook a fee, which does not raise the price you pay.

The full terms page is ${Environment.defaultTermsUrl}.
Support: ${Environment.defaultSupportEmail}
''';

  static const communityRules = '''
Community rules

Be honest about the price, the condition, and who you are.
Do not sell prohibited or stolen goods.
Do not harass other people.
Report a reel or a listing that breaks these rules, and block the person if you do not want to see them again.
Alvenook can remove content that breaks these rules.

Account deletion is explained at ${Environment.defaultDeleteAccountUrl}.
Support: ${Environment.defaultSupportEmail}
''';

  static const about = '''
Alvenook finds deals, compares prices, and lets you list things nearby.

Purchases on store links are completed by that store. Marketplace messages stay between you and the other person.

Questions: ${Environment.defaultSupportEmail}
''';
}
