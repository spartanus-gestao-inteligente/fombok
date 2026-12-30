/// Example model: generation is authorised by fombok.yaml, never by an
/// annotation. The `override` map in `fombok.yaml` maps the `email` field to
/// the `emailAddress` wire name.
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
