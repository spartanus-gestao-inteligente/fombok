import 'package:fombok/fombok.dart';

import 'user_model.dart';

/// Example API client used by the foundation build of Fombok.
///
/// The generated implementation, UserApiFombokClient, lives in
/// lib/fombok_generated and is exported by the registry.
@FombokApi()
abstract class UserApi {
  @GET('/users/{id}')
  Future<User> fetchUser(@Path('id') String id);

  @GET('/users')
  Future<List<User>> fetchUsers();

  @GET('/users')
  Future<FombokPage<User>> fetchUserPage(@Query('page') int page);

  @QUERY('/users/search')
  Future<List<User>> searchUsers(
    @Body() Map<String, dynamic> body,
    @Query('role') String role,
    @Header('X-Trace') String trace,
  );
}
