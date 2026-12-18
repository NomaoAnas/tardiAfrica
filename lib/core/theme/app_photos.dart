import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Photos libres de droits (licence Pexels : usage libre, attribution non
/// obligatoire), les mêmes que sur le site.
///
/// Sur le web, l'app les prend sur son propre site (/photos, copiées au
/// build) ; sur téléphone, directement chez Pexels.
enum AppPhoto {
  lagos(36602313, 'lagos', Alignment(0, -0.2)),
  packing(7365303, 'valise', Alignment(0, -0.1)),
  wax(8655018, 'wax', Alignment(0, -0.4)),
  dakar(18189731, 'dakar', Alignment(0, 0.2)),
  marrakech(35216129, 'marrakech', Alignment.center),
  paris(30008385, 'paris', Alignment.center),
  tunis(38203210, 'tunis', Alignment.center);

  const AppPhoto(this.pexelsId, this.file, this.alignment);

  final int pexelsId;
  final String file;
  final Alignment alignment;

  String url({int width = 800}) {
    final w = width > 800 ? 1600 : 800;
    if (kIsWeb) return Uri.base.resolve('/photos/$file-$w.jpg').toString();
    return 'https://images.pexels.com/photos/$pexelsId/pexels-photo-$pexelsId.jpeg'
        '?auto=compress&cs=tinysrgb&w=$w';
  }

  /// Photo de la ville quand on en a une (Casablanca prend Marrakech, Lyon
  /// prend Paris : même pays, même lumière).
  static AppPhoto? forCity(String city) => switch (_norm(city)) {
        'dakar' => AppPhoto.dakar,
        'marrakech' || 'casablanca' || 'rabat' => AppPhoto.marrakech,
        'paris' || 'lyon' => AppPhoto.paris,
        'tunis' || 'sousse' || 'monastir' => AppPhoto.tunis,
        'lagos' => AppPhoto.lagos,
        _ => null,
      };
}

/// Code court façon carte d'embarquement : « Paris » → PAR.
String cityCode(String city) {
  const known = {
    'paris': 'PAR',
    'dakar': 'DKR',
    'londres': 'LON',
    'accra': 'ACC',
    'tunis': 'TUN',
    'niamey': 'NIM',
    'montreal': 'YUL',
    'abidjan': 'ABJ',
    'bamako': 'BKO',
    'lyon': 'LYS',
    'casablanca': 'CAS',
    'marrakech': 'RAK',
    'lagos': 'LOS',
    'bouake': 'BYK',
    'bruxelles': 'BRU',
    'douala': 'DLA',
    'yaounde': 'YAO',
    'kinshasa': 'FIH',
    'cotonou': 'COO',
    'lome': 'LFW',
    'conakry': 'CKY',
    'ouagadougou': 'OUA',
    'alger': 'ALG',
    'new york': 'NYC',
    'marseille': 'MRS',
    'nairobi': 'NBO',
    'kigali': 'KGL',
    'monastir': 'MIR',
    'sousse': 'SUS',
    'rabat': 'RBA',
  };
  final n = _norm(city);
  final code = known[n];
  if (code != null) return code;
  final letters = n.replaceAll(RegExp('[^a-z]'), '');
  return (letters.length >= 3 ? letters.substring(0, 3) : letters.padRight(3, 'X')).toUpperCase();
}

String _norm(String v) {
  const from = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyyoa';
  final lower = v.trim().toLowerCase();
  final buffer = StringBuffer();
  for (final char in lower.split('')) {
    final i = from.indexOf(char);
    buffer.write(i >= 0 ? to[i] : char);
  }
  return buffer.toString();
}

/// Photo plein cadre qui apparaît en fondu, avec un fond d'encre tant
/// qu'elle charge (ou si le réseau manque).
class PhotoBackground extends StatelessWidget {
  const PhotoBackground({super.key, required this.photo, this.width = 800});

  final AppPhoto photo;
  final int width;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.inkGradient),
      child: Image.network(
        photo.url(width: width),
        fit: BoxFit.cover,
        alignment: photo.alignment,
        width: double.infinity,
        height: double.infinity,
        excludeFromSemantics: true,
        frameBuilder: (context, child, frame, sync) => sync
            ? child
            : AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOut,
                child: child,
              ),
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      ),
    );
  }
}
