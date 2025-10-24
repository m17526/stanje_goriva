class StanjeGoriva {
  final int? id;
  final String agregat;
  final String gorivo;
  double cijena;
  double staroStanje;
  double novoStanje;
  double stanjeBlagajne; // 🔹 stanje blagajne u litrama

  StanjeGoriva({
    this.id,
    required this.agregat,
    required this.gorivo,
    required this.cijena,
    required this.staroStanje,
    required this.novoStanje,
    this.stanjeBlagajne = 0.0,
  });

  /// 🔹 Stvarno prodano gorivo (u L)
  double get prodano => novoStanje - staroStanje;

  /// 🔹 Ukupna vrijednost prodanog goriva (u €)
  double get ukupnaVrijednost => prodano * cijena;

  /// 🔹 Razlika između stvarnog i blagajnog stanja (u L)
  double get razlikaULitrima => prodano - stanjeBlagajne;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'agregat': agregat,
      'gorivo': gorivo,
      'cijena': cijena,
      'staroStanje': staroStanje,
      'novoStanje': novoStanje,
      'stanjeBlagajne': stanjeBlagajne,
    };
  }

  factory StanjeGoriva.fromMap(Map<String, dynamic> map) {
    return StanjeGoriva(
      id: map['id'],
      agregat: map['agregat'],
      gorivo: map['gorivo'],
      cijena: map['cijena'],
      staroStanje: map['staroStanje'],
      novoStanje: map['novoStanje'],
      stanjeBlagajne: map['stanjeBlagajne'] ?? 0.0,
    );
  }
}
