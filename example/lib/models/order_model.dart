import 'package:fombok/fombok.dart';

/// Example single word enum with the unknown fallback of decision 0041.
@FombokEnum()
enum CustomerStanding { active, blocked, fombokUnknown }

/// Example multi word enum whose `pendingPayment` wire value is overridden to
/// `pending_payment` in fombok.yaml.
@FombokEnum()
enum PaymentStatus { pendingPayment, paid, failed, fombokUnknown }

/// Example enum managed by Fombok without the `fombokUnknown` member
/// (decision 0065): an unknown value decodes to null.
@FombokEnum()
enum DeliveryMethod { pickup, express, standard }

/// Example model exercising the enum codec, the money and date contracts, the
/// locale-aware field binding and Bean Validation constraints.
@FombokModel()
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

  @Cpf(optional: true)
  final String? cpf;

  @Money(currency: 'USD', scale: 2)
  final FombokMoney? total;

  @Date(pattern: 'yyyy-MM-dd')
  final FombokLocalDate? createdAt;

  @Email(optional: true)
  final String? contactEmail;

  @Phone(locale: 'en', optional: true)
  final String? phone;

  @PostalCode(locale: 'en', optional: true)
  final String? postalCode;
}
