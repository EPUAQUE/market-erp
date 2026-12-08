import 'package:isar_community/isar.dart';
import 'venta_pendiente_isar.dart';

part 'venta_descartada_isar.g.dart';

/// Una venta offline que alguien descartó desde "Pendientes con error", en
/// cola para avisarle al backend (queda en su auditoría, ver
/// `SyncEngineNotifier`). Se borra de acá en cuanto el backend la registra:
/// el historial vive en el servidor, no en el teléfono.
@collection
class VentaDescartadaIsar {
  Id id = Isar.autoIncrement;

  late String correlationId;
  late int tiendaId;
  late List<LineaCarritoIsar> lineas;
  late String metodoPago;
  late String total;

  /// El error de negocio que la dejó atascada (`mensajeError` de la venta).
  String? motivo;

  late DateTime creadaEn;
  late DateTime descartadaEn;
}
