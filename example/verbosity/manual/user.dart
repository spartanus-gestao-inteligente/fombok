import 'dart:convert';
import 'dart:io';

/// What a Flutter project writes by hand today for one model and its API
/// client: the JSON mapping, the enum codec, the money and date parsing and
/// the HTTP calls. This is the manual side of the verbosity comparison of
/// decision 0048.
enum UserStatus {
  active('ACTIVE'),
  pendingPayment('PENDING_PAYMENT'),
  blocked('BLOCKED');

  const UserStatus(this.wire);
  final String wire;

  static UserStatus fromWire(String value) {
    final normalised = value.toUpperCase();
    for (final status in values) {
      if (status.wire == normalised) {
        return status;
      }
    }
    return UserStatus.blocked;
  }
}

class Money {
  Money(this.minorUnits, this.currency);
  final int minorUnits;
  final String currency;

  static Money fromJson(String text, String currency) {
    final parts = text.split('.');
    final whole = int.parse(parts[0]);
    final cents = parts.length > 1 ? int.parse(parts[1].padRight(2, '0')) : 0;
    return Money(whole * 100 + cents, currency);
  }

  String toJson() {
    final whole = minorUnits ~/ 100;
    final cents = (minorUnits % 100).toString().padLeft(2, '0');
    return '$whole.$cents';
  }
}

class User {
  User({
    required this.id,
    required this.name,
    required this.email,
    required this.active,
    required this.status,
    required this.balance,
    required this.createdAt,
  });

  final int id;
  final String name;
  final String? email;
  final bool active;
  final UserStatus status;
  final Money balance;
  final DateTime createdAt;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String?,
      active: json['active'] as bool? ?? false,
      status: UserStatus.fromWire(json['status'] as String? ?? ''),
      balance: Money.fromJson(
        json['balance'] as String? ?? '0.00',
        json['currency'] as String? ?? 'BRL',
      ),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'active': active,
    'status': status.wire,
    'balance': balance.toJson(),
    'currency': balance.currency,
    'created_at': createdAt.toIso8601String(),
  };
}

class UserApiClient {
  UserApiClient({required this.baseUrl});

  final String baseUrl;
  final HttpClient _http = HttpClient();

  Future<User> fetchUser(int id) async {
    final request = await _http.getUrl(Uri.parse('$baseUrl/users/$id'));
    final response = await request.close();
    if (response.statusCode != 200) {
      throw StateError('Request failed: ${response.statusCode}');
    }
    final body = await response.transform(utf8.decoder).join();
    return User.fromJson(jsonDecode(body) as Map<String, dynamic>);
  }

  Future<List<User>> fetchUsers() async {
    final request = await _http.getUrl(Uri.parse('$baseUrl/users'));
    final response = await request.close();
    if (response.statusCode != 200) {
      throw StateError('Request failed: ${response.statusCode}');
    }
    final body = await response.transform(utf8.decoder).join();
    final list = jsonDecode(body) as List<dynamic>;
    return list
        .map((item) => User.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
