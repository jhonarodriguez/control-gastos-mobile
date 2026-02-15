import 'dart:convert';

class ConfigUtils {
  static const List<String> monthNames = <String>[
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static const List<String> defaultCategories = <String>[
    'Vivienda',
    'Alimentacion',
    'Servicios',
    'Transporte',
    'Salud/Bienestar',
    'Entretenimiento',
    'Tecnologia',
    'Compras',
    'Educacion',
    'Otros',
    'Descuentos',
  ];

  static const List<String> defaultRetiroItems = <String>['gasto:arriendo'];
  static const List<String> defaultMoviiItems = <String>[
    'gasto:netflix',
    'gasto:youtube_premium',
    'gasto:google_drive',
    'gasto:mercadolibre',
    'gasto:hbo_max',
    'gasto:pago_app_fitia',
    'gasto:sub_facebook_don_j',
  ];

  static Map<String, dynamic> deepCopy(Map<String, dynamic> source) {
    return jsonDecode(jsonEncode(source)) as Map<String, dynamic>;
  }

  static Map<String, dynamic> normalizeConfig(Map<String, dynamic> input) {
    final Map<String, dynamic> config = deepCopy(input);

    config['usuario'] = _asMap(config['usuario']);
    config['usuario']['nombre'] ??= '';

    config['sueldo'] = _asMap(config['sueldo']);
    config['sueldo']['valor_fijo'] = toDouble(config['sueldo']['valor_fijo']);
    config['sueldo']['moneda'] ??= 'COP';

    config['presupuesto_variables'] = toDouble(config['presupuesto_variables']);

    config['gastos_fijos'] = _asMap(config['gastos_fijos']);
    config['deudas_fijas'] = _asMap(config['deudas_fijas']);

    config['saldo_bancario'] = _asMap(config['saldo_bancario']);
    config['saldo_bancario']['valor_actual'] =
        toDouble(config['saldo_bancario']['valor_actual']);
    config['saldo_bancario']['moneda'] ??= 'COP';
    config['saldo_bancario']['ultima_actualizacion'] ??= null;
    config['saldo_bancario']['notas'] ??= '';

    config['historial_saldos'] = _asMap(config['historial_saldos']);
    config['historial_saldos']['saldo_mes_anterior'] =
        toDouble(config['historial_saldos']['saldo_mes_anterior']);
    config['historial_saldos']['mes_anterior'] ??= '';
    config['historial_saldos']['saldos_mensuales'] =
        _asMap(config['historial_saldos']['saldos_mensuales']);
    _migrateLegacyHistory(config['historial_saldos'] as Map<String, dynamic>);

    config['flujos_efectivo'] = _asMap(config['flujos_efectivo']);
    final List<dynamic> retiroRaw =
        _asList(config['flujos_efectivo']['retiro_efectivo_items']);
    final List<dynamic> moviiRaw =
        _asList(config['flujos_efectivo']['movii_items']);
    config['flujos_efectivo']['retiro_efectivo_items'] =
        retiroRaw.whereType<String>().toSet().toList();
    config['flujos_efectivo']['movii_items'] =
        moviiRaw.whereType<String>().toSet().toList();
    if ((config['flujos_efectivo']['retiro_efectivo_items'] as List<dynamic>).isEmpty) {
      config['flujos_efectivo']['retiro_efectivo_items'] = defaultRetiroItems;
    }
    if ((config['flujos_efectivo']['movii_items'] as List<dynamic>).isEmpty) {
      config['flujos_efectivo']['movii_items'] = defaultMoviiItems;
    }

    final List<dynamic> categoriesRaw = _asList(config['categorias_gastos']);
    final List<String> categories = categoriesRaw.whereType<String>().toList();
    config['categorias_gastos'] = categories.isEmpty ? defaultCategories : categories;

    config['google_drive'] = _asMap(config['google_drive']);
    config['google_drive']['archivo_excel_id'] ??= '';
    config['google_drive']['carpeta_backup_id'] ??= '';

    config['automatizacion'] = _asMap(config['automatizacion']);
    config['automatizacion']['hora_creacion_hoja'] ??= '00:01';
    config['automatizacion']['formato_fecha'] ??= 'YYYY-MM-DD';

    ensureCurrentMonthRecord(config);
    normalizeFlowSelections(config);

    return config;
  }

  static void _migrateLegacyHistory(Map<String, dynamic> historial) {
    final Map<String, dynamic> mensual = _asMap(historial['saldos_mensuales']);
    final List<String> keys = historial.keys.toList();
    for (final String key in keys) {
      if (!RegExp(r'^\d{4}-\d{2}$').hasMatch(key)) {
        continue;
      }
      final dynamic value = historial[key];
      if (!mensual.containsKey(key) && value is Map) {
        mensual[key] = _asMap(value);
      }
      historial.remove(key);
    }
    historial['saldos_mensuales'] = mensual;
  }

  static Map<String, dynamic> ensureCurrentMonthRecord(
    Map<String, dynamic> config, {
    DateTime? date,
  }) {
    final Map<String, dynamic> historial = _asMap(config['historial_saldos']);
    final Map<String, dynamic> mensual = _asMap(historial['saldos_mensuales']);
    final String key = currentMonthKey(date);

    final Map<String, dynamic> existing = _asMap(mensual[key]);
    final List<Map<String, dynamic>> normalizedIncomes = _asList(existing['ingresos_extra'])
        .whereType<Map>()
        .map((Map item) => _asMap(item))
        .toList();
    existing['ingresos_extra'] = normalizedIncomes;

    mensual[key] = existing;
    historial['saldos_mensuales'] = mensual;
    config['historial_saldos'] = historial;
    return existing;
  }

  static Map<String, dynamic> currentMonthRecord(Map<String, dynamic> config) {
    final Map<String, dynamic> historial = _asMap(config['historial_saldos']);
    final Map<String, dynamic> mensual = _asMap(historial['saldos_mensuales']);
    return _asMap(mensual[currentMonthKey()]);
  }

  static String currentMonthKey([DateTime? date]) {
    final DateTime now = date ?? DateTime.now();
    final String month = now.month.toString().padLeft(2, '0');
    return '${now.year}-$month';
  }

  static String nextMonthKey([DateTime? date]) {
    final DateTime now = date ?? DateTime.now();
    final DateTime next = DateTime(now.year, now.month + 1, 1);
    final String month = next.month.toString().padLeft(2, '0');
    return '${next.year}-$month';
  }

  static String monthLabelFromKey(String key) {
    final List<String> parts = key.split('-');
    if (parts.length != 2) {
      return key;
    }
    final int month = int.tryParse(parts[1]) ?? 1;
    final int safeMonth = month < 1 ? 1 : (month > 12 ? 12 : month);
    final int idx = safeMonth - 1;
    return '${monthNames[idx]} ${parts[0]}';
  }

  static List<Map<String, dynamic>> extraIncomeItems(Map<String, dynamic> config) {
    final Map<String, dynamic> record = currentMonthRecord(config);
    return _asList(record['ingresos_extra'])
        .whereType<Map>()
        .map((Map item) => _asMap(item))
        .toList();
  }

  static double totalExtraIncome(Map<String, dynamic> config) {
    return extraIncomeItems(config)
        .fold<double>(0, (double sum, Map<String, dynamic> item) => sum + toDouble(item['valor']));
  }

  static double totalFixedExpenses(Map<String, dynamic> config) {
    final Map<String, dynamic> expenses = _asMap(config['gastos_fijos']);
    double total = 0;
    for (final dynamic value in expenses.values) {
      final Map<String, dynamic> item = _asMap(value);
      final bool active = item['activo'] is bool ? item['activo'] as bool : true;
      if (!active) {
        continue;
      }
      total += toDouble(item['valor']);
    }
    return total;
  }

  static double totalDebts(Map<String, dynamic> config) {
    final Map<String, dynamic> debts = _asMap(config['deudas_fijas']);
    double total = 0;
    for (final dynamic value in debts.values) {
      final Map<String, dynamic> item = _asMap(value);
      final bool active = item['activo'] is bool ? item['activo'] as bool : true;
      if (!active) {
        continue;
      }
      total += toDouble(item['valor']);
    }
    return total;
  }

  static double currentMonthStartBalance(Map<String, dynamic> config) {
    final Map<String, dynamic> historial = _asMap(config['historial_saldos']);
    final Map<String, dynamic> mensual = _asMap(historial['saldos_mensuales']);
    final Map<String, dynamic> current = _asMap(mensual[currentMonthKey()]);
    final double fromMonth = toDouble(current['saldo_inicial']);
    if (fromMonth > 0) {
      return fromMonth;
    }
    final double fallback = toDouble(historial['saldo_mes_anterior']);
    if (fallback > 0) {
      return fallback;
    }
    return toDouble(_asMap(config['saldo_bancario'])['valor_actual']);
  }

  static Map<String, Map<String, dynamic>> commitmentsById(Map<String, dynamic> config) {
    final Map<String, dynamic> expenses = _asMap(config['gastos_fijos']);
    final Map<String, dynamic> debts = _asMap(config['deudas_fijas']);
    final Map<String, Map<String, dynamic>> result = <String, Map<String, dynamic>>{};

    for (final MapEntry<String, dynamic> entry in expenses.entries) {
      final Map<String, dynamic> value = _asMap(entry.value);
      result['gasto:${entry.key}'] = <String, dynamic>{
        'id': 'gasto:${entry.key}',
        'tipo': 'Gasto fijo',
        'concepto': humanizeKey(entry.key),
        'valor': toDouble(value['valor']),
      };
    }
    for (final MapEntry<String, dynamic> entry in debts.entries) {
      final Map<String, dynamic> value = _asMap(entry.value);
      result['deuda:${entry.key}'] = <String, dynamic>{
        'id': 'deuda:${entry.key}',
        'tipo': 'Deuda',
        'concepto': humanizeKey(entry.key),
        'valor': toDouble(value['valor']),
      };
    }
    return result;
  }

  static void normalizeFlowSelections(Map<String, dynamic> config) {
    final Map<String, Map<String, dynamic>> commitments = commitmentsById(config);
    final Map<String, dynamic> flows = _asMap(config['flujos_efectivo']);

    for (final String key in <String>['retiro_efectivo_items', 'movii_items']) {
      final List<String> values = _asList(flows[key]).whereType<String>().toList();
      final List<String> normalized = <String>[];
      final Set<String> seen = <String>{};
      for (final String raw in values) {
        final String? normalizedId = normalizeFlowItem(raw, commitments);
        if (normalizedId == null || seen.contains(normalizedId)) {
          continue;
        }
        normalized.add(normalizedId);
        seen.add(normalizedId);
      }
      flows[key] = normalized;
    }

    if ((_asList(flows['retiro_efectivo_items']).whereType<String>().isEmpty)) {
      flows['retiro_efectivo_items'] = defaultRetiroItems;
    }
    if ((_asList(flows['movii_items']).whereType<String>().isEmpty)) {
      flows['movii_items'] = defaultMoviiItems;
    }

    config['flujos_efectivo'] = flows;
  }

  static String? normalizeFlowItem(
    String rawItem,
    Map<String, Map<String, dynamic>> commitments,
  ) {
    final String trimmed = rawItem.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (commitments.containsKey(trimmed)) {
      return trimmed;
    }

    final String legacy = trimmed.toLowerCase().replaceAll(' ', '_');
    final String gasto = 'gasto:$legacy';
    if (commitments.containsKey(gasto)) {
      return gasto;
    }
    final String deuda = 'deuda:$legacy';
    if (commitments.containsKey(deuda)) {
      return deuda;
    }
    return null;
  }

  static double flowTotal(Map<String, dynamic> config, String key) {
    final Map<String, Map<String, dynamic>> commitments = commitmentsById(config);
    final Map<String, dynamic> flows = _asMap(config['flujos_efectivo']);
    final List<String> selected = _asList(flows[key]).whereType<String>().toList();
    double total = 0;
    for (final String id in selected) {
      final Map<String, dynamic>? item = commitments[id];
      if (item == null) {
        continue;
      }
      total += toDouble(item['valor']);
    }
    return total;
  }

  static List<Map<String, dynamic>> upcomingItems(Map<String, dynamic> config) {
    final List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
    final Map<String, dynamic> expenses = _asMap(config['gastos_fijos']);
    final Map<String, dynamic> debts = _asMap(config['deudas_fijas']);

    for (final MapEntry<String, dynamic> entry in expenses.entries) {
      final Map<String, dynamic> value = _asMap(entry.value);
      items.add(<String, dynamic>{
        'tipo': 'Gasto fijo',
        'nombre': humanizeKey(entry.key),
        'valor': toDouble(value['valor']),
        'dia_cargo': toInt(value['dia_cargo']),
        'frecuencia': value['frecuencia']?.toString() ?? '',
      });
    }
    for (final MapEntry<String, dynamic> entry in debts.entries) {
      final Map<String, dynamic> value = _asMap(entry.value);
      items.add(<String, dynamic>{
        'tipo': 'Deuda',
        'nombre': humanizeKey(entry.key),
        'valor': toDouble(value['valor']),
        'dia_cargo': toInt(value['dia_cargo']),
        'frecuencia': value['frecuencia']?.toString() ?? '',
      });
    }

    items.sort((Map<String, dynamic> a, Map<String, dynamic> b) {
      final int dayA = toInt(a['dia_cargo']);
      final int dayB = toInt(b['dia_cargo']);
      return dayA.compareTo(dayB);
    });

    return items;
  }

  static String humanizeKey(String key) {
    return key
        .replaceAll('_', ' ')
        .split(' ')
        .where((String e) => e.isNotEmpty)
        .map((String e) => '${e[0].toUpperCase()}${e.substring(1)}')
        .join(' ');
  }

  static String slugify(String name) {
    return name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^a-z0-9_/-]'), '');
  }

  static double parseCurrencyInput(String raw) {
    final String sanitized = raw.trim();
    if (sanitized.isEmpty) {
      return 0;
    }
    String normalized = sanitized.replaceAll(RegExp(r'[^0-9,.-]'), '');
    if (normalized.contains(',') && normalized.contains('.')) {
      if (normalized.lastIndexOf(',') > normalized.lastIndexOf('.')) {
        normalized = normalized.replaceAll('.', '').replaceAll(',', '.');
      } else {
        normalized = normalized.replaceAll(',', '');
      }
    } else if (normalized.contains(',')) {
      final List<String> parts = normalized.split(',');
      if (parts.last.length == 2) {
        normalized = normalized.replaceAll(',', '.');
      } else {
        normalized = normalized.replaceAll(',', '');
      }
    } else if (normalized.contains('.')) {
      final List<String> parts = normalized.split('.');
      if (parts.last.length != 2) {
        normalized = normalized.replaceAll('.', '');
      }
    }
    return double.tryParse(normalized) ?? 0;
  }

  static double toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    if (value == null) {
      return 0;
    }
    if (value is String) {
      return parseCurrencyInput(value);
    }
    return 0;
  }

  static int toInt(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value) ?? 0;
    }
    return 0;
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      final Map<String, dynamic> map = <String, dynamic>{};
      value.forEach((dynamic key, dynamic val) {
        map[key.toString()] = val;
      });
      return map;
    }
    return <String, dynamic>{};
  }

  static List<dynamic> _asList(dynamic value) {
    if (value is List<dynamic>) {
      return value;
    }
    return <dynamic>[];
  }
}
