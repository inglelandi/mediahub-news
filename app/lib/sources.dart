/// One WordPress site the app reads from.
class Source {
  const Source({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.description = '',
    this.hasBridge = true,
  });

  final String id;
  final String name;

  /// What the site covers, one line, for the onboarding's sources step.
  final String description;

  /// Site root without a trailing slash, for example https://example.com
  /// or https://example.com/news.
  final Uri baseUrl;

  /// False while the mediahub-bridge plugin is not active on the site. The
  /// app then asks WordPress to embed the featured image instead.
  final bool hasBridge;

  String get host => baseUrl.host.replaceFirst('www.', '');
}

/// The four sites, all running the mediahub-bridge plugin.
final List<Source> sources = [
  Source(
    id: 'businessvoice',
    name: 'Business Voice',
    baseUrl: Uri.parse('https://businessvoice.gr'),
    description: 'Economy and business',
  ),
  Source(
    id: 'startupper',
    name: 'Startupper',
    baseUrl: Uri.parse('https://startupper.gr'),
    description: 'Startups and innovation',
  ),
  Source(
    id: 'govnews',
    name: 'GovNews',
    baseUrl: Uri.parse('https://govnews.gr'),
    description: 'Politics, government, local authorities',
  ),
  Source(
    id: 'greenbusiness',
    name: 'Green Business',
    baseUrl: Uri.parse('https://greenbusiness.gr'),
    description: 'Sustainability and energy',
  ),
];
