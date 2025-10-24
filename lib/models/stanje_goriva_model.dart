import 'dart:convert';

class StanjeGoriva {
  final int? id;
  final String agregat;
  final String gorivo;
  double cijena;
  double staroStanje;
  double novoStanje;
  double stanjeBlagajne;
  List<double> otpremnice; // ✅ novo polje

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

  double get prodano => novoStanje - staroStanje;
  double get ukupnaVrijednost => prodano * cijena;
  double get razlikaULitrima => prodano - stanjeBlagajne;
  double get ukupnoOtpremnice => otpremnice.fold(0.0, (a, b) => a + b);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'agregat': agregat,
      'gorivo': gorivo,
      'cijena': cijena,
      'staroStanje': staroStanje,
      'novoStanje': novoStanje,
      'stanjeBlagajne': stanjeBlagajne,
      'otpremnice': jsonEncode(otpremnice),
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
      // otpremnice: map['otpremnice'] != null
      //     ? List<double>.from(
      //         jsonDecode(map['otpremnice']).map((x) => x.toDouble()),
      //       )
      //     : [],
    );
  }
}
