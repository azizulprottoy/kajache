import 'dart:io';

import 'package:get/get.dart';

import '../../core/utils/app_services.dart';
import '../../core/utils/translation_keys.dart';
import '../../shared/widgets/app_image_picker.dart';
import '../booking/view/widgets/system_fee_payment_dialog.dart';
import '../payments/gateway/gateway_checkout.dart';
import '../payments/gateway/gateway_models.dart';
import '../profile/repository/profile_repository.dart';
import 'verification_models.dart';
import 'verification_repository.dart';

/// Technician "Verify & Plan": the two things the API checks before any bid
/// (approved verification + active subscription). Mirrors the web's
/// TechnicianVerificationAndSubscription component.
class VerificationController extends GetxController {
  final VerificationRepository _repository = VerificationRepository();

  final isLoading = true.obs;
  final subscription = Rxn<TechnicianSubscription>();
  final requirements = <VerificationRequirement>[].obs;
  final submitted = <String, SubmittedDocument>{}.obs;

  // Per requirement code
  final frontFiles = <String, File>{}.obs;
  final backFiles = <String, File>{}.obs;
  final docNumbers = <String, String>{};
  final uploadingCode = ''.obs;
  final subscribingPlanId = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadAll();
  }

  Future<void> loadAll() async {
    isLoading.value = true;
    try {
      final results = await Future.wait([
        _repository.getRequirements().catchError(
          (_) => <VerificationRequirement>[],
        ),
        _repository
            .getMySubscription()
            .then<TechnicianSubscription?>((s) => s)
            .catchError((_) => null),
        _loadSubmittedDocs(),
      ]);
      requirements.assignAll(results[0] as List<VerificationRequirement>);
      subscription.value = results[1] as TechnicianSubscription?;
      final docs = results[2] as Map<String, SubmittedDocument>;
      submitted.assignAll(docs);
      for (final doc in docs.values) {
        docNumbers.putIfAbsent(doc.code, () => doc.number);
      }
    } finally {
      if (!isClosed) isLoading.value = false;
    }
  }

  Future<Map<String, SubmittedDocument>> _loadSubmittedDocs() async {
    try {
      final profile = await ProfileRepository().getMyProfile();
      final raw = profile.detail['verificationDocuments'];
      if (raw is! List) return {};
      return {
        for (final item in raw.whereType<Map>())
          if ((item['documentCode']?.toString() ?? '').isNotEmpty)
            item['documentCode'].toString(): SubmittedDocument.fromJson(
              Map<String, dynamic>.from(item),
            ),
      };
    } catch (_) {
      return {};
    }
  }

  Future<void> pickFile(String code, {required bool back}) async {
    final file = await AppImagePicker.pickOne(quality: 85, maxSide: 2000);
    if (file == null) return;
    (back ? backFiles : frontFiles)[code] = file;
  }

  Future<void> uploadDocument(VerificationRequirement requirement) async {
    final front = frontFiles[requirement.code];
    if (front == null) {
      AppServices.showWarning(
        TKeys.selectDocumentFile.trParams({'name': requirement.name}),
        title: TKeys.documentRequired.tr,
      );
      return;
    }
    if (uploadingCode.value.isNotEmpty) return;
    uploadingCode.value = requirement.code;
    try {
      await _repository.uploadDocument(
        requirement: requirement,
        front: front,
        back: backFiles[requirement.code],
        documentNumber: docNumbers[requirement.code] ?? '',
      );
      frontFiles.remove(requirement.code);
      backFiles.remove(requirement.code);
      AppServices.showSuccess(
        TKeys.documentSubmitted.trParams({'name': requirement.name}),
        title: TKeys.success.tr,
      );
      await loadAll();
    } catch (e) {
      AppServices.showApiError(e);
    } finally {
      if (!isClosed) uploadingCode.value = '';
    }
  }

  /// Free plans activate at once. Paid plans: online gateway (the server
  /// applies the payment itself) or a manual transfer with transaction ID.
  Future<void> subscribe(SubscriptionPlan plan) async {
    if (subscribingPlanId.value.isNotEmpty) return;

    if (plan.isFree) {
      await _activate(plan, paymentMethod: 'free');
      return;
    }

    final payment = await Get.dialog<SystemFeePaymentResult>(
      SystemFeePaymentDialog(
        systemFee: plan.price,
        title: TKeys.subscribeToPlan.trParams({'name': plan.name}),
        message: TKeys.subscriptionPayInfo.trParams({
          'name': plan.name,
          'days': '${plan.durationDays}',
          'price': '${plan.price}',
        }),
        allowWallet: false,
        showRefundGuarantee: false,
      ),
    );
    if (payment == null) return;

    final gateway = payment.gateway;
    if (gateway != null) {
      subscribingPlanId.value = plan.id;
      try {
        final status = await GatewayCheckout.pay(
          gateway: gateway,
          purpose: GatewayPurpose.subscriptionFee,
          refId: plan.id,
        );
        if (status == GatewayPaymentStatus.success) {
          AppServices.showSuccess(
            TKeys.planActivated.trParams({'name': plan.name}),
            title: TKeys.success.tr,
          );
        }
        await loadAll();
      } finally {
        if (!isClosed) subscribingPlanId.value = '';
      }
      return;
    }

    await _activate(
      plan,
      paymentMethod: payment.paymentMethod,
      transactionId: payment.transactionId,
    );
  }

  Future<void> _activate(
    SubscriptionPlan plan, {
    required String paymentMethod,
    String transactionId = '',
  }) async {
    subscribingPlanId.value = plan.id;
    try {
      await _repository.subscribe(
        planId: plan.id,
        paymentMethod: paymentMethod,
        transactionId: transactionId,
      );
      AppServices.showSuccess(
        TKeys.planActivated.trParams({'name': plan.name}),
        title: TKeys.success.tr,
      );
      await loadAll();
    } catch (e) {
      AppServices.showApiError(e);
    } finally {
      if (!isClosed) subscribingPlanId.value = '';
    }
  }
}
