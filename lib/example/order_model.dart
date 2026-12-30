import 'package:fombok/fombok.dart';

/// Example single word enum with the unknown fallback of decision 0041.
@FombokEnum()
enum CustomerStanding { active, blocked, fombokUnknown }

/// Example multi word enum whose `pendingPayment` wire value is overridden to
/// `pending_payment` in fombok.yaml (decision 0041).
@FombokEnum()
enum PaymentStatus { pendingPayment, paid, failed, fombokUnknown }

/// Example enum managed by Fombok without the `fombokUnknown` member
/// (decision 0065): an unknown value decodes to null and `when` keeps the
/// `fombokUnknown` arm.
@FombokEnum()
enum DeliveryMethod { pickup, express, standard }

/// Example model used to exercise the enum codec, the money and date contracts
/// and the field descriptors of decisions 0033, 0035, 0041, 0042 and 0066.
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
  });

  @NotNull()
  @Size(min: 1, max: 40)
  final String id;

  final PaymentStatus status;

  final CustomerStanding standing;

  @Cpf(optional: true)
  final String? cpf;

  @Money()
  final FombokMoney? total;

  @Date()
  final FombokLocalDate? createdAt;

  @Email(optional: true)
  final String? contactEmail;
}
