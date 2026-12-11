library myai_personality_generator;

export 'src/personality_source.dart';
export 'src/personality_builder.dart';
export 'src/personality_session.dart';

/// Source-compatible names for the existing Foundation 0.3.8 integration.
/// These aliases do not depend on or modify the protected 0.0.0 package.
typedef MasterPersonalitySource = PersonalityGeneratorSource;
typedef MasterPersonalitySession = PersonalityGeneratorSession;
typedef MasterPersonalityBuilder = PersonalityGeneratorBuilder;
