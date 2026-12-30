import 'package:flutter_test/flutter_test.dart';
import 'package:keyloop_app/api/modelos.dart';
import 'package:keyloop_app/api/modelos_pagos.dart';
import 'package:keyloop_app/comun/formato.dart';
import 'package:keyloop_app/comun/llave.dart';
import 'package:keyloop_app/comun/textos.dart';
import 'package:keyloop_app/rutas/pagos/logica.dart';
import 'package:keyloop_app/rutas/pagos/oferta.dart';

import 'ayudas.dart';

final _ahora = DateTime.utc(2026, 12, 22);

RenglonAPagar _renglon({
  TipoConcepto tipo = TipoConcepto.mensual,
  String tag = 'a',
  String desde = '2026-12',
  String hasta = '2026-12',
  int meses = 1,
  int importe = 50000,
  int pago = 1,
  OpcionAnual? opcion,
}) => RenglonAPagar(
  tipo: tipo,
  tagId: tag,
  numero: '1000000${tag.codeUnitAt(0) - 96}',
  desdeMes: desde,
  hastaMes: hasta,
  meses: meses,
  precioUnitarioCentavos: 50000,
  importeCentavos: importe,
  debe: true,
  estadoCobranza: EstadoCobranza.moroso,
  pago: pago,
  opcionAnual: opcion,
);

GrupoAPagar _grupo(int numero, List<String> tags, int total) => GrupoAPagar(
  numero: numero,
  tagIds: tags,
  anual: const [],
  cuotaCasa: false,
  totalCentavos: total,
  cargoServicioCentavos: 600,
  importeCentavos: total + 600,
);

APagar _vista({
  List<RenglonAPagar> renglones = const [],
  List<GrupoAPagar>? division,
  MedioPago? medio = MedioPago.spei,
  int total = 50000,
  PagoEnCurso? enCurso,
}) => APagar(
  periodo: '2026-12',
  renglones: renglones,
  subtotalCentavos: total,
  ivaCentavos: 0,
  totalCentavos: total,
  medio: medio,
  cargoServicioCentavos: 600,
  importeCentavos: total + 600,
  division:
      division ??
      [
        _grupo(1, ['a'], total),
      ],
  pagoEnCurso: enCurso,
);

PagoEnLinea _pago(
  EstadoPago estado, {
  MedioPago? medio = MedioPago.spei,
  String? motivo,
  bool conSpei = false,
  DateTime? expira,
  List<ConceptoPago> conceptos = const [],
}) => PagoEnLinea(
  id: 'p',
  estado: estado,
  medio: medio,
  totalCentavos: 50000,
  cargoServicioCentavos: 600,
  importeCentavos: 50600,
  expiraEn: expira ?? _ahora.add(const Duration(hours: 1)),
  periodo: '2026-12',
  conceptos: conceptos,
  creadoEn: _ahora,
  motivo: motivo,
  spei: conSpei
      ? ReferenciaSpei(clabe: '0', venceEn: _ahora, importeCentavos: 50600)
      : null,
);

void main() {
  test('un cargo de un TAG que la app no conoce no es «No debes nada»', () {
    ConceptoAdeudo c(TipoConcepto tipo, int importe) => ConceptoAdeudo(
      tipo: tipo,
      tagId: 'a',
      numero: '10000001',
      desdeMes: '2026-12',
      hastaMes: '2026-12',
      meses: 1,
      estadoCobranza: EstadoCobranza.moroso,
      precioUnitarioCentavos: importe,
      importeCentavos: importe,
    );
    Adeudo a(List<ConceptoAdeudo> cs) => Adeudo(
      conceptos: cs,
      subtotalCentavos: 1,
      ivaCentavos: 0,
      totalCentavos: 1,
    );
    const tag = TagResidente(
      id: 'a',
      numero: '10000001',
      estadoCobranza: EstadoCobranza.moroso,
      estadoAdmin: EstadoAdmin.activo,
    );
    expect(a([c(TipoConcepto.otro, 7)]).conceptoDe(tag)?.importeCentavos, 7);
    expect(a([c(TipoConcepto.anual, 8)]).conceptoDe(tag)?.importeCentavos, 8);
    // Con los dos manda la mensualidad.
    expect(
      a([c(TipoConcepto.otro, 7), c(TipoConcepto.mensual, 9)])
          .conceptoDe(tag)
          ?.importeCentavos,
      9,
    );
    expect(a([]).conceptoDe(tag), isNull);
    expect(resumenDelAdeudo(a([c(TipoConcepto.otro, 7)])), contains('1 TAG'));
  });

  test('la llave es un UUID v4 y no se repite', () {
    final llaves = {for (var i = 0; i < 200; i++) nuevaLlave()};
    expect(llaves, hasLength(200));
    final forma = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    expect(llaves.every(forma.hasMatch), isTrue);
  });

  test('lo que se copia y las fechas, en la hora de la privada', () {
    expect(montoParaCopiar(250600), '2506.00');
    expect(montoParaCopiar(1234505), '12345.05');
    expect(enGrupos('012180000123456789'), '0121 8000 0123 4567 89');
    expect(sinEspacios('0121 8000'), '01218000');
    expect(celularEnmascarado('0000000031'), '00 •••• ••31');
    final f = DateTime.utc(2026, 12, 23, 0, 40);
    expect(vencimiento(f), 'mar 22 dic 2026 a las 18:40');
    expect(vencimientoCorto(f), 'mar 22 dic a las 18:40');
    expect(fechaYHora(f), '22 dic 2026, 18:40');
    expect(sumarMeses('2026-12', 1), '2027-01');
    expect(sumarMeses('2026-01', -1), '2025-12');
  });

  group('la oferta', () {
    PagoEnCurso enCurso(MedioPago? medio) => PagoEnCurso(
      id: 'p',
      medio: medio,
      totalCentavos: 1,
      cargoServicioCentavos: 1,
      importeCentavos: 2,
      expiraEn: _ahora,
    );

    test('solo SPEI se paga aquí; tarjeta o un medio nuevo, no', () {
      expect(ofertaDe(_vista()), isA<OfertaPagar>());
      expect(ofertaDe(_vista(medio: MedioPago.tarjeta)), isA<OfertaCaja>());
      expect(ofertaDe(_vista(medio: null)), isA<OfertaCaja>());
      expect(ofertaDe(_vista(total: 0)), isA<OfertaNada>());
    });

    test('un pago en curso manda sobre lo demás', () {
      expect(
        ofertaDe(_vista(total: 0, enCurso: enCurso(MedioPago.spei))),
        isA<OfertaTransferencia>(),
      );
      final otro = ofertaDe(
        _vista(total: 0, enCurso: enCurso(MedioPago.tarjeta)),
      );
      expect((otro as OfertaCaja).titulo, contains('tarjeta'));
      expect(otro.enLinea, isFalse);
    });

    test('a media división ofrece el que sigue', () {
      final o = ofertaDe(
        _vista(
          division: [
            _grupo(2, ['a'], 100),
            _grupo(3, ['b'], 200),
          ],
        ),
      );
      expect(o, isA<OfertaSiguiente>());
      o as OfertaSiguiente;
      expect((o.numero, o.de, o.importeCentavos), (2, 3, 700));
    });
  });

  test('la división dice qué TAGs van en cada pago', () {
    final a = _vista(
      renglones: [
        _renglon(tag: 'a'),
        _renglon(tag: 'b'),
        _renglon(tag: 'c', desde: '2026-10', hasta: '2026-11', pago: 2),
        _renglon(tag: 'c', tipo: TipoConcepto.anual, hasta: '2027-11', pago: 2),
      ],
      division: [
        _grupo(1, ['a', 'b'], 1),
        _grupo(2, ['c'], 1),
      ],
    );
    final [uno, dos] = pagosDeLaDivision(a);
    expect(uno.lineas, ['TAG 1000\u00A00001 y 1000\u00A00002 · dic 2026']);
    expect(dos.lineas, ['TAG 1000\u00A00003 · oct y nov 2026 + anualidad']);
    expect(dos.de, 2);
    expect(esPagoDeVarios(a), isTrue);
    expect(esPagoDeVarios(_vista()), isFalse);
  });

  test('lo vencido va aparte, y la mensualidad es solo la del mes', () {
    final [t] = tagsDelPagar(
      _vista(
        renglones: [
          _renglon(
            desde: '2026-10',
            meses: 3,
            importe: 150000,
            opcion: const OpcionAnual(
              elegida: false,
              desde: '2026-12',
              hasta: '2027-11',
              importeCentavos: 700000,
              vencidasCentavos: 100000,
              vencidasDesde: '2026-10',
              vencidasMeses: 2,
            ),
          ),
        ],
      ),
    );
    expect(t.vencidas!.meses, 'oct y nov 2026');
    expect(t.vencidas!.centavos, 100000);
    expect(t.mensual.meses, 'dic 2026');
    expect(t.mensual.centavos, 50000);
    expect(t.anual!.centavos, 600000);
  });

  test('un cargo que no se conoce también sale en el resumen', () {
    final lineas = lineasDelResumen(
      _vista(renglones: [_renglon(tipo: TipoConcepto.otro, importe: 123)]),
    );
    expect(lineas.single.concepto, 'Otros cargos');
    expect(lineas.single.centavos, 123);
  });

  group('en qué quedó', () {
    test('cada estado de la API', () {
      Desenlace d(PagoEnLinea p) => desenlaceDe(p, _ahora);
      expect(d(_pago(EstadoPago.creando)), Desenlace.preparando);
      expect(
        d(_pago(EstadoPago.pendiente, conSpei: true)),
        Desenlace.esperando,
      );
      // Sin referencia: vencida solo si ya pasó la hora.
      expect(d(_pago(EstadoPago.pendiente)), Desenlace.preparando);
      expect(d(_pago(EstadoPago.pendiente, expira: _ahora)), Desenlace.vencida);
      expect(d(_pago(EstadoPago.expirado)), Desenlace.vencida);
      expect(
        d(_pago(EstadoPago.expirado, motivo: 'CANCELADO')),
        Desenlace.cancelada,
      );
      expect(
        d(_pago(EstadoPago.pendiente, medio: MedioPago.tarjeta)),
        Desenlace.otroMedio,
      );
      expect(d(_pago(EstadoPago.desconocido)), Desenlace.desconocido);
      expect(Desenlace.desconocido.consulta, isNull);
      expect(Desenlace.preparando.consulta, const Duration(seconds: 3));
      expect(Desenlace.esperando.consulta, const Duration(seconds: 30));
    });

    test('un motivo que no se conoce no se inventa', () {
      expect(
        motivoDeDevolucion(_pago(EstadoPago.porReembolsar, motivo: 'NUEVO')),
        isNull,
      );
    });

    test('hasta cuándo quedó cada TAG, y volver con lo mismo elegido', () {
      const conceptos = [
        ConceptoPago(
          tipo: TipoConcepto.mensual,
          tagId: 'a',
          numero: '10000001',
          desdeMes: '2026-10',
          hastaMes: '2026-11',
          meses: 2,
        ),
        ConceptoPago(
          tipo: TipoConcepto.anual,
          tagId: 'a',
          numero: '10000001',
          desdeMes: '2026-12',
          hastaMes: '2027-11',
          meses: 12,
        ),
      ];
      final [(mes, numeros)] = pagadosHasta(conceptos);
      expect(mes, 'nov 2027');
      expect(numeros, ['1000\u00A00001']);
      expect(quePagaste(conceptos), 'Oct y nov 2026 + anualidad · 1 TAG');
      expect(anualesDe(_pago(EstadoPago.expirado, conceptos: conceptos)), [
        'a',
      ]);
    });
  });

  test('qué se dice si no se generó, y si se puede repetir', () {
    AvisoAlPagar? a(ErrorApi e) => avisoAlPagar(e, _ahora);
    expect(a(error(401, 'NO_AUTENTICADO')), isNull);
    expect(a(error(409, 'TERMINOS_DESACTUALIZADOS')), isNull);
    expect(a(error(409, 'PAGO_EN_CURSO'))!.bloquea, isTrue);
    expect(a(error(422, 'TOPE_EXCEDIDO'))!.bloquea, isTrue);
    expect(a(error(409, 'PAGO_DESACTUALIZADO'))!.cambioLaCuenta, isTrue);
    expect(a(error(502, 'PASARELA_FALLO'))!.bloquea, isFalse);
    final limite = a(
      error(
        429,
        'DEMASIADOS_INTENTOS',
        detalles: {'reintentarEnSegundos': 2400},
      ),
    )!;
    expect(limite.texto, contains('a las 18:40'));
    expect(
      a(error(429, 'DEMASIADOS_INTENTOS'))!.texto,
      contains('en una hora'),
    );
  });
}
