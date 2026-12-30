import 'package:fombok/fombok.dart';

import 'user_model.dart';

/// Example API client compiled against the generated implementation.
@FombokApi()
abstract class UserApi {
  @GET('/users/{id}')
  Future<User> fetchUser(@Path('id') String id);

  @GET('/users')
  Future<List<User>> fetchUsers();

  @GET('/users')
  Future<FombokPage<User>> fetchUserPage(@Query('page') int page);
}
