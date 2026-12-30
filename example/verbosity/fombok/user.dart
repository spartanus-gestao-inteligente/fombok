import 'package:fombok/fombok.dart';

/// The same model and API client written with Fombok: the annotations bind
/// the types and constraints, fombok.yaml authorises generation and the
/// generator writes the mapper, the enum codec and the client implementation
/// in lib/fombok_generated. This is the Fombok side of the verbosity
/// comparison of decision 0048.
enum UserStatus { active, pendingPayment, blocked, fombokUnknown }

@FombokModel()
class User {
  User({
    required this.id,
    required this.name,
    this.email,
    this.active = true,
    required this.status,
    required this.balance,
    required this.createdAt,
  });

  final int id;
  final String name;

  @Email()
  final String? email;

  final bool active;
  final UserStatus status;

  @Money(currency: 'BRL')
  final FombokMoney balance;

  @Date(pattern: 'yyyy-MM-dd')
  final FombokLocalDateTime createdAt;
}

@FombokApi()
abstract class UserApi {
  @GET('/users/{id}')
  Future<User> fetchUser(@Path('id') int id);

  @GET('/users')
  Future<List<User>> fetchUsers();
}
