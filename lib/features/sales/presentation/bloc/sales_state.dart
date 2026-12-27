import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';
import '../../../product/domain/entities/product.dart';
import '../../domain/entities/sale.dart';

enum SalesStatus { initial, loading, loaded, success, error }

enum SalesPeriod { today, week, month, all }

class TopProductStat extends Equatable {
  final String productId;
  final String name;
  final double quantity;
  final String unit;
  final double revenue;
  final double profit;
  final double sharePercent;

  const TopProductStat({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.revenue,
    required this.profit,
    required this.sharePercent,
  });

  @override
  List<Object?> get props => [
        productId,
        name,
        quantity,
        unit,
        revenue,
        profit,
        sharePercent,
      ];
}

class SalesChartBucket extends Equatable {
  final String label;
  final String fullLabel;
  final double revenue;
  final double profit;
  final int invoiceCount;

  const SalesChartBucket({
    required this.label,
    required this.fullLabel,
    required this.revenue,
    required this.profit,
    required this.invoiceCount,
  });

  @override
  List<Object?> get props => [label, fullLabel, revenue, profit, invoiceCount];
}

class HourlyStat extends Equatable {
  final int hour;
  final double revenue;
  final int invoiceCount;

  const HourlyStat({
    required this.hour,
    required this.revenue,
    required this.invoiceCount,
  });

  String get formattedRange {
    final start = hour.toString().padLeft(2, '0');
    final end = ((hour + 1) % 24).toString().padLeft(2, '0');
    return '$start:00 - $end:00';
  }

  @override
  List<Object?> get props => [hour, revenue, invoiceCount];
}

class TimeOfDaySplit extends Equatable {
  final double morningRevenue; // 06:00 - 12:59
  final double afternoonRevenue; // 13:00 - 18:59
  final double eveningRevenue; // 19:00 - 05:59

  const TimeOfDaySplit({
    required this.morningRevenue,
    required this.afternoonRevenue,
    required this.eveningRevenue,
  });

  double get total => morningRevenue + afternoonRevenue + eveningRevenue;
  double get morningPct => total > 0 ? (morningRevenue / total) * 100 : 0;
  double get afternoonPct => total > 0 ? (afternoonRevenue / total) * 100 : 0;
  double get eveningPct => total > 0 ? (eveningRevenue / total) * 100 : 0;

  @override
  List<Object?> get props =>
      [morningRevenue, afternoonRevenue, eveningRevenue];
}

class SalesState extends Equatable {
  final SalesStatus status;
  final List<Sale> allSales;
  final SalesPeriod selectedPeriod;
  final String? messageKey;

  const SalesState({
    this.status = SalesStatus.initial,
    this.allSales = const [],
    this.selectedPeriod = SalesPeriod.today,
    this.messageKey,
  });

  List<Sale> get filteredSales {
    final now = DateTime.now();
    return allSales.where((sale) {
      switch (selectedPeriod) {
        case SalesPeriod.today:
          return sale.createdAt.year == now.year &&
              sale.createdAt.month == now.month &&
              sale.createdAt.day == now.day;
        case SalesPeriod.week:
          final start = DateTime(now.year, now.month, now.day)
              .subtract(const Duration(days: 6));
          return !sale.createdAt.isBefore(start);
        case SalesPeriod.month:
          return sale.createdAt.year == now.year &&
              sale.createdAt.month == now.month;
        case SalesPeriod.all:
          return true;
      }
    }).toList();
  }

  List<Sale> get previousPeriodActiveSales {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return allSales.where((sale) {
      if (sale.isCancelled) return false;
      switch (selectedPeriod) {
        case SalesPeriod.today:
          final yesterdayStart = todayStart.subtract(const Duration(days: 1));
          return !sale.createdAt.isBefore(yesterdayStart) &&
              sale.createdAt.isBefore(todayStart);
        case SalesPeriod.week:
          final thisWeekStart = todayStart.subtract(const Duration(days: 6));
          final prevWeekStart = thisWeekStart.subtract(const Duration(days: 7));
          return !sale.createdAt.isBefore(prevWeekStart) &&
              sale.createdAt.isBefore(thisWeekStart);
        case SalesPeriod.month:
          final prevMonth = DateTime(now.year, now.month - 1, 1);
          return sale.createdAt.year == prevMonth.year &&
              sale.createdAt.month == prevMonth.month;
        case SalesPeriod.all:
          return false;
      }
    }).toList();
  }

  List<Sale> get activeFilteredSales =>
      filteredSales.where((s) => !s.isCancelled).toList();

  int get cancelledInvoiceCount =>
      filteredSales.where((s) => s.isCancelled).length;

  double get totalRevenue =>
      activeFilteredSales.fold(0.0, (sum, s) => sum + s.totalAmount);

  double get totalCost =>
      activeFilteredSales.fold(0.0, (sum, s) => sum + s.totalCost);

  double get totalProfit =>
      activeFilteredSales.fold(0.0, (sum, s) => sum + s.netProfit);

  double get profitMarginPercent =>
      totalRevenue > 0 ? (totalProfit / totalRevenue) * 100 : 0.0;

  double get previousPeriodRevenue =>
      previousPeriodActiveSales.fold(0.0, (sum, s) => sum + s.totalAmount);

  double? get revenueGrowthPercent {
    if (selectedPeriod == SalesPeriod.all) return null;
    final prev = previousPeriodRevenue;
    if (prev <= 0) {
      return totalRevenue > 0 ? 100.0 : null;
    }
    return ((totalRevenue - prev) / prev) * 100;
  }

  int get activeInvoiceCount => activeFilteredSales.length;

  double get averageTicket =>
      activeInvoiceCount == 0 ? 0.0 : totalRevenue / activeInvoiceCount;

  double get highestSale {
    if (activeFilteredSales.isEmpty) return 0.0;
    return activeFilteredSales
        .map((s) => s.totalAmount)
        .reduce((a, b) => a > b ? a : b);
  }

  double get lowestSale {
    if (activeFilteredSales.isEmpty) return 0.0;
    return activeFilteredSales
        .map((s) => s.totalAmount)
        .reduce((a, b) => a < b ? a : b);
  }

  int get totalLineItemsSold => activeFilteredSales.fold(
        0,
        (sum, sale) =>
            sum +
            sale.items.fold(
              0,
              (itemSum, item) =>
                  itemSum + (item.isWeighted ? 1 : item.quantity.round()),
            ),
      );

  /// Generates time-series buckets for the interactive Revenue & Profit bar chart.
  List<SalesChartBucket> get chartBuckets {
    final now = DateTime.now();
    final sales = activeFilteredSales;

    switch (selectedPeriod) {
      case SalesPeriod.today:
        // Show 8 two-hour blocks across the day (08h..22h, or all hours with sales)
        final hourMap = <int, ({double rev, double prof, int count})>{};
        int minHour = 8;
        int maxHour = 22;
        for (final s in sales) {
          final h = s.createdAt.hour;
          if (h < minHour) minHour = h;
          if (h > maxHour) maxHour = h;
          final curr = hourMap[h];
          hourMap[h] = (
            rev: (curr?.rev ?? 0) + s.totalAmount,
            prof: (curr?.prof ?? 0) + s.netProfit,
            count: (curr?.count ?? 0) + 1,
          );
        }
        // Group into 2-hour slots so labels stay ultra-clean on phone screens
        final startSlot = (minHour ~/ 2) * 2;
        final endSlot = ((maxHour ~/ 2) * 2).clamp(startSlot, 22);
        final buckets = <SalesChartBucket>[];
        for (int h = startSlot; h <= endSlot; h += 2) {
          final a = hourMap[h];
          final b = hourMap[h + 1];
          final rev = (a?.rev ?? 0) + (b?.rev ?? 0);
          final prof = (a?.prof ?? 0) + (b?.prof ?? 0);
          final cnt = (a?.count ?? 0) + (b?.count ?? 0);
          final hStr = h.toString().padLeft(2, '0');
          final endHStr = ((h + 2) % 24).toString().padLeft(2, '0');
          buckets.add(SalesChartBucket(
            label: '${hStr}h',
            fullLabel: '$hStr:00 - $endHStr:00',
            revenue: rev,
            profit: prof,
            invoiceCount: cnt,
          ));
        }
        return buckets;

      case SalesPeriod.week:
        final todayStart = DateTime(now.year, now.month, now.day);
        final buckets = <SalesChartBucket>[];
        for (int i = 6; i >= 0; i--) {
          final day = todayStart.subtract(Duration(days: i));
          double rev = 0, prof = 0;
          int cnt = 0;
          for (final s in sales) {
            if (s.createdAt.year == day.year &&
                s.createdAt.month == day.month &&
                s.createdAt.day == day.day) {
              rev += s.totalAmount;
              prof += s.netProfit;
              cnt++;
            }
          }
          buckets.add(SalesChartBucket(
            label: DateFormat('dd/MM').format(day),
            fullLabel: DateFormat('dd/MM/yyyy').format(day),
            revenue: rev,
            profit: prof,
            invoiceCount: cnt,
          ));
        }
        return buckets;

      case SalesPeriod.month:
        // Group current month into 5 clean week blocks (1-7, 8-14, 15-21, 22-28, 29-31)
        final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
        final ranges = <(int, int)>[
          (1, 7),
          (8, 14),
          (15, 21),
          (22, 28),
          if (daysInMonth > 28) (29, daysInMonth),
        ];
        return ranges.map((r) {
          double rev = 0, prof = 0;
          int cnt = 0;
          for (final s in sales) {
            if (s.createdAt.day >= r.$1 && s.createdAt.day <= r.$2) {
              rev += s.totalAmount;
              prof += s.netProfit;
              cnt++;
            }
          }
          return SalesChartBucket(
            label: '${r.$1}-${r.$2}',
            fullLabel: '${r.$1}–${r.$2}/${now.month.toString().padLeft(2, '0')}',
            revenue: rev,
            profit: prof,
            invoiceCount: cnt,
          );
        }).toList();

      case SalesPeriod.all:
        // Last 6 months including current month
        final buckets = <SalesChartBucket>[];
        for (int i = 5; i >= 0; i--) {
          final monthDate = DateTime(now.year, now.month - i, 1);
          double rev = 0, prof = 0;
          int cnt = 0;
          for (final s in sales) {
            if (s.createdAt.year == monthDate.year &&
                s.createdAt.month == monthDate.month) {
              rev += s.totalAmount;
              prof += s.netProfit;
              cnt++;
            }
          }
          buckets.add(SalesChartBucket(
            label: DateFormat('MM/yy').format(monthDate),
            fullLabel: DateFormat('MM/yyyy').format(monthDate),
            revenue: rev,
            profit: prof,
            invoiceCount: cnt,
          ));
        }
        return buckets;
    }
  }

  /// Hourly distribution across active filtered sales
  List<HourlyStat> get hourlyStats {
    final map = <int, ({double rev, int count})>{};
    for (final s in activeFilteredSales) {
      final h = s.createdAt.hour;
      final curr = map[h];
      map[h] = (
        rev: (curr?.rev ?? 0) + s.totalAmount,
        count: (curr?.count ?? 0) + 1,
      );
    }
    final list = map.entries
        .map((e) => HourlyStat(
              hour: e.key,
              revenue: e.value.rev,
              invoiceCount: e.value.count,
            ))
        .toList()
      ..sort((a, b) => b.revenue.compareTo(a.revenue));
    return list;
  }

  HourlyStat? get peakHour => hourlyStats.isNotEmpty ? hourlyStats.first : null;

  HourlyStat? get quietestActiveHour =>
      hourlyStats.length > 1 ? hourlyStats.last : null;

  TimeOfDaySplit get timeOfDaySplit {
    double morning = 0, afternoon = 0, evening = 0;
    for (final s in activeFilteredSales) {
      final h = s.createdAt.hour;
      if (h >= 6 && h < 13) {
        morning += s.totalAmount;
      } else if (h >= 13 && h < 19) {
        afternoon += s.totalAmount;
      } else {
        evening += s.totalAmount;
      }
    }
    return TimeOfDaySplit(
      morningRevenue: morning,
      afternoonRevenue: afternoon,
      eveningRevenue: evening,
    );
  }

  List<TopProductStat> _aggregateProducts() {
    final map = <String,
        ({
          String id,
          String name,
          double qty,
          String unit,
          double rev,
          double prof,
        })>{};

    for (final sale in activeFilteredSales) {
      for (final item in sale.items) {
        final key =
            item.isQuickSale ? 'quick:${item.productName}' : item.productId;
        final existing = map[key];
        if (existing != null) {
          map[key] = (
            id: existing.id,
            name: existing.name,
            qty: existing.qty + item.quantity,
            unit: existing.unit,
            rev: existing.rev + item.total,
            prof: existing.prof + item.profit,
          );
        } else {
          map[key] = (
            id: item.productId,
            name: item.productName,
            qty: item.quantity,
            unit: item.unit,
            rev: item.total,
            prof: item.profit,
          );
        }
      }
    }

    final totalRev = totalRevenue;
    return map.values
        .map((e) => TopProductStat(
              productId: e.id,
              name: e.name,
              quantity: e.qty,
              unit: e.unit,
              revenue: e.rev,
              profit: e.prof,
              sharePercent: totalRev > 0 ? (e.rev / totalRev) * 100 : 0.0,
            ))
        .toList();
  }

  List<TopProductStat> get topProducts {
    final list = _aggregateProducts()
      ..sort((a, b) => b.revenue.compareTo(a.revenue));
    return list.take(6).toList();
  }

  List<TopProductStat> get mostProfitableProducts {
    final list = _aggregateProducts()
      ..sort((a, b) => b.profit.compareTo(a.profit));
    return list.take(6).toList();
  }

  /// Cross-references full product catalog to find least-sold & zero-sale products!
  List<TopProductStat> slowMovingProducts(List<Product> catalog) {
    final soldById = <String, TopProductStat>{};
    for (final stat in _aggregateProducts()) {
      soldById[stat.productId] = stat;
    }

    final list = catalog.map((product) {
      final sold = soldById[product.id];
      if (sold != null) return sold;
      return TopProductStat(
        productId: product.id,
        name: product.name,
        quantity: 0,
        unit: product.unit,
        revenue: 0,
        profit: 0,
        sharePercent: 0,
      );
    }).toList()
      ..sort((a, b) => a.revenue.compareTo(b.revenue));

    return list.take(6).toList();
  }

  SalesState copyWith({
    SalesStatus? status,
    List<Sale>? allSales,
    SalesPeriod? selectedPeriod,
    String? messageKey,
    bool clearMessage = false,
  }) {
    return SalesState(
      status: status ?? this.status,
      allSales: allSales ?? this.allSales,
      selectedPeriod: selectedPeriod ?? this.selectedPeriod,
      messageKey: clearMessage ? null : (messageKey ?? this.messageKey),
    );
  }

  @override
  List<Object?> get props => [status, allSales, selectedPeriod, messageKey];
}
