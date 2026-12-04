// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'abc_store.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$ABCStore on _ABCStoreBase, Store {
  Computed<BundleModel?>? _$activeBundleComputed;

  @override
  BundleModel? get activeBundle => (_$activeBundleComputed ??=
          Computed<BundleModel?>(() => super.activeBundle,
              name: '_ABCStoreBase.activeBundle'))
      .value;

  late final _$bundleAtom =
      Atom(name: '_ABCStoreBase.bundle', context: context);

  @override
  BundleModel? get bundle {
    _$bundleAtom.reportRead();
    return super.bundle;
  }

  @override
  set bundle(BundleModel? value) {
    _$bundleAtom.reportWrite(value, super.bundle, () {
      super.bundle = value;
    });
  }

  late final _$isLoadingAtom =
      Atom(name: '_ABCStoreBase.isLoading', context: context);

  @override
  bool get isLoading {
    _$isLoadingAtom.reportRead();
    return super.isLoading;
  }

  @override
  set isLoading(bool value) {
    _$isLoadingAtom.reportWrite(value, super.isLoading, () {
      super.isLoading = value;
    });
  }

  late final _$errorMessageAtom =
      Atom(name: '_ABCStoreBase.errorMessage', context: context);

  @override
  String? get errorMessage {
    _$errorMessageAtom.reportRead();
    return super.errorMessage;
  }

  @override
  set errorMessage(String? value) {
    _$errorMessageAtom.reportWrite(value, super.errorMessage, () {
      super.errorMessage = value;
    });
  }

  late final _$isCustomBundleAtom =
      Atom(name: '_ABCStoreBase.isCustomBundle', context: context);

  @override
  bool get isCustomBundle {
    _$isCustomBundleAtom.reportRead();
    return super.isCustomBundle;
  }

  @override
  set isCustomBundle(bool value) {
    _$isCustomBundleAtom.reportWrite(value, super.isCustomBundle, () {
      super.isCustomBundle = value;
    });
  }

  late final _$customProductAAtom =
      Atom(name: '_ABCStoreBase.customProductA', context: context);

  @override
  ProductModel? get customProductA {
    _$customProductAAtom.reportRead();
    return super.customProductA;
  }

  @override
  set customProductA(ProductModel? value) {
    _$customProductAAtom.reportWrite(value, super.customProductA, () {
      super.customProductA = value;
    });
  }

  late final _$customProductBAtom =
      Atom(name: '_ABCStoreBase.customProductB', context: context);

  @override
  ProductModel? get customProductB {
    _$customProductBAtom.reportRead();
    return super.customProductB;
  }

  @override
  set customProductB(ProductModel? value) {
    _$customProductBAtom.reportWrite(value, super.customProductB, () {
      super.customProductB = value;
    });
  }

  late final _$customPromoPriceAtom =
      Atom(name: '_ABCStoreBase.customPromoPrice', context: context);

  @override
  double get customPromoPrice {
    _$customPromoPriceAtom.reportRead();
    return super.customPromoPrice;
  }

  @override
  set customPromoPrice(double value) {
    _$customPromoPriceAtom.reportWrite(value, super.customPromoPrice, () {
      super.customPromoPrice = value;
    });
  }

  late final _$generateBundlesAsyncAction =
      AsyncAction('_ABCStoreBase.generateBundles', context: context);

  @override
  Future<void> generateBundles({bool resetCustom = false}) {
    return _$generateBundlesAsyncAction
        .run(() => super.generateBundles(resetCustom: resetCustom));
  }

  late final _$_ABCStoreBaseActionController =
      ActionController(name: '_ABCStoreBase', context: context);

  @override
  void setCustomBundle(
      {required ProductModel productA,
      required ProductModel productB,
      required double promoPrice}) {
    final _$actionInfo = _$_ABCStoreBaseActionController.startAction(
        name: '_ABCStoreBase.setCustomBundle');
    try {
      return super.setCustomBundle(
          productA: productA, productB: productB, promoPrice: promoPrice);
    } finally {
      _$_ABCStoreBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  void clearCustomBundle() {
    final _$actionInfo = _$_ABCStoreBaseActionController.startAction(
        name: '_ABCStoreBase.clearCustomBundle');
    try {
      return super.clearCustomBundle();
    } finally {
      _$_ABCStoreBaseActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
bundle: ${bundle},
isLoading: ${isLoading},
errorMessage: ${errorMessage},
isCustomBundle: ${isCustomBundle},
customProductA: ${customProductA},
customProductB: ${customProductB},
customPromoPrice: ${customPromoPrice},
activeBundle: ${activeBundle}
    ''';
  }
}
