import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:gamico/commons/analytics/analytics_utils.dart';
import 'package:gamico/commons/cubits/user/user_cubit.dart';
import 'package:gamico/commons/global/gamico.dart';
import 'package:gamico/commons/models/gamico_purchase_model.dart';
import 'package:gamico/commons/repositories/gamico_purchases_repository.dart';
import 'package:gamico/commons/services/global.dart';

import 'package:material_ui/material_ui.dart';
import 'package:gamico/commons/services/gratification.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:gamico/commons/services/local_storage.dart';
part 'purchases_state.dart';

class PurchasesCubit extends Cubit<PurchasesState> {
  PurchasesCubit({required this.userCubit, required this.purchasesRepository})
    : super(const PurchasesState()) {
    _initialize();
  }

  final InAppPurchase _iap = InAppPurchase.instance;

  StreamSubscription? _subscription;

  final GamicoUserCubit userCubit;
  final GamicoPurchasesRepository purchasesRepository;

  /// When the catalogue is retried after a failed load, counted from the
  /// previous failure. Past the last one, only a return to the foreground or
  /// an opened shop ([refreshCatalogue]) tries again.
  ///
  /// The catalogue used to be queried once, at launch: a player who opened
  /// the app offline — or while StoreKit was not answering yet — had no shop
  /// for the whole session.
  static const List<Duration> _catalogueRetryDelays = [
    Duration(seconds: 5),
    Duration(seconds: 20),
    Duration(minutes: 1),
    Duration(minutes: 3),
    Duration(minutes: 10),
  ];

  /// Consecutive failed loads before the problem is reported, once per
  /// session: a launch offline that the next retries make up for is not one.
  static const int _catalogueFailuresBeforeReport = 3;

  Future<void>? _catalogueLoad;
  bool _catalogueComplete = false;
  int _catalogueFailures = 0;
  bool _catalogueReported = false;
  Timer? _catalogueRetry;
  AppLifecycleListener? _lifecycle;

  void _initialize() {
    emit(state.copyWith(status: PurchasesStatus.loading));
    _lifecycle = AppLifecycleListener(onResume: refreshCatalogue);
    refreshCatalogue();
  }

  /// Loads the store catalogue again when products are still missing — a
  /// no-op once it is complete, and joining the load already under way.
  ///
  /// Called on its own after a failure (see [_catalogueRetryDelays]), when the
  /// app comes back to the foreground, and by the shop screens when they open.
  Future<void> refreshCatalogue() {
    if (isClosed || _catalogueComplete) return Future.value();
    return _catalogueLoad ??= _loadCatalogue().whenComplete(
      () => _catalogueLoad = null,
    );
  }

  Future<void> _loadCatalogue() async {
    _catalogueRetry?.cancel();
    String? problem;
    try {
      if (await _iap.isAvailable()) {
        _listenToPurchases();
        problem = await _getProducts();
      } else {
        problem = 'isAvailable() == false';
      }
    } catch (e) {
      problem = 'catalogue load threw: $e';
    }
    if (isClosed) return;

    // Only the load's own states move: a refresh landing in the middle of a
    // purchase must not wipe its transaction status.
    if (state.status == PurchasesStatus.loading ||
        state.status == PurchasesStatus.failure) {
      emit(
        state.copyWith(
          status: _subscription != null
              ? PurchasesStatus.success
              : PurchasesStatus.failure,
        ),
      );
    }

    if (problem == null) {
      _catalogueComplete = true;
      _catalogueFailures = 0;
      return;
    }
    _catalogueFailures++;
    if (_catalogueFailures >= _catalogueFailuresBeforeReport &&
        !_catalogueReported) {
      _catalogueReported = true;
      final country = await _storeCountry();
      if (isClosed) return;
      _reportCatalogueIssue(
        '$problem (attempts=$_catalogueFailures, store_country=$country)',
      );
    }
    if (_catalogueFailures <= _catalogueRetryDelays.length) {
      _catalogueRetry = Timer(
        _catalogueRetryDelays[_catalogueFailures - 1],
        refreshCatalogue,
      );
    }
  }

  /// Listens to the purchase stream, once: the store may only become
  /// available on a later [refreshCatalogue].
  void _listenToPurchases() {
    _subscription ??= _iap.purchaseStream.listen(_onPurchases);
  }

  void _onPurchases(List<PurchaseDetails> purchases) {
    for (final purchase in purchases) {
      // print("S === " +
      //     purchase.pendingCompletePurchase.toString() +
      //     purchase.transactionDate.toString());

      switch (purchase.status) {
        case PurchaseStatus.purchased:
          logEvent(
            name: "iap_completed",
            parameters: {"product": _productLabel(purchase.productID)},
          );

          _confirmPurchase(purchase);
          break;
        case PurchaseStatus.pending:
          // case PurchaseStatus.restored:
          // _confirmPurchase(purchase);
          break;
        case PurchaseStatus.canceled:
          logEvent(
            name: "iap_canceled",
            parameters: {"product": _productLabel(purchase.productID)},
          );

          resetStatus();
          break;
        case PurchaseStatus.error:
          emit(state.copyWith(status: PurchasesStatus.transactionFailure));
          break;
        case PurchaseStatus.restored:
          if (purchase.productID ==
              Gamico.instance.purchasesSettings?.premiumProductId) {
            _confirmPurchase(purchase);
          }
          break;
      }
    }
  }

  Future<void> _confirmPurchase(PurchaseDetails purchase) async {
    await GamicoGlobalService.waitWhile(
      () => !LocalStorageService.authenticated,
      const Duration(seconds: 5),
    );

    try {
      final error = purchase.error;
      final verificationData = purchase.verificationData;

      await Future.wait([
        _iap.completePurchase(purchase),
        purchasesRepository.createPurchase(
          GamicoPurchaseModel(
            userId: LocalStorageService.uid,
            productId: purchase.productID,
            purchaseId: purchase.purchaseID,
            error: error == null
                ? null
                : {
                    "code": error.code,
                    "details": error.details,
                    "message": error.message,
                    "source": error.source,
                  },
            pendingCompletion: purchase.pendingCompletePurchase,
            status: purchase.status.name.toUpperCase(),
            transactionDate: purchase.transactionDate,
            verificationData: {
              "local": verificationData.localVerificationData,
              "server": verificationData.serverVerificationData,
              "source": verificationData.source,
            },
          ),
        ),
      ]);

      if (Gamico.instance.purchasesSettings?.specialPacksIds.contains(
            purchase.productID,
          ) ==
          true) {
        GratificationService.lastOneTimeOfferPurchaseDate = DateTime.now();
      }

      if (purchase.productID ==
          Gamico.instance.purchasesSettings?.premiumProductId) {
        userCubit.setPremium();
      }

      // Reward user whether the pack is classic or special
      Gamico.instance.purchasesSettings?.classicPacks[purchase.productID]?.call(
        userCubit,
      );
      Gamico.instance.purchasesSettings?.specialPacks[purchase.productID]?.call(
        userCubit,
      );

      emit(state.copyWith(status: PurchasesStatus.transactionSuccess));
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  /// Queries the catalogue and merges what the store returned into
  /// [PurchasesState.products]. Returns what is still wrong, or null once
  /// every product is known.
  Future<String?> _getProducts() async {
    final premiumId = Gamico.instance.purchasesSettings?.premiumProductId;
    Set<String> ids = {
      ...Gamico.instance.purchasesSettings?.packsIds.toSet() ?? {},
      ?premiumId,
    };
    ProductDetailsResponse response = await _iap.queryProductDetails(ids);
    if (isClosed) return null;

    // A partial answer must not drop products an earlier load found.
    final merged = {
      for (final product in state.products) product.id: product,
      for (final product in response.productDetails) product.id: product,
    };
    if (merged.length != state.products.length ||
        response.productDetails.isNotEmpty) {
      emit(state.copyWith(products: merged.values.toList()));
    }

    if (ids.every(merged.containsKey)) return null;
    final error = response.error;
    return 'queryProductDetails: ${response.productDetails.length}/${ids.length} '
        'found, notFound=${response.notFoundIDs}, '
        'error=${error?.code} ${error?.message} ${error?.details}';
  }

  /// The store's country, to tell a country without in-app billing from a
  /// store that did not answer. On Android the product query drops the Play
  /// billing response code ("0/7 found, error=null"); an empty country there
  /// means the billing service itself is unavailable.
  Future<String> _storeCountry() async {
    try {
      final code = await _iap.countryCode().timeout(
        const Duration(seconds: 10),
      );
      return code.isEmpty ? 'empty' : code;
    } catch (e) {
      return 'threw ${e.runtimeType}';
    }
  }

  /// An empty store hides the shop pages without a word, so say why: the
  /// billing service, the catalogue or the account is the only way to tell.
  void _reportCatalogueIssue(String message) {
    debugPrint('[PurchasesCubit] $message');
    if (!kReleaseMode) return;
    try {
      FirebaseCrashlytics.instance.recordError(
        StateError(message),
        StackTrace.current,
        reason: 'iap_catalogue',
        fatal: false,
      );
    } catch (_) {}
  }

  /// Null when the store catalogue never resolved this id — a failed or partial
  /// [queryProductDetails], or a restored purchase for a product since pulled
  /// from the catalogue. Callers must degrade instead of crashing: the purchase
  /// still has to be credited.
  ProductDetails? _getProductById(String id) {
    final matching = state.products.where((element) => element.id == id);
    return matching.isEmpty ? null : matching.first;
  }

  /// Analytics label for a purchase: the store title when we have it, else the
  /// raw product id — never a reason to drop the event.
  String _productLabel(String id) => _getProductById(id)?.title ?? id;

  ProductDetails? getPremiumProduct() {
    final id = Gamico.instance.purchasesSettings?.premiumProductId;
    if (id == null) return null;
    final matching = state.products.where((p) => p.id == id);
    return matching.isEmpty ? null : matching.first;
  }

  Future<void> purchase(ProductDetails product) async {
    emit(state.copyWith(status: PurchasesStatus.transactionLoading));

    try {
      await _iap.buyConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
    } catch (e) {
      debugPrint(e.toString());

      emit(state.copyWith(status: PurchasesStatus.transactionFailure));
    }
  }

  Future<void> buyPremium() async {
    final product = getPremiumProduct();
    if (product == null) return;

    emit(state.copyWith(status: PurchasesStatus.transactionLoading));

    try {
      await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
    } catch (e) {
      debugPrint(e.toString());
      emit(state.copyWith(status: PurchasesStatus.transactionFailure));
    }
  }

  Future<void> restorePremiumPurchases() async {
    await _iap.restorePurchases();
  }

  void resetStatus() {
    emit(state.copyWith(status: PurchasesStatus.success));
  }

  @override
  Future<void> close() {
    _catalogueRetry?.cancel();
    _lifecycle?.dispose();
    _subscription?.cancel();
    return super.close();
  }
}
