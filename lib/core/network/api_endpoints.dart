class ApiEndpoints {
  ApiEndpoints._();

  // Auth
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String forgotPassword = '/auth/forgot-password';
  static const String verifyResetCode = '/auth/verify-reset-code';
  static const String resetPassword = '/auth/reset-password';
  static const String googleAuthConfig = '/auth/google/config';
  static const String googleAuth = '/auth/google';
  // Public integration settings (password-reset OTP channel)
  static const String integrationsPublic = '/integrations/public';

  // Payment gateways (EPS / bKash redirect checkout)
  static const String gatewayAvailability = '/gateway/availability';
  static String gatewayCreatePayment(String gateway) => '/$gateway/create-payment';
  static String gatewayQueryPayment(String gateway) => '/$gateway/query-payment';

  // Invoices (one per successful payment)
  static const String myInvoices = '/invoice/my';
  static String invoiceById(String id) => '/invoice/$id';
  static String invoiceHtml(String id) => '/invoice/$id/html';
  static String invoicePdf(String id) => '/invoice/$id/pdf';
  static String legalPage(String slug) => '/legal-pages/public/$slug';

  // Technician verification documents + monthly subscription (bidding gate)
  static const String verificationRequirements = '/verification-documents/requirements';
  static const String verificationUpload = '/verification-documents/upload';
  static const String mySubscription = '/subscriptions/my';
  static const String subscribe = '/subscriptions/subscribe';
  static String invoiceByPayment(String paymentId) =>
      '/invoice/payment/$paymentId';

  // Users
  static const String users = '/users';
  static String userById(String id) => '/users/$id';

  // Profile
  static const String profileMe = '/profile/me';
  static const String profileUpdate = '/profile/update';
  static const String profileDelete = '/profile/delete';
  // Upload
  static const String upload = '/upload';

  // Portfolio
  static const String portfolio = '/portfolio';
  static String portfolioById(String id) => '/portfolio/$id';

  // Social Media
  static const String socialMedia = '/socialMedia';

  // App version (update popup)
  static const String appVersion = '/app-version';

  // Banner
  static const String banner = '/banner';
  static const String advertisements = '/advertisement';
  static String adClick(String id) => '/advertisement/$id/click';

  // Category
  static const String categories = '/category';
  static const String category = '/category';
  static String categoryById(String id) => '/category/$id';

  // Service
  static const String services = '/service';
  static const String service = '/service';
  static String serviceByslug(String slug) => '/service/$slug';
  static String serviceBycategory(String categorySlug) =>  '/service/category/$categorySlug';

  // Booking
  static const String bookings = '/booking';
  static const String booking = '/booking';
  static const String myBookings = '/booking/me';
  static const String availableBookings = '/booking/available';
  static const String providerDashboard = '/booking/provider/dashboard';
  static const String providerBids = '/booking/provider/bids';
  static String bookingById(String id) => '/booking/$id';
  static String selectBid(String bookingId) =>
      '/booking/$bookingId/select-bid';
  static String acceptBooking(String bookingId) =>
      '/booking/$bookingId/accept';
  static String completeBooking(String bookingId) =>
      '/booking/$bookingId/complete';

  // Bids
  static String bookingBids(String bookingId) => '/booking/$bookingId/bids';
  static String placeBid(String bookingId) => '/booking/$bookingId/bid';
  static String updateBid(String bookingId, String bidId) =>
      '/booking/$bookingId/bid/$bidId';

  // Bid Chat / Messages
  static String bidMessages(String bidId) => '/booking/bid/$bidId/messages';
  static String sendBidMessage(String bidId) => '/booking/bid/$bidId/message';

  // Payment
  static String payment(String bookingId) => '/booking/$bookingId/confirm-payment';
  static String paySystemFee(String bookingId) => '/booking/$bookingId/pay-system-fee';
  static String markCashReceived(String bookingId) => '/booking/$bookingId/mark-cash-received';
  /// Customer cancels a draft / bidding_open booking with no bids; a paid
  /// system fee is refunded to the wallet.
  static String cancelBooking(String bookingId) => '/booking/$bookingId/cancel';
  static String customerCancelBid(String bookingId) => '/booking/$bookingId/customer-cancel-bid';
  static String technicianCancelBid(String bookingId) => '/booking/$bookingId/technician-cancel-bid';
  static String respondReassignment(String bookingId) => '/booking/$bookingId/respond-reassignment';
  static String updateTechnicianLocation(String bookingId) => '/booking/$bookingId/technician-location';
  static String getTechnicianLocation(String bookingId) => '/booking/$bookingId/technician-location';
  static const String paymentMethods = '/paymentMethod';

  // Coupon
  static const String coupons = '/coupon';
  static const String coupon = '/coupon';

  // Review
  static const String reviews = '/review';
  static const String review = '/review';
  static const String employeeRating = '/employeeRating';

  // Complain / Support
  static const String complain = '/complain';

  // FAQ
  static const String faqs = '/faq';
  static const String districts = '/district';
  static String areasByDistrict(String districtId) => '/area?district=$districtId';

  // Comment
  static const String comments = '/comment';
  static const String comment = '/comment';
  static String commentReply(String commentId) => '/comment/$commentId/reply';
  static String commentReplyById(String commentId, String replyId) =>
      '/comment/$commentId/reply/$replyId';

  // Favorite
  static const String favorites = '/favorite';
  static const String favorite = '/favorite';

  // Notification
  static const String notifications = '/notification';
  static const String notification = '/notification';
  static const String deviceToken = '/notification/device-token';
  static const String myNotifications = '/notification/me';
  static const String myUnreadNotificationCount = '/notification/me/unread-count';
  static const String markAllNotificationsRead = '/notification/me/read-all';
  static String notificationById(String id) => '/notification/$id';

  // Chat
  static const String chatMessages = '/chatmessage';
  static const String chatMessage = '/chatmessage';

  // Service Image
  static const String serviceImages = '/serviceimage';
  static const String serviceImage = '/serviceimage';

  // Role
  static const String roles = '/role';
  static const String role = '/role';

  // Permission
  static const String permissions = '/permissions';

  // Employer / Employee Details
  static const String employerDetail = '/employerDetail';
  static const String employeeDetail = '/employeeDetail';

  // Order Coupon
  static const String orderCoupons = '/orderCoupon';
  static const String orderCoupon = '/orderCoupon';

  // Reward
  static const String rewards = '/reward';
  static const String reward = '/reward';
  static String rewardById(String id) => '/reward/$id';

  // Support Chat
  static const String supportChatMessage = '/supportChat/message';
  static const String supportChatMe = '/supportChat/me';
  static const String supportChatRead = '/supportChat/me/read';

  // Instant Service (fee paid AFTER a bid is selected)
  static const String instantServices = '/instantService';
  static const String instantService = '/instantService';
  static const String myInstantServices = '/instantService/me';
  static const String availableInstantServices = '/instantService/available';
  static const String instantProviderBids = '/instantService/provider/bids';
  static String instantServiceById(String id) => '/instantService/$id';
  static String instantServiceSelectBid(String id) => '/instantService/$id/select-bid';
  static String instantServicePayment(String id) => '/instantService/$id/confirm-payment';
  static String instantServiceAccept(String id) => '/instantService/$id/accept';
  static String instantServiceComplete(String id) => '/instantService/$id/complete';
  static String instantServiceCancel(String id) => '/instantService/$id/cancel';
  static String instantServiceBids(String id) => '/instantService/$id/bids';
  static String instantServiceBid_(String id) => '/instantService/$id/bid';
  static String instantServiceUpdateBid(String id, String bidId) => '/instantService/$id/bid/$bidId';

  // Recruitment Request (fee paid UPFRONT, before bidding opens)
  static const String recruitmentRequests = '/recruitmentRequest';
  static const String recruitmentRequest = '/recruitmentRequest';
  static const String myRecruitmentRequests = '/recruitmentRequest/me';
  static const String availableRecruitmentRequests = '/recruitmentRequest/available';
  static const String recruitmentProviderBids = '/recruitmentRequest/provider/bids';
  static String recruitmentRequestById(String id) => '/recruitmentRequest/$id';
  static String recruitmentRequestSelectBid(String id) => '/recruitmentRequest/$id/select-bid';
  static String recruitmentRequestPayment(String id) => '/recruitmentRequest/$id/confirm-payment';
  static String recruitmentRequestEnd(String id) => '/recruitmentRequest/$id/end';
  static String recruitmentRequestCancel(String id) => '/recruitmentRequest/$id/cancel';
  static String recruitmentRequestBids(String id) => '/recruitmentRequest/$id/bids';
  static String recruitmentRequestBid_(String id) => '/recruitmentRequest/$id/bid';
  static String recruitmentRequestUpdateBid(String id, String bidId) => '/recruitmentRequest/$id/bid/$bidId';
}
