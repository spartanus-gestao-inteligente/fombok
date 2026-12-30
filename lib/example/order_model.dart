import 'package:fombok/fombok.dart';

/// Example single word enum with the unknown fallback of decision 0041.
enum CustomerStanding { active, blocked, fombokUnknown }

/// Example multi word enum whose `pendingPayment` wire value is overridden to
/// `pending_payment` in fombok.yaml (decision 0041).
enum PaymentStatus { pendingPayment, paid, failed, fombokUnknown }

/// Example model used to exercise the enum codec, the money and date contracts
/// and the field descriptors of decisions 0033, 0035, 0041 and 0042.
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

  @FombokCpf(optional: true)
  final String? cpf;

  @FombokMoney()
  final Money? total;

  @FombokDate()
  final FombokLocalDate? createdAt;

  @FombokEmail(optional: true)
  @Email()
  final String? contactEmail;
}
