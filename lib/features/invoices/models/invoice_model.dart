/// Invoice issued by the backend for every successful payment
/// (`/api/v1/invoice`). All numeric fields are parsed defensively because the
/// API may send them as int, double or string.
class InvoiceModel {
  final String id;
  final String invoiceNumber;
  final String paymentId;
  final String orderId;
  final String orderModel;
  final String paymentType;
  final String title;
  final InvoiceBilledTo billedTo;
  final List<InvoiceItem> items;
  final double subtotal;
  final double discount;
  final String couponCode;
  final double total;
  final String currency;
  final String paymentMethod;
  final String transactionId;
  final DateTime? paidAt;
  final String status;
  final List<InvoiceRefund> refunds;
  final double refundedAmount;
  final DateTime? createdAt;

  const InvoiceModel({
    required this.id,
    required this.invoiceNumber,
    required this.paymentId,
    required this.orderId,
    required this.orderModel,
    required this.paymentType,
    required this.title,
    required this.billedTo,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.couponCode,
    required this.total,
    required this.currency,
    required this.paymentMethod,
    required this.transactionId,
    required this.paidAt,
    required this.status,
    required this.refunds,
    required this.refundedAmount,
    required this.createdAt,
  });

  /// Amount kept after refunds.
  double get netAmount {
    final net = total - refundedAmount;
    return net < 0 ? 0 : net;
  }

  bool get hasRefunds => refundedAmount > 0 || refunds.isNotEmpty;

  /// Paid date, falling back to the creation date.
  DateTime? get date => paidAt ?? createdAt;

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    final itemsRaw = json['items'];
    final refundsRaw = json['refunds'];
    final billedRaw = json['billedTo'];

    final refunds = refundsRaw is List
        ? refundsRaw
            .whereType<Map>()
            .map((e) => InvoiceRefund.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <InvoiceRefund>[];

    var refunded = parseNum(json['refundedAmount']);
    if (refunded == 0 && refunds.isNotEmpty) {
      refunded = refunds.fold<double>(0, (sum, r) => sum + r.amount);
    }

    return InvoiceModel(
      id: parseId(json['_id'] ?? json['id']),
      invoiceNumber: parseString(json['invoiceNumber']),
      paymentId: parseId(json['payment']),
      orderId: parseId(json['order']),
      orderModel: parseString(json['orderModel']),
      paymentType: parseString(json['paymentType']),
      title: parseString(json['title']),
      billedTo: billedRaw is Map
          ? InvoiceBilledTo.fromJson(Map<String, dynamic>.from(billedRaw))
          : const InvoiceBilledTo(name: '', email: '', phone: ''),
      items: itemsRaw is List
          ? itemsRaw
              .whereType<Map>()
              .map((e) => InvoiceItem.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : <InvoiceItem>[],
      subtotal: parseNum(json['subtotal']),
      discount: parseNum(json['discount']),
      couponCode: parseString(json['couponCode']),
      total: parseNum(json['total']),
      currency: parseString(json['currency'], fallback: 'BDT'),
      paymentMethod: parseString(json['paymentMethod']),
      transactionId: parseString(json['transactionId']),
      paidAt: parseDate(json['paidAt']),
      status: parseString(json['status'], fallback: 'paid'),
      refunds: refunds,
      refundedAmount: refunded,
      createdAt: parseDate(json['createdAt']),
    );
  }

  // ── Defensive parsers ───────────────────────────────────────────────────
  static double parseNum(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? 0;
    return 0;
  }

  static String parseString(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  /// Reference fields may arrive as a plain id or a populated object.
  static String parseId(dynamic value) {
    if (value is Map) return parseString(value['_id'] ?? value['id']);
    return parseString(value);
  }

  static DateTime? parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString())?.toLocal();
  }
}

class InvoiceBilledTo {
  final String name;
  final String email;
  final String phone;

  const InvoiceBilledTo({
    required this.name,
    required this.email,
    required this.phone,
  });

  bool get isEmpty => name.isEmpty && email.isEmpty && phone.isEmpty;

  factory InvoiceBilledTo.fromJson(Map<String, dynamic> json) {
    return InvoiceBilledTo(
      name: InvoiceModel.parseString(json['name']),
      email: InvoiceModel.parseString(json['email']),
      phone: InvoiceModel.parseString(json['phone']),
    );
  }
}

class InvoiceItem {
  final String description;
  final double quantity;
  final double unitPrice;
  final double amount;

  const InvoiceItem({
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.amount,
  });

  factory InvoiceItem.fromJson(Map<String, dynamic> json) {
    final quantity = json['quantity'] == null
        ? 1.0
        : InvoiceModel.parseNum(json['quantity']);
    final unitPrice = InvoiceModel.parseNum(json['unitPrice']);
    final amount = json['amount'] == null
        ? quantity * unitPrice
        : InvoiceModel.parseNum(json['amount']);
    return InvoiceItem(
      description: InvoiceModel.parseString(json['description']),
      quantity: quantity,
      unitPrice: unitPrice,
      amount: amount,
    );
  }
}

class InvoiceRefund {
  final double amount;
  final String method;
  final String transactionId;
  final DateTime? refundedAt;

  const InvoiceRefund({
    required this.amount,
    required this.method,
    required this.transactionId,
    required this.refundedAt,
  });

  factory InvoiceRefund.fromJson(Map<String, dynamic> json) {
    return InvoiceRefund(
      amount: InvoiceModel.parseNum(json['amount']),
      method: InvoiceModel.parseString(json['method']),
      transactionId: InvoiceModel.parseString(json['transactionId']),
      refundedAt: InvoiceModel.parseDate(json['refundedAt']),
    );
  }
}

/// One page of `/invoice/my`.
class InvoicePage {
  final List<InvoiceModel> invoices;
  final int page;
  final int pages;
  final int total;

  const InvoicePage({
    required this.invoices,
    required this.page,
    required this.pages,
    required this.total,
  });

  bool get hasMore => page < pages;
}
