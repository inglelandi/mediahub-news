import 'topics.dart';

/// The ten broad topics of the design canvas's "Ενότητες" screen, in its
/// order. Each spans several WordPress categories, listed by term id per site
/// (read from the four sites on 2026-12-22); WordPress does not include child
/// categories on its own, so they are listed too. The order of the sites is
/// the order of their icons.
const sections = [
  MergedTopic(
    kind: TopicKind.category,
    name: 'Οικονομία & Αγορές',
    termIds: {
      // Οικονομία, Τα νέα της Οικονομίας, Ελλάδα, Αγορές Χρήματος.
      'businessvoice': [49957, 6431, 49958, 28485],
      'govnews': [4], // Οικονομία
    },
  ),
  MergedTopic(
    kind: TopicKind.category,
    name: 'Επιχειρήσεις',
    termIds: {
      // Επιχειρήσεις, Business News, Business+, Business Stories, then the
      // sectors: Τράπεζες, Auto Moto, Ενέργεια, Τουρισμός, Υγεία, Retail,
      // Βιομηχανία, Ναυτιλία, Κατασκευές, Εργασιακά, Ασφάλειες, Real Estate,
      // Πρωτογενής Τομέας.
      'businessvoice': [
        759, 18994, 49960, 22566, //
        1786, 2037, 28482, 30607, 48573, 28320, 28319, 2057, 39020, 77060,
        28318, 49075, 49076,
      ],
      'govnews': [32], // Επιχειρήσεις
    },
  ),
  MergedTopic(
    kind: TopicKind.category,
    name: 'Startups & Καινοτομία',
    termIds: {
      // STARTUPS, DEALS, AI, FinTech, ACCELERATION.
      'startupper': [3, 4, 38678, 6292, 10222],
      // Digital, Startups, Tech, Digital Transformation, Τεχνολογία.
      'businessvoice': [49954, 1826, 1829, 28332, 102641],
    },
  ),
  MergedTopic(
    kind: TopicKind.category,
    name: 'Βιωσιμότητα & ESG',
    termIds: {
      // Sustainability, Green Business, Energy, Mobility, Circular Economy,
      // Clima, Green Actions.
      'greenbusiness': [35, 39, 8038, 41, 44, 8039, 12258],
      'businessvoice': [48881], // Βιωσιμότητα
    },
  ),
  MergedTopic(
    kind: TopicKind.category,
    name: 'Πολιτική & Κυβέρνηση',
    termIds: {
      // Πολιτική, Government, Παραπολιτικά, Ευρωκοινοβούλιο, Ελληνοτουρκικά.
      'govnews': [5, 627, 6858, 22021, 6860],
      // Πολιτική, Ελλάδα, Ευρωπαϊκή Ένωση, Οικονομική Διπλωματία.
      'businessvoice': [49961, 6432, 28325, 6433],
    },
  ),
  MergedTopic(
    kind: TopicKind.category,
    name: 'Αυτοδιοίκηση',
    termIds: {
      'govnews': [3, 30, 7], // Αυτοδιοίκηση, Δήμοι, Περιφέρειες
    },
  ),
  MergedTopic(
    kind: TopicKind.category,
    name: 'Διεθνή',
    termIds: {
      // Διεθνή and the three Διεθνή+.
      'businessvoice': [72983, 28322, 28323, 28324],
      'govnews': [8], // Διεθνή
      'startupper': [7], // INTERNATIONAL
    },
  ),
  MergedTopic(
    kind: TopicKind.category,
    name: 'Χρηστικά',
    termIds: {
      'govnews': [30218], // Χρηστικά
      'startupper': [10140, 9, 32747], // ΔΙΑΓΩΝΙΣΜΟΙ, JOBS, Contests
    },
  ),
  MergedTopic(
    kind: TopicKind.category,
    name: 'Opinion & Συνεντεύξεις',
    termIds: {
      // Opinion, Συνεντεύξεις, Πρόσωπα, Editorial, Insights.
      'businessvoice': [6434, 28330, 28331, 28329, 49955],
      'govnews': [39, 38], // Opinion, Συνεντεύξεις
      'startupper': [14697, 5, 9013], // INTERVIEWS, INTERVIEWS-TIPS, BLOGS
    },
  ),
  MergedTopic(
    kind: TopicKind.category,
    name: 'Life / Αθλητικά',
    termIds: {
      'businessvoice': [31358], // Life
      'govnews': [28612, 29468, 8143], // Αθλητικά, Lifestyle, Πολιτισμός
    },
  ),
];
