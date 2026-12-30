import 'package:fombok/src/vendor/retrofit/retrofit.dart';

import 'user_model.dart';

/// Example API client used by the foundation build of Fombok.
///
/// The generated implementation, UserApiFombokClient, lives in
/// lib/fombok_generated and is exported by the registry.
@RestApi()
abstract class UserApi {
  @GET('/users/{id}')
  Future<User> fetchUser(@Path('id') String id);

  @GET('/users')
  Future<List<User>> fetchUsers();
}
