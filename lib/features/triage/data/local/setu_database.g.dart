// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'setu_database.dart';

// ignore_for_file: type=lint
class $PatientsTable extends Patients
    with TableInfo<$PatientsTable, PatientRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PatientsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localCodeMeta = const VerificationMeta(
    'localCode',
  );
  @override
  late final GeneratedColumn<String> localCode = GeneratedColumn<String>(
    'local_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ageMonthsMeta = const VerificationMeta(
    'ageMonths',
  );
  @override
  late final GeneratedColumn<int> ageMonths = GeneratedColumn<int>(
    'age_months',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ageIsEstimatedMeta = const VerificationMeta(
    'ageIsEstimated',
  );
  @override
  late final GeneratedColumn<bool> ageIsEstimated = GeneratedColumn<bool>(
    'age_is_estimated',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("age_is_estimated" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sexMeta = const VerificationMeta('sex');
  @override
  late final GeneratedColumn<String> sex = GeneratedColumn<String>(
    'sex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _villageMeta = const VerificationMeta(
    'village',
  );
  @override
  late final GeneratedColumn<String> village = GeneratedColumn<String>(
    'village',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _caregiverContactMeta = const VerificationMeta(
    'caregiverContact',
  );
  @override
  late final GeneratedColumn<String> caregiverContact = GeneratedColumn<String>(
    'caregiver_contact',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _abhaIdMeta = const VerificationMeta('abhaId');
  @override
  late final GeneratedColumn<String> abhaId = GeneratedColumn<String>(
    'abha_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _abhaConsentAtMeta = const VerificationMeta(
    'abhaConsentAt',
  );
  @override
  late final GeneratedColumn<int> abhaConsentAt = GeneratedColumn<int>(
    'abha_consent_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('PENDING'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    localCode,
    name,
    ageMonths,
    ageIsEstimated,
    sex,
    village,
    caregiverContact,
    abhaId,
    abhaConsentAt,
    createdAt,
    updatedAt,
    serverId,
    syncState,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'patients';
  @override
  VerificationContext validateIntegrity(
    Insertable<PatientRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('local_code')) {
      context.handle(
        _localCodeMeta,
        localCode.isAcceptableOrUnknown(data['local_code']!, _localCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_localCodeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('age_months')) {
      context.handle(
        _ageMonthsMeta,
        ageMonths.isAcceptableOrUnknown(data['age_months']!, _ageMonthsMeta),
      );
    } else if (isInserting) {
      context.missing(_ageMonthsMeta);
    }
    if (data.containsKey('age_is_estimated')) {
      context.handle(
        _ageIsEstimatedMeta,
        ageIsEstimated.isAcceptableOrUnknown(
          data['age_is_estimated']!,
          _ageIsEstimatedMeta,
        ),
      );
    }
    if (data.containsKey('sex')) {
      context.handle(
        _sexMeta,
        sex.isAcceptableOrUnknown(data['sex']!, _sexMeta),
      );
    } else if (isInserting) {
      context.missing(_sexMeta);
    }
    if (data.containsKey('village')) {
      context.handle(
        _villageMeta,
        village.isAcceptableOrUnknown(data['village']!, _villageMeta),
      );
    }
    if (data.containsKey('caregiver_contact')) {
      context.handle(
        _caregiverContactMeta,
        caregiverContact.isAcceptableOrUnknown(
          data['caregiver_contact']!,
          _caregiverContactMeta,
        ),
      );
    }
    if (data.containsKey('abha_id')) {
      context.handle(
        _abhaIdMeta,
        abhaId.isAcceptableOrUnknown(data['abha_id']!, _abhaIdMeta),
      );
    }
    if (data.containsKey('abha_consent_at')) {
      context.handle(
        _abhaConsentAtMeta,
        abhaConsentAt.isAcceptableOrUnknown(
          data['abha_consent_at']!,
          _abhaConsentAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PatientRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PatientRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      localCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      ageMonths: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}age_months'],
      )!,
      ageIsEstimated: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}age_is_estimated'],
      )!,
      sex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sex'],
      )!,
      village: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}village'],
      ),
      caregiverContact: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}caregiver_contact'],
      ),
      abhaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}abha_id'],
      ),
      abhaConsentAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}abha_consent_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
    );
  }

  @override
  $PatientsTable createAlias(String alias) {
    return $PatientsTable(attachedDatabase, alias);
  }
}

class PatientRow extends DataClass implements Insertable<PatientRow> {
  /// Client-generated UUID v4.
  final String id;

  /// Human-readable code shown to the worker, e.g. "P-1023". Unique per device.
  final String localCode;

  /// MAY be blank — a name is not required to triage a child.
  final String? name;
  final int ageMonths;
  final bool ageIsEstimated;
  final String sex;
  final String? village;
  final String? caregiverContact;

  /// Optional ABHA number or address. Never an Aadhaar number: the locked
  /// product decision is ABHA-optional with no Aadhaar storage.
  final String? abhaId;

  /// When the caregiver consented to recording it. Absent means no consent was
  /// captured, and the id must not be used or synced.
  final int? abhaConsentAt;
  final int createdAt;
  final int updatedAt;

  /// Filled after the first successful sync.
  final String? serverId;

  /// PENDING | SYNCED | CONFLICT
  final String syncState;
  const PatientRow({
    required this.id,
    required this.localCode,
    this.name,
    required this.ageMonths,
    required this.ageIsEstimated,
    required this.sex,
    this.village,
    this.caregiverContact,
    this.abhaId,
    this.abhaConsentAt,
    required this.createdAt,
    required this.updatedAt,
    this.serverId,
    required this.syncState,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['local_code'] = Variable<String>(localCode);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    map['age_months'] = Variable<int>(ageMonths);
    map['age_is_estimated'] = Variable<bool>(ageIsEstimated);
    map['sex'] = Variable<String>(sex);
    if (!nullToAbsent || village != null) {
      map['village'] = Variable<String>(village);
    }
    if (!nullToAbsent || caregiverContact != null) {
      map['caregiver_contact'] = Variable<String>(caregiverContact);
    }
    if (!nullToAbsent || abhaId != null) {
      map['abha_id'] = Variable<String>(abhaId);
    }
    if (!nullToAbsent || abhaConsentAt != null) {
      map['abha_consent_at'] = Variable<int>(abhaConsentAt);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || serverId != null) {
      map['server_id'] = Variable<String>(serverId);
    }
    map['sync_state'] = Variable<String>(syncState);
    return map;
  }

  PatientsCompanion toCompanion(bool nullToAbsent) {
    return PatientsCompanion(
      id: Value(id),
      localCode: Value(localCode),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      ageMonths: Value(ageMonths),
      ageIsEstimated: Value(ageIsEstimated),
      sex: Value(sex),
      village: village == null && nullToAbsent
          ? const Value.absent()
          : Value(village),
      caregiverContact: caregiverContact == null && nullToAbsent
          ? const Value.absent()
          : Value(caregiverContact),
      abhaId: abhaId == null && nullToAbsent
          ? const Value.absent()
          : Value(abhaId),
      abhaConsentAt: abhaConsentAt == null && nullToAbsent
          ? const Value.absent()
          : Value(abhaConsentAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      serverId: serverId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverId),
      syncState: Value(syncState),
    );
  }

  factory PatientRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PatientRow(
      id: serializer.fromJson<String>(json['id']),
      localCode: serializer.fromJson<String>(json['localCode']),
      name: serializer.fromJson<String?>(json['name']),
      ageMonths: serializer.fromJson<int>(json['ageMonths']),
      ageIsEstimated: serializer.fromJson<bool>(json['ageIsEstimated']),
      sex: serializer.fromJson<String>(json['sex']),
      village: serializer.fromJson<String?>(json['village']),
      caregiverContact: serializer.fromJson<String?>(json['caregiverContact']),
      abhaId: serializer.fromJson<String?>(json['abhaId']),
      abhaConsentAt: serializer.fromJson<int?>(json['abhaConsentAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      serverId: serializer.fromJson<String?>(json['serverId']),
      syncState: serializer.fromJson<String>(json['syncState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'localCode': serializer.toJson<String>(localCode),
      'name': serializer.toJson<String?>(name),
      'ageMonths': serializer.toJson<int>(ageMonths),
      'ageIsEstimated': serializer.toJson<bool>(ageIsEstimated),
      'sex': serializer.toJson<String>(sex),
      'village': serializer.toJson<String?>(village),
      'caregiverContact': serializer.toJson<String?>(caregiverContact),
      'abhaId': serializer.toJson<String?>(abhaId),
      'abhaConsentAt': serializer.toJson<int?>(abhaConsentAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'serverId': serializer.toJson<String?>(serverId),
      'syncState': serializer.toJson<String>(syncState),
    };
  }

  PatientRow copyWith({
    String? id,
    String? localCode,
    Value<String?> name = const Value.absent(),
    int? ageMonths,
    bool? ageIsEstimated,
    String? sex,
    Value<String?> village = const Value.absent(),
    Value<String?> caregiverContact = const Value.absent(),
    Value<String?> abhaId = const Value.absent(),
    Value<int?> abhaConsentAt = const Value.absent(),
    int? createdAt,
    int? updatedAt,
    Value<String?> serverId = const Value.absent(),
    String? syncState,
  }) => PatientRow(
    id: id ?? this.id,
    localCode: localCode ?? this.localCode,
    name: name.present ? name.value : this.name,
    ageMonths: ageMonths ?? this.ageMonths,
    ageIsEstimated: ageIsEstimated ?? this.ageIsEstimated,
    sex: sex ?? this.sex,
    village: village.present ? village.value : this.village,
    caregiverContact: caregiverContact.present
        ? caregiverContact.value
        : this.caregiverContact,
    abhaId: abhaId.present ? abhaId.value : this.abhaId,
    abhaConsentAt: abhaConsentAt.present
        ? abhaConsentAt.value
        : this.abhaConsentAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    serverId: serverId.present ? serverId.value : this.serverId,
    syncState: syncState ?? this.syncState,
  );
  PatientRow copyWithCompanion(PatientsCompanion data) {
    return PatientRow(
      id: data.id.present ? data.id.value : this.id,
      localCode: data.localCode.present ? data.localCode.value : this.localCode,
      name: data.name.present ? data.name.value : this.name,
      ageMonths: data.ageMonths.present ? data.ageMonths.value : this.ageMonths,
      ageIsEstimated: data.ageIsEstimated.present
          ? data.ageIsEstimated.value
          : this.ageIsEstimated,
      sex: data.sex.present ? data.sex.value : this.sex,
      village: data.village.present ? data.village.value : this.village,
      caregiverContact: data.caregiverContact.present
          ? data.caregiverContact.value
          : this.caregiverContact,
      abhaId: data.abhaId.present ? data.abhaId.value : this.abhaId,
      abhaConsentAt: data.abhaConsentAt.present
          ? data.abhaConsentAt.value
          : this.abhaConsentAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PatientRow(')
          ..write('id: $id, ')
          ..write('localCode: $localCode, ')
          ..write('name: $name, ')
          ..write('ageMonths: $ageMonths, ')
          ..write('ageIsEstimated: $ageIsEstimated, ')
          ..write('sex: $sex, ')
          ..write('village: $village, ')
          ..write('caregiverContact: $caregiverContact, ')
          ..write('abhaId: $abhaId, ')
          ..write('abhaConsentAt: $abhaConsentAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('serverId: $serverId, ')
          ..write('syncState: $syncState')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    localCode,
    name,
    ageMonths,
    ageIsEstimated,
    sex,
    village,
    caregiverContact,
    abhaId,
    abhaConsentAt,
    createdAt,
    updatedAt,
    serverId,
    syncState,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PatientRow &&
          other.id == this.id &&
          other.localCode == this.localCode &&
          other.name == this.name &&
          other.ageMonths == this.ageMonths &&
          other.ageIsEstimated == this.ageIsEstimated &&
          other.sex == this.sex &&
          other.village == this.village &&
          other.caregiverContact == this.caregiverContact &&
          other.abhaId == this.abhaId &&
          other.abhaConsentAt == this.abhaConsentAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.serverId == this.serverId &&
          other.syncState == this.syncState);
}

class PatientsCompanion extends UpdateCompanion<PatientRow> {
  final Value<String> id;
  final Value<String> localCode;
  final Value<String?> name;
  final Value<int> ageMonths;
  final Value<bool> ageIsEstimated;
  final Value<String> sex;
  final Value<String?> village;
  final Value<String?> caregiverContact;
  final Value<String?> abhaId;
  final Value<int?> abhaConsentAt;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<String?> serverId;
  final Value<String> syncState;
  final Value<int> rowid;
  const PatientsCompanion({
    this.id = const Value.absent(),
    this.localCode = const Value.absent(),
    this.name = const Value.absent(),
    this.ageMonths = const Value.absent(),
    this.ageIsEstimated = const Value.absent(),
    this.sex = const Value.absent(),
    this.village = const Value.absent(),
    this.caregiverContact = const Value.absent(),
    this.abhaId = const Value.absent(),
    this.abhaConsentAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.serverId = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PatientsCompanion.insert({
    required String id,
    required String localCode,
    this.name = const Value.absent(),
    required int ageMonths,
    this.ageIsEstimated = const Value.absent(),
    required String sex,
    this.village = const Value.absent(),
    this.caregiverContact = const Value.absent(),
    this.abhaId = const Value.absent(),
    this.abhaConsentAt = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.serverId = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       localCode = Value(localCode),
       ageMonths = Value(ageMonths),
       sex = Value(sex),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<PatientRow> custom({
    Expression<String>? id,
    Expression<String>? localCode,
    Expression<String>? name,
    Expression<int>? ageMonths,
    Expression<bool>? ageIsEstimated,
    Expression<String>? sex,
    Expression<String>? village,
    Expression<String>? caregiverContact,
    Expression<String>? abhaId,
    Expression<int>? abhaConsentAt,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<String>? serverId,
    Expression<String>? syncState,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (localCode != null) 'local_code': localCode,
      if (name != null) 'name': name,
      if (ageMonths != null) 'age_months': ageMonths,
      if (ageIsEstimated != null) 'age_is_estimated': ageIsEstimated,
      if (sex != null) 'sex': sex,
      if (village != null) 'village': village,
      if (caregiverContact != null) 'caregiver_contact': caregiverContact,
      if (abhaId != null) 'abha_id': abhaId,
      if (abhaConsentAt != null) 'abha_consent_at': abhaConsentAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (serverId != null) 'server_id': serverId,
      if (syncState != null) 'sync_state': syncState,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PatientsCompanion copyWith({
    Value<String>? id,
    Value<String>? localCode,
    Value<String?>? name,
    Value<int>? ageMonths,
    Value<bool>? ageIsEstimated,
    Value<String>? sex,
    Value<String?>? village,
    Value<String?>? caregiverContact,
    Value<String?>? abhaId,
    Value<int?>? abhaConsentAt,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<String?>? serverId,
    Value<String>? syncState,
    Value<int>? rowid,
  }) {
    return PatientsCompanion(
      id: id ?? this.id,
      localCode: localCode ?? this.localCode,
      name: name ?? this.name,
      ageMonths: ageMonths ?? this.ageMonths,
      ageIsEstimated: ageIsEstimated ?? this.ageIsEstimated,
      sex: sex ?? this.sex,
      village: village ?? this.village,
      caregiverContact: caregiverContact ?? this.caregiverContact,
      abhaId: abhaId ?? this.abhaId,
      abhaConsentAt: abhaConsentAt ?? this.abhaConsentAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      serverId: serverId ?? this.serverId,
      syncState: syncState ?? this.syncState,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (localCode.present) {
      map['local_code'] = Variable<String>(localCode.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (ageMonths.present) {
      map['age_months'] = Variable<int>(ageMonths.value);
    }
    if (ageIsEstimated.present) {
      map['age_is_estimated'] = Variable<bool>(ageIsEstimated.value);
    }
    if (sex.present) {
      map['sex'] = Variable<String>(sex.value);
    }
    if (village.present) {
      map['village'] = Variable<String>(village.value);
    }
    if (caregiverContact.present) {
      map['caregiver_contact'] = Variable<String>(caregiverContact.value);
    }
    if (abhaId.present) {
      map['abha_id'] = Variable<String>(abhaId.value);
    }
    if (abhaConsentAt.present) {
      map['abha_consent_at'] = Variable<int>(abhaConsentAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PatientsCompanion(')
          ..write('id: $id, ')
          ..write('localCode: $localCode, ')
          ..write('name: $name, ')
          ..write('ageMonths: $ageMonths, ')
          ..write('ageIsEstimated: $ageIsEstimated, ')
          ..write('sex: $sex, ')
          ..write('village: $village, ')
          ..write('caregiverContact: $caregiverContact, ')
          ..write('abhaId: $abhaId, ')
          ..write('abhaConsentAt: $abhaConsentAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('serverId: $serverId, ')
          ..write('syncState: $syncState, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AssessmentsTable extends Assessments
    with TableInfo<$AssessmentsTable, AssessmentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AssessmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _patientIdMeta = const VerificationMeta(
    'patientId',
  );
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
    'patient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workerIdMeta = const VerificationMeta(
    'workerId',
  );
  @override
  late final GeneratedColumn<String> workerId = GeneratedColumn<String>(
    'worker_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _encounterTypeMeta = const VerificationMeta(
    'encounterType',
  );
  @override
  late final GeneratedColumn<String> encounterType = GeneratedColumn<String>(
    'encounter_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('INITIAL'),
  );
  static const VerificationMeta _followupIdMeta = const VerificationMeta(
    'followupId',
  );
  @override
  late final GeneratedColumn<String> followupId = GeneratedColumn<String>(
    'followup_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _supersedesIdMeta = const VerificationMeta(
    'supersedesId',
  );
  @override
  late final GeneratedColumn<String> supersedesId = GeneratedColumn<String>(
    'supersedes_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _triageJsonMeta = const VerificationMeta(
    'triageJson',
  );
  @override
  late final GeneratedColumn<String> triageJson = GeneratedColumn<String>(
    'triage_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bandMeta = const VerificationMeta('band');
  @override
  late final GeneratedColumn<String> band = GeneratedColumn<String>(
    'band',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _referralTextMeta = const VerificationMeta(
    'referralText',
  );
  @override
  late final GeneratedColumn<String> referralText = GeneratedColumn<String>(
    'referral_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtDeviceMeta = const VerificationMeta(
    'createdAtDevice',
  );
  @override
  late final GeneratedColumn<int> createdAtDevice = GeneratedColumn<int>(
    'created_at_device',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rulesetVersionMeta = const VerificationMeta(
    'rulesetVersion',
  );
  @override
  late final GeneratedColumn<String> rulesetVersion = GeneratedColumn<String>(
    'ruleset_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _engineVersionMeta = const VerificationMeta(
    'engineVersion',
  );
  @override
  late final GeneratedColumn<String> engineVersion = GeneratedColumn<String>(
    'engine_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unknown'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    patientId,
    workerId,
    encounterType,
    followupId,
    supersedesId,
    payloadJson,
    triageJson,
    band,
    referralText,
    createdAtDevice,
    status,
    rulesetVersion,
    engineVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'assessments';
  @override
  VerificationContext validateIntegrity(
    Insertable<AssessmentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('patient_id')) {
      context.handle(
        _patientIdMeta,
        patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('worker_id')) {
      context.handle(
        _workerIdMeta,
        workerId.isAcceptableOrUnknown(data['worker_id']!, _workerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_workerIdMeta);
    }
    if (data.containsKey('encounter_type')) {
      context.handle(
        _encounterTypeMeta,
        encounterType.isAcceptableOrUnknown(
          data['encounter_type']!,
          _encounterTypeMeta,
        ),
      );
    }
    if (data.containsKey('followup_id')) {
      context.handle(
        _followupIdMeta,
        followupId.isAcceptableOrUnknown(data['followup_id']!, _followupIdMeta),
      );
    }
    if (data.containsKey('supersedes_id')) {
      context.handle(
        _supersedesIdMeta,
        supersedesId.isAcceptableOrUnknown(
          data['supersedes_id']!,
          _supersedesIdMeta,
        ),
      );
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('triage_json')) {
      context.handle(
        _triageJsonMeta,
        triageJson.isAcceptableOrUnknown(data['triage_json']!, _triageJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_triageJsonMeta);
    }
    if (data.containsKey('band')) {
      context.handle(
        _bandMeta,
        band.isAcceptableOrUnknown(data['band']!, _bandMeta),
      );
    } else if (isInserting) {
      context.missing(_bandMeta);
    }
    if (data.containsKey('referral_text')) {
      context.handle(
        _referralTextMeta,
        referralText.isAcceptableOrUnknown(
          data['referral_text']!,
          _referralTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_referralTextMeta);
    }
    if (data.containsKey('created_at_device')) {
      context.handle(
        _createdAtDeviceMeta,
        createdAtDevice.isAcceptableOrUnknown(
          data['created_at_device']!,
          _createdAtDeviceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtDeviceMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('ruleset_version')) {
      context.handle(
        _rulesetVersionMeta,
        rulesetVersion.isAcceptableOrUnknown(
          data['ruleset_version']!,
          _rulesetVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_rulesetVersionMeta);
    }
    if (data.containsKey('engine_version')) {
      context.handle(
        _engineVersionMeta,
        engineVersion.isAcceptableOrUnknown(
          data['engine_version']!,
          _engineVersionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AssessmentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AssessmentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      patientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_id'],
      )!,
      workerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}worker_id'],
      )!,
      encounterType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}encounter_type'],
      )!,
      followupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}followup_id'],
      ),
      supersedesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}supersedes_id'],
      ),
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      triageJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}triage_json'],
      )!,
      band: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}band'],
      )!,
      referralText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}referral_text'],
      )!,
      createdAtDevice: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_device'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      rulesetVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ruleset_version'],
      )!,
      engineVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}engine_version'],
      )!,
    );
  }

  @override
  $AssessmentsTable createAlias(String alias) {
    return $AssessmentsTable(attachedDatabase, alias);
  }
}

class AssessmentRow extends DataClass implements Insertable<AssessmentRow> {
  final String id;
  final String patientId;
  final String workerId;

  /// INITIAL | FOLLOW_UP
  final String encounterType;
  final String? followupId;

  /// Corrections create a new row pointing at the one they replace (SI-7).
  final String? supersedesId;

  /// Full ClinicalAssessment document (§7.1).
  final String payloadJson;

  /// Full TriageResult (§7.3).
  final String triageJson;

  /// Denormalised for the queue query.
  final String band;
  final String referralText;
  final int createdAtDevice;

  /// DRAFT_COMPLETE | FINAL
  final String status;

  /// SI-9 traceability.
  final String rulesetVersion;
  final String engineVersion;
  const AssessmentRow({
    required this.id,
    required this.patientId,
    required this.workerId,
    required this.encounterType,
    this.followupId,
    this.supersedesId,
    required this.payloadJson,
    required this.triageJson,
    required this.band,
    required this.referralText,
    required this.createdAtDevice,
    required this.status,
    required this.rulesetVersion,
    required this.engineVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['patient_id'] = Variable<String>(patientId);
    map['worker_id'] = Variable<String>(workerId);
    map['encounter_type'] = Variable<String>(encounterType);
    if (!nullToAbsent || followupId != null) {
      map['followup_id'] = Variable<String>(followupId);
    }
    if (!nullToAbsent || supersedesId != null) {
      map['supersedes_id'] = Variable<String>(supersedesId);
    }
    map['payload_json'] = Variable<String>(payloadJson);
    map['triage_json'] = Variable<String>(triageJson);
    map['band'] = Variable<String>(band);
    map['referral_text'] = Variable<String>(referralText);
    map['created_at_device'] = Variable<int>(createdAtDevice);
    map['status'] = Variable<String>(status);
    map['ruleset_version'] = Variable<String>(rulesetVersion);
    map['engine_version'] = Variable<String>(engineVersion);
    return map;
  }

  AssessmentsCompanion toCompanion(bool nullToAbsent) {
    return AssessmentsCompanion(
      id: Value(id),
      patientId: Value(patientId),
      workerId: Value(workerId),
      encounterType: Value(encounterType),
      followupId: followupId == null && nullToAbsent
          ? const Value.absent()
          : Value(followupId),
      supersedesId: supersedesId == null && nullToAbsent
          ? const Value.absent()
          : Value(supersedesId),
      payloadJson: Value(payloadJson),
      triageJson: Value(triageJson),
      band: Value(band),
      referralText: Value(referralText),
      createdAtDevice: Value(createdAtDevice),
      status: Value(status),
      rulesetVersion: Value(rulesetVersion),
      engineVersion: Value(engineVersion),
    );
  }

  factory AssessmentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AssessmentRow(
      id: serializer.fromJson<String>(json['id']),
      patientId: serializer.fromJson<String>(json['patientId']),
      workerId: serializer.fromJson<String>(json['workerId']),
      encounterType: serializer.fromJson<String>(json['encounterType']),
      followupId: serializer.fromJson<String?>(json['followupId']),
      supersedesId: serializer.fromJson<String?>(json['supersedesId']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      triageJson: serializer.fromJson<String>(json['triageJson']),
      band: serializer.fromJson<String>(json['band']),
      referralText: serializer.fromJson<String>(json['referralText']),
      createdAtDevice: serializer.fromJson<int>(json['createdAtDevice']),
      status: serializer.fromJson<String>(json['status']),
      rulesetVersion: serializer.fromJson<String>(json['rulesetVersion']),
      engineVersion: serializer.fromJson<String>(json['engineVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'patientId': serializer.toJson<String>(patientId),
      'workerId': serializer.toJson<String>(workerId),
      'encounterType': serializer.toJson<String>(encounterType),
      'followupId': serializer.toJson<String?>(followupId),
      'supersedesId': serializer.toJson<String?>(supersedesId),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'triageJson': serializer.toJson<String>(triageJson),
      'band': serializer.toJson<String>(band),
      'referralText': serializer.toJson<String>(referralText),
      'createdAtDevice': serializer.toJson<int>(createdAtDevice),
      'status': serializer.toJson<String>(status),
      'rulesetVersion': serializer.toJson<String>(rulesetVersion),
      'engineVersion': serializer.toJson<String>(engineVersion),
    };
  }

  AssessmentRow copyWith({
    String? id,
    String? patientId,
    String? workerId,
    String? encounterType,
    Value<String?> followupId = const Value.absent(),
    Value<String?> supersedesId = const Value.absent(),
    String? payloadJson,
    String? triageJson,
    String? band,
    String? referralText,
    int? createdAtDevice,
    String? status,
    String? rulesetVersion,
    String? engineVersion,
  }) => AssessmentRow(
    id: id ?? this.id,
    patientId: patientId ?? this.patientId,
    workerId: workerId ?? this.workerId,
    encounterType: encounterType ?? this.encounterType,
    followupId: followupId.present ? followupId.value : this.followupId,
    supersedesId: supersedesId.present ? supersedesId.value : this.supersedesId,
    payloadJson: payloadJson ?? this.payloadJson,
    triageJson: triageJson ?? this.triageJson,
    band: band ?? this.band,
    referralText: referralText ?? this.referralText,
    createdAtDevice: createdAtDevice ?? this.createdAtDevice,
    status: status ?? this.status,
    rulesetVersion: rulesetVersion ?? this.rulesetVersion,
    engineVersion: engineVersion ?? this.engineVersion,
  );
  AssessmentRow copyWithCompanion(AssessmentsCompanion data) {
    return AssessmentRow(
      id: data.id.present ? data.id.value : this.id,
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      workerId: data.workerId.present ? data.workerId.value : this.workerId,
      encounterType: data.encounterType.present
          ? data.encounterType.value
          : this.encounterType,
      followupId: data.followupId.present
          ? data.followupId.value
          : this.followupId,
      supersedesId: data.supersedesId.present
          ? data.supersedesId.value
          : this.supersedesId,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      triageJson: data.triageJson.present
          ? data.triageJson.value
          : this.triageJson,
      band: data.band.present ? data.band.value : this.band,
      referralText: data.referralText.present
          ? data.referralText.value
          : this.referralText,
      createdAtDevice: data.createdAtDevice.present
          ? data.createdAtDevice.value
          : this.createdAtDevice,
      status: data.status.present ? data.status.value : this.status,
      rulesetVersion: data.rulesetVersion.present
          ? data.rulesetVersion.value
          : this.rulesetVersion,
      engineVersion: data.engineVersion.present
          ? data.engineVersion.value
          : this.engineVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AssessmentRow(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('workerId: $workerId, ')
          ..write('encounterType: $encounterType, ')
          ..write('followupId: $followupId, ')
          ..write('supersedesId: $supersedesId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('triageJson: $triageJson, ')
          ..write('band: $band, ')
          ..write('referralText: $referralText, ')
          ..write('createdAtDevice: $createdAtDevice, ')
          ..write('status: $status, ')
          ..write('rulesetVersion: $rulesetVersion, ')
          ..write('engineVersion: $engineVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    patientId,
    workerId,
    encounterType,
    followupId,
    supersedesId,
    payloadJson,
    triageJson,
    band,
    referralText,
    createdAtDevice,
    status,
    rulesetVersion,
    engineVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AssessmentRow &&
          other.id == this.id &&
          other.patientId == this.patientId &&
          other.workerId == this.workerId &&
          other.encounterType == this.encounterType &&
          other.followupId == this.followupId &&
          other.supersedesId == this.supersedesId &&
          other.payloadJson == this.payloadJson &&
          other.triageJson == this.triageJson &&
          other.band == this.band &&
          other.referralText == this.referralText &&
          other.createdAtDevice == this.createdAtDevice &&
          other.status == this.status &&
          other.rulesetVersion == this.rulesetVersion &&
          other.engineVersion == this.engineVersion);
}

class AssessmentsCompanion extends UpdateCompanion<AssessmentRow> {
  final Value<String> id;
  final Value<String> patientId;
  final Value<String> workerId;
  final Value<String> encounterType;
  final Value<String?> followupId;
  final Value<String?> supersedesId;
  final Value<String> payloadJson;
  final Value<String> triageJson;
  final Value<String> band;
  final Value<String> referralText;
  final Value<int> createdAtDevice;
  final Value<String> status;
  final Value<String> rulesetVersion;
  final Value<String> engineVersion;
  final Value<int> rowid;
  const AssessmentsCompanion({
    this.id = const Value.absent(),
    this.patientId = const Value.absent(),
    this.workerId = const Value.absent(),
    this.encounterType = const Value.absent(),
    this.followupId = const Value.absent(),
    this.supersedesId = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.triageJson = const Value.absent(),
    this.band = const Value.absent(),
    this.referralText = const Value.absent(),
    this.createdAtDevice = const Value.absent(),
    this.status = const Value.absent(),
    this.rulesetVersion = const Value.absent(),
    this.engineVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AssessmentsCompanion.insert({
    required String id,
    required String patientId,
    required String workerId,
    this.encounterType = const Value.absent(),
    this.followupId = const Value.absent(),
    this.supersedesId = const Value.absent(),
    required String payloadJson,
    required String triageJson,
    required String band,
    required String referralText,
    required int createdAtDevice,
    required String status,
    required String rulesetVersion,
    this.engineVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       patientId = Value(patientId),
       workerId = Value(workerId),
       payloadJson = Value(payloadJson),
       triageJson = Value(triageJson),
       band = Value(band),
       referralText = Value(referralText),
       createdAtDevice = Value(createdAtDevice),
       status = Value(status),
       rulesetVersion = Value(rulesetVersion);
  static Insertable<AssessmentRow> custom({
    Expression<String>? id,
    Expression<String>? patientId,
    Expression<String>? workerId,
    Expression<String>? encounterType,
    Expression<String>? followupId,
    Expression<String>? supersedesId,
    Expression<String>? payloadJson,
    Expression<String>? triageJson,
    Expression<String>? band,
    Expression<String>? referralText,
    Expression<int>? createdAtDevice,
    Expression<String>? status,
    Expression<String>? rulesetVersion,
    Expression<String>? engineVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (patientId != null) 'patient_id': patientId,
      if (workerId != null) 'worker_id': workerId,
      if (encounterType != null) 'encounter_type': encounterType,
      if (followupId != null) 'followup_id': followupId,
      if (supersedesId != null) 'supersedes_id': supersedesId,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (triageJson != null) 'triage_json': triageJson,
      if (band != null) 'band': band,
      if (referralText != null) 'referral_text': referralText,
      if (createdAtDevice != null) 'created_at_device': createdAtDevice,
      if (status != null) 'status': status,
      if (rulesetVersion != null) 'ruleset_version': rulesetVersion,
      if (engineVersion != null) 'engine_version': engineVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AssessmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? patientId,
    Value<String>? workerId,
    Value<String>? encounterType,
    Value<String?>? followupId,
    Value<String?>? supersedesId,
    Value<String>? payloadJson,
    Value<String>? triageJson,
    Value<String>? band,
    Value<String>? referralText,
    Value<int>? createdAtDevice,
    Value<String>? status,
    Value<String>? rulesetVersion,
    Value<String>? engineVersion,
    Value<int>? rowid,
  }) {
    return AssessmentsCompanion(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      workerId: workerId ?? this.workerId,
      encounterType: encounterType ?? this.encounterType,
      followupId: followupId ?? this.followupId,
      supersedesId: supersedesId ?? this.supersedesId,
      payloadJson: payloadJson ?? this.payloadJson,
      triageJson: triageJson ?? this.triageJson,
      band: band ?? this.band,
      referralText: referralText ?? this.referralText,
      createdAtDevice: createdAtDevice ?? this.createdAtDevice,
      status: status ?? this.status,
      rulesetVersion: rulesetVersion ?? this.rulesetVersion,
      engineVersion: engineVersion ?? this.engineVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (workerId.present) {
      map['worker_id'] = Variable<String>(workerId.value);
    }
    if (encounterType.present) {
      map['encounter_type'] = Variable<String>(encounterType.value);
    }
    if (followupId.present) {
      map['followup_id'] = Variable<String>(followupId.value);
    }
    if (supersedesId.present) {
      map['supersedes_id'] = Variable<String>(supersedesId.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (triageJson.present) {
      map['triage_json'] = Variable<String>(triageJson.value);
    }
    if (band.present) {
      map['band'] = Variable<String>(band.value);
    }
    if (referralText.present) {
      map['referral_text'] = Variable<String>(referralText.value);
    }
    if (createdAtDevice.present) {
      map['created_at_device'] = Variable<int>(createdAtDevice.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (rulesetVersion.present) {
      map['ruleset_version'] = Variable<String>(rulesetVersion.value);
    }
    if (engineVersion.present) {
      map['engine_version'] = Variable<String>(engineVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AssessmentsCompanion(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('workerId: $workerId, ')
          ..write('encounterType: $encounterType, ')
          ..write('followupId: $followupId, ')
          ..write('supersedesId: $supersedesId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('triageJson: $triageJson, ')
          ..write('band: $band, ')
          ..write('referralText: $referralText, ')
          ..write('createdAtDevice: $createdAtDevice, ')
          ..write('status: $status, ')
          ..write('rulesetVersion: $rulesetVersion, ')
          ..write('engineVersion: $engineVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxTable extends Outbox with TableInfo<$OutboxTable, OutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptCountMeta = const VerificationMeta(
    'attemptCount',
  );
  @override
  late final GeneratedColumn<int> attemptCount = GeneratedColumn<int>(
    'attempt_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextAttemptAtMeta = const VerificationMeta(
    'nextAttemptAt',
  );
  @override
  late final GeneratedColumn<int> nextAttemptAt = GeneratedColumn<int>(
    'next_attempt_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('PENDING'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entityType,
    entityId,
    payloadJson,
    attemptCount,
    nextAttemptAt,
    lastError,
    state,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('attempt_count')) {
      context.handle(
        _attemptCountMeta,
        attemptCount.isAcceptableOrUnknown(
          data['attempt_count']!,
          _attemptCountMeta,
        ),
      );
    }
    if (data.containsKey('next_attempt_at')) {
      context.handle(
        _nextAttemptAtMeta,
        nextAttemptAt.isAcceptableOrUnknown(
          data['next_attempt_at']!,
          _nextAttemptAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nextAttemptAtMeta);
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      attemptCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt_count'],
      )!,
      nextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_attempt_at'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }
}

class OutboxRow extends DataClass implements Insertable<OutboxRow> {
  /// Equals the entity id, which makes it the server-side idempotency key.
  final String id;

  /// PATIENT | ASSESSMENT | FOLLOWUP_ACK
  final String entityType;
  final String entityId;
  final String payloadJson;
  final int attemptCount;
  final int nextAttemptAt;
  final String? lastError;

  /// PENDING | IN_FLIGHT | SENT | FAILED_PERMANENT
  final String state;
  const OutboxRow({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.payloadJson,
    required this.attemptCount,
    required this.nextAttemptAt,
    this.lastError,
    required this.state,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['payload_json'] = Variable<String>(payloadJson);
    map['attempt_count'] = Variable<int>(attemptCount);
    map['next_attempt_at'] = Variable<int>(nextAttemptAt);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['state'] = Variable<String>(state);
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      id: Value(id),
      entityType: Value(entityType),
      entityId: Value(entityId),
      payloadJson: Value(payloadJson),
      attemptCount: Value(attemptCount),
      nextAttemptAt: Value(nextAttemptAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      state: Value(state),
    );
  }

  factory OutboxRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxRow(
      id: serializer.fromJson<String>(json['id']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      attemptCount: serializer.fromJson<int>(json['attemptCount']),
      nextAttemptAt: serializer.fromJson<int>(json['nextAttemptAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      state: serializer.fromJson<String>(json['state']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'attemptCount': serializer.toJson<int>(attemptCount),
      'nextAttemptAt': serializer.toJson<int>(nextAttemptAt),
      'lastError': serializer.toJson<String?>(lastError),
      'state': serializer.toJson<String>(state),
    };
  }

  OutboxRow copyWith({
    String? id,
    String? entityType,
    String? entityId,
    String? payloadJson,
    int? attemptCount,
    int? nextAttemptAt,
    Value<String?> lastError = const Value.absent(),
    String? state,
  }) => OutboxRow(
    id: id ?? this.id,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    payloadJson: payloadJson ?? this.payloadJson,
    attemptCount: attemptCount ?? this.attemptCount,
    nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
    lastError: lastError.present ? lastError.value : this.lastError,
    state: state ?? this.state,
  );
  OutboxRow copyWithCompanion(OutboxCompanion data) {
    return OutboxRow(
      id: data.id.present ? data.id.value : this.id,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      attemptCount: data.attemptCount.present
          ? data.attemptCount.value
          : this.attemptCount,
      nextAttemptAt: data.nextAttemptAt.present
          ? data.nextAttemptAt.value
          : this.nextAttemptAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      state: data.state.present ? data.state.value : this.state,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxRow(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('state: $state')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    entityType,
    entityId,
    payloadJson,
    attemptCount,
    nextAttemptAt,
    lastError,
    state,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxRow &&
          other.id == this.id &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.payloadJson == this.payloadJson &&
          other.attemptCount == this.attemptCount &&
          other.nextAttemptAt == this.nextAttemptAt &&
          other.lastError == this.lastError &&
          other.state == this.state);
}

class OutboxCompanion extends UpdateCompanion<OutboxRow> {
  final Value<String> id;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> payloadJson;
  final Value<int> attemptCount;
  final Value<int> nextAttemptAt;
  final Value<String?> lastError;
  final Value<String> state;
  final Value<int> rowid;
  const OutboxCompanion({
    this.id = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.state = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxCompanion.insert({
    required String id,
    required String entityType,
    required String entityId,
    required String payloadJson,
    this.attemptCount = const Value.absent(),
    required int nextAttemptAt,
    this.lastError = const Value.absent(),
    this.state = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       entityType = Value(entityType),
       entityId = Value(entityId),
       payloadJson = Value(payloadJson),
       nextAttemptAt = Value(nextAttemptAt);
  static Insertable<OutboxRow> custom({
    Expression<String>? id,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? payloadJson,
    Expression<int>? attemptCount,
    Expression<int>? nextAttemptAt,
    Expression<String>? lastError,
    Expression<String>? state,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (attemptCount != null) 'attempt_count': attemptCount,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
      if (lastError != null) 'last_error': lastError,
      if (state != null) 'state': state,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxCompanion copyWith({
    Value<String>? id,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<String>? payloadJson,
    Value<int>? attemptCount,
    Value<int>? nextAttemptAt,
    Value<String?>? lastError,
    Value<String>? state,
    Value<int>? rowid,
  }) {
    return OutboxCompanion(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      payloadJson: payloadJson ?? this.payloadJson,
      attemptCount: attemptCount ?? this.attemptCount,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      lastError: lastError ?? this.lastError,
      state: state ?? this.state,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (attemptCount.present) {
      map['attempt_count'] = Variable<int>(attemptCount.value);
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<int>(nextAttemptAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('state: $state, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FollowupsTable extends Followups
    with TableInfo<$FollowupsTable, FollowupRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FollowupsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _patientIdMeta = const VerificationMeta(
    'patientId',
  );
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
    'patient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceAssessmentIdMeta =
      const VerificationMeta('sourceAssessmentId');
  @override
  late final GeneratedColumn<String> sourceAssessmentId =
      GeneratedColumn<String>(
        'source_assessment_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<String> priority = GeneratedColumn<String>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('NORMAL'),
  );
  static const VerificationMeta _instructionMeta = const VerificationMeta(
    'instruction',
  );
  @override
  late final GeneratedColumn<String> instruction = GeneratedColumn<String>(
    'instruction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueByMeta = const VerificationMeta('dueBy');
  @override
  late final GeneratedColumn<int> dueBy = GeneratedColumn<int>(
    'due_by',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('NEW'),
  );
  static const VerificationMeta _completedByAssessmentIdMeta =
      const VerificationMeta('completedByAssessmentId');
  @override
  late final GeneratedColumn<String> completedByAssessmentId =
      GeneratedColumn<String>(
        'completed_by_assessment_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    patientId,
    sourceAssessmentId,
    priority,
    instruction,
    dueBy,
    status,
    completedByAssessmentId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'followups';
  @override
  VerificationContext validateIntegrity(
    Insertable<FollowupRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('patient_id')) {
      context.handle(
        _patientIdMeta,
        patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('source_assessment_id')) {
      context.handle(
        _sourceAssessmentIdMeta,
        sourceAssessmentId.isAcceptableOrUnknown(
          data['source_assessment_id']!,
          _sourceAssessmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceAssessmentIdMeta);
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    }
    if (data.containsKey('instruction')) {
      context.handle(
        _instructionMeta,
        instruction.isAcceptableOrUnknown(
          data['instruction']!,
          _instructionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_instructionMeta);
    }
    if (data.containsKey('due_by')) {
      context.handle(
        _dueByMeta,
        dueBy.isAcceptableOrUnknown(data['due_by']!, _dueByMeta),
      );
    } else if (isInserting) {
      context.missing(_dueByMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('completed_by_assessment_id')) {
      context.handle(
        _completedByAssessmentIdMeta,
        completedByAssessmentId.isAcceptableOrUnknown(
          data['completed_by_assessment_id']!,
          _completedByAssessmentIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FollowupRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FollowupRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      patientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_id'],
      )!,
      sourceAssessmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_assessment_id'],
      )!,
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}priority'],
      )!,
      instruction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}instruction'],
      )!,
      dueBy: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_by'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      completedByAssessmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}completed_by_assessment_id'],
      ),
    );
  }

  @override
  $FollowupsTable createAlias(String alias) {
    return $FollowupsTable(attachedDatabase, alias);
  }
}

class FollowupRow extends DataClass implements Insertable<FollowupRow> {
  final String id;
  final String patientId;
  final String sourceAssessmentId;

  /// HIGH | NORMAL
  final String priority;
  final String instruction;
  final int dueBy;

  /// NEW | ACKNOWLEDGED | COMPLETED
  final String status;
  final String? completedByAssessmentId;
  const FollowupRow({
    required this.id,
    required this.patientId,
    required this.sourceAssessmentId,
    required this.priority,
    required this.instruction,
    required this.dueBy,
    required this.status,
    this.completedByAssessmentId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['patient_id'] = Variable<String>(patientId);
    map['source_assessment_id'] = Variable<String>(sourceAssessmentId);
    map['priority'] = Variable<String>(priority);
    map['instruction'] = Variable<String>(instruction);
    map['due_by'] = Variable<int>(dueBy);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || completedByAssessmentId != null) {
      map['completed_by_assessment_id'] = Variable<String>(
        completedByAssessmentId,
      );
    }
    return map;
  }

  FollowupsCompanion toCompanion(bool nullToAbsent) {
    return FollowupsCompanion(
      id: Value(id),
      patientId: Value(patientId),
      sourceAssessmentId: Value(sourceAssessmentId),
      priority: Value(priority),
      instruction: Value(instruction),
      dueBy: Value(dueBy),
      status: Value(status),
      completedByAssessmentId: completedByAssessmentId == null && nullToAbsent
          ? const Value.absent()
          : Value(completedByAssessmentId),
    );
  }

  factory FollowupRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FollowupRow(
      id: serializer.fromJson<String>(json['id']),
      patientId: serializer.fromJson<String>(json['patientId']),
      sourceAssessmentId: serializer.fromJson<String>(
        json['sourceAssessmentId'],
      ),
      priority: serializer.fromJson<String>(json['priority']),
      instruction: serializer.fromJson<String>(json['instruction']),
      dueBy: serializer.fromJson<int>(json['dueBy']),
      status: serializer.fromJson<String>(json['status']),
      completedByAssessmentId: serializer.fromJson<String?>(
        json['completedByAssessmentId'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'patientId': serializer.toJson<String>(patientId),
      'sourceAssessmentId': serializer.toJson<String>(sourceAssessmentId),
      'priority': serializer.toJson<String>(priority),
      'instruction': serializer.toJson<String>(instruction),
      'dueBy': serializer.toJson<int>(dueBy),
      'status': serializer.toJson<String>(status),
      'completedByAssessmentId': serializer.toJson<String?>(
        completedByAssessmentId,
      ),
    };
  }

  FollowupRow copyWith({
    String? id,
    String? patientId,
    String? sourceAssessmentId,
    String? priority,
    String? instruction,
    int? dueBy,
    String? status,
    Value<String?> completedByAssessmentId = const Value.absent(),
  }) => FollowupRow(
    id: id ?? this.id,
    patientId: patientId ?? this.patientId,
    sourceAssessmentId: sourceAssessmentId ?? this.sourceAssessmentId,
    priority: priority ?? this.priority,
    instruction: instruction ?? this.instruction,
    dueBy: dueBy ?? this.dueBy,
    status: status ?? this.status,
    completedByAssessmentId: completedByAssessmentId.present
        ? completedByAssessmentId.value
        : this.completedByAssessmentId,
  );
  FollowupRow copyWithCompanion(FollowupsCompanion data) {
    return FollowupRow(
      id: data.id.present ? data.id.value : this.id,
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      sourceAssessmentId: data.sourceAssessmentId.present
          ? data.sourceAssessmentId.value
          : this.sourceAssessmentId,
      priority: data.priority.present ? data.priority.value : this.priority,
      instruction: data.instruction.present
          ? data.instruction.value
          : this.instruction,
      dueBy: data.dueBy.present ? data.dueBy.value : this.dueBy,
      status: data.status.present ? data.status.value : this.status,
      completedByAssessmentId: data.completedByAssessmentId.present
          ? data.completedByAssessmentId.value
          : this.completedByAssessmentId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FollowupRow(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('sourceAssessmentId: $sourceAssessmentId, ')
          ..write('priority: $priority, ')
          ..write('instruction: $instruction, ')
          ..write('dueBy: $dueBy, ')
          ..write('status: $status, ')
          ..write('completedByAssessmentId: $completedByAssessmentId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    patientId,
    sourceAssessmentId,
    priority,
    instruction,
    dueBy,
    status,
    completedByAssessmentId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FollowupRow &&
          other.id == this.id &&
          other.patientId == this.patientId &&
          other.sourceAssessmentId == this.sourceAssessmentId &&
          other.priority == this.priority &&
          other.instruction == this.instruction &&
          other.dueBy == this.dueBy &&
          other.status == this.status &&
          other.completedByAssessmentId == this.completedByAssessmentId);
}

class FollowupsCompanion extends UpdateCompanion<FollowupRow> {
  final Value<String> id;
  final Value<String> patientId;
  final Value<String> sourceAssessmentId;
  final Value<String> priority;
  final Value<String> instruction;
  final Value<int> dueBy;
  final Value<String> status;
  final Value<String?> completedByAssessmentId;
  final Value<int> rowid;
  const FollowupsCompanion({
    this.id = const Value.absent(),
    this.patientId = const Value.absent(),
    this.sourceAssessmentId = const Value.absent(),
    this.priority = const Value.absent(),
    this.instruction = const Value.absent(),
    this.dueBy = const Value.absent(),
    this.status = const Value.absent(),
    this.completedByAssessmentId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FollowupsCompanion.insert({
    required String id,
    required String patientId,
    required String sourceAssessmentId,
    this.priority = const Value.absent(),
    required String instruction,
    required int dueBy,
    this.status = const Value.absent(),
    this.completedByAssessmentId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       patientId = Value(patientId),
       sourceAssessmentId = Value(sourceAssessmentId),
       instruction = Value(instruction),
       dueBy = Value(dueBy);
  static Insertable<FollowupRow> custom({
    Expression<String>? id,
    Expression<String>? patientId,
    Expression<String>? sourceAssessmentId,
    Expression<String>? priority,
    Expression<String>? instruction,
    Expression<int>? dueBy,
    Expression<String>? status,
    Expression<String>? completedByAssessmentId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (patientId != null) 'patient_id': patientId,
      if (sourceAssessmentId != null)
        'source_assessment_id': sourceAssessmentId,
      if (priority != null) 'priority': priority,
      if (instruction != null) 'instruction': instruction,
      if (dueBy != null) 'due_by': dueBy,
      if (status != null) 'status': status,
      if (completedByAssessmentId != null)
        'completed_by_assessment_id': completedByAssessmentId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FollowupsCompanion copyWith({
    Value<String>? id,
    Value<String>? patientId,
    Value<String>? sourceAssessmentId,
    Value<String>? priority,
    Value<String>? instruction,
    Value<int>? dueBy,
    Value<String>? status,
    Value<String?>? completedByAssessmentId,
    Value<int>? rowid,
  }) {
    return FollowupsCompanion(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      sourceAssessmentId: sourceAssessmentId ?? this.sourceAssessmentId,
      priority: priority ?? this.priority,
      instruction: instruction ?? this.instruction,
      dueBy: dueBy ?? this.dueBy,
      status: status ?? this.status,
      completedByAssessmentId:
          completedByAssessmentId ?? this.completedByAssessmentId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (sourceAssessmentId.present) {
      map['source_assessment_id'] = Variable<String>(sourceAssessmentId.value);
    }
    if (priority.present) {
      map['priority'] = Variable<String>(priority.value);
    }
    if (instruction.present) {
      map['instruction'] = Variable<String>(instruction.value);
    }
    if (dueBy.present) {
      map['due_by'] = Variable<int>(dueBy.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (completedByAssessmentId.present) {
      map['completed_by_assessment_id'] = Variable<String>(
        completedByAssessmentId.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FollowupsCompanion(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('sourceAssessmentId: $sourceAssessmentId, ')
          ..write('priority: $priority, ')
          ..write('instruction: $instruction, ')
          ..write('dueBy: $dueBy, ')
          ..write('status: $status, ')
          ..write('completedByAssessmentId: $completedByAssessmentId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncStateEntriesTable extends SyncStateEntries
    with TableInfo<$SyncStateEntriesTable, SyncStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SyncStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SyncStateEntriesTable createAlias(String alias) {
    return $SyncStateEntriesTable(attachedDatabase, alias);
  }
}

class SyncStateRow extends DataClass implements Insertable<SyncStateRow> {
  /// "pull_cursor", "last_success_at", "clock_skew_ms", ...
  final String key;
  final String value;
  const SyncStateRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SyncStateEntriesCompanion toCompanion(bool nullToAbsent) {
    return SyncStateEntriesCompanion(key: Value(key), value: Value(value));
  }

  factory SyncStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SyncStateRow copyWith({String? key, String? value}) =>
      SyncStateRow(key: key ?? this.key, value: value ?? this.value);
  SyncStateRow copyWithCompanion(SyncStateEntriesCompanion data) {
    return SyncStateRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SyncStateEntriesCompanion extends UpdateCompanion<SyncStateRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SyncStateEntriesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStateEntriesCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SyncStateRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncStateEntriesCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SyncStateEntriesCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateEntriesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReferralTicketsTable extends ReferralTickets
    with TableInfo<$ReferralTicketsTable, TicketRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReferralTicketsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shortCodeMeta = const VerificationMeta(
    'shortCode',
  );
  @override
  late final GeneratedColumn<String> shortCode = GeneratedColumn<String>(
    'short_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _assessmentIdMeta = const VerificationMeta(
    'assessmentId',
  );
  @override
  late final GeneratedColumn<String> assessmentId = GeneratedColumn<String>(
    'assessment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _patientIdMeta = const VerificationMeta(
    'patientId',
  );
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
    'patient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bandMeta = const VerificationMeta('band');
  @override
  late final GeneratedColumn<String> band = GeneratedColumn<String>(
    'band',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _issuedAtMeta = const VerificationMeta(
    'issuedAt',
  );
  @override
  late final GeneratedColumn<int> issuedAt = GeneratedColumn<int>(
    'issued_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _patientLocalCodeMeta = const VerificationMeta(
    'patientLocalCode',
  );
  @override
  late final GeneratedColumn<String> patientLocalCode = GeneratedColumn<String>(
    'patient_local_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ageMonthsMeta = const VerificationMeta(
    'ageMonths',
  );
  @override
  late final GeneratedColumn<int> ageMonths = GeneratedColumn<int>(
    'age_months',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sexMeta = const VerificationMeta('sex');
  @override
  late final GeneratedColumn<String> sex = GeneratedColumn<String>(
    'sex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('UNKNOWN'),
  );
  static const VerificationMeta _primaryRuleIdMeta = const VerificationMeta(
    'primaryRuleId',
  );
  @override
  late final GeneratedColumn<String> primaryRuleId = GeneratedColumn<String>(
    'primary_rule_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ISSUED'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    shortCode,
    assessmentId,
    patientId,
    band,
    issuedAt,
    patientLocalCode,
    ageMonths,
    sex,
    primaryRuleId,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'referral_tickets';
  @override
  VerificationContext validateIntegrity(
    Insertable<TicketRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('short_code')) {
      context.handle(
        _shortCodeMeta,
        shortCode.isAcceptableOrUnknown(data['short_code']!, _shortCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_shortCodeMeta);
    }
    if (data.containsKey('assessment_id')) {
      context.handle(
        _assessmentIdMeta,
        assessmentId.isAcceptableOrUnknown(
          data['assessment_id']!,
          _assessmentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_assessmentIdMeta);
    }
    if (data.containsKey('patient_id')) {
      context.handle(
        _patientIdMeta,
        patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('band')) {
      context.handle(
        _bandMeta,
        band.isAcceptableOrUnknown(data['band']!, _bandMeta),
      );
    } else if (isInserting) {
      context.missing(_bandMeta);
    }
    if (data.containsKey('issued_at')) {
      context.handle(
        _issuedAtMeta,
        issuedAt.isAcceptableOrUnknown(data['issued_at']!, _issuedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_issuedAtMeta);
    }
    if (data.containsKey('patient_local_code')) {
      context.handle(
        _patientLocalCodeMeta,
        patientLocalCode.isAcceptableOrUnknown(
          data['patient_local_code']!,
          _patientLocalCodeMeta,
        ),
      );
    }
    if (data.containsKey('age_months')) {
      context.handle(
        _ageMonthsMeta,
        ageMonths.isAcceptableOrUnknown(data['age_months']!, _ageMonthsMeta),
      );
    }
    if (data.containsKey('sex')) {
      context.handle(
        _sexMeta,
        sex.isAcceptableOrUnknown(data['sex']!, _sexMeta),
      );
    }
    if (data.containsKey('primary_rule_id')) {
      context.handle(
        _primaryRuleIdMeta,
        primaryRuleId.isAcceptableOrUnknown(
          data['primary_rule_id']!,
          _primaryRuleIdMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TicketRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TicketRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      shortCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}short_code'],
      )!,
      assessmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}assessment_id'],
      )!,
      patientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_id'],
      )!,
      band: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}band'],
      )!,
      issuedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}issued_at'],
      )!,
      patientLocalCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_local_code'],
      ),
      ageMonths: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}age_months'],
      ),
      sex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sex'],
      )!,
      primaryRuleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}primary_rule_id'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
    );
  }

  @override
  $ReferralTicketsTable createAlias(String alias) {
    return $ReferralTicketsTable(attachedDatabase, alias);
  }
}

class TicketRow extends DataClass implements Insertable<TicketRow> {
  final String id;

  /// Human-readable, checksummed, unique per device.
  final String shortCode;
  final String assessmentId;
  final String patientId;
  final String band;
  final int issuedAt;
  final String? patientLocalCode;
  final int? ageMonths;
  final String sex;
  final String? primaryRuleId;

  /// ISSUED | PRESENTED | SEEN | CLOSED
  final String status;
  const TicketRow({
    required this.id,
    required this.shortCode,
    required this.assessmentId,
    required this.patientId,
    required this.band,
    required this.issuedAt,
    this.patientLocalCode,
    this.ageMonths,
    required this.sex,
    this.primaryRuleId,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['short_code'] = Variable<String>(shortCode);
    map['assessment_id'] = Variable<String>(assessmentId);
    map['patient_id'] = Variable<String>(patientId);
    map['band'] = Variable<String>(band);
    map['issued_at'] = Variable<int>(issuedAt);
    if (!nullToAbsent || patientLocalCode != null) {
      map['patient_local_code'] = Variable<String>(patientLocalCode);
    }
    if (!nullToAbsent || ageMonths != null) {
      map['age_months'] = Variable<int>(ageMonths);
    }
    map['sex'] = Variable<String>(sex);
    if (!nullToAbsent || primaryRuleId != null) {
      map['primary_rule_id'] = Variable<String>(primaryRuleId);
    }
    map['status'] = Variable<String>(status);
    return map;
  }

  ReferralTicketsCompanion toCompanion(bool nullToAbsent) {
    return ReferralTicketsCompanion(
      id: Value(id),
      shortCode: Value(shortCode),
      assessmentId: Value(assessmentId),
      patientId: Value(patientId),
      band: Value(band),
      issuedAt: Value(issuedAt),
      patientLocalCode: patientLocalCode == null && nullToAbsent
          ? const Value.absent()
          : Value(patientLocalCode),
      ageMonths: ageMonths == null && nullToAbsent
          ? const Value.absent()
          : Value(ageMonths),
      sex: Value(sex),
      primaryRuleId: primaryRuleId == null && nullToAbsent
          ? const Value.absent()
          : Value(primaryRuleId),
      status: Value(status),
    );
  }

  factory TicketRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TicketRow(
      id: serializer.fromJson<String>(json['id']),
      shortCode: serializer.fromJson<String>(json['shortCode']),
      assessmentId: serializer.fromJson<String>(json['assessmentId']),
      patientId: serializer.fromJson<String>(json['patientId']),
      band: serializer.fromJson<String>(json['band']),
      issuedAt: serializer.fromJson<int>(json['issuedAt']),
      patientLocalCode: serializer.fromJson<String?>(json['patientLocalCode']),
      ageMonths: serializer.fromJson<int?>(json['ageMonths']),
      sex: serializer.fromJson<String>(json['sex']),
      primaryRuleId: serializer.fromJson<String?>(json['primaryRuleId']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'shortCode': serializer.toJson<String>(shortCode),
      'assessmentId': serializer.toJson<String>(assessmentId),
      'patientId': serializer.toJson<String>(patientId),
      'band': serializer.toJson<String>(band),
      'issuedAt': serializer.toJson<int>(issuedAt),
      'patientLocalCode': serializer.toJson<String?>(patientLocalCode),
      'ageMonths': serializer.toJson<int?>(ageMonths),
      'sex': serializer.toJson<String>(sex),
      'primaryRuleId': serializer.toJson<String?>(primaryRuleId),
      'status': serializer.toJson<String>(status),
    };
  }

  TicketRow copyWith({
    String? id,
    String? shortCode,
    String? assessmentId,
    String? patientId,
    String? band,
    int? issuedAt,
    Value<String?> patientLocalCode = const Value.absent(),
    Value<int?> ageMonths = const Value.absent(),
    String? sex,
    Value<String?> primaryRuleId = const Value.absent(),
    String? status,
  }) => TicketRow(
    id: id ?? this.id,
    shortCode: shortCode ?? this.shortCode,
    assessmentId: assessmentId ?? this.assessmentId,
    patientId: patientId ?? this.patientId,
    band: band ?? this.band,
    issuedAt: issuedAt ?? this.issuedAt,
    patientLocalCode: patientLocalCode.present
        ? patientLocalCode.value
        : this.patientLocalCode,
    ageMonths: ageMonths.present ? ageMonths.value : this.ageMonths,
    sex: sex ?? this.sex,
    primaryRuleId: primaryRuleId.present
        ? primaryRuleId.value
        : this.primaryRuleId,
    status: status ?? this.status,
  );
  TicketRow copyWithCompanion(ReferralTicketsCompanion data) {
    return TicketRow(
      id: data.id.present ? data.id.value : this.id,
      shortCode: data.shortCode.present ? data.shortCode.value : this.shortCode,
      assessmentId: data.assessmentId.present
          ? data.assessmentId.value
          : this.assessmentId,
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      band: data.band.present ? data.band.value : this.band,
      issuedAt: data.issuedAt.present ? data.issuedAt.value : this.issuedAt,
      patientLocalCode: data.patientLocalCode.present
          ? data.patientLocalCode.value
          : this.patientLocalCode,
      ageMonths: data.ageMonths.present ? data.ageMonths.value : this.ageMonths,
      sex: data.sex.present ? data.sex.value : this.sex,
      primaryRuleId: data.primaryRuleId.present
          ? data.primaryRuleId.value
          : this.primaryRuleId,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TicketRow(')
          ..write('id: $id, ')
          ..write('shortCode: $shortCode, ')
          ..write('assessmentId: $assessmentId, ')
          ..write('patientId: $patientId, ')
          ..write('band: $band, ')
          ..write('issuedAt: $issuedAt, ')
          ..write('patientLocalCode: $patientLocalCode, ')
          ..write('ageMonths: $ageMonths, ')
          ..write('sex: $sex, ')
          ..write('primaryRuleId: $primaryRuleId, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    shortCode,
    assessmentId,
    patientId,
    band,
    issuedAt,
    patientLocalCode,
    ageMonths,
    sex,
    primaryRuleId,
    status,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TicketRow &&
          other.id == this.id &&
          other.shortCode == this.shortCode &&
          other.assessmentId == this.assessmentId &&
          other.patientId == this.patientId &&
          other.band == this.band &&
          other.issuedAt == this.issuedAt &&
          other.patientLocalCode == this.patientLocalCode &&
          other.ageMonths == this.ageMonths &&
          other.sex == this.sex &&
          other.primaryRuleId == this.primaryRuleId &&
          other.status == this.status);
}

class ReferralTicketsCompanion extends UpdateCompanion<TicketRow> {
  final Value<String> id;
  final Value<String> shortCode;
  final Value<String> assessmentId;
  final Value<String> patientId;
  final Value<String> band;
  final Value<int> issuedAt;
  final Value<String?> patientLocalCode;
  final Value<int?> ageMonths;
  final Value<String> sex;
  final Value<String?> primaryRuleId;
  final Value<String> status;
  final Value<int> rowid;
  const ReferralTicketsCompanion({
    this.id = const Value.absent(),
    this.shortCode = const Value.absent(),
    this.assessmentId = const Value.absent(),
    this.patientId = const Value.absent(),
    this.band = const Value.absent(),
    this.issuedAt = const Value.absent(),
    this.patientLocalCode = const Value.absent(),
    this.ageMonths = const Value.absent(),
    this.sex = const Value.absent(),
    this.primaryRuleId = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReferralTicketsCompanion.insert({
    required String id,
    required String shortCode,
    required String assessmentId,
    required String patientId,
    required String band,
    required int issuedAt,
    this.patientLocalCode = const Value.absent(),
    this.ageMonths = const Value.absent(),
    this.sex = const Value.absent(),
    this.primaryRuleId = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       shortCode = Value(shortCode),
       assessmentId = Value(assessmentId),
       patientId = Value(patientId),
       band = Value(band),
       issuedAt = Value(issuedAt);
  static Insertable<TicketRow> custom({
    Expression<String>? id,
    Expression<String>? shortCode,
    Expression<String>? assessmentId,
    Expression<String>? patientId,
    Expression<String>? band,
    Expression<int>? issuedAt,
    Expression<String>? patientLocalCode,
    Expression<int>? ageMonths,
    Expression<String>? sex,
    Expression<String>? primaryRuleId,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (shortCode != null) 'short_code': shortCode,
      if (assessmentId != null) 'assessment_id': assessmentId,
      if (patientId != null) 'patient_id': patientId,
      if (band != null) 'band': band,
      if (issuedAt != null) 'issued_at': issuedAt,
      if (patientLocalCode != null) 'patient_local_code': patientLocalCode,
      if (ageMonths != null) 'age_months': ageMonths,
      if (sex != null) 'sex': sex,
      if (primaryRuleId != null) 'primary_rule_id': primaryRuleId,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReferralTicketsCompanion copyWith({
    Value<String>? id,
    Value<String>? shortCode,
    Value<String>? assessmentId,
    Value<String>? patientId,
    Value<String>? band,
    Value<int>? issuedAt,
    Value<String?>? patientLocalCode,
    Value<int?>? ageMonths,
    Value<String>? sex,
    Value<String?>? primaryRuleId,
    Value<String>? status,
    Value<int>? rowid,
  }) {
    return ReferralTicketsCompanion(
      id: id ?? this.id,
      shortCode: shortCode ?? this.shortCode,
      assessmentId: assessmentId ?? this.assessmentId,
      patientId: patientId ?? this.patientId,
      band: band ?? this.band,
      issuedAt: issuedAt ?? this.issuedAt,
      patientLocalCode: patientLocalCode ?? this.patientLocalCode,
      ageMonths: ageMonths ?? this.ageMonths,
      sex: sex ?? this.sex,
      primaryRuleId: primaryRuleId ?? this.primaryRuleId,
      status: status ?? this.status,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (shortCode.present) {
      map['short_code'] = Variable<String>(shortCode.value);
    }
    if (assessmentId.present) {
      map['assessment_id'] = Variable<String>(assessmentId.value);
    }
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (band.present) {
      map['band'] = Variable<String>(band.value);
    }
    if (issuedAt.present) {
      map['issued_at'] = Variable<int>(issuedAt.value);
    }
    if (patientLocalCode.present) {
      map['patient_local_code'] = Variable<String>(patientLocalCode.value);
    }
    if (ageMonths.present) {
      map['age_months'] = Variable<int>(ageMonths.value);
    }
    if (sex.present) {
      map['sex'] = Variable<String>(sex.value);
    }
    if (primaryRuleId.present) {
      map['primary_rule_id'] = Variable<String>(primaryRuleId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReferralTicketsCompanion(')
          ..write('id: $id, ')
          ..write('shortCode: $shortCode, ')
          ..write('assessmentId: $assessmentId, ')
          ..write('patientId: $patientId, ')
          ..write('band: $band, ')
          ..write('issuedAt: $issuedAt, ')
          ..write('patientLocalCode: $patientLocalCode, ')
          ..write('ageMonths: $ageMonths, ')
          ..write('sex: $sex, ')
          ..write('primaryRuleId: $primaryRuleId, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$SetuDatabase extends GeneratedDatabase {
  _$SetuDatabase(QueryExecutor e) : super(e);
  $SetuDatabaseManager get managers => $SetuDatabaseManager(this);
  late final $PatientsTable patients = $PatientsTable(this);
  late final $AssessmentsTable assessments = $AssessmentsTable(this);
  late final $OutboxTable outbox = $OutboxTable(this);
  late final $FollowupsTable followups = $FollowupsTable(this);
  late final $SyncStateEntriesTable syncStateEntries = $SyncStateEntriesTable(
    this,
  );
  late final $ReferralTicketsTable referralTickets = $ReferralTicketsTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    patients,
    assessments,
    outbox,
    followups,
    syncStateEntries,
    referralTickets,
  ];
}

typedef $$PatientsTableCreateCompanionBuilder =
    PatientsCompanion Function({
      required String id,
      required String localCode,
      Value<String?> name,
      required int ageMonths,
      Value<bool> ageIsEstimated,
      required String sex,
      Value<String?> village,
      Value<String?> caregiverContact,
      Value<String?> abhaId,
      Value<int?> abhaConsentAt,
      required int createdAt,
      required int updatedAt,
      Value<String?> serverId,
      Value<String> syncState,
      Value<int> rowid,
    });
typedef $$PatientsTableUpdateCompanionBuilder =
    PatientsCompanion Function({
      Value<String> id,
      Value<String> localCode,
      Value<String?> name,
      Value<int> ageMonths,
      Value<bool> ageIsEstimated,
      Value<String> sex,
      Value<String?> village,
      Value<String?> caregiverContact,
      Value<String?> abhaId,
      Value<int?> abhaConsentAt,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<String?> serverId,
      Value<String> syncState,
      Value<int> rowid,
    });

class $$PatientsTableFilterComposer
    extends Composer<_$SetuDatabase, $PatientsTable> {
  $$PatientsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localCode => $composableBuilder(
    column: $table.localCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ageMonths => $composableBuilder(
    column: $table.ageMonths,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ageIsEstimated => $composableBuilder(
    column: $table.ageIsEstimated,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sex => $composableBuilder(
    column: $table.sex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get village => $composableBuilder(
    column: $table.village,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get caregiverContact => $composableBuilder(
    column: $table.caregiverContact,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get abhaId => $composableBuilder(
    column: $table.abhaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get abhaConsentAt => $composableBuilder(
    column: $table.abhaConsentAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PatientsTableOrderingComposer
    extends Composer<_$SetuDatabase, $PatientsTable> {
  $$PatientsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localCode => $composableBuilder(
    column: $table.localCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ageMonths => $composableBuilder(
    column: $table.ageMonths,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ageIsEstimated => $composableBuilder(
    column: $table.ageIsEstimated,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sex => $composableBuilder(
    column: $table.sex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get village => $composableBuilder(
    column: $table.village,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get caregiverContact => $composableBuilder(
    column: $table.caregiverContact,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get abhaId => $composableBuilder(
    column: $table.abhaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get abhaConsentAt => $composableBuilder(
    column: $table.abhaConsentAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PatientsTableAnnotationComposer
    extends Composer<_$SetuDatabase, $PatientsTable> {
  $$PatientsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get localCode =>
      $composableBuilder(column: $table.localCode, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get ageMonths =>
      $composableBuilder(column: $table.ageMonths, builder: (column) => column);

  GeneratedColumn<bool> get ageIsEstimated => $composableBuilder(
    column: $table.ageIsEstimated,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sex =>
      $composableBuilder(column: $table.sex, builder: (column) => column);

  GeneratedColumn<String> get village =>
      $composableBuilder(column: $table.village, builder: (column) => column);

  GeneratedColumn<String> get caregiverContact => $composableBuilder(
    column: $table.caregiverContact,
    builder: (column) => column,
  );

  GeneratedColumn<String> get abhaId =>
      $composableBuilder(column: $table.abhaId, builder: (column) => column);

  GeneratedColumn<int> get abhaConsentAt => $composableBuilder(
    column: $table.abhaConsentAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);
}

class $$PatientsTableTableManager
    extends
        RootTableManager<
          _$SetuDatabase,
          $PatientsTable,
          PatientRow,
          $$PatientsTableFilterComposer,
          $$PatientsTableOrderingComposer,
          $$PatientsTableAnnotationComposer,
          $$PatientsTableCreateCompanionBuilder,
          $$PatientsTableUpdateCompanionBuilder,
          (
            PatientRow,
            BaseReferences<_$SetuDatabase, $PatientsTable, PatientRow>,
          ),
          PatientRow,
          PrefetchHooks Function()
        > {
  $$PatientsTableTableManager(_$SetuDatabase db, $PatientsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PatientsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PatientsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PatientsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> localCode = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<int> ageMonths = const Value.absent(),
                Value<bool> ageIsEstimated = const Value.absent(),
                Value<String> sex = const Value.absent(),
                Value<String?> village = const Value.absent(),
                Value<String?> caregiverContact = const Value.absent(),
                Value<String?> abhaId = const Value.absent(),
                Value<int?> abhaConsentAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String?> serverId = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PatientsCompanion(
                id: id,
                localCode: localCode,
                name: name,
                ageMonths: ageMonths,
                ageIsEstimated: ageIsEstimated,
                sex: sex,
                village: village,
                caregiverContact: caregiverContact,
                abhaId: abhaId,
                abhaConsentAt: abhaConsentAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                serverId: serverId,
                syncState: syncState,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String localCode,
                Value<String?> name = const Value.absent(),
                required int ageMonths,
                Value<bool> ageIsEstimated = const Value.absent(),
                required String sex,
                Value<String?> village = const Value.absent(),
                Value<String?> caregiverContact = const Value.absent(),
                Value<String?> abhaId = const Value.absent(),
                Value<int?> abhaConsentAt = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<String?> serverId = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PatientsCompanion.insert(
                id: id,
                localCode: localCode,
                name: name,
                ageMonths: ageMonths,
                ageIsEstimated: ageIsEstimated,
                sex: sex,
                village: village,
                caregiverContact: caregiverContact,
                abhaId: abhaId,
                abhaConsentAt: abhaConsentAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                serverId: serverId,
                syncState: syncState,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PatientsTableProcessedTableManager =
    ProcessedTableManager<
      _$SetuDatabase,
      $PatientsTable,
      PatientRow,
      $$PatientsTableFilterComposer,
      $$PatientsTableOrderingComposer,
      $$PatientsTableAnnotationComposer,
      $$PatientsTableCreateCompanionBuilder,
      $$PatientsTableUpdateCompanionBuilder,
      (PatientRow, BaseReferences<_$SetuDatabase, $PatientsTable, PatientRow>),
      PatientRow,
      PrefetchHooks Function()
    >;
typedef $$AssessmentsTableCreateCompanionBuilder =
    AssessmentsCompanion Function({
      required String id,
      required String patientId,
      required String workerId,
      Value<String> encounterType,
      Value<String?> followupId,
      Value<String?> supersedesId,
      required String payloadJson,
      required String triageJson,
      required String band,
      required String referralText,
      required int createdAtDevice,
      required String status,
      required String rulesetVersion,
      Value<String> engineVersion,
      Value<int> rowid,
    });
typedef $$AssessmentsTableUpdateCompanionBuilder =
    AssessmentsCompanion Function({
      Value<String> id,
      Value<String> patientId,
      Value<String> workerId,
      Value<String> encounterType,
      Value<String?> followupId,
      Value<String?> supersedesId,
      Value<String> payloadJson,
      Value<String> triageJson,
      Value<String> band,
      Value<String> referralText,
      Value<int> createdAtDevice,
      Value<String> status,
      Value<String> rulesetVersion,
      Value<String> engineVersion,
      Value<int> rowid,
    });

class $$AssessmentsTableFilterComposer
    extends Composer<_$SetuDatabase, $AssessmentsTable> {
  $$AssessmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get workerId => $composableBuilder(
    column: $table.workerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get encounterType => $composableBuilder(
    column: $table.encounterType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get followupId => $composableBuilder(
    column: $table.followupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get supersedesId => $composableBuilder(
    column: $table.supersedesId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get triageJson => $composableBuilder(
    column: $table.triageJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get band => $composableBuilder(
    column: $table.band,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get referralText => $composableBuilder(
    column: $table.referralText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtDevice => $composableBuilder(
    column: $table.createdAtDevice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rulesetVersion => $composableBuilder(
    column: $table.rulesetVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get engineVersion => $composableBuilder(
    column: $table.engineVersion,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AssessmentsTableOrderingComposer
    extends Composer<_$SetuDatabase, $AssessmentsTable> {
  $$AssessmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get workerId => $composableBuilder(
    column: $table.workerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get encounterType => $composableBuilder(
    column: $table.encounterType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get followupId => $composableBuilder(
    column: $table.followupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get supersedesId => $composableBuilder(
    column: $table.supersedesId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get triageJson => $composableBuilder(
    column: $table.triageJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get band => $composableBuilder(
    column: $table.band,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get referralText => $composableBuilder(
    column: $table.referralText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtDevice => $composableBuilder(
    column: $table.createdAtDevice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rulesetVersion => $composableBuilder(
    column: $table.rulesetVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get engineVersion => $composableBuilder(
    column: $table.engineVersion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AssessmentsTableAnnotationComposer
    extends Composer<_$SetuDatabase, $AssessmentsTable> {
  $$AssessmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get patientId =>
      $composableBuilder(column: $table.patientId, builder: (column) => column);

  GeneratedColumn<String> get workerId =>
      $composableBuilder(column: $table.workerId, builder: (column) => column);

  GeneratedColumn<String> get encounterType => $composableBuilder(
    column: $table.encounterType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get followupId => $composableBuilder(
    column: $table.followupId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get supersedesId => $composableBuilder(
    column: $table.supersedesId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get triageJson => $composableBuilder(
    column: $table.triageJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get band =>
      $composableBuilder(column: $table.band, builder: (column) => column);

  GeneratedColumn<String> get referralText => $composableBuilder(
    column: $table.referralText,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtDevice => $composableBuilder(
    column: $table.createdAtDevice,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get rulesetVersion => $composableBuilder(
    column: $table.rulesetVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get engineVersion => $composableBuilder(
    column: $table.engineVersion,
    builder: (column) => column,
  );
}

class $$AssessmentsTableTableManager
    extends
        RootTableManager<
          _$SetuDatabase,
          $AssessmentsTable,
          AssessmentRow,
          $$AssessmentsTableFilterComposer,
          $$AssessmentsTableOrderingComposer,
          $$AssessmentsTableAnnotationComposer,
          $$AssessmentsTableCreateCompanionBuilder,
          $$AssessmentsTableUpdateCompanionBuilder,
          (
            AssessmentRow,
            BaseReferences<_$SetuDatabase, $AssessmentsTable, AssessmentRow>,
          ),
          AssessmentRow,
          PrefetchHooks Function()
        > {
  $$AssessmentsTableTableManager(_$SetuDatabase db, $AssessmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AssessmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AssessmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AssessmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> patientId = const Value.absent(),
                Value<String> workerId = const Value.absent(),
                Value<String> encounterType = const Value.absent(),
                Value<String?> followupId = const Value.absent(),
                Value<String?> supersedesId = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<String> triageJson = const Value.absent(),
                Value<String> band = const Value.absent(),
                Value<String> referralText = const Value.absent(),
                Value<int> createdAtDevice = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> rulesetVersion = const Value.absent(),
                Value<String> engineVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AssessmentsCompanion(
                id: id,
                patientId: patientId,
                workerId: workerId,
                encounterType: encounterType,
                followupId: followupId,
                supersedesId: supersedesId,
                payloadJson: payloadJson,
                triageJson: triageJson,
                band: band,
                referralText: referralText,
                createdAtDevice: createdAtDevice,
                status: status,
                rulesetVersion: rulesetVersion,
                engineVersion: engineVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String patientId,
                required String workerId,
                Value<String> encounterType = const Value.absent(),
                Value<String?> followupId = const Value.absent(),
                Value<String?> supersedesId = const Value.absent(),
                required String payloadJson,
                required String triageJson,
                required String band,
                required String referralText,
                required int createdAtDevice,
                required String status,
                required String rulesetVersion,
                Value<String> engineVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AssessmentsCompanion.insert(
                id: id,
                patientId: patientId,
                workerId: workerId,
                encounterType: encounterType,
                followupId: followupId,
                supersedesId: supersedesId,
                payloadJson: payloadJson,
                triageJson: triageJson,
                band: band,
                referralText: referralText,
                createdAtDevice: createdAtDevice,
                status: status,
                rulesetVersion: rulesetVersion,
                engineVersion: engineVersion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AssessmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$SetuDatabase,
      $AssessmentsTable,
      AssessmentRow,
      $$AssessmentsTableFilterComposer,
      $$AssessmentsTableOrderingComposer,
      $$AssessmentsTableAnnotationComposer,
      $$AssessmentsTableCreateCompanionBuilder,
      $$AssessmentsTableUpdateCompanionBuilder,
      (
        AssessmentRow,
        BaseReferences<_$SetuDatabase, $AssessmentsTable, AssessmentRow>,
      ),
      AssessmentRow,
      PrefetchHooks Function()
    >;
typedef $$OutboxTableCreateCompanionBuilder =
    OutboxCompanion Function({
      required String id,
      required String entityType,
      required String entityId,
      required String payloadJson,
      Value<int> attemptCount,
      required int nextAttemptAt,
      Value<String?> lastError,
      Value<String> state,
      Value<int> rowid,
    });
typedef $$OutboxTableUpdateCompanionBuilder =
    OutboxCompanion Function({
      Value<String> id,
      Value<String> entityType,
      Value<String> entityId,
      Value<String> payloadJson,
      Value<int> attemptCount,
      Value<int> nextAttemptAt,
      Value<String?> lastError,
      Value<String> state,
      Value<int> rowid,
    });

class $$OutboxTableFilterComposer
    extends Composer<_$SetuDatabase, $OutboxTable> {
  $$OutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxTableOrderingComposer
    extends Composer<_$SetuDatabase, $OutboxTable> {
  $$OutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxTableAnnotationComposer
    extends Composer<_$SetuDatabase, $OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);
}

class $$OutboxTableTableManager
    extends
        RootTableManager<
          _$SetuDatabase,
          $OutboxTable,
          OutboxRow,
          $$OutboxTableFilterComposer,
          $$OutboxTableOrderingComposer,
          $$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (OutboxRow, BaseReferences<_$SetuDatabase, $OutboxTable, OutboxRow>),
          OutboxRow,
          PrefetchHooks Function()
        > {
  $$OutboxTableTableManager(_$SetuDatabase db, $OutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                Value<int> nextAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxCompanion(
                id: id,
                entityType: entityType,
                entityId: entityId,
                payloadJson: payloadJson,
                attemptCount: attemptCount,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
                state: state,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String entityType,
                required String entityId,
                required String payloadJson,
                Value<int> attemptCount = const Value.absent(),
                required int nextAttemptAt,
                Value<String?> lastError = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxCompanion.insert(
                id: id,
                entityType: entityType,
                entityId: entityId,
                payloadJson: payloadJson,
                attemptCount: attemptCount,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
                state: state,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$SetuDatabase,
      $OutboxTable,
      OutboxRow,
      $$OutboxTableFilterComposer,
      $$OutboxTableOrderingComposer,
      $$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (OutboxRow, BaseReferences<_$SetuDatabase, $OutboxTable, OutboxRow>),
      OutboxRow,
      PrefetchHooks Function()
    >;
typedef $$FollowupsTableCreateCompanionBuilder =
    FollowupsCompanion Function({
      required String id,
      required String patientId,
      required String sourceAssessmentId,
      Value<String> priority,
      required String instruction,
      required int dueBy,
      Value<String> status,
      Value<String?> completedByAssessmentId,
      Value<int> rowid,
    });
typedef $$FollowupsTableUpdateCompanionBuilder =
    FollowupsCompanion Function({
      Value<String> id,
      Value<String> patientId,
      Value<String> sourceAssessmentId,
      Value<String> priority,
      Value<String> instruction,
      Value<int> dueBy,
      Value<String> status,
      Value<String?> completedByAssessmentId,
      Value<int> rowid,
    });

class $$FollowupsTableFilterComposer
    extends Composer<_$SetuDatabase, $FollowupsTable> {
  $$FollowupsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceAssessmentId => $composableBuilder(
    column: $table.sourceAssessmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get instruction => $composableBuilder(
    column: $table.instruction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueBy => $composableBuilder(
    column: $table.dueBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get completedByAssessmentId => $composableBuilder(
    column: $table.completedByAssessmentId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FollowupsTableOrderingComposer
    extends Composer<_$SetuDatabase, $FollowupsTable> {
  $$FollowupsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceAssessmentId => $composableBuilder(
    column: $table.sourceAssessmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get instruction => $composableBuilder(
    column: $table.instruction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueBy => $composableBuilder(
    column: $table.dueBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get completedByAssessmentId => $composableBuilder(
    column: $table.completedByAssessmentId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FollowupsTableAnnotationComposer
    extends Composer<_$SetuDatabase, $FollowupsTable> {
  $$FollowupsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get patientId =>
      $composableBuilder(column: $table.patientId, builder: (column) => column);

  GeneratedColumn<String> get sourceAssessmentId => $composableBuilder(
    column: $table.sourceAssessmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<String> get instruction => $composableBuilder(
    column: $table.instruction,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dueBy =>
      $composableBuilder(column: $table.dueBy, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get completedByAssessmentId => $composableBuilder(
    column: $table.completedByAssessmentId,
    builder: (column) => column,
  );
}

class $$FollowupsTableTableManager
    extends
        RootTableManager<
          _$SetuDatabase,
          $FollowupsTable,
          FollowupRow,
          $$FollowupsTableFilterComposer,
          $$FollowupsTableOrderingComposer,
          $$FollowupsTableAnnotationComposer,
          $$FollowupsTableCreateCompanionBuilder,
          $$FollowupsTableUpdateCompanionBuilder,
          (
            FollowupRow,
            BaseReferences<_$SetuDatabase, $FollowupsTable, FollowupRow>,
          ),
          FollowupRow,
          PrefetchHooks Function()
        > {
  $$FollowupsTableTableManager(_$SetuDatabase db, $FollowupsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FollowupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FollowupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FollowupsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> patientId = const Value.absent(),
                Value<String> sourceAssessmentId = const Value.absent(),
                Value<String> priority = const Value.absent(),
                Value<String> instruction = const Value.absent(),
                Value<int> dueBy = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> completedByAssessmentId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FollowupsCompanion(
                id: id,
                patientId: patientId,
                sourceAssessmentId: sourceAssessmentId,
                priority: priority,
                instruction: instruction,
                dueBy: dueBy,
                status: status,
                completedByAssessmentId: completedByAssessmentId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String patientId,
                required String sourceAssessmentId,
                Value<String> priority = const Value.absent(),
                required String instruction,
                required int dueBy,
                Value<String> status = const Value.absent(),
                Value<String?> completedByAssessmentId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FollowupsCompanion.insert(
                id: id,
                patientId: patientId,
                sourceAssessmentId: sourceAssessmentId,
                priority: priority,
                instruction: instruction,
                dueBy: dueBy,
                status: status,
                completedByAssessmentId: completedByAssessmentId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FollowupsTableProcessedTableManager =
    ProcessedTableManager<
      _$SetuDatabase,
      $FollowupsTable,
      FollowupRow,
      $$FollowupsTableFilterComposer,
      $$FollowupsTableOrderingComposer,
      $$FollowupsTableAnnotationComposer,
      $$FollowupsTableCreateCompanionBuilder,
      $$FollowupsTableUpdateCompanionBuilder,
      (
        FollowupRow,
        BaseReferences<_$SetuDatabase, $FollowupsTable, FollowupRow>,
      ),
      FollowupRow,
      PrefetchHooks Function()
    >;
typedef $$SyncStateEntriesTableCreateCompanionBuilder =
    SyncStateEntriesCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$SyncStateEntriesTableUpdateCompanionBuilder =
    SyncStateEntriesCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$SyncStateEntriesTableFilterComposer
    extends Composer<_$SetuDatabase, $SyncStateEntriesTable> {
  $$SyncStateEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncStateEntriesTableOrderingComposer
    extends Composer<_$SetuDatabase, $SyncStateEntriesTable> {
  $$SyncStateEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncStateEntriesTableAnnotationComposer
    extends Composer<_$SetuDatabase, $SyncStateEntriesTable> {
  $$SyncStateEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SyncStateEntriesTableTableManager
    extends
        RootTableManager<
          _$SetuDatabase,
          $SyncStateEntriesTable,
          SyncStateRow,
          $$SyncStateEntriesTableFilterComposer,
          $$SyncStateEntriesTableOrderingComposer,
          $$SyncStateEntriesTableAnnotationComposer,
          $$SyncStateEntriesTableCreateCompanionBuilder,
          $$SyncStateEntriesTableUpdateCompanionBuilder,
          (
            SyncStateRow,
            BaseReferences<
              _$SetuDatabase,
              $SyncStateEntriesTable,
              SyncStateRow
            >,
          ),
          SyncStateRow,
          PrefetchHooks Function()
        > {
  $$SyncStateEntriesTableTableManager(
    _$SetuDatabase db,
    $SyncStateEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStateEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStateEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStateEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncStateEntriesCompanion(
                key: key,
                value: value,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SyncStateEntriesCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncStateEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$SetuDatabase,
      $SyncStateEntriesTable,
      SyncStateRow,
      $$SyncStateEntriesTableFilterComposer,
      $$SyncStateEntriesTableOrderingComposer,
      $$SyncStateEntriesTableAnnotationComposer,
      $$SyncStateEntriesTableCreateCompanionBuilder,
      $$SyncStateEntriesTableUpdateCompanionBuilder,
      (
        SyncStateRow,
        BaseReferences<_$SetuDatabase, $SyncStateEntriesTable, SyncStateRow>,
      ),
      SyncStateRow,
      PrefetchHooks Function()
    >;
typedef $$ReferralTicketsTableCreateCompanionBuilder =
    ReferralTicketsCompanion Function({
      required String id,
      required String shortCode,
      required String assessmentId,
      required String patientId,
      required String band,
      required int issuedAt,
      Value<String?> patientLocalCode,
      Value<int?> ageMonths,
      Value<String> sex,
      Value<String?> primaryRuleId,
      Value<String> status,
      Value<int> rowid,
    });
typedef $$ReferralTicketsTableUpdateCompanionBuilder =
    ReferralTicketsCompanion Function({
      Value<String> id,
      Value<String> shortCode,
      Value<String> assessmentId,
      Value<String> patientId,
      Value<String> band,
      Value<int> issuedAt,
      Value<String?> patientLocalCode,
      Value<int?> ageMonths,
      Value<String> sex,
      Value<String?> primaryRuleId,
      Value<String> status,
      Value<int> rowid,
    });

class $$ReferralTicketsTableFilterComposer
    extends Composer<_$SetuDatabase, $ReferralTicketsTable> {
  $$ReferralTicketsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shortCode => $composableBuilder(
    column: $table.shortCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get assessmentId => $composableBuilder(
    column: $table.assessmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get band => $composableBuilder(
    column: $table.band,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get issuedAt => $composableBuilder(
    column: $table.issuedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get patientLocalCode => $composableBuilder(
    column: $table.patientLocalCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ageMonths => $composableBuilder(
    column: $table.ageMonths,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sex => $composableBuilder(
    column: $table.sex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get primaryRuleId => $composableBuilder(
    column: $table.primaryRuleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReferralTicketsTableOrderingComposer
    extends Composer<_$SetuDatabase, $ReferralTicketsTable> {
  $$ReferralTicketsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shortCode => $composableBuilder(
    column: $table.shortCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get assessmentId => $composableBuilder(
    column: $table.assessmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get band => $composableBuilder(
    column: $table.band,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get issuedAt => $composableBuilder(
    column: $table.issuedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get patientLocalCode => $composableBuilder(
    column: $table.patientLocalCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ageMonths => $composableBuilder(
    column: $table.ageMonths,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sex => $composableBuilder(
    column: $table.sex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get primaryRuleId => $composableBuilder(
    column: $table.primaryRuleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReferralTicketsTableAnnotationComposer
    extends Composer<_$SetuDatabase, $ReferralTicketsTable> {
  $$ReferralTicketsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get shortCode =>
      $composableBuilder(column: $table.shortCode, builder: (column) => column);

  GeneratedColumn<String> get assessmentId => $composableBuilder(
    column: $table.assessmentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get patientId =>
      $composableBuilder(column: $table.patientId, builder: (column) => column);

  GeneratedColumn<String> get band =>
      $composableBuilder(column: $table.band, builder: (column) => column);

  GeneratedColumn<int> get issuedAt =>
      $composableBuilder(column: $table.issuedAt, builder: (column) => column);

  GeneratedColumn<String> get patientLocalCode => $composableBuilder(
    column: $table.patientLocalCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ageMonths =>
      $composableBuilder(column: $table.ageMonths, builder: (column) => column);

  GeneratedColumn<String> get sex =>
      $composableBuilder(column: $table.sex, builder: (column) => column);

  GeneratedColumn<String> get primaryRuleId => $composableBuilder(
    column: $table.primaryRuleId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);
}

class $$ReferralTicketsTableTableManager
    extends
        RootTableManager<
          _$SetuDatabase,
          $ReferralTicketsTable,
          TicketRow,
          $$ReferralTicketsTableFilterComposer,
          $$ReferralTicketsTableOrderingComposer,
          $$ReferralTicketsTableAnnotationComposer,
          $$ReferralTicketsTableCreateCompanionBuilder,
          $$ReferralTicketsTableUpdateCompanionBuilder,
          (
            TicketRow,
            BaseReferences<_$SetuDatabase, $ReferralTicketsTable, TicketRow>,
          ),
          TicketRow,
          PrefetchHooks Function()
        > {
  $$ReferralTicketsTableTableManager(
    _$SetuDatabase db,
    $ReferralTicketsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReferralTicketsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReferralTicketsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReferralTicketsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> shortCode = const Value.absent(),
                Value<String> assessmentId = const Value.absent(),
                Value<String> patientId = const Value.absent(),
                Value<String> band = const Value.absent(),
                Value<int> issuedAt = const Value.absent(),
                Value<String?> patientLocalCode = const Value.absent(),
                Value<int?> ageMonths = const Value.absent(),
                Value<String> sex = const Value.absent(),
                Value<String?> primaryRuleId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReferralTicketsCompanion(
                id: id,
                shortCode: shortCode,
                assessmentId: assessmentId,
                patientId: patientId,
                band: band,
                issuedAt: issuedAt,
                patientLocalCode: patientLocalCode,
                ageMonths: ageMonths,
                sex: sex,
                primaryRuleId: primaryRuleId,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String shortCode,
                required String assessmentId,
                required String patientId,
                required String band,
                required int issuedAt,
                Value<String?> patientLocalCode = const Value.absent(),
                Value<int?> ageMonths = const Value.absent(),
                Value<String> sex = const Value.absent(),
                Value<String?> primaryRuleId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReferralTicketsCompanion.insert(
                id: id,
                shortCode: shortCode,
                assessmentId: assessmentId,
                patientId: patientId,
                band: band,
                issuedAt: issuedAt,
                patientLocalCode: patientLocalCode,
                ageMonths: ageMonths,
                sex: sex,
                primaryRuleId: primaryRuleId,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReferralTicketsTableProcessedTableManager =
    ProcessedTableManager<
      _$SetuDatabase,
      $ReferralTicketsTable,
      TicketRow,
      $$ReferralTicketsTableFilterComposer,
      $$ReferralTicketsTableOrderingComposer,
      $$ReferralTicketsTableAnnotationComposer,
      $$ReferralTicketsTableCreateCompanionBuilder,
      $$ReferralTicketsTableUpdateCompanionBuilder,
      (
        TicketRow,
        BaseReferences<_$SetuDatabase, $ReferralTicketsTable, TicketRow>,
      ),
      TicketRow,
      PrefetchHooks Function()
    >;

class $SetuDatabaseManager {
  final _$SetuDatabase _db;
  $SetuDatabaseManager(this._db);
  $$PatientsTableTableManager get patients =>
      $$PatientsTableTableManager(_db, _db.patients);
  $$AssessmentsTableTableManager get assessments =>
      $$AssessmentsTableTableManager(_db, _db.assessments);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db, _db.outbox);
  $$FollowupsTableTableManager get followups =>
      $$FollowupsTableTableManager(_db, _db.followups);
  $$SyncStateEntriesTableTableManager get syncStateEntries =>
      $$SyncStateEntriesTableTableManager(_db, _db.syncStateEntries);
  $$ReferralTicketsTableTableManager get referralTickets =>
      $$ReferralTicketsTableTableManager(_db, _db.referralTickets);
}
