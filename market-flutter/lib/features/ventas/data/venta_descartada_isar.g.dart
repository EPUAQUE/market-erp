// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'venta_descartada_isar.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetVentaDescartadaIsarCollection on Isar {
  IsarCollection<VentaDescartadaIsar> get ventaDescartadaIsars =>
      this.collection();
}

const VentaDescartadaIsarSchema = CollectionSchema(
  name: r'VentaDescartadaIsar',
  id: -5896905236942936271,
  properties: {
    r'correlationId': PropertySchema(
      id: 0,
      name: r'correlationId',
      type: IsarType.string,
    ),
    r'creadaEn': PropertySchema(
      id: 1,
      name: r'creadaEn',
      type: IsarType.dateTime,
    ),
    r'descartadaEn': PropertySchema(
      id: 2,
      name: r'descartadaEn',
      type: IsarType.dateTime,
    ),
    r'lineas': PropertySchema(
      id: 3,
      name: r'lineas',
      type: IsarType.objectList,

      target: r'LineaCarritoIsar',
    ),
    r'metodoPago': PropertySchema(
      id: 4,
      name: r'metodoPago',
      type: IsarType.string,
    ),
    r'motivo': PropertySchema(id: 5, name: r'motivo', type: IsarType.string),
    r'tiendaId': PropertySchema(id: 6, name: r'tiendaId', type: IsarType.long),
    r'total': PropertySchema(id: 7, name: r'total', type: IsarType.string),
  },

  estimateSize: _ventaDescartadaIsarEstimateSize,
  serialize: _ventaDescartadaIsarSerialize,
  deserialize: _ventaDescartadaIsarDeserialize,
  deserializeProp: _ventaDescartadaIsarDeserializeProp,
  idName: r'id',
  indexes: {},
  links: {},
  embeddedSchemas: {r'LineaCarritoIsar': LineaCarritoIsarSchema},

  getId: _ventaDescartadaIsarGetId,
  getLinks: _ventaDescartadaIsarGetLinks,
  attach: _ventaDescartadaIsarAttach,
  version: '3.3.2',
);

int _ventaDescartadaIsarEstimateSize(
  VentaDescartadaIsar object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.correlationId.length * 3;
  bytesCount += 3 + object.lineas.length * 3;
  {
    final offsets = allOffsets[LineaCarritoIsar]!;
    for (var i = 0; i < object.lineas.length; i++) {
      final value = object.lineas[i];
      bytesCount += LineaCarritoIsarSchema.estimateSize(
        value,
        offsets,
        allOffsets,
      );
    }
  }
  bytesCount += 3 + object.metodoPago.length * 3;
  {
    final value = object.motivo;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.total.length * 3;
  return bytesCount;
}

void _ventaDescartadaIsarSerialize(
  VentaDescartadaIsar object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeString(offsets[0], object.correlationId);
  writer.writeDateTime(offsets[1], object.creadaEn);
  writer.writeDateTime(offsets[2], object.descartadaEn);
  writer.writeObjectList<LineaCarritoIsar>(
    offsets[3],
    allOffsets,
    LineaCarritoIsarSchema.serialize,
    object.lineas,
  );
  writer.writeString(offsets[4], object.metodoPago);
  writer.writeString(offsets[5], object.motivo);
  writer.writeLong(offsets[6], object.tiendaId);
  writer.writeString(offsets[7], object.total);
}

VentaDescartadaIsar _ventaDescartadaIsarDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = VentaDescartadaIsar();
  object.correlationId = reader.readString(offsets[0]);
  object.creadaEn = reader.readDateTime(offsets[1]);
  object.descartadaEn = reader.readDateTime(offsets[2]);
  object.id = id;
  object.lineas =
      reader.readObjectList<LineaCarritoIsar>(
        offsets[3],
        LineaCarritoIsarSchema.deserialize,
        allOffsets,
        LineaCarritoIsar(),
      ) ??
      [];
  object.metodoPago = reader.readString(offsets[4]);
  object.motivo = reader.readStringOrNull(offsets[5]);
  object.tiendaId = reader.readLong(offsets[6]);
  object.total = reader.readString(offsets[7]);
  return object;
}

P _ventaDescartadaIsarDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readString(offset)) as P;
    case 1:
      return (reader.readDateTime(offset)) as P;
    case 2:
      return (reader.readDateTime(offset)) as P;
    case 3:
      return (reader.readObjectList<LineaCarritoIsar>(
                offset,
                LineaCarritoIsarSchema.deserialize,
                allOffsets,
                LineaCarritoIsar(),
              ) ??
              [])
          as P;
    case 4:
      return (reader.readString(offset)) as P;
    case 5:
      return (reader.readStringOrNull(offset)) as P;
    case 6:
      return (reader.readLong(offset)) as P;
    case 7:
      return (reader.readString(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _ventaDescartadaIsarGetId(VentaDescartadaIsar object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _ventaDescartadaIsarGetLinks(
  VentaDescartadaIsar object,
) {
  return [];
}

void _ventaDescartadaIsarAttach(
  IsarCollection<dynamic> col,
  Id id,
  VentaDescartadaIsar object,
) {
  object.id = id;
}

extension VentaDescartadaIsarQueryWhereSort
    on QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QWhere> {
  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension VentaDescartadaIsarQueryWhere
    on QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QWhereClause> {
  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterWhereClause>
  idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(lower: id, upper: id));
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterWhereClause>
  idNotEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            )
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            );
      } else {
        return query
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            )
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            );
      }
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterWhereClause>
  idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterWhereClause>
  idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterWhereClause>
  idBetween(
    Id lowerId,
    Id upperId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.between(
          lower: lowerId,
          includeLower: includeLower,
          upper: upperId,
          includeUpper: includeUpper,
        ),
      );
    });
  }
}

extension VentaDescartadaIsarQueryFilter
    on
        QueryBuilder<
          VentaDescartadaIsar,
          VentaDescartadaIsar,
          QFilterCondition
        > {
  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  correlationIdEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'correlationId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  correlationIdGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'correlationId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  correlationIdLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'correlationId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  correlationIdBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'correlationId',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  correlationIdStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'correlationId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  correlationIdEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'correlationId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  correlationIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'correlationId',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  correlationIdMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'correlationId',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  correlationIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'correlationId', value: ''),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  correlationIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'correlationId', value: ''),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  creadaEnEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'creadaEn', value: value),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  creadaEnGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'creadaEn',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  creadaEnLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'creadaEn',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  creadaEnBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'creadaEn',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  descartadaEnEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'descartadaEn', value: value),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  descartadaEnGreaterThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'descartadaEn',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  descartadaEnLessThan(DateTime value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'descartadaEn',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  descartadaEnBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'descartadaEn',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'id', value: value),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  idGreaterThan(Id value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'id',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  idLessThan(Id value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'id',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  idBetween(
    Id lower,
    Id upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'id',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  lineasLengthEqualTo(int length) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'lineas', length, true, length, true);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  lineasIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'lineas', 0, true, 0, true);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  lineasIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'lineas', 0, false, 999999, true);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  lineasLengthLessThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'lineas', 0, true, length, include);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  lineasLengthGreaterThan(int length, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(r'lineas', length, include, 999999, true);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  lineasLengthBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.listLength(
        r'lineas',
        lower,
        includeLower,
        upper,
        includeUpper,
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  metodoPagoEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'metodoPago',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  metodoPagoGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'metodoPago',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  metodoPagoLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'metodoPago',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  metodoPagoBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'metodoPago',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  metodoPagoStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'metodoPago',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  metodoPagoEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'metodoPago',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  metodoPagoContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'metodoPago',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  metodoPagoMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'metodoPago',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  metodoPagoIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'metodoPago', value: ''),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  metodoPagoIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'metodoPago', value: ''),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  motivoIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNull(property: r'motivo'),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  motivoIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        const FilterCondition.isNotNull(property: r'motivo'),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  motivoEqualTo(String? value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'motivo',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  motivoGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'motivo',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  motivoLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'motivo',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  motivoBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'motivo',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  motivoStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'motivo',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  motivoEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'motivo',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  motivoContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'motivo',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  motivoMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'motivo',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  motivoIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'motivo', value: ''),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  motivoIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'motivo', value: ''),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  tiendaIdEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'tiendaId', value: value),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  tiendaIdGreaterThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'tiendaId',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  tiendaIdLessThan(int value, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'tiendaId',
          value: value,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  tiendaIdBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'tiendaId',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  totalEqualTo(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(
          property: r'total',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  totalGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(
          include: include,
          property: r'total',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  totalLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.lessThan(
          include: include,
          property: r'total',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  totalBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.between(
          property: r'total',
          lower: lower,
          includeLower: includeLower,
          upper: upper,
          includeUpper: includeUpper,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  totalStartsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.startsWith(
          property: r'total',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  totalEndsWith(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.endsWith(
          property: r'total',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  totalContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.contains(
          property: r'total',
          value: value,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  totalMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.matches(
          property: r'total',
          wildcard: pattern,
          caseSensitive: caseSensitive,
        ),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  totalIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.equalTo(property: r'total', value: ''),
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  totalIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(
        FilterCondition.greaterThan(property: r'total', value: ''),
      );
    });
  }
}

extension VentaDescartadaIsarQueryObject
    on
        QueryBuilder<
          VentaDescartadaIsar,
          VentaDescartadaIsar,
          QFilterCondition
        > {
  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterFilterCondition>
  lineasElement(FilterQuery<LineaCarritoIsar> q) {
    return QueryBuilder.apply(this, (query) {
      return query.object(q, r'lineas');
    });
  }
}

extension VentaDescartadaIsarQueryLinks
    on
        QueryBuilder<
          VentaDescartadaIsar,
          VentaDescartadaIsar,
          QFilterCondition
        > {}

extension VentaDescartadaIsarQuerySortBy
    on QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QSortBy> {
  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  sortByCorrelationId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'correlationId', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  sortByCorrelationIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'correlationId', Sort.desc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  sortByCreadaEn() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'creadaEn', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  sortByCreadaEnDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'creadaEn', Sort.desc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  sortByDescartadaEn() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'descartadaEn', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  sortByDescartadaEnDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'descartadaEn', Sort.desc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  sortByMetodoPago() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metodoPago', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  sortByMetodoPagoDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metodoPago', Sort.desc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  sortByMotivo() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'motivo', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  sortByMotivoDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'motivo', Sort.desc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  sortByTiendaId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'tiendaId', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  sortByTiendaIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'tiendaId', Sort.desc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  sortByTotal() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'total', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  sortByTotalDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'total', Sort.desc);
    });
  }
}

extension VentaDescartadaIsarQuerySortThenBy
    on QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QSortThenBy> {
  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByCorrelationId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'correlationId', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByCorrelationIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'correlationId', Sort.desc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByCreadaEn() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'creadaEn', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByCreadaEnDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'creadaEn', Sort.desc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByDescartadaEn() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'descartadaEn', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByDescartadaEnDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'descartadaEn', Sort.desc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByMetodoPago() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metodoPago', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByMetodoPagoDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'metodoPago', Sort.desc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByMotivo() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'motivo', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByMotivoDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'motivo', Sort.desc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByTiendaId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'tiendaId', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByTiendaIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'tiendaId', Sort.desc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByTotal() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'total', Sort.asc);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QAfterSortBy>
  thenByTotalDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'total', Sort.desc);
    });
  }
}

extension VentaDescartadaIsarQueryWhereDistinct
    on QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QDistinct> {
  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QDistinct>
  distinctByCorrelationId({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(
        r'correlationId',
        caseSensitive: caseSensitive,
      );
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QDistinct>
  distinctByCreadaEn() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'creadaEn');
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QDistinct>
  distinctByDescartadaEn() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'descartadaEn');
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QDistinct>
  distinctByMetodoPago({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'metodoPago', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QDistinct>
  distinctByMotivo({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'motivo', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QDistinct>
  distinctByTiendaId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'tiendaId');
    });
  }

  QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QDistinct>
  distinctByTotal({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'total', caseSensitive: caseSensitive);
    });
  }
}

extension VentaDescartadaIsarQueryProperty
    on QueryBuilder<VentaDescartadaIsar, VentaDescartadaIsar, QQueryProperty> {
  QueryBuilder<VentaDescartadaIsar, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<VentaDescartadaIsar, String, QQueryOperations>
  correlationIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'correlationId');
    });
  }

  QueryBuilder<VentaDescartadaIsar, DateTime, QQueryOperations>
  creadaEnProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'creadaEn');
    });
  }

  QueryBuilder<VentaDescartadaIsar, DateTime, QQueryOperations>
  descartadaEnProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'descartadaEn');
    });
  }

  QueryBuilder<VentaDescartadaIsar, List<LineaCarritoIsar>, QQueryOperations>
  lineasProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lineas');
    });
  }

  QueryBuilder<VentaDescartadaIsar, String, QQueryOperations>
  metodoPagoProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'metodoPago');
    });
  }

  QueryBuilder<VentaDescartadaIsar, String?, QQueryOperations>
  motivoProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'motivo');
    });
  }

  QueryBuilder<VentaDescartadaIsar, int, QQueryOperations> tiendaIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'tiendaId');
    });
  }

  QueryBuilder<VentaDescartadaIsar, String, QQueryOperations> totalProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'total');
    });
  }
}
