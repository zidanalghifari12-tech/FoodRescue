import 'package:foodrescue/core/data/mock/mock_auth_repository.dart';
import 'package:foodrescue/core/data/mock/mock_chat_repository.dart';
import 'package:foodrescue/core/data/mock/mock_order_repository.dart';
import 'package:foodrescue/core/data/mock/mock_product_repository.dart';
import 'package:foodrescue/core/data/mock/mock_rating_repository.dart';
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/core/domain/repositories/chat_repository.dart';
import 'package:foodrescue/core/domain/repositories/order_repository.dart';
import 'package:foodrescue/core/domain/repositories/product_repository.dart';
import 'package:foodrescue/core/domain/repositories/rating_repository.dart';
import 'package:foodrescue/core/domain/services/order_lifecycle_service.dart';

/// Central service locator exposing repository interfaces and lifecycle
/// orchestrators so UI and managers remain decoupled from concrete mocks.
class RepositoryRegistry {
  RepositoryRegistry._();

  static final RepositoryRegistry instance = RepositoryRegistry._();

  AuthRepository _authRepository = MockAuthRepository();
  ProductRepository _productRepository = MockProductRepository();
  OrderRepository _orderRepository = MockOrderRepository();
  ChatRepository _chatRepository = MockChatRepository();
  late RatingRepository _ratingRepository =
      MockRatingRepository(orderRepository: _orderRepository);
  late OrderLifecycleService _orderLifecycleService = _buildLifecycleService();
  final List<void Function()> _configureListeners = [];
  bool _isCleanAppRuntime = false;

  bool get isCleanAppRuntime => _isCleanAppRuntime;

  AuthRepository get authRepository => _authRepository;
  ProductRepository get productRepository => _productRepository;
  OrderRepository get orderRepository => _orderRepository;
  ChatRepository get chatRepository => _chatRepository;
  RatingRepository get ratingRepository => _ratingRepository;
  OrderLifecycleService get orderLifecycleService => _orderLifecycleService;

  void addConfigurationListener(void Function() listener) {
    if (!_configureListeners.contains(listener)) {
      _configureListeners.add(listener);
    }
  }

  OrderLifecycleService _buildLifecycleService() {
    return OrderLifecycleService(
      _authRepository,
      _productRepository,
      _orderRepository,
    );
  }

  void configure({
    AuthRepository? authRepository,
    ProductRepository? productRepository,
    OrderRepository? orderRepository,
    ChatRepository? chatRepository,
    RatingRepository? ratingRepository,
  }) {
    if (authRepository != null) _authRepository = authRepository;
    if (productRepository != null) _productRepository = productRepository;
    if (orderRepository != null) _orderRepository = orderRepository;
    if (chatRepository != null) _chatRepository = chatRepository;
    if (ratingRepository != null) {
      _ratingRepository = ratingRepository;
    } else if (orderRepository != null) {
      _ratingRepository =
          MockRatingRepository(orderRepository: _orderRepository);
    }
    _orderLifecycleService = _buildLifecycleService();
    for (final listener in List<void Function()>.from(_configureListeners)) {
      listener();
    }
  }

  /// Configures clean non-seeded repositories for app runtime so Buyer Home
  /// and transaction lists start empty until real Seller products/orders exist.
  void configureCleanAppRuntime() {
    _isCleanAppRuntime = true;
    final cleanOrderRepo = MockOrderRepository(seedInitialData: false);
    configure(
      productRepository: MockProductRepository(seedInitialData: false),
      orderRepository: cleanOrderRepo,
      chatRepository: MockChatRepository(seedInitialData: false),
      ratingRepository: MockRatingRepository(
        orderRepository: cleanOrderRepo,
        seedInitialData: false,
      ),
    );
  }

  /// Restores seeded fixture repositories (used primarily for automated tests).
  void restoreDefaultMockRuntime() {
    _isCleanAppRuntime = false;
    final seededOrderRepo = MockOrderRepository(seedInitialData: true);
    configure(
      authRepository: MockAuthRepository(),
      productRepository: MockProductRepository(seedInitialData: true),
      orderRepository: seededOrderRepo,
      chatRepository: MockChatRepository(seedInitialData: true),
      ratingRepository: MockRatingRepository(
        orderRepository: seededOrderRepo,
        seedInitialData: false,
      ),
    );
  }

  Future<void> resetAll() async {
    await _authRepository.reset();
    await _productRepository.reset();
    await _orderRepository.reset();
    await _chatRepository.reset();
    await _ratingRepository.reset();
    _orderLifecycleService.resetTracking();
  }
}
