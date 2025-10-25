import 'package:flutter/material.dart';
import '../models/stanje_goriva_model.dart';
import '../database/database_helper.dart';

class TrenutnoStanjeScreen extends StatelessWidget {
  const TrenutnoStanjeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trenutno stanje goriva')),
      body: FutureBuilder<List<StanjeGoriva>>(
        future: DatabaseHelper.instance.readAll(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Nema podataka."));
          }

          final podaci = snapshot.data!;
          final Map<String, List<StanjeGoriva>> grouped = {};

          // Grupiraj po gorivu
          for (final stanje in podaci) {
            grouped.putIfAbsent(stanje.gorivo, () => []).add(stanje);
          }

          return ListView(
            padding: const EdgeInsets.all(12),
            children: grouped.entries.map((entry) {
              final gorivo = entry.key;
              final stavke = entry.value;

              // Zbroji ukupno prodano (litre)
              final ukupnoProdano = stavke.fold<double>(
                0,
                (sum, s) => sum + s.prodano,
              );

              // Prosječna cijena (pretpostavka: sve stavke imaju istu cijenu)
              final cijenaRaw = stavke.first.cijena;
              final cijena = (cijenaRaw is int)
                  ? cijenaRaw.toDouble()
                  : (cijenaRaw is double)
                  ? cijenaRaw
                  : 0.0;

              // Ukupna vrijednost prodanog goriva u eurima
              final vrijednostProdanog = ukupnoProdano * cijena;

              // Stanje blagajne (ako je postavljeno)
              final stanjeBlagajneLitra = stavke.first.stanjeBlagajne;
              final stanjeBlagajneEur = stanjeBlagajneLitra * cijena;

              // 🔹 Ukupno otpremnice (iz prvog zapisa jer su iste za sve agregate istog goriva)
              final ukupnoOtpremnice = stavke.first.otpremnice.fold<double>(
                0.0,
                (sum, o) => sum + o,
              );
              final vrijednostOtpremnica = ukupnoOtpremnice * cijena;

              // 🔹 Razlika (stanje blagajne - prodano + otpremnice)
              var razlikaLitra =
                  stanjeBlagajneLitra - ukupnoProdano + ukupnoOtpremnice;
              var razlikaEur = razlikaLitra * cijena;

              // 🔹 Ispravi -0.00 u 0.00
              if (razlikaLitra.abs() < 0.001) razlikaLitra = 0.0;
              if (razlikaEur.abs() < 0.001) razlikaEur = 0.0;

              // Agregati (npr. 3, 6)
              final agregati = stavke.map((s) => s.agregat).toList().join(', ');

              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${gorivo.toUpperCase()} (Agregat $agregati)',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // 🔹 Prodano
                      Text(
                        'Prodano: ${ukupnoProdano.toStringAsFixed(2)} L '
                        '(${vrijednostProdanog.toStringAsFixed(2)} €)',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      // 🔹 Otpremnice
                      if (ukupnoOtpremnice > 0)
                        Text(
                          'Otpremnice: ${ukupnoOtpremnice.toStringAsFixed(2)} L '
                          '(${vrijednostOtpremnica.toStringAsFixed(2)} €)',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.blue,
                          ),
                        ),

                      // 🔹 Stanje blagajne
                      Text(
                        'Stanje blagajne: ${stanjeBlagajneLitra.toStringAsFixed(2)} L '
                        '(${stanjeBlagajneEur.toStringAsFixed(2)} €)',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      // 🔹 Cijena
                      Text(
                        'Cijena: ${cijena.toStringAsFixed(2)} €/L',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const Divider(),

                      // 🔹 Razlika
                      Text(
                        'Razlika: ${razlikaLitra.toStringAsFixed(2)} L '
                        '(${razlikaEur.toStringAsFixed(2)} €)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: razlikaEur.abs() < 0.2
                              ? Colors.green
                              : (razlikaEur > 0 ? Colors.orange : Colors.red),
                        ),
                      ),

                      // 🔹 Detalji otpremnica (opcionalno)
                      if (stavke.first.otpremnice.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: const Text(
                              'Detalji otpremnica',
                              style: TextStyle(fontSize: 14),
                            ),
                            children: [
                              ...stavke.first.otpremnice.asMap().entries.map((
                                entry,
                              ) {
                                final idx = entry.key;
                                final val = entry.value;
                                return ListTile(
                                  dense: true,
                                  leading: CircleAvatar(
                                    radius: 12,
                                    child: Text(
                                      '${idx + 1}',
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  ),
                                  title: Text(
                                    '${val.toStringAsFixed(2)} L (${(val * cijena).toStringAsFixed(2)} €)',
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
