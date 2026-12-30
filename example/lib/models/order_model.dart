import 'package:fombok/fombok.dart';

/// Example single word enum with the unknown fallback of decision 0041.
enum CustomerStanding { active, blocked, fombokUnknown }

/// Example multi word enum whose `pendingPayment` wire value is overridden to
/// `pending_payment` in fombok.yaml.
enum PaymentStatus { pendingPayment, paid, failed, fombokUnknown }

/// Example model exercising the enum codec, the money and date contracts, the
/// locale-aware field binding and Bean Validation constraints.
class Order {
  Order({
    required this.id,
    required this.status,
    this.standing = CustomerStanding.active,
    this.cpf,
    this.total,
    this.createdAt,
    this.contactEmail,
    this.phone,
    this.postalCode,
  });

  @NotNull()
  @Size(min: 1, max: 40)
  final String id;

  final PaymentStatus status;

  final CustomerStanding standing;

  @FombokCpf(optional: true)
  final String? cpf;

  @FombokMoney(currency: 'USD', scale: 2)
  final Money? total;

  @FombokDate(pattern: 'yyyy-MM-dd')
  final FombokLocalDate? createdAt;

  @FombokEmail(optional: true)
  @Email()
  final String? contactEmail;

  @FombokPhone(locale: 'en', optional: true)
  final String? phone;

  @FombokPostalCode(locale: 'en', optional: true)
  final String? postalCode;
}
