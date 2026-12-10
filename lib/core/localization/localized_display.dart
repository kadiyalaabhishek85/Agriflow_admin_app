import 'package:flutter/material.dart';
import 'locale_controller.dart';

/// Shared display-layer localization & transliteration helpers for API-backed
/// data in English (`en`), Telugu (`te`), and Hindi (`hi`).
///
/// Underlying backend values, IDs, phone numbers, emails, URLs, and codes
/// (such as `#270a292a`, `M1`) are preserved intact.
class LocalizedDisplay {
  LocalizedDisplay._();

  static final Map<String, String> _translationCache = {};

  static const Map<String, (String te, String hi)> _cropDictionary = {
    'rice': ('వరి', 'धान'),
    'paddy': ('వరి', 'धान'),
    'cotton': ('పత్తి', 'कपास'),
    'maize': ('మొక్కజొన్న', 'मक्का'),
    'corn': ('మొక్కజొన్న', 'मक्का'),
    'groundnut': ('వేరుశనగ', 'मूंगफली'),
    'peanut': ('వేరుశనగ', 'मूंगफली'),
    'wheat': ('గోధుమ', 'गेहूं'),
    'chilli': ('మిరప', 'मिर्च'),
    'chillies': ('మిరపకాయలు', 'मिर्च'),
    'mirchi': ('మిరప', 'मिर्च'),
    'red gram': ('కందులు', 'अरहर'),
    'tur': ('కందులు', 'अरहर'),
    'bengal gram': ('శనగలు', 'चना'),
    'gram': ('శనగలు', 'चना'),
    'soybean': ('సోయాబీన్', 'सोयाबीन'),
    'soya': ('సోయాబీన్', 'सोयाबीन'),
    'sugarcane': ('చెరకు', 'गन्ना'),
    'turmeric': ('పసుపు', 'हल्दी'),
    'jowar': ('జొన్న', 'ज्वार'),
    'sorghum': ('జొన్న', 'ज्वार'),
    'bajra': ('సజ్జలు', 'बाजरा'),
    'sunflower': ('సూర్యకాంతి', 'सूरजमुखी'),
    'castor': ('ఆముదం', 'अरंडी'),
    'pulses': ('పప్పుధాన్యాలు', 'दलहन'),
    'millets': ('చిరుధాన్యాలు', 'मोटे अनाज'),
    'crop': ('పంట', 'फसल'),
  };

  static const Map<String, (String te, String hi)> _wordDictionary = {
    'village': ('గ్రామం', 'गाँव'),
    'mandal': ('మండలం', 'मंडल'),
    'district': ('జిల్లా', 'जिला'),
    'town': ('పట్టణం', 'कस्बा'),
    'city': ('నగరం', 'शहर'),
    'road': ('రోడ్', 'रोड'),
    'street': ('వీధి', 'गली'),
    'colony': ('కాలనీ', 'कॉलोनी'),
    'nagar': ('నగర్', 'नगर'),
    'main': ('ప్రధాన', 'मुख्य'),
    'farm': ('పొలం', 'खेत'),
    'farms': ('పొలాలు', 'खेत'),
    'seeds': ('సీడ్స్', 'सीड्स'),
    'seed': ('విత్తనం', 'बीज'),
    'warehouse': ('గిడ్డంగి', 'गोदाम'),
    'hub': ('హబ్', 'हब'),
    'center': ('కేంద్రం', 'केंद्र'),
    'centre': ('కేంద్రం', 'केंद्र'),
    'admin': ('అడ్మిన్', 'एडमिन'),
    'super': ('సూపర్', 'सुपर'),
    'manager': ('మేనేజర్', 'प्रबंधक'),
    'officer': ('అధికారి', 'अधिकारी'),
    'farmer': ('రైతు', 'किसान'),
    'staff': ('సిబ్బంది', 'स्टाफ'),
    'user': ('వినియోగదారు', 'उपयोगकर्ता'),
    'grade': ('గ్రేడ్', 'ग्रेड'),
    'standard': ('స్టాండర్డ్', 'स्टैंडर्ड'),
    'hybrid': ('హైబ్రిడ్', 'हाइब्रिड'),
    'common': ('సాధారణ', 'सामान्य'),
    'bags': ('బస్తాలు', 'बोरे'),
    'bag': ('బస్తా', 'बोरा'),
    'acres': ('ఎకరాలు', 'एकड़'),
    'acre': ('ఎకరం', 'एकड़'),
    'verified': ('ధృవీకరించబడింది', 'सत्यापित'),
    'completed': ('పూర్తయింది', 'पूर्ण'),
    'scheduled': ('షెడ్యూల్ చేయబడింది', 'निर्धारित'),
    'pending': ('పెండింగ్', 'लंबित'),
    'approved': ('ఆమోదించబడింది', 'स्वीकृत'),
    'rejected': ('తిరస్కరించబడింది', 'अस्वीकृत'),
    'paid': ('చెల్లించబడింది', 'भुगतान किया गया'),
    'unassigned': ('కేటాయించలేదు', 'असाइन नहीं'),
    'unknown': ('తెలియదు', 'अज्ञात'),
    'updated': ('నవీకరించబడింది', 'अपडेट किया गया'),
    'new': ('కొత్త', 'नया'),
    'shichan': ('షిచాన్', 'शिचान'),
    'kalluru': ('కల్లూరు', 'कल्लूरु'),
    'kurnool': ('కర్నూలు', 'कर्नूल'),
    'hyderabad': ('హైదరాబాద్', 'हैदराबाद'),
    'vijayawada': ('విజయవాడ', 'विजयवाड़ा'),
    'guntur': ('గుంటూరు', 'गुंटूर'),
    'warangal': ('వరంగల్', 'वारंगल'),
    'kakinada': ('కాకినాడ', 'काकीनाडा'),
    'dev': ('దేవ్', 'देव'),
    'abhi': ('అభి', 'अभि'),
    'abhishek': ('అభిషేక్', 'अभिषेक'),
    'john': ('జాన్', 'जॉन'),
    'ravi': ('రవి', 'रवि'),
    'ramesh': ('రమేష్', 'रमेश'),
    'suresh': ('సురేష్', 'सुरेश'),
    'raju': ('రాజు', 'राजू'),
    'test': ('టెస్ట్', 'टेस्ट'),
    'central': ('సెంట్రల్', 'सेंट्रल'),
    'dhaniya': ('ధనియా', 'धनिया'),
    'kapus': ('కపాస్', 'कपास'),
    'nasha': ('నాషా', 'नाशा'),
    'teardown': ('టియర్‌డౌన్', 'टियरडाउन'),
    'payment': ('చెల్లింపు', 'भुगतान'),
    'processed': ('ప్రాసెస్ చేయబడింది', 'प्रोसेस किया गया'),
    'by': ('ద్వారా', 'द्वारा'),
    'purchase': ('కొనుగోలు', 'खरीद'),
    'payout': ('చెల్లింపు', 'भुगतान'),
    'invoice': ('ఇన్‌వాయిస్', 'चालान'),
  };

  static const Map<String, (String te, String hi)> _phraseDictionary = {
    'farm visit verified and completed': (
      'పొలం సందర్శన ధృవీకరించబడింది మరియు పూర్తయింది',
      'खेत दौरा सत्यापित और पूर्ण हुआ',
    ),
    'payment processed by manager/admin': (
      'మేనేజర్/అడ్మిన్ ద్వారా చెల్లింపు ప్రాసెస్ చేయబడింది',
      'प्रबंधक/एडमिन द्वारा भुगतान प्रोसेस किया गया',
    ),
    'unassigned': ('కేటాయించలేదు', 'असाइन नहीं'),
    'officer assigned': ('అధికారి కేటాయించబడ్డారు', 'अधिकारी नियुक्त'),
    'main village': ('ప్రధాన గ్రామం', 'मुख्य गाँव'),
    'not specified': ('పేర్కొనబడలేదు', 'निर्दिष्ट नहीं'),
    'crop not specified': ('పంట పేర్కొనబడలేదు', 'फसल निर्दिष्ट नहीं'),
  };

  static String _lang(BuildContext context) =>
      Localizations.localeOf(context).languageCode;

  /// Formats an ISO date string (`YYYY-MM-DD` or ISO timestamp) in the active
  /// locale while keeping digits as ASCII `0–9`.
  static String formatDate(
    BuildContext context,
    String? dateStr, {
    String pattern = 'dd MMMM yyyy',
    String? fallback,
  }) {
    final l10n = context.l10n;
    final resolvedFallback = fallback ?? l10n.dateTbd;
    if (dateStr == null || dateStr.trim().isEmpty) return resolvedFallback;
    final parsed = DateTime.tryParse(dateStr.trim());
    if (parsed == null) return resolvedFallback;
    return formatLocalizedDate(
      parsed.toLocal(),
      Localizations.localeOf(context),
      pattern: pattern,
    );
  }

  /// Formats a DateTime in the active locale while keeping digits as ASCII `0–9`.
  static String formatDateTime(
    BuildContext context,
    DateTime? date, {
    String pattern = 'dd MMMM yyyy',
  }) {
    if (date == null) return context.l10n.dateTbd;
    return formatLocalizedDate(
      date.toLocal(),
      Localizations.localeOf(context),
      pattern: pattern,
    );
  }

  /// Formats a crop name such as `"Cotton"` or `"Crop #270a292a"`.
  static String cropName(BuildContext context, String? rawCrop, {String? cropId}) {
    final l10n = context.l10n;
    final lang = _lang(context);
    final trimmed = (rawCrop ?? '').trim();
    if (trimmed.isEmpty) {
      if (cropId != null && cropId.isNotEmpty) {
        final shortId = cropId.length > 8 ? cropId.substring(0, 8) : cropId;
        return '${l10n.cropLabel} #$shortId';
      }
      return l10n.cropNotSpecified;
    }

    final hashMatch = RegExp(r'^Crop\s+#([A-Za-z0-9_-]+)$', caseSensitive: false)
        .firstMatch(trimmed);
    if (hashMatch != null) {
      return '${l10n.cropLabel} #${hashMatch.group(1)}';
    }

    if (lang == 'en') return trimmed;

    final lower = trimmed.toLowerCase();
    final direct = _cropDictionary[lower];
    if (direct != null) {
      return lang == 'te' ? direct.$1 : direct.$2;
    }

    return transliterateText(trimmed, lang);
  }

  /// Formats a person or staff name, handling mixed titles like `"Dev Manager"`,
  /// `"Unassigned"`, `"Officer Assigned"`, or `"Farmer #12ab"`.
  static String personOrStaffName(BuildContext context, String? rawName) {
    final l10n = context.l10n;
    final lang = _lang(context);
    final trimmed = (rawName ?? '').trim();
    if (trimmed.isEmpty) return l10n.unknown;

    final lower = trimmed.toLowerCase();
    if (lower == 'unassigned') return l10n.unassigned;
    if (lower == 'officer assigned') return l10n.officerAssigned;

    final farmerIdMatch =
        RegExp(r'^Farmer\s+#([A-Za-z0-9_-]+)$', caseSensitive: false)
            .firstMatch(trimmed);
    if (farmerIdMatch != null) {
      return '${l10n.roleFarmer} #${farmerIdMatch.group(1)}';
    }

    if (lang == 'en') return trimmed;
    return transliterateText(trimmed, lang);
  }

  /// Formats a village or address such as `"Kalluru village"` → `"కల్లూరు గ్రామం"`.
  static String location(BuildContext context, String? rawLocation) {
    final l10n = context.l10n;
    final lang = _lang(context);
    final trimmed = (rawLocation ?? '').trim();
    if (trimmed.isEmpty) return l10n.mainVillage;
    if (trimmed.toLowerCase() == 'main village') return l10n.mainVillage;
    if (lang == 'en') return trimmed;

    // Preserve GPS coordinate strings verbatim (e.g. "17.3850° N, 78.4867° E")
    if (RegExp(r'^\d+\.\d+').hasMatch(trimmed)) {
      return trimmed;
    }
    return transliterateText(trimmed, lang);
  }

  /// Translates free-text notes, descriptions, or notification bodies into the
  /// active locale with in-memory caching by `(recordKey, source, lang)`.
  static String freeText(
    BuildContext context,
    String? text, {
    String recordKey = '',
  }) {
    final trimmed = (text ?? '').trim();
    if (trimmed.isEmpty) return '';
    final lang = _lang(context);
    if (lang == 'en') return trimmed;

    final cacheKey = '$recordKey|$lang|$trimmed';
    final cached = _translationCache[cacheKey];
    if (cached != null) return cached;

    final lower = trimmed.toLowerCase();
    final exactPhrase = _phraseDictionary[lower];
    String result;
    if (exactPhrase != null) {
      result = lang == 'te' ? exactPhrase.$1 : exactPhrase.$2;
    } else {
      result = transliterateText(trimmed, lang);
    }

    _translationCache[cacheKey] = result;
    return result;
  }

  /// Formats a grade string such as `"Grade A"`, `"Grade B"`, `"B"`, `"Standard"`.
  static String grade(BuildContext context, String? rawGrade) {
    final l10n = context.l10n;
    final trimmed = (rawGrade ?? '').trim();
    if (trimmed.isEmpty) return l10n.unknown;
    final upper = trimmed.toUpperCase();
    if (upper == 'A' || upper == 'GRADE A') return l10n.gradeShortLabel('A');
    if (upper == 'B' || upper == 'GRADE B') return l10n.gradeShortLabel('B');
    if (upper == 'C' || upper == 'GRADE C') return l10n.gradeShortLabel('C');
    final lang = _lang(context);
    if (lang == 'en') return trimmed;
    return transliterateText(trimmed, lang);
  }

  /// Maps role codes (`super_admin`, `admin`, `manager`, `farmer`) to localized labels.
  static String roleLabel(BuildContext context, String? rawRole) {
    final l10n = context.l10n;
    final norm = (rawRole ?? '').trim().toLowerCase().replaceAll(' ', '_');
    switch (norm) {
      case 'super_admin':
        return l10n.roleSuperAdmin;
      case 'admin':
        return l10n.roleAdmin;
      case 'manager':
        return l10n.roleManager;
      case 'farmer':
        return l10n.roleFarmer;
      default:
        final lang = _lang(context);
        if (lang == 'en') return rawRole ?? l10n.unknown;
        return transliterateText(rawRole ?? '', lang);
    }
  }

  /// Maps audit entity types (`user`, `farmer_profile`, `farm_visit`, etc.) to localized labels.
  static String entityType(BuildContext context, String? rawEntity) {
    final lang = _lang(context);
    final norm = (rawEntity ?? '').trim().toLowerCase();
    if (lang == 'en') return rawEntity ?? '';
    const map = <String, (String te, String hi)>{
      'user': ('వినియోగదారు', 'उपयोगकर्ता'),
      'farmer_profile': ('రైతు ప్రొఫైల్', 'किसान प्रोफ़ाइल'),
      'farmer': ('రైతు', 'किसान'),
      'farm_visit': ('పొలం సందర్శన', 'खेत दौरा'),
      'seed_purchase': ('విత్తన కొనుగోలు', 'बीज खरीद'),
      'grain_sale': ('ధాన్యం అమ్మకం', 'अनाज बिक्री'),
      'booking': ('బుకింగ్', 'बुकिंग'),
      'warehouse': ('గిడ్డంగి', 'गोदाम'),
      'market_rate': ('మార్కెట్ ధర', 'बाज़ार दर'),
      'transaction': ('లావాదేవీ', 'लेनदेन'),
      'seed': ('విత్తనం', 'बीज'),
      'crop': ('పంట', 'फसल'),
    };
    final hit = map[norm];
    if (hit != null) return lang == 'te' ? hit.$1 : hit.$2;
    return transliterateText(norm.replaceAll('_', ' '), lang);
  }

  /// Maps audit actions (`user.login`, `farmer.bank_details_reveal`, `visit.complete`, etc.).
  static String auditAction(BuildContext context, String? rawAction) {
    final lang = _lang(context);
    final norm = (rawAction ?? '').trim().toLowerCase();
    if (lang == 'en') return rawAction ?? '';
    const map = <String, (String te, String hi)>{
      'user.login': ('వినియోగదారు లాగిన్', 'उपयोगकर्ता लॉगिन'),
      'user.logout': ('వినియోగదారు లాగ్అవుట్', 'उपयोगकर्ता लॉगआउट'),
      'farmer.bank_details_reveal': ('రైతు బ్యాంకు వివరాలు వీక్షణ', 'किसान बैंक विवरण देखा गया'),
      'visit.complete': ('పొలం సందర్శన పూర్తి', 'खेत दौरा पूर्ण'),
      'visit.schedule': ('సందర్శన షెడ్యూల్', 'दौरा निर्धारित'),
      'visit.create': ('సందర్శన సృష్టి', 'दौरा बनाया गया'),
    };
    final hit = map[norm];
    if (hit != null) return lang == 'te' ? hit.$1 : hit.$2;
    return transliterateText(norm.replaceAll('.', ' ').replaceAll('_', ' '), lang);
  }

  /// Checks whether [query] matches any of the [rawValues] or their localized
  /// display variants.
  static bool matchesSearch(
    BuildContext context,
    String query,
    List<String?> rawValues,
  ) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final lang = _lang(context);
    for (final v in rawValues) {
      if (v == null || v.trim().isEmpty) continue;
      if (v.toLowerCase().contains(q)) return true;
      if (lang != 'en' && transliterateText(v, lang).toLowerCase().contains(q)) {
        return true;
      }
    }
    return false;
  }

  /// Transliterates Latin text word-by-word into Telugu (`te`) or Hindi (`hi`),
  /// preserving codes (`#270a292a`, `M1`), numbers, emails, and URLs verbatim.
  static String transliterateText(String input, String lang) {
    if (lang != 'te' && lang != 'hi') return input;

    // Preserve emails and URLs verbatim
    if (RegExp(r'https?://|\S+@\S+\.\S+').hasMatch(input)) {
      return input;
    }

    final tokenRegex = RegExp(r'([#A-Za-z0-9_.\-/]+|\s+|[^\s#A-Za-z0-9_.\-/]+)');
    final out = StringBuffer();

    for (final m in tokenRegex.allMatches(input)) {
      final token = m.group(0)!;
      if (token.trim().isEmpty) {
        out.write(token);
        continue;
      }
      // Preserve IDs, codes (e.g. #270a292a, M1, PM), pure numbers, and phone numbers
      if (token.startsWith('#') ||
          RegExp(r'^\d+([./-]\d+)*$').hasMatch(token) ||
          RegExp(r'^[A-Z]+\d+$').hasMatch(token) ||
          RegExp(r'^[A-Z]{2,4}$').hasMatch(token)) {
        out.write(token);
        continue;
      }

      // Non-ASCII characters (already Telugu/Hindi) stay intact
      if (!RegExp(r'[A-Za-z]').hasMatch(token)) {
        out.write(token);
        continue;
      }

      final lower = token.toLowerCase();
      final dictMatch = _cropDictionary[lower] ?? _wordDictionary[lower];
      if (dictMatch != null) {
        out.write(lang == 'te' ? dictMatch.$1 : dictMatch.$2);
        continue;
      }

      out.write(
        lang == 'te' ? _phoneticToTelugu(token) : _phoneticToHindi(token),
      );
    }

    return out.toString();
  }

  static String _phoneticToTelugu(String word) {
    final s = word.toLowerCase();
    final buf = StringBuffer();
    int i = 0;

    const vowelStandalone = {
      'aa': 'ఆ',
      'ee': 'ఈ',
      'oo': 'ఊ',
      'ai': 'ఐ',
      'au': 'ఔ',
      'a': 'అ',
      'e': 'ఎ',
      'i': 'ఇ',
      'o': 'ఒ',
      'u': 'ఉ',
    };

    const vowelMatra = {
      'aa': 'ా',
      'ee': 'ీ',
      'oo': 'ూ',
      'ai': 'ై',
      'au': 'ౌ',
      'a': '',
      'e': 'ె',
      'i': 'ి',
      'o': 'ొ',
      'u': 'ు',
    };

    const consonants = {
      'ksh': 'క్ష',
      'sh': 'ష',
      'ch': 'చ',
      'th': 'థ',
      'dh': 'ధ',
      'ph': 'ఫ',
      'bh': 'భ',
      'kh': 'ఖ',
      'gh': 'ఘ',
      'jh': 'ఝ',
      'ng': 'ంగ',
      'k': 'క',
      'c': 'క',
      'g': 'గ',
      'j': 'జ',
      't': 'ట',
      'd': 'డ',
      'n': 'న',
      'p': 'ప',
      'f': 'ఫ',
      'b': 'బ',
      'm': 'మ',
      'y': 'య',
      'r': 'ర',
      'l': 'ల',
      'v': 'వ',
      'w': 'వ',
      's': 'స',
      'h': 'హ',
      'z': 'జ',
      'q': 'క్వ',
      'x': 'క్స్',
    };

    String? matchKey(Map<String, String> map, int pos) {
      for (final len in [3, 2, 1]) {
        if (pos + len <= s.length) {
          final sub = s.substring(pos, pos + len);
          if (map.containsKey(sub)) return sub;
        }
      }
      return null;
    }

    while (i < s.length) {
      final ch = s[i];
      if (!RegExp(r'[a-z]').hasMatch(ch)) {
        buf.write(ch);
        i++;
        continue;
      }

      final cKey = matchKey(consonants, i);
      if (cKey != null) {
        final base = consonants[cKey]!;
        i += cKey.length;
        final vKey = matchKey(vowelMatra, i);
        if (vKey != null) {
          buf.write(base);
          buf.write(vowelMatra[vKey]!);
          i += vKey.length;
        } else if (i >= s.length) {
          buf.write(base);
          buf.write('్');
        } else {
          // Check if next is also a consonant -> conjunct virama
          final nextC = matchKey(consonants, i);
          if (nextC != null) {
            buf.write(base);
            buf.write('్');
          } else {
            buf.write(base);
          }
        }
        continue;
      }

      final vKey = matchKey(vowelStandalone, i);
      if (vKey != null) {
        buf.write(vowelStandalone[vKey]!);
        i += vKey.length;
        continue;
      }

      buf.write(ch);
      i++;
    }
    return buf.toString();
  }

  static String _phoneticToHindi(String word) {
    final s = word.toLowerCase();
    final buf = StringBuffer();
    int i = 0;

    const vowelStandalone = {
      'aa': 'आ',
      'ee': 'ई',
      'oo': 'ऊ',
      'ai': 'ऐ',
      'au': 'औ',
      'a': 'अ',
      'e': 'ए',
      'i': 'इ',
      'o': 'ओ',
      'u': 'उ',
    };

    const vowelMatra = {
      'aa': 'ा',
      'ee': 'ी',
      'oo': 'ू',
      'ai': 'ै',
      'au': 'ौ',
      'a': '',
      'e': 'े',
      'i': 'ि',
      'o': 'ो',
      'u': 'ु',
    };

    const consonants = {
      'ksh': 'क्ष',
      'sh': 'श',
      'ch': 'च',
      'th': 'थ',
      'dh': 'ध',
      'ph': 'फ',
      'bh': 'भ',
      'kh': 'ख',
      'gh': 'घ',
      'jh': 'झ',
      'ng': 'ंग',
      'k': 'क',
      'c': 'क',
      'g': 'ग',
      'j': 'ज',
      't': 'ट',
      'd': 'ड',
      'n': 'न',
      'p': 'प',
      'f': 'फ़',
      'b': 'ब',
      'm': 'म',
      'y': 'य',
      'r': 'र',
      'l': 'ल',
      'v': 'व',
      'w': 'व',
      's': 'स',
      'h': 'ह',
      'z': 'ज़',
      'q': 'क़',
      'x': 'क्स',
    };

    String? matchKey(Map<String, String> map, int pos) {
      for (final len in [3, 2, 1]) {
        if (pos + len <= s.length) {
          final sub = s.substring(pos, pos + len);
          if (map.containsKey(sub)) return sub;
        }
      }
      return null;
    }

    while (i < s.length) {
      final ch = s[i];
      if (!RegExp(r'[a-z]').hasMatch(ch)) {
        buf.write(ch);
        i++;
        continue;
      }

      final cKey = matchKey(consonants, i);
      if (cKey != null) {
        final base = consonants[cKey]!;
        i += cKey.length;
        final vKey = matchKey(vowelMatra, i);
        if (vKey != null) {
          buf.write(base);
          buf.write(vowelMatra[vKey]!);
          i += vKey.length;
        } else if (i >= s.length) {
          buf.write(base);
        } else {
          final nextC = matchKey(consonants, i);
          if (nextC != null) {
            buf.write(base);
            buf.write('्');
          } else {
            buf.write(base);
          }
        }
        continue;
      }

      final vKey = matchKey(vowelStandalone, i);
      if (vKey != null) {
        buf.write(vowelStandalone[vKey]!);
        i += vKey.length;
        continue;
      }

      buf.write(ch);
      i++;
    }
    return buf.toString();
  }
}
