/// Clean map styles: hides business POIs and transit clutter so the route,
/// stops and bus stand out. Neutral Steel Grey / Glacier Blue from the
/// design plate, so the teal route and amber bus are the only accents.
abstract final class MapStyles {
  static const String light = '''
[
  {"featureType":"poi.business","stylers":[{"visibility":"off"}]},
  {"featureType":"poi","elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"featureType":"transit","elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#ffffff"}]},
  {"featureType":"road.arterial","elementType":"geometry","stylers":[{"color":"#f3f4f6"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#fff2d9"}]},
  {"featureType":"landscape","elementType":"geometry","stylers":[{"color":"#eef0f2"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#b9deff"}]}
]
''';

  static const String dark = '''
[
  {"elementType":"geometry","stylers":[{"color":"#0f1115"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#9ca3af"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#0f1115"}]},
  {"featureType":"poi.business","stylers":[{"visibility":"off"}]},
  {"featureType":"poi","elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"featureType":"transit","elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#2a2f36"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#4b5563"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#0a1f44"}]}
]
''';
}
