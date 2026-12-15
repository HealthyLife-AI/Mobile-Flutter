/// The name the home screen greets the patient with, taken from their full
/// name, or null to greet without a name.
///
/// Arabic names are often compound, so the first word alone can be wrong:
/// "عبد الرحمن" would become "عبد". The rule keeps a known prefix with the
/// word after it (عبد، أبو، أم; Abdul, Abu, Umm…) and a word with a known
/// ending (نور الدين، جاد الله; Nour al-Din…). When it can't tell — a prefix
/// with nothing after it, digits, an email, or a result too long for the
/// greeting line — it returns null, because no name is better than a wrong
/// one. Design: docs/ux/core-flow-redesign.md §4.1.
String? greetingName(String fullName) {
  final words =
      fullName.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty || RegExp(r'[0-9@]').hasMatch(fullName)) return null;

  String? take(int count) {
    if (words.length < count) return null;
    final name = words.take(count).join(' ');
    return name.length > _maxLength ? null : name;
  }

  bool isArticle(int i) =>
      i < words.length && _articles.contains(words[i].toLowerCase());

  if (_prefixes.contains(words.first.toLowerCase())) {
    // "عبد الرحمن", or "Abd al Rahman" with the article on its own.
    return take(isArticle(1) ? 3 : 2);
  }
  if (words.length >= 2) {
    if (_endings.contains(words[1].toLowerCase())) return take(2);
    if (isArticle(1) &&
        words.length >= 3 &&
        _endingCores.contains(words[2].toLowerCase())) {
      return take(3); // "Nour El Din"
    }
  }
  return take(1);
}

/// Longest name that fits the greeting line without being cut.
const _maxLength = 20;

const _prefixes = {
  'عبد', 'أبو', 'ابو', 'أبي', 'ابي', 'أم', 'ام', //
  'abd', 'abdul', 'abdel', 'abdal', 'abu', 'abou', 'umm', 'um',
};

const _articles = {
  'ال', 'al', 'el', 'ul', 'ad', 'ar', 'as', 'an', 'ed', 'es', 'ud', //
};

const _endings = {
  'الدين', 'الله', 'الإسلام', 'الاسلام', //
  'allah', 'ullah', 'ad-din', 'al-din', 'ud-din', 'el-din', 'ed-din',
  'eddin', 'eddine', 'uddin', 'aldin',
};

/// The word after a standalone article that makes a compound ending.
const _endingCores = {'din', 'deen', 'dine', 'islam', 'allah'};
