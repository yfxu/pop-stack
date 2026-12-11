/// The pop sounds a player can pick (Settings → Pop sound). Each is one
/// short sample in assets/sounds/, made by tool/make_sounds.dart; the game
/// shifts its pitch for bigger islands and later wave steps.
class PopSound {
  const PopSound(this.id, this.name);

  final String id, name;

  String get asset => 'assets/sounds/pop_$id.wav';

  static const classic = PopSound('classic', 'Classic');

  static const all = [
    classic,
    PopSound('bubble', 'Bubble'),
    PopSound('wood', 'Wood'),
    PopSound('glass', 'Glass'),
    PopSound('marimba', 'Marimba'),
    PopSound('retro', 'Retro'),
  ];

  static PopSound byId(String? id) =>
      all.firstWhere((s) => s.id == id, orElse: () => classic);
}
