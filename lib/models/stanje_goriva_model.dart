// models/stanje_goriva_model.dart
class StanjeGoriva {
  final int? id;
  final String agregat;
  final String gorivo;
  double cijena;
  double staroStanje;
  double novoStanje;
  double stanjeBlagajne;
  List<double> otpremnice; // 🔹 Lista izdanih količina goriva

  StanjeGoriva({
    this.id,
    required this.agregat,
    required this.gorivo,
    required this.cijena,
    required this.staroStanje,
    required this.novoStanje,
    this.stanjeBlagajne = 0.0,
    this.otpremnice = const [],
  });

  /// 🔹 Stvarno prodano gorivo (u L)
  double get prodano => novoStanje - staroStanje;

  /// 🔹 Ukupna vrijednost prodanog goriva (u €)
  double get ukupnaVrijednost => prodano * cijena;

  /// 🔹 Razlika između stvarnog i blagajnog stanja (u L)
  double get razlikaULitrima => prodano - stanjeBlagajne;

  /// 🔹 Ukupna količina iz otpremnica
  double get ukupnoOtpremnice =>
      otpremnice.fold(0.0, (sum, item) => sum + item);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'agregat': agregat,
      'gorivo': gorivo,
      'cijena': cijena,
      'staroStanje': staroStanje,
      'novoStanje': novoStanje,
      'stanjeBlagajne': stanjeBlagajne,
      'otpremnice': otpremnice.join(','), // spremamo kao CSV string
    };
  }

  factory StanjeGoriva.fromMap(Map<String, dynamic> map) {
    final otpremniceStr = (map['otpremnice'] ?? '').toString().trim();

    final otpremniceList = otpremniceStr.isEmpty
        ? <double>[]
        : otpremniceStr
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty) // ⬅️ filtrira prazne
              .map((e) => double.tryParse(e) ?? 0.0) // ⬅️ sprječava crash
              .toList();

    return StanjeGoriva(
      id: map['id'],
      agregat: map['agregat'],
      gorivo: map['gorivo'],
      cijena: (map['cijena'] ?? 0).toDouble(),
      staroStanje: (map['staroStanje'] ?? 0).toDouble(),
      novoStanje: (map['novoStanje'] ?? 0).toDouble(),
      stanjeBlagajne: (map['stanjeBlagajne'] ?? 0).toDouble(),
      otpremnice: otpremniceList,
    );
  }
}
