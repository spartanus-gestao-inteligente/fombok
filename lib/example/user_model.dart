/// Example model used by the foundation build of Fombok.
///
/// It carries no annotation: generation is authorised by fombok.yaml
/// (decision 0018). The generated mapper lives in lib/fombok_generated.
class User {
  User({
    required this.id,
    required this.name,
    this.email,
    this.active = true,
  });

  final String id;
  final String name;
  final String? email;
  final bool active;
}
