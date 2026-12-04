// ignore_for_file: library_private_types_in_public_api

import 'package:mobx/mobx.dart';
import '../../data/models/bundle_model.dart';
import '../../data/models/product_model.dart';
import '../../data/datasources/abc_remote_datasource.dart';

part 'abc_store.g.dart';

class ABCStore = _ABCStoreBase with _$ABCStore;

abstract class _ABCStoreBase with Store {
  final ABCRemoteDataSource remoteDataSource;

  _ABCStoreBase(this.remoteDataSource);

  @observable
  BundleModel? bundle;

  @observable
  bool isLoading = false;

  @observable
  String? errorMessage;

  // ==========================================================
  // STATE CUSTOM BUNDLE (TERSINKRON LINTAS SCREEN)
  // ==========================================================

  @observable
  bool isCustomBundle = false;

  @observable
  ProductModel? customProductA;

  @observable
  ProductModel? customProductB;

  @observable
  double customPromoPrice = 0;

  @computed
  BundleModel? get activeBundle {
    if (isCustomBundle && customProductA != null && customProductB != null) {
      final normalPrice = customProductA!.sellPrice + customProductB!.sellPrice;
      final totalCost = customProductA!.buyPrice + customProductB!.buyPrice;
      final diff = normalPrice - customPromoPrice;
      final discountAmount = diff > 0 ? diff : 0.0;
      final discountPct =
          normalPrice > 0 ? (discountAmount / normalPrice) * 100 : 0.0;

      return BundleModel(
        fastProduct: ABCProductItem(
          productName: customProductA!.productName,
          sellPrice: customProductA!.sellPrice,
          stock: customProductA!.stockQuantity,
        ),
        slowProduct: ABCProductItem(
          productName: customProductB!.productName,
          sellPrice: customProductB!.sellPrice,
          stock: customProductB!.stockQuantity,
        ),
        normalPrice: normalPrice,
        discountRate: '${discountPct.toStringAsFixed(1)}%',
        discountAmount: discountAmount,
        promoPrice: customPromoPrice,
        estimatedProfit: customPromoPrice - totalCost,
      );
    }
    return bundle;
  }

  @action
  void setCustomBundle({
    required ProductModel productA,
    required ProductModel productB,
    required double promoPrice,
  }) {
    isCustomBundle = true;
    customProductA = productA;
    customProductB = productB;
    customPromoPrice = promoPrice;
  }

  @action
  void clearCustomBundle() {
    isCustomBundle = false;
    customProductA = null;
    customProductB = null;
    customPromoPrice = 0;
  }

  @action
  Future<void> generateBundles({bool resetCustom = false}) async {
    isLoading = true;
    errorMessage = null;
    if (resetCustom) {
      clearCustomBundle();
    }

    try {
      final result = await remoteDataSource.generateBundleRecommendations();
      bundle = result;
      isLoading = false;
    } catch (e) {
      errorMessage = e.toString().replaceAll('Exception: ', '');
      isLoading = false;
    }
  }
}