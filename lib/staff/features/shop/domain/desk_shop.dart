import '../../../../core/money/money.dart';
import '../../../../core/time/local_date.dart';

/// How many of a product a branch has.
typedef BranchStock = ({int id, String name, int inStock});

/// A product of the desk shop (the gym platform's ADR 0073), with how many
/// are left at each branch the staff member works at.
final class StockItem {
  const StockItem({
    required this.id,
    required this.name,
    required this.price,
    required this.lowStockAt,
    required this.branches,
    required this.isRunningLow,
  });

  final int id;
  final String name;
  final Money price;

  /// A branch with this many or fewer is running low.
  final int lowStockAt;
  final List<BranchStock> branches;

  /// At any branch that stocks it, or never stocked at any of them.
  final bool isRunningLow;

  int leftAt(int branchId) => branches.where((branch) => branch.id == branchId).firstOrNull?.inStock ?? 0;
}

typedef ShopSaleLine = ({String name, int quantity, Money unitPrice, Money amount});
typedef ShopSalePayment = ({String receiptNumber, String method, Money amount, bool voided});

/// Products sold at the desk, to a member or a walk-in: paid at once, or
/// for a member put on an invoice to pay later.
final class ShopSale {
  const ShopSale({
    required this.id,
    required this.number,
    required this.branchName,
    required this.soldOn,
    required this.lines,
    required this.total,
    required this.payments,
    required this.soldBy,
    this.buyer,
    this.invoiceNumber,
    this.isVoided = false,
    this.voidReason,
  });

  final int id;

  /// `SALE-4`.
  final String number;
  final String branchName;
  final LocalDate soldOn;
  final List<ShopSaleLine> lines;
  final Money total;

  /// Empty when it is on an invoice, which is paid like any other.
  final List<ShopSalePayment> payments;
  final String soldBy;

  /// Null for a walk-in.
  final ({int id, String name, String phone})? buyer;
  final String? invoiceNumber;
  final bool isVoided;
  final String? voidReason;
}

enum ShopSaleFilter { all, walkIns, voided }
