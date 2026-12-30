# Fombok

One package for the Flutter data layer, in the spirit of **Lombok** for Java and
targeting the **Jackson** contract that Spring Boot, Quarkus and Micronaut
developers already use: a mapper, a Retrofit client generator and Dio, vendored
together and driven by one configuration file, `fombok.yaml`.

Fombok is a library, not a framework. It offers three independent, removable
capabilities: the data layer, Mix with generated chaining (opt in), and value
objects by locale. This repository is the foundation build; the complete
feature set arrives with the first release.

## Status

Under construction. Version 0.1.0 is not published on pub.dev yet.

The foundation build ships:

- the vendored libraries under `lib/src/vendor/` (dart_mappable,
  dart_mappable_builder, retrofit, retrofit_generator, dio and dio_web_adapter),
  with the original licences kept and the changes declared in `NOTICE`;
- the `fombok.yaml` reader (every switch off by default, `exclude` wins over
  `classes`);
- the generator: `dart run build_runner build` writes the mapper and the client
  implementation into `lib/fombok_generated/` plus the single registry
  `fombok_registry.dart`;
- the command line: `fombok start -g`, `fombok start` and `fombok upgrade`;
- the version floor: the current Flutter stable release and later only.

## Layout

```
lib/fombok.dart             pure Dart core entrypoint
lib/builder.dart            builder entrypoint for build_runner
lib/fombok_generated/       generated code (never committed)
lib/src/vendor/<project>/   vendored upstream source and its licence
bin/fombok.dart             the command line
```

Generated code is produced by `dart run build_runner build` and, once installed
in a project, by `fombok start`. Manual edits to the generated folder are lost
on the next run.

## Credits

Fombok is built on top of dart_mappable, dart_mappable_builder, retrofit,
retrofit_generator, dio and dio_web_adapter, all under the MIT licence, and
later Mix. The vendored copies keep their licence files, and the changes made
to each one are declared in the [NOTICE](NOTICE) file.

Fombok is MIT licensed. See [LICENSE](LICENSE).
