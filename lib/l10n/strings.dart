import 'package:flutter/widgets.dart';

// Phase 1 shell translations. Feature copy remains English until Phase 7.
String tr(BuildContext context, String key) =>
    Localizations.localeOf(context).languageCode == 'hi'
    ? (_hi[key] ?? key)
    : key;
const _hi = <String, String>{
  'Overview': 'अवलोकन',
  'Bookings': 'बुकिंग',
  'Customers': 'ग्राहक',
  'Team': 'टीम',
  'Services': 'सेवाएँ',
  'Reports': 'रिपोर्ट',
  'Settings': 'सेटिंग्स',
  'My jobs': 'मेरे काम',
  'My bookings': 'मेरी बुकिंग',
  'Businesses': 'व्यवसाय',
  'New booking': 'नई बुकिंग',
  'More': 'और',
  'Notifications': 'सूचनाएँ',
  'Search bookings, customers…': 'बुकिंग, ग्राहक खोजें…',
  'Welcome back, Nitin': 'नमस्ते, नितिन',
  'Your business, at a glance.': 'आपके व्यवसाय का एक नज़र में विवरण।',
};
