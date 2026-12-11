/// Clean map styles: hides business POIs and transit clutter so the route,
/// stops and bus stand out. Warm paper and ink neutrals that match the app,
/// so the route line and the lime bus are the only accents.
abstract final class MapStyles {
  static const String light = '''
[
  {"featureType":"poi.business","stylers":[{"visibility":"off"}]},
  {"featureType":"poi","elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"featureType":"transit","elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#ffffff"}]},
  {"featureType":"road.arterial","elementType":"geometry","stylers":[{"color":"#f4f5f0"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#f1f7d6"}]},
  {"featureType":"landscape","elementType":"geometry","stylers":[{"color":"#eff0ea"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#c9dfe8"}]}
]
''';

  static const String dark = '''
[
  {"elementType":"geometry","stylers":[{"color":"#0b0c0a"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#a4aa9a"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#0b0c0a"}]},
  {"featureType":"poi.business","stylers":[{"visibility":"off"}]},
  {"featureType":"poi","elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"featureType":"transit","elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#23271f"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#3a4130"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#0f1a1e"}]}
]
''';
}
