// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LocalWalletsTable extends LocalWallets
    with TableInfo<$LocalWalletsTable, LocalWallet> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalWalletsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
      'user_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _cardNumberMeta =
      const VerificationMeta('cardNumber');
  @override
  late final GeneratedColumn<String> cardNumber = GeneratedColumn<String>(
      'card_number', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _cardTypeMeta =
      const VerificationMeta('cardType');
  @override
  late final GeneratedColumn<String> cardType = GeneratedColumn<String>(
      'card_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _currencyMeta =
      const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
      'currency', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _gradientThemeMeta =
      const VerificationMeta('gradientTheme');
  @override
  late final GeneratedColumn<String> gradientTheme = GeneratedColumn<String>(
      'gradient_theme', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _serverBalanceMeta =
      const VerificationMeta('serverBalance');
  @override
  late final GeneratedColumn<double> serverBalance = GeneratedColumn<double>(
      'server_balance', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _provisionalBalanceMeta =
      const VerificationMeta('provisionalBalance');
  @override
  late final GeneratedColumn<double> provisionalBalance =
      GeneratedColumn<double>('provisional_balance', aliasedName, false,
          type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _qrTokenMeta =
      const VerificationMeta('qrToken');
  @override
  late final GeneratedColumn<String> qrToken = GeneratedColumn<String>(
      'qr_token', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        userId,
        name,
        cardNumber,
        cardType,
        currency,
        gradientTheme,
        serverBalance,
        provisionalBalance,
        qrToken,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_wallets';
  @override
  VerificationContext validateIntegrity(Insertable<LocalWallet> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta,
          userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('card_number')) {
      context.handle(
          _cardNumberMeta,
          cardNumber.isAcceptableOrUnknown(
              data['card_number']!, _cardNumberMeta));
    } else if (isInserting) {
      context.missing(_cardNumberMeta);
    }
    if (data.containsKey('card_type')) {
      context.handle(_cardTypeMeta,
          cardType.isAcceptableOrUnknown(data['card_type']!, _cardTypeMeta));
    } else if (isInserting) {
      context.missing(_cardTypeMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta,
          currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('gradient_theme')) {
      context.handle(
          _gradientThemeMeta,
          gradientTheme.isAcceptableOrUnknown(
              data['gradient_theme']!, _gradientThemeMeta));
    } else if (isInserting) {
      context.missing(_gradientThemeMeta);
    }
    if (data.containsKey('server_balance')) {
      context.handle(
          _serverBalanceMeta,
          serverBalance.isAcceptableOrUnknown(
              data['server_balance']!, _serverBalanceMeta));
    } else if (isInserting) {
      context.missing(_serverBalanceMeta);
    }
    if (data.containsKey('provisional_balance')) {
      context.handle(
          _provisionalBalanceMeta,
          provisionalBalance.isAcceptableOrUnknown(
              data['provisional_balance']!, _provisionalBalanceMeta));
    } else if (isInserting) {
      context.missing(_provisionalBalanceMeta);
    }
    if (data.containsKey('qr_token')) {
      context.handle(_qrTokenMeta,
          qrToken.isAcceptableOrUnknown(data['qr_token']!, _qrTokenMeta));
    } else if (isInserting) {
      context.missing(_qrTokenMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalWallet map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalWallet(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      userId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}user_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      cardNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}card_number'])!,
      cardType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}card_type'])!,
      currency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      gradientTheme: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}gradient_theme'])!,
      serverBalance: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}server_balance'])!,
      provisionalBalance: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}provisional_balance'])!,
      qrToken: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}qr_token'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $LocalWalletsTable createAlias(String alias) {
    return $LocalWalletsTable(attachedDatabase, alias);
  }
}

class LocalWallet extends DataClass implements Insertable<LocalWallet> {
  final int id;
  final int userId;
  final String name;
  final String cardNumber;
  final String cardType;
  final String currency;
  final String gradientTheme;
  final double serverBalance;
  final double provisionalBalance;
  final String qrToken;
  final DateTime updatedAt;
  const LocalWallet(
      {required this.id,
      required this.userId,
      required this.name,
      required this.cardNumber,
      required this.cardType,
      required this.currency,
      required this.gradientTheme,
      required this.serverBalance,
      required this.provisionalBalance,
      required this.qrToken,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_id'] = Variable<int>(userId);
    map['name'] = Variable<String>(name);
    map['card_number'] = Variable<String>(cardNumber);
    map['card_type'] = Variable<String>(cardType);
    map['currency'] = Variable<String>(currency);
    map['gradient_theme'] = Variable<String>(gradientTheme);
    map['server_balance'] = Variable<double>(serverBalance);
    map['provisional_balance'] = Variable<double>(provisionalBalance);
    map['qr_token'] = Variable<String>(qrToken);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalWalletsCompanion toCompanion(bool nullToAbsent) {
    return LocalWalletsCompanion(
      id: Value(id),
      userId: Value(userId),
      name: Value(name),
      cardNumber: Value(cardNumber),
      cardType: Value(cardType),
      currency: Value(currency),
      gradientTheme: Value(gradientTheme),
      serverBalance: Value(serverBalance),
      provisionalBalance: Value(provisionalBalance),
      qrToken: Value(qrToken),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalWallet.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalWallet(
      id: serializer.fromJson<int>(json['id']),
      userId: serializer.fromJson<int>(json['userId']),
      name: serializer.fromJson<String>(json['name']),
      cardNumber: serializer.fromJson<String>(json['cardNumber']),
      cardType: serializer.fromJson<String>(json['cardType']),
      currency: serializer.fromJson<String>(json['currency']),
      gradientTheme: serializer.fromJson<String>(json['gradientTheme']),
      serverBalance: serializer.fromJson<double>(json['serverBalance']),
      provisionalBalance:
          serializer.fromJson<double>(json['provisionalBalance']),
      qrToken: serializer.fromJson<String>(json['qrToken']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userId': serializer.toJson<int>(userId),
      'name': serializer.toJson<String>(name),
      'cardNumber': serializer.toJson<String>(cardNumber),
      'cardType': serializer.toJson<String>(cardType),
      'currency': serializer.toJson<String>(currency),
      'gradientTheme': serializer.toJson<String>(gradientTheme),
      'serverBalance': serializer.toJson<double>(serverBalance),
      'provisionalBalance': serializer.toJson<double>(provisionalBalance),
      'qrToken': serializer.toJson<String>(qrToken),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalWallet copyWith(
          {int? id,
          int? userId,
          String? name,
          String? cardNumber,
          String? cardType,
          String? currency,
          String? gradientTheme,
          double? serverBalance,
          double? provisionalBalance,
          String? qrToken,
          DateTime? updatedAt}) =>
      LocalWallet(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        name: name ?? this.name,
        cardNumber: cardNumber ?? this.cardNumber,
        cardType: cardType ?? this.cardType,
        currency: currency ?? this.currency,
        gradientTheme: gradientTheme ?? this.gradientTheme,
        serverBalance: serverBalance ?? this.serverBalance,
        provisionalBalance: provisionalBalance ?? this.provisionalBalance,
        qrToken: qrToken ?? this.qrToken,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  LocalWallet copyWithCompanion(LocalWalletsCompanion data) {
    return LocalWallet(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      name: data.name.present ? data.name.value : this.name,
      cardNumber:
          data.cardNumber.present ? data.cardNumber.value : this.cardNumber,
      cardType: data.cardType.present ? data.cardType.value : this.cardType,
      currency: data.currency.present ? data.currency.value : this.currency,
      gradientTheme: data.gradientTheme.present
          ? data.gradientTheme.value
          : this.gradientTheme,
      serverBalance: data.serverBalance.present
          ? data.serverBalance.value
          : this.serverBalance,
      provisionalBalance: data.provisionalBalance.present
          ? data.provisionalBalance.value
          : this.provisionalBalance,
      qrToken: data.qrToken.present ? data.qrToken.value : this.qrToken,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalWallet(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('name: $name, ')
          ..write('cardNumber: $cardNumber, ')
          ..write('cardType: $cardType, ')
          ..write('currency: $currency, ')
          ..write('gradientTheme: $gradientTheme, ')
          ..write('serverBalance: $serverBalance, ')
          ..write('provisionalBalance: $provisionalBalance, ')
          ..write('qrToken: $qrToken, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      userId,
      name,
      cardNumber,
      cardType,
      currency,
      gradientTheme,
      serverBalance,
      provisionalBalance,
      qrToken,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalWallet &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.name == this.name &&
          other.cardNumber == this.cardNumber &&
          other.cardType == this.cardType &&
          other.currency == this.currency &&
          other.gradientTheme == this.gradientTheme &&
          other.serverBalance == this.serverBalance &&
          other.provisionalBalance == this.provisionalBalance &&
          other.qrToken == this.qrToken &&
          other.updatedAt == this.updatedAt);
}

class LocalWalletsCompanion extends UpdateCompanion<LocalWallet> {
  final Value<int> id;
  final Value<int> userId;
  final Value<String> name;
  final Value<String> cardNumber;
  final Value<String> cardType;
  final Value<String> currency;
  final Value<String> gradientTheme;
  final Value<double> serverBalance;
  final Value<double> provisionalBalance;
  final Value<String> qrToken;
  final Value<DateTime> updatedAt;
  const LocalWalletsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.name = const Value.absent(),
    this.cardNumber = const Value.absent(),
    this.cardType = const Value.absent(),
    this.currency = const Value.absent(),
    this.gradientTheme = const Value.absent(),
    this.serverBalance = const Value.absent(),
    this.provisionalBalance = const Value.absent(),
    this.qrToken = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  LocalWalletsCompanion.insert({
    this.id = const Value.absent(),
    required int userId,
    required String name,
    required String cardNumber,
    required String cardType,
    required String currency,
    required String gradientTheme,
    required double serverBalance,
    required double provisionalBalance,
    required String qrToken,
    required DateTime updatedAt,
  })  : userId = Value(userId),
        name = Value(name),
        cardNumber = Value(cardNumber),
        cardType = Value(cardType),
        currency = Value(currency),
        gradientTheme = Value(gradientTheme),
        serverBalance = Value(serverBalance),
        provisionalBalance = Value(provisionalBalance),
        qrToken = Value(qrToken),
        updatedAt = Value(updatedAt);
  static Insertable<LocalWallet> custom({
    Expression<int>? id,
    Expression<int>? userId,
    Expression<String>? name,
    Expression<String>? cardNumber,
    Expression<String>? cardType,
    Expression<String>? currency,
    Expression<String>? gradientTheme,
    Expression<double>? serverBalance,
    Expression<double>? provisionalBalance,
    Expression<String>? qrToken,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (name != null) 'name': name,
      if (cardNumber != null) 'card_number': cardNumber,
      if (cardType != null) 'card_type': cardType,
      if (currency != null) 'currency': currency,
      if (gradientTheme != null) 'gradient_theme': gradientTheme,
      if (serverBalance != null) 'server_balance': serverBalance,
      if (provisionalBalance != null) 'provisional_balance': provisionalBalance,
      if (qrToken != null) 'qr_token': qrToken,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  LocalWalletsCompanion copyWith(
      {Value<int>? id,
      Value<int>? userId,
      Value<String>? name,
      Value<String>? cardNumber,
      Value<String>? cardType,
      Value<String>? currency,
      Value<String>? gradientTheme,
      Value<double>? serverBalance,
      Value<double>? provisionalBalance,
      Value<String>? qrToken,
      Value<DateTime>? updatedAt}) {
    return LocalWalletsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      cardNumber: cardNumber ?? this.cardNumber,
      cardType: cardType ?? this.cardType,
      currency: currency ?? this.currency,
      gradientTheme: gradientTheme ?? this.gradientTheme,
      serverBalance: serverBalance ?? this.serverBalance,
      provisionalBalance: provisionalBalance ?? this.provisionalBalance,
      qrToken: qrToken ?? this.qrToken,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (cardNumber.present) {
      map['card_number'] = Variable<String>(cardNumber.value);
    }
    if (cardType.present) {
      map['card_type'] = Variable<String>(cardType.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (gradientTheme.present) {
      map['gradient_theme'] = Variable<String>(gradientTheme.value);
    }
    if (serverBalance.present) {
      map['server_balance'] = Variable<double>(serverBalance.value);
    }
    if (provisionalBalance.present) {
      map['provisional_balance'] = Variable<double>(provisionalBalance.value);
    }
    if (qrToken.present) {
      map['qr_token'] = Variable<String>(qrToken.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalWalletsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('name: $name, ')
          ..write('cardNumber: $cardNumber, ')
          ..write('cardType: $cardType, ')
          ..write('currency: $currency, ')
          ..write('gradientTheme: $gradientTheme, ')
          ..write('serverBalance: $serverBalance, ')
          ..write('provisionalBalance: $provisionalBalance, ')
          ..write('qrToken: $qrToken, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $LocalTransactionsTable extends LocalTransactions
    with TableInfo<$LocalTransactionsTable, LocalTransaction> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalTransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientTxnIdMeta =
      const VerificationMeta('clientTxnId');
  @override
  late final GeneratedColumn<String> clientTxnId = GeneratedColumn<String>(
      'client_txn_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _serverIdMeta =
      const VerificationMeta('serverId');
  @override
  late final GeneratedColumn<int> serverId = GeneratedColumn<int>(
      'server_id', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sourceCardIdMeta =
      const VerificationMeta('sourceCardId');
  @override
  late final GeneratedColumn<int> sourceCardId = GeneratedColumn<int>(
      'source_card_id', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _destinationCardIdMeta =
      const VerificationMeta('destinationCardId');
  @override
  late final GeneratedColumn<int> destinationCardId = GeneratedColumn<int>(
      'destination_card_id', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
      'amount', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _currencyMeta =
      const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
      'currency', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _categoryMeta =
      const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
      'category', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _recipientNameMeta =
      const VerificationMeta('recipientName');
  @override
  late final GeneratedColumn<String> recipientName = GeneratedColumn<String>(
      'recipient_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _recipientPhoneMeta =
      const VerificationMeta('recipientPhone');
  @override
  late final GeneratedColumn<String> recipientPhone = GeneratedColumn<String>(
      'recipient_phone', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _errorMessageMeta =
      const VerificationMeta('errorMessage');
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
      'error_message', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _txnDateMeta =
      const VerificationMeta('txnDate');
  @override
  late final GeneratedColumn<DateTime> txnDate = GeneratedColumn<DateTime>(
      'txn_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        clientTxnId,
        serverId,
        type,
        sourceCardId,
        destinationCardId,
        amount,
        currency,
        category,
        description,
        recipientName,
        recipientPhone,
        status,
        errorMessage,
        txnDate,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_transactions';
  @override
  VerificationContext validateIntegrity(Insertable<LocalTransaction> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_txn_id')) {
      context.handle(
          _clientTxnIdMeta,
          clientTxnId.isAcceptableOrUnknown(
              data['client_txn_id']!, _clientTxnIdMeta));
    } else if (isInserting) {
      context.missing(_clientTxnIdMeta);
    }
    if (data.containsKey('server_id')) {
      context.handle(_serverIdMeta,
          serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta));
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('source_card_id')) {
      context.handle(
          _sourceCardIdMeta,
          sourceCardId.isAcceptableOrUnknown(
              data['source_card_id']!, _sourceCardIdMeta));
    }
    if (data.containsKey('destination_card_id')) {
      context.handle(
          _destinationCardIdMeta,
          destinationCardId.isAcceptableOrUnknown(
              data['destination_card_id']!, _destinationCardIdMeta));
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta,
          amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta,
          currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta,
          category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('recipient_name')) {
      context.handle(
          _recipientNameMeta,
          recipientName.isAcceptableOrUnknown(
              data['recipient_name']!, _recipientNameMeta));
    }
    if (data.containsKey('recipient_phone')) {
      context.handle(
          _recipientPhoneMeta,
          recipientPhone.isAcceptableOrUnknown(
              data['recipient_phone']!, _recipientPhoneMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('error_message')) {
      context.handle(
          _errorMessageMeta,
          errorMessage.isAcceptableOrUnknown(
              data['error_message']!, _errorMessageMeta));
    }
    if (data.containsKey('txn_date')) {
      context.handle(_txnDateMeta,
          txnDate.isAcceptableOrUnknown(data['txn_date']!, _txnDateMeta));
    } else if (isInserting) {
      context.missing(_txnDateMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientTxnId};
  @override
  LocalTransaction map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalTransaction(
      clientTxnId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}client_txn_id'])!,
      serverId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}server_id']),
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      sourceCardId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}source_card_id']),
      destinationCardId: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}destination_card_id']),
      amount: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}amount'])!,
      currency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      category: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category']),
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      recipientName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}recipient_name']),
      recipientPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}recipient_phone']),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      errorMessage: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}error_message']),
      txnDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}txn_date'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $LocalTransactionsTable createAlias(String alias) {
    return $LocalTransactionsTable(attachedDatabase, alias);
  }
}

class LocalTransaction extends DataClass
    implements Insertable<LocalTransaction> {
  final String clientTxnId;
  final int? serverId;
  final String type;
  final int? sourceCardId;
  final int? destinationCardId;
  final double amount;
  final String currency;
  final String? category;
  final String? description;
  final String? recipientName;
  final String? recipientPhone;
  final String status;
  final String? errorMessage;
  final DateTime txnDate;
  final DateTime createdAt;
  const LocalTransaction(
      {required this.clientTxnId,
      this.serverId,
      required this.type,
      this.sourceCardId,
      this.destinationCardId,
      required this.amount,
      required this.currency,
      this.category,
      this.description,
      this.recipientName,
      this.recipientPhone,
      required this.status,
      this.errorMessage,
      required this.txnDate,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_txn_id'] = Variable<String>(clientTxnId);
    if (!nullToAbsent || serverId != null) {
      map['server_id'] = Variable<int>(serverId);
    }
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || sourceCardId != null) {
      map['source_card_id'] = Variable<int>(sourceCardId);
    }
    if (!nullToAbsent || destinationCardId != null) {
      map['destination_card_id'] = Variable<int>(destinationCardId);
    }
    map['amount'] = Variable<double>(amount);
    map['currency'] = Variable<String>(currency);
    if (!nullToAbsent || category != null) {
      map['category'] = Variable<String>(category);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || recipientName != null) {
      map['recipient_name'] = Variable<String>(recipientName);
    }
    if (!nullToAbsent || recipientPhone != null) {
      map['recipient_phone'] = Variable<String>(recipientPhone);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    map['txn_date'] = Variable<DateTime>(txnDate);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LocalTransactionsCompanion toCompanion(bool nullToAbsent) {
    return LocalTransactionsCompanion(
      clientTxnId: Value(clientTxnId),
      serverId: serverId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverId),
      type: Value(type),
      sourceCardId: sourceCardId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceCardId),
      destinationCardId: destinationCardId == null && nullToAbsent
          ? const Value.absent()
          : Value(destinationCardId),
      amount: Value(amount),
      currency: Value(currency),
      category: category == null && nullToAbsent
          ? const Value.absent()
          : Value(category),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      recipientName: recipientName == null && nullToAbsent
          ? const Value.absent()
          : Value(recipientName),
      recipientPhone: recipientPhone == null && nullToAbsent
          ? const Value.absent()
          : Value(recipientPhone),
      status: Value(status),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
      txnDate: Value(txnDate),
      createdAt: Value(createdAt),
    );
  }

  factory LocalTransaction.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalTransaction(
      clientTxnId: serializer.fromJson<String>(json['clientTxnId']),
      serverId: serializer.fromJson<int?>(json['serverId']),
      type: serializer.fromJson<String>(json['type']),
      sourceCardId: serializer.fromJson<int?>(json['sourceCardId']),
      destinationCardId: serializer.fromJson<int?>(json['destinationCardId']),
      amount: serializer.fromJson<double>(json['amount']),
      currency: serializer.fromJson<String>(json['currency']),
      category: serializer.fromJson<String?>(json['category']),
      description: serializer.fromJson<String?>(json['description']),
      recipientName: serializer.fromJson<String?>(json['recipientName']),
      recipientPhone: serializer.fromJson<String?>(json['recipientPhone']),
      status: serializer.fromJson<String>(json['status']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
      txnDate: serializer.fromJson<DateTime>(json['txnDate']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientTxnId': serializer.toJson<String>(clientTxnId),
      'serverId': serializer.toJson<int?>(serverId),
      'type': serializer.toJson<String>(type),
      'sourceCardId': serializer.toJson<int?>(sourceCardId),
      'destinationCardId': serializer.toJson<int?>(destinationCardId),
      'amount': serializer.toJson<double>(amount),
      'currency': serializer.toJson<String>(currency),
      'category': serializer.toJson<String?>(category),
      'description': serializer.toJson<String?>(description),
      'recipientName': serializer.toJson<String?>(recipientName),
      'recipientPhone': serializer.toJson<String?>(recipientPhone),
      'status': serializer.toJson<String>(status),
      'errorMessage': serializer.toJson<String?>(errorMessage),
      'txnDate': serializer.toJson<DateTime>(txnDate),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LocalTransaction copyWith(
          {String? clientTxnId,
          Value<int?> serverId = const Value.absent(),
          String? type,
          Value<int?> sourceCardId = const Value.absent(),
          Value<int?> destinationCardId = const Value.absent(),
          double? amount,
          String? currency,
          Value<String?> category = const Value.absent(),
          Value<String?> description = const Value.absent(),
          Value<String?> recipientName = const Value.absent(),
          Value<String?> recipientPhone = const Value.absent(),
          String? status,
          Value<String?> errorMessage = const Value.absent(),
          DateTime? txnDate,
          DateTime? createdAt}) =>
      LocalTransaction(
        clientTxnId: clientTxnId ?? this.clientTxnId,
        serverId: serverId.present ? serverId.value : this.serverId,
        type: type ?? this.type,
        sourceCardId:
            sourceCardId.present ? sourceCardId.value : this.sourceCardId,
        destinationCardId: destinationCardId.present
            ? destinationCardId.value
            : this.destinationCardId,
        amount: amount ?? this.amount,
        currency: currency ?? this.currency,
        category: category.present ? category.value : this.category,
        description: description.present ? description.value : this.description,
        recipientName:
            recipientName.present ? recipientName.value : this.recipientName,
        recipientPhone:
            recipientPhone.present ? recipientPhone.value : this.recipientPhone,
        status: status ?? this.status,
        errorMessage:
            errorMessage.present ? errorMessage.value : this.errorMessage,
        txnDate: txnDate ?? this.txnDate,
        createdAt: createdAt ?? this.createdAt,
      );
  LocalTransaction copyWithCompanion(LocalTransactionsCompanion data) {
    return LocalTransaction(
      clientTxnId:
          data.clientTxnId.present ? data.clientTxnId.value : this.clientTxnId,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      type: data.type.present ? data.type.value : this.type,
      sourceCardId: data.sourceCardId.present
          ? data.sourceCardId.value
          : this.sourceCardId,
      destinationCardId: data.destinationCardId.present
          ? data.destinationCardId.value
          : this.destinationCardId,
      amount: data.amount.present ? data.amount.value : this.amount,
      currency: data.currency.present ? data.currency.value : this.currency,
      category: data.category.present ? data.category.value : this.category,
      description:
          data.description.present ? data.description.value : this.description,
      recipientName: data.recipientName.present
          ? data.recipientName.value
          : this.recipientName,
      recipientPhone: data.recipientPhone.present
          ? data.recipientPhone.value
          : this.recipientPhone,
      status: data.status.present ? data.status.value : this.status,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
      txnDate: data.txnDate.present ? data.txnDate.value : this.txnDate,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalTransaction(')
          ..write('clientTxnId: $clientTxnId, ')
          ..write('serverId: $serverId, ')
          ..write('type: $type, ')
          ..write('sourceCardId: $sourceCardId, ')
          ..write('destinationCardId: $destinationCardId, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('category: $category, ')
          ..write('description: $description, ')
          ..write('recipientName: $recipientName, ')
          ..write('recipientPhone: $recipientPhone, ')
          ..write('status: $status, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('txnDate: $txnDate, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      clientTxnId,
      serverId,
      type,
      sourceCardId,
      destinationCardId,
      amount,
      currency,
      category,
      description,
      recipientName,
      recipientPhone,
      status,
      errorMessage,
      txnDate,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalTransaction &&
          other.clientTxnId == this.clientTxnId &&
          other.serverId == this.serverId &&
          other.type == this.type &&
          other.sourceCardId == this.sourceCardId &&
          other.destinationCardId == this.destinationCardId &&
          other.amount == this.amount &&
          other.currency == this.currency &&
          other.category == this.category &&
          other.description == this.description &&
          other.recipientName == this.recipientName &&
          other.recipientPhone == this.recipientPhone &&
          other.status == this.status &&
          other.errorMessage == this.errorMessage &&
          other.txnDate == this.txnDate &&
          other.createdAt == this.createdAt);
}

class LocalTransactionsCompanion extends UpdateCompanion<LocalTransaction> {
  final Value<String> clientTxnId;
  final Value<int?> serverId;
  final Value<String> type;
  final Value<int?> sourceCardId;
  final Value<int?> destinationCardId;
  final Value<double> amount;
  final Value<String> currency;
  final Value<String?> category;
  final Value<String?> description;
  final Value<String?> recipientName;
  final Value<String?> recipientPhone;
  final Value<String> status;
  final Value<String?> errorMessage;
  final Value<DateTime> txnDate;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const LocalTransactionsCompanion({
    this.clientTxnId = const Value.absent(),
    this.serverId = const Value.absent(),
    this.type = const Value.absent(),
    this.sourceCardId = const Value.absent(),
    this.destinationCardId = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.category = const Value.absent(),
    this.description = const Value.absent(),
    this.recipientName = const Value.absent(),
    this.recipientPhone = const Value.absent(),
    this.status = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.txnDate = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalTransactionsCompanion.insert({
    required String clientTxnId,
    this.serverId = const Value.absent(),
    required String type,
    this.sourceCardId = const Value.absent(),
    this.destinationCardId = const Value.absent(),
    required double amount,
    required String currency,
    this.category = const Value.absent(),
    this.description = const Value.absent(),
    this.recipientName = const Value.absent(),
    this.recipientPhone = const Value.absent(),
    required String status,
    this.errorMessage = const Value.absent(),
    required DateTime txnDate,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  })  : clientTxnId = Value(clientTxnId),
        type = Value(type),
        amount = Value(amount),
        currency = Value(currency),
        status = Value(status),
        txnDate = Value(txnDate),
        createdAt = Value(createdAt);
  static Insertable<LocalTransaction> custom({
    Expression<String>? clientTxnId,
    Expression<int>? serverId,
    Expression<String>? type,
    Expression<int>? sourceCardId,
    Expression<int>? destinationCardId,
    Expression<double>? amount,
    Expression<String>? currency,
    Expression<String>? category,
    Expression<String>? description,
    Expression<String>? recipientName,
    Expression<String>? recipientPhone,
    Expression<String>? status,
    Expression<String>? errorMessage,
    Expression<DateTime>? txnDate,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientTxnId != null) 'client_txn_id': clientTxnId,
      if (serverId != null) 'server_id': serverId,
      if (type != null) 'type': type,
      if (sourceCardId != null) 'source_card_id': sourceCardId,
      if (destinationCardId != null) 'destination_card_id': destinationCardId,
      if (amount != null) 'amount': amount,
      if (currency != null) 'currency': currency,
      if (category != null) 'category': category,
      if (description != null) 'description': description,
      if (recipientName != null) 'recipient_name': recipientName,
      if (recipientPhone != null) 'recipient_phone': recipientPhone,
      if (status != null) 'status': status,
      if (errorMessage != null) 'error_message': errorMessage,
      if (txnDate != null) 'txn_date': txnDate,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalTransactionsCompanion copyWith(
      {Value<String>? clientTxnId,
      Value<int?>? serverId,
      Value<String>? type,
      Value<int?>? sourceCardId,
      Value<int?>? destinationCardId,
      Value<double>? amount,
      Value<String>? currency,
      Value<String?>? category,
      Value<String?>? description,
      Value<String?>? recipientName,
      Value<String?>? recipientPhone,
      Value<String>? status,
      Value<String?>? errorMessage,
      Value<DateTime>? txnDate,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return LocalTransactionsCompanion(
      clientTxnId: clientTxnId ?? this.clientTxnId,
      serverId: serverId ?? this.serverId,
      type: type ?? this.type,
      sourceCardId: sourceCardId ?? this.sourceCardId,
      destinationCardId: destinationCardId ?? this.destinationCardId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      category: category ?? this.category,
      description: description ?? this.description,
      recipientName: recipientName ?? this.recipientName,
      recipientPhone: recipientPhone ?? this.recipientPhone,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      txnDate: txnDate ?? this.txnDate,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientTxnId.present) {
      map['client_txn_id'] = Variable<String>(clientTxnId.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<int>(serverId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (sourceCardId.present) {
      map['source_card_id'] = Variable<int>(sourceCardId.value);
    }
    if (destinationCardId.present) {
      map['destination_card_id'] = Variable<int>(destinationCardId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (recipientName.present) {
      map['recipient_name'] = Variable<String>(recipientName.value);
    }
    if (recipientPhone.present) {
      map['recipient_phone'] = Variable<String>(recipientPhone.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    if (txnDate.present) {
      map['txn_date'] = Variable<DateTime>(txnDate.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalTransactionsCompanion(')
          ..write('clientTxnId: $clientTxnId, ')
          ..write('serverId: $serverId, ')
          ..write('type: $type, ')
          ..write('sourceCardId: $sourceCardId, ')
          ..write('destinationCardId: $destinationCardId, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('category: $category, ')
          ..write('description: $description, ')
          ..write('recipientName: $recipientName, ')
          ..write('recipientPhone: $recipientPhone, ')
          ..write('status: $status, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('txnDate: $txnDate, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncMetadataTable extends SyncMetadata
    with TableInfo<$SyncMetadataTable, SyncMetadataData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncMetadataTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_metadata';
  @override
  VerificationContext validateIntegrity(Insertable<SyncMetadataData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SyncMetadataData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncMetadataData(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $SyncMetadataTable createAlias(String alias) {
    return $SyncMetadataTable(attachedDatabase, alias);
  }
}

class SyncMetadataData extends DataClass
    implements Insertable<SyncMetadataData> {
  final String key;
  final String value;
  const SyncMetadataData({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SyncMetadataCompanion toCompanion(bool nullToAbsent) {
    return SyncMetadataCompanion(
      key: Value(key),
      value: Value(value),
    );
  }

  factory SyncMetadataData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncMetadataData(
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

  SyncMetadataData copyWith({String? key, String? value}) => SyncMetadataData(
        key: key ?? this.key,
        value: value ?? this.value,
      );
  SyncMetadataData copyWithCompanion(SyncMetadataCompanion data) {
    return SyncMetadataData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetadataData(')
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
      (other is SyncMetadataData &&
          other.key == this.key &&
          other.value == this.value);
}

class SyncMetadataCompanion extends UpdateCompanion<SyncMetadataData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SyncMetadataCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncMetadataCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value);
  static Insertable<SyncMetadataData> custom({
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

  SyncMetadataCompanion copyWith(
      {Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return SyncMetadataCompanion(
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
    return (StringBuffer('SyncMetadataCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LocalWalletsTable localWallets = $LocalWalletsTable(this);
  late final $LocalTransactionsTable localTransactions =
      $LocalTransactionsTable(this);
  late final $SyncMetadataTable syncMetadata = $SyncMetadataTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [localWallets, localTransactions, syncMetadata];
}

typedef $$LocalWalletsTableCreateCompanionBuilder = LocalWalletsCompanion
    Function({
  Value<int> id,
  required int userId,
  required String name,
  required String cardNumber,
  required String cardType,
  required String currency,
  required String gradientTheme,
  required double serverBalance,
  required double provisionalBalance,
  required String qrToken,
  required DateTime updatedAt,
});
typedef $$LocalWalletsTableUpdateCompanionBuilder = LocalWalletsCompanion
    Function({
  Value<int> id,
  Value<int> userId,
  Value<String> name,
  Value<String> cardNumber,
  Value<String> cardType,
  Value<String> currency,
  Value<String> gradientTheme,
  Value<double> serverBalance,
  Value<double> provisionalBalance,
  Value<String> qrToken,
  Value<DateTime> updatedAt,
});

class $$LocalWalletsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $LocalWalletsTable,
    LocalWallet,
    $$LocalWalletsTableFilterComposer,
    $$LocalWalletsTableOrderingComposer,
    $$LocalWalletsTableCreateCompanionBuilder,
    $$LocalWalletsTableUpdateCompanionBuilder> {
  $$LocalWalletsTableTableManager(_$AppDatabase db, $LocalWalletsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          filteringComposer:
              $$LocalWalletsTableFilterComposer(ComposerState(db, table)),
          orderingComposer:
              $$LocalWalletsTableOrderingComposer(ComposerState(db, table)),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> userId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> cardNumber = const Value.absent(),
            Value<String> cardType = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String> gradientTheme = const Value.absent(),
            Value<double> serverBalance = const Value.absent(),
            Value<double> provisionalBalance = const Value.absent(),
            Value<String> qrToken = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              LocalWalletsCompanion(
            id: id,
            userId: userId,
            name: name,
            cardNumber: cardNumber,
            cardType: cardType,
            currency: currency,
            gradientTheme: gradientTheme,
            serverBalance: serverBalance,
            provisionalBalance: provisionalBalance,
            qrToken: qrToken,
            updatedAt: updatedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int userId,
            required String name,
            required String cardNumber,
            required String cardType,
            required String currency,
            required String gradientTheme,
            required double serverBalance,
            required double provisionalBalance,
            required String qrToken,
            required DateTime updatedAt,
          }) =>
              LocalWalletsCompanion.insert(
            id: id,
            userId: userId,
            name: name,
            cardNumber: cardNumber,
            cardType: cardType,
            currency: currency,
            gradientTheme: gradientTheme,
            serverBalance: serverBalance,
            provisionalBalance: provisionalBalance,
            qrToken: qrToken,
            updatedAt: updatedAt,
          ),
        ));
}

class $$LocalWalletsTableFilterComposer
    extends FilterComposer<_$AppDatabase, $LocalWalletsTable> {
  $$LocalWalletsTableFilterComposer(super.$state);
  ColumnFilters<int> get id => $state.composableBuilder(
      column: $state.table.id,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<int> get userId => $state.composableBuilder(
      column: $state.table.userId,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get name => $state.composableBuilder(
      column: $state.table.name,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get cardNumber => $state.composableBuilder(
      column: $state.table.cardNumber,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get cardType => $state.composableBuilder(
      column: $state.table.cardType,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get currency => $state.composableBuilder(
      column: $state.table.currency,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get gradientTheme => $state.composableBuilder(
      column: $state.table.gradientTheme,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<double> get serverBalance => $state.composableBuilder(
      column: $state.table.serverBalance,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<double> get provisionalBalance => $state.composableBuilder(
      column: $state.table.provisionalBalance,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get qrToken => $state.composableBuilder(
      column: $state.table.qrToken,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<DateTime> get updatedAt => $state.composableBuilder(
      column: $state.table.updatedAt,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));
}

class $$LocalWalletsTableOrderingComposer
    extends OrderingComposer<_$AppDatabase, $LocalWalletsTable> {
  $$LocalWalletsTableOrderingComposer(super.$state);
  ColumnOrderings<int> get id => $state.composableBuilder(
      column: $state.table.id,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<int> get userId => $state.composableBuilder(
      column: $state.table.userId,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get name => $state.composableBuilder(
      column: $state.table.name,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get cardNumber => $state.composableBuilder(
      column: $state.table.cardNumber,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get cardType => $state.composableBuilder(
      column: $state.table.cardType,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get currency => $state.composableBuilder(
      column: $state.table.currency,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get gradientTheme => $state.composableBuilder(
      column: $state.table.gradientTheme,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<double> get serverBalance => $state.composableBuilder(
      column: $state.table.serverBalance,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<double> get provisionalBalance => $state.composableBuilder(
      column: $state.table.provisionalBalance,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get qrToken => $state.composableBuilder(
      column: $state.table.qrToken,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<DateTime> get updatedAt => $state.composableBuilder(
      column: $state.table.updatedAt,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));
}

typedef $$LocalTransactionsTableCreateCompanionBuilder
    = LocalTransactionsCompanion Function({
  required String clientTxnId,
  Value<int?> serverId,
  required String type,
  Value<int?> sourceCardId,
  Value<int?> destinationCardId,
  required double amount,
  required String currency,
  Value<String?> category,
  Value<String?> description,
  Value<String?> recipientName,
  Value<String?> recipientPhone,
  required String status,
  Value<String?> errorMessage,
  required DateTime txnDate,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $$LocalTransactionsTableUpdateCompanionBuilder
    = LocalTransactionsCompanion Function({
  Value<String> clientTxnId,
  Value<int?> serverId,
  Value<String> type,
  Value<int?> sourceCardId,
  Value<int?> destinationCardId,
  Value<double> amount,
  Value<String> currency,
  Value<String?> category,
  Value<String?> description,
  Value<String?> recipientName,
  Value<String?> recipientPhone,
  Value<String> status,
  Value<String?> errorMessage,
  Value<DateTime> txnDate,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$LocalTransactionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $LocalTransactionsTable,
    LocalTransaction,
    $$LocalTransactionsTableFilterComposer,
    $$LocalTransactionsTableOrderingComposer,
    $$LocalTransactionsTableCreateCompanionBuilder,
    $$LocalTransactionsTableUpdateCompanionBuilder> {
  $$LocalTransactionsTableTableManager(
      _$AppDatabase db, $LocalTransactionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          filteringComposer:
              $$LocalTransactionsTableFilterComposer(ComposerState(db, table)),
          orderingComposer: $$LocalTransactionsTableOrderingComposer(
              ComposerState(db, table)),
          updateCompanionCallback: ({
            Value<String> clientTxnId = const Value.absent(),
            Value<int?> serverId = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<int?> sourceCardId = const Value.absent(),
            Value<int?> destinationCardId = const Value.absent(),
            Value<double> amount = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String?> category = const Value.absent(),
            Value<String?> description = const Value.absent(),
            Value<String?> recipientName = const Value.absent(),
            Value<String?> recipientPhone = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String?> errorMessage = const Value.absent(),
            Value<DateTime> txnDate = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalTransactionsCompanion(
            clientTxnId: clientTxnId,
            serverId: serverId,
            type: type,
            sourceCardId: sourceCardId,
            destinationCardId: destinationCardId,
            amount: amount,
            currency: currency,
            category: category,
            description: description,
            recipientName: recipientName,
            recipientPhone: recipientPhone,
            status: status,
            errorMessage: errorMessage,
            txnDate: txnDate,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String clientTxnId,
            Value<int?> serverId = const Value.absent(),
            required String type,
            Value<int?> sourceCardId = const Value.absent(),
            Value<int?> destinationCardId = const Value.absent(),
            required double amount,
            required String currency,
            Value<String?> category = const Value.absent(),
            Value<String?> description = const Value.absent(),
            Value<String?> recipientName = const Value.absent(),
            Value<String?> recipientPhone = const Value.absent(),
            required String status,
            Value<String?> errorMessage = const Value.absent(),
            required DateTime txnDate,
            required DateTime createdAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalTransactionsCompanion.insert(
            clientTxnId: clientTxnId,
            serverId: serverId,
            type: type,
            sourceCardId: sourceCardId,
            destinationCardId: destinationCardId,
            amount: amount,
            currency: currency,
            category: category,
            description: description,
            recipientName: recipientName,
            recipientPhone: recipientPhone,
            status: status,
            errorMessage: errorMessage,
            txnDate: txnDate,
            createdAt: createdAt,
            rowid: rowid,
          ),
        ));
}

class $$LocalTransactionsTableFilterComposer
    extends FilterComposer<_$AppDatabase, $LocalTransactionsTable> {
  $$LocalTransactionsTableFilterComposer(super.$state);
  ColumnFilters<String> get clientTxnId => $state.composableBuilder(
      column: $state.table.clientTxnId,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<int> get serverId => $state.composableBuilder(
      column: $state.table.serverId,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get type => $state.composableBuilder(
      column: $state.table.type,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<int> get sourceCardId => $state.composableBuilder(
      column: $state.table.sourceCardId,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<int> get destinationCardId => $state.composableBuilder(
      column: $state.table.destinationCardId,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<double> get amount => $state.composableBuilder(
      column: $state.table.amount,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get currency => $state.composableBuilder(
      column: $state.table.currency,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get category => $state.composableBuilder(
      column: $state.table.category,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get description => $state.composableBuilder(
      column: $state.table.description,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get recipientName => $state.composableBuilder(
      column: $state.table.recipientName,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get recipientPhone => $state.composableBuilder(
      column: $state.table.recipientPhone,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get status => $state.composableBuilder(
      column: $state.table.status,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get errorMessage => $state.composableBuilder(
      column: $state.table.errorMessage,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<DateTime> get txnDate => $state.composableBuilder(
      column: $state.table.txnDate,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<DateTime> get createdAt => $state.composableBuilder(
      column: $state.table.createdAt,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));
}

class $$LocalTransactionsTableOrderingComposer
    extends OrderingComposer<_$AppDatabase, $LocalTransactionsTable> {
  $$LocalTransactionsTableOrderingComposer(super.$state);
  ColumnOrderings<String> get clientTxnId => $state.composableBuilder(
      column: $state.table.clientTxnId,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<int> get serverId => $state.composableBuilder(
      column: $state.table.serverId,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get type => $state.composableBuilder(
      column: $state.table.type,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<int> get sourceCardId => $state.composableBuilder(
      column: $state.table.sourceCardId,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<int> get destinationCardId => $state.composableBuilder(
      column: $state.table.destinationCardId,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<double> get amount => $state.composableBuilder(
      column: $state.table.amount,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get currency => $state.composableBuilder(
      column: $state.table.currency,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get category => $state.composableBuilder(
      column: $state.table.category,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get description => $state.composableBuilder(
      column: $state.table.description,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get recipientName => $state.composableBuilder(
      column: $state.table.recipientName,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get recipientPhone => $state.composableBuilder(
      column: $state.table.recipientPhone,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get status => $state.composableBuilder(
      column: $state.table.status,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get errorMessage => $state.composableBuilder(
      column: $state.table.errorMessage,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<DateTime> get txnDate => $state.composableBuilder(
      column: $state.table.txnDate,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<DateTime> get createdAt => $state.composableBuilder(
      column: $state.table.createdAt,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));
}

typedef $$SyncMetadataTableCreateCompanionBuilder = SyncMetadataCompanion
    Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SyncMetadataTableUpdateCompanionBuilder = SyncMetadataCompanion
    Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SyncMetadataTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SyncMetadataTable,
    SyncMetadataData,
    $$SyncMetadataTableFilterComposer,
    $$SyncMetadataTableOrderingComposer,
    $$SyncMetadataTableCreateCompanionBuilder,
    $$SyncMetadataTableUpdateCompanionBuilder> {
  $$SyncMetadataTableTableManager(_$AppDatabase db, $SyncMetadataTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          filteringComposer:
              $$SyncMetadataTableFilterComposer(ComposerState(db, table)),
          orderingComposer:
              $$SyncMetadataTableOrderingComposer(ComposerState(db, table)),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncMetadataCompanion(
            key: key,
            value: value,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncMetadataCompanion.insert(
            key: key,
            value: value,
            rowid: rowid,
          ),
        ));
}

class $$SyncMetadataTableFilterComposer
    extends FilterComposer<_$AppDatabase, $SyncMetadataTable> {
  $$SyncMetadataTableFilterComposer(super.$state);
  ColumnFilters<String> get key => $state.composableBuilder(
      column: $state.table.key,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));

  ColumnFilters<String> get value => $state.composableBuilder(
      column: $state.table.value,
      builder: (column, joinBuilders) =>
          ColumnFilters(column, joinBuilders: joinBuilders));
}

class $$SyncMetadataTableOrderingComposer
    extends OrderingComposer<_$AppDatabase, $SyncMetadataTable> {
  $$SyncMetadataTableOrderingComposer(super.$state);
  ColumnOrderings<String> get key => $state.composableBuilder(
      column: $state.table.key,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));

  ColumnOrderings<String> get value => $state.composableBuilder(
      column: $state.table.value,
      builder: (column, joinBuilders) =>
          ColumnOrderings(column, joinBuilders: joinBuilders));
}

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LocalWalletsTableTableManager get localWallets =>
      $$LocalWalletsTableTableManager(_db, _db.localWallets);
  $$LocalTransactionsTableTableManager get localTransactions =>
      $$LocalTransactionsTableTableManager(_db, _db.localTransactions);
  $$SyncMetadataTableTableManager get syncMetadata =>
      $$SyncMetadataTableTableManager(_db, _db.syncMetadata);
}
