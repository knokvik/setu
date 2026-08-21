import 'dart:convert';
import 'dart:io';

import 'package:core_extraction/core_extraction.dart';
import 'package:core_model/core_model.dart';
import 'package:test/test.dart';

Future<Lexicon> _loadLexicon() async {
  final file = File('${Directory.current.path}/../../assets/lexicon/lexicon.mr-hi-en.json');
  return Lexicon.fromJson((jsonDecode(await file.readAsString()) as Map).cast<String, dynamic>());
}

void main() {
  late Lexicon lexicon;
  late ClinicalExtractor extractor;
  late List<Map<String, dynamic>> fixtures;

  setUpAll(() async {
    lexicon = await _loadLexicon();
    extractor = ClinicalExtractor(lexicon);
    final file = File('${Directory.current.path}/test/fixtures/transcripts.json');
    final json = (jsonDecode(await file.readAsString()) as Map).cast<String, dynamic>();
    fixtures = (json['cases'] as List).map((item) => (item as Map).cast<String, dynamic>()).toList();
  });

  group('§4.10 transcript corpus', () {
    test('covers at least 40 transcripts per language', () {
      final counts = <String, int>{};
      for (final fixture in fixtures) {
        counts[fixture['language'] as String] = (counts[fixture['language'] as String] ?? 0) + 1;
      }
      for (final language in const ['hi', 'mr', 'en']) {
        expect(counts[language] ?? 0, greaterThanOrEqualTo(40), reason: language);
      }
    });

    test('every transcript extracts exactly what it should', () {
      final failures = <String>[];

      for (final fixture in fixtures) {
        final id = fixture['id'] as String;
        final draft = extractor.extract(fixture['transcript'] as String);
        final expected = (fixture['expect'] as Map).cast<String, dynamic>();

        for (final entry in expected.entries) {
          final field = draft.forConcept(entry.key);
          final wanted = (entry.value as Map).cast<String, dynamic>();
          if (field == null) {
            failures.add('$id: expected concept ${entry.key}, got '
                '${draft.fields.map((f) => f.concept).toList()}');
            continue;
          }
          if (field.value != wanted['value']) {
            failures.add('$id: ${entry.key} expected ${wanted['value']}, got ${field.value}');
          }
          if (wanted.containsKey('duration_days') && field.durationDays != wanted['duration_days']) {
            failures.add('$id: ${entry.key} duration expected '
                '${wanted['duration_days']}, got ${field.durationDays}');
          }
        }

        // Nothing that was not expected may appear: a spurious extraction puts
        // a wrong value in front of a worker to accept.
        for (final field in draft.fields) {
          if (!expected.containsKey(field.concept)) {
            failures.add('$id: unexpected concept ${field.concept} '
                'from "${field.sourcePhrase}"');
          }
        }
      }

      expect(failures, isEmpty, reason: failures.join('\n'));
    });
  });

  group('§9.4 negation is bidirectional', () {
    test('a negation that FOLLOWS the concept is honoured (verb-final languages)', () {
      // The failure this guards against is severe and silent: an English-shaped
      // backwards-only scan reads "जुलाब नाही" as "diarrhoea: YES".
      for (final transcript in const ['जुलाब नाही', 'ताप नाही', 'खोकला नाही', 'आकडी नाही']) {
        final draft = extractor.extract(transcript);
        expect(draft.fields, hasLength(1), reason: transcript);
        expect(draft.fields.single.value, 'NO', reason: transcript);
        expect(draft.fields.single.negated, isTrue, reason: transcript);
      }
    });

    test('a negation that PRECEDES the concept is honoured', () {
      for (final transcript in const ['no fever', 'not vomiting', 'no बुखार']) {
        final draft = extractor.extract(transcript);
        expect(draft.fields.single.value, 'NO', reason: transcript);
      }
    });

    test('negation does not leak across a clause boundary', () {
      final draft = extractor.extract('ताप नाही, जुलाब आहेत');
      expect(draft.forConcept('fever')!.value, 'NO');
      expect(draft.forConcept('diarrhoea')!.value, 'YES',
          reason: 'the comma closes the negation clause');
    });

    test('negation does not leak across a conjunction', () {
      final draft = extractor.extract('खोकला आहे पण ताप नाही');
      expect(draft.forConcept('cough')!.value, 'YES');
      expect(draft.forConcept('fever')!.value, 'NO');
    });

    test('negation does not reach beyond the six-token window', () {
      final draft = extractor.extract('no one else in the family is unwell fever');
      expect(draft.forConcept('fever')?.value, 'YES',
          reason: 'the negation is seven tokens away and must not reach');
    });
  });

  group('§9.5 duration normalisation', () {
    test('weeks become days', () {
      expect(extractor.extract('cough for two weeks').forConcept('cough')!.durationDays, 14);
      expect(extractor.extract('एक हफ्ता से बुखार').forConcept('fever')!.durationDays, 7);
    });

    test('hours round up, with a floor of one day', () {
      final draft = extractor.extract('fever for four hours');
      expect(draft.forConcept('fever')!.durationDays, 1);
    });

    test('devanagari digits are read as numbers', () {
      expect(extractor.extract('३ दिन से बुखार है').forConcept('fever')!.durationDays, 3);
      expect(extractor.extract('१० दिवस खोकला').forConcept('cough')!.durationDays, 10);
    });

    test('number words are read in every language', () {
      expect(extractor.extract('तीन दिन से बुखार').forConcept('fever')!.durationDays, 3);
      expect(extractor.extract('पाच दिवसांपासून जुलाब').forConcept('diarrhoea')!.durationDays, 5);
      expect(extractor.extract('fever for seven days').forConcept('fever')!.durationDays, 7);
    });

    test('an ambiguous duration is left null rather than guessed', () {
      final draft = extractor.extract('fever since a long time');
      expect(draft.forConcept('fever')!.durationDays, isNull);
    });

    test('a negated concept carries no duration', () {
      final draft = extractor.extract('no fever for three days');
      expect(draft.forConcept('fever')!.value, 'NO');
      expect(draft.forConcept('fever')!.durationDays, isNull);
    });

    test('the duration lands on its own field path', () {
      final fields = extractor.extract('तीन दिन से बुखार है').toFieldMap();
      expect(fields[FieldPaths.fever]!.value, 'YES');
      expect(fields[FieldPaths.feverDurationDays]!.value, 3);
    });
  });

  group('SI-5 — everything produced is a draft', () {
    test('every extracted value is EXTRACTED_UNCONFIRMED', () {
      final fields = extractor.extract('बच्चे को तीन दिन से बुखार और खांसी है').toFieldMap();
      expect(fields, isNotEmpty);
      for (final value in fields.values) {
        expect(value.source, ClinicalSource.extractedUnconfirmed);
        expect(value.isKnown, isFalse, reason: 'the engine must not see it');
      }
    });

    test('a draft carries the span so the worker can check the source phrase', () {
      const transcript = 'बच्चे को तीन दिन से बुखार है';
      final draft = extractor.extract(transcript);
      final field = draft.forConcept('fever')!;

      expect(transcript.substring(field.start, field.end), field.sourcePhrase);
      expect(field.sourcePhrase, contains('बुखार'));
    });
  });

  group('§9.7 non-goals', () {
    test('an unmentioned concept is absent, never inferred as NO', () {
      final draft = extractor.extract('बुखार है');
      expect(draft.forConcept('diarrhoea'), isNull);
      expect(draft.forConcept('convulsions'), isNull);
      expect(draft.toFieldMap().containsKey(FieldPaths.diarrhoea), isFalse);
    });

    test('severity is never inferred from intensifiers', () {
      final draft = extractor.extract('तेज बुखार है');
      expect(draft.forConcept('fever')!.value, 'YES',
          reason: 'presence only — "high fever" is not a severity signal');
    });

    test('an empty transcript produces nothing', () {
      expect(extractor.extract('').isEmpty, isTrue);
      expect(extractor.extract('   ').isEmpty, isTrue);
    });
  });

  group('§9.3 lexicon contract', () {
    test('covers every required concept', () {
      final concepts = lexicon.concepts.map((concept) => concept.concept).toSet();
      expect(concepts, containsAll([
        'fever', 'cough', 'fast_breathing', 'diarrhoea', 'blood_in_stool',
        'vomiting', 'convulsions', 'unable_to_drink', 'lethargy',
      ]));
    });

    test('every concept has phrases in all three languages', () {
      for (final concept in lexicon.concepts) {
        for (final language in const ['mr', 'hi', 'en']) {
          expect(concept.phrases[language], isNotEmpty, reason: '${concept.concept}/$language');
        }
      }
    });

    test('observation-only fields cannot be added to the lexicon', () {
      expect(
        () => Lexicon.fromJson({
          'lexicon_version': 'bad',
          'concepts': [
            {
              'concept': 'sunken_eyes',
              'field_path': 'observations.sunken_eyes',
              'type': 'BOOLEAN',
              'phrases': {'en': ['sunken eyes']},
            },
          ],
        }),
        throwsA(isA<LexiconParseException>()),
        reason: 'a caregiver saying it is not the worker observing it (§9.3)',
      );
    });

    test('every field path is one the ruleset addresses', () {
      for (final concept in lexicon.concepts) {
        expect(concept.fieldPath, contains('.'));
        expect(
          const ['symptoms', 'danger_signs'],
          contains(concept.fieldPath.split('.').first),
          reason: concept.fieldPath,
        );
      }
    });
  });

  group('§9.2 deduplication', () {
    test('the longest matching span wins', () {
      final draft = extractor.extract('सब कुछ उल्टी कर देता है');
      expect(draft.forConcept('vomits_everything'), isNotNull);
    });

    test('one field per concept even when the phrase repeats', () {
      final draft = extractor.extract('बुखार है, बुखार है');
      expect(draft.fields.where((field) => field.concept == 'fever'), hasLength(1));
    });

    test('an explicit negation beats an affirmation of the same concept', () {
      final draft = extractor.extract('बुखार है बुखार नहीं');
      expect(draft.forConcept('fever')!.value, 'NO');
    });
  });

  group('determinism', () {
    test('the same transcript extracts identically every time', () {
      const transcript = 'मुलाला तीन दिवसांपासून ताप आहे आणि खोकला नाही';
      expect(
        jsonEncode(extractor.extract(transcript).toJson()),
        jsonEncode(extractor.extract(transcript).toJson()),
      );
    });
  });
}
