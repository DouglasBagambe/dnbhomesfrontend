import '../../features/listings/domain/property.dart';
import '../config/app_config.dart';

/// A wa.me link to the property's representative with a ready message that
/// names the home and links to it, or null when there is no usable number.
Uri? whatsappLink(Property property) {
  final number = (property.agent?.whatsapp ?? '').replaceAll(RegExp(r'\D'), '');
  if (number.length < 9) return null;
  final link = AppConfig.propertyUrl(property.slug, property.id);
  return Uri.https('wa.me', '/$number', {
    'text':
        'Hi, I saw "${property.title}" on Homes and I\'d like to know more. $link'
  });
}
