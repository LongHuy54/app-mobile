import 'package:app_t_shop/features/shop/models/banner_model.dart';
import 'package:app_t_shop/features/shop/models/brand_model.dart';
import 'package:app_t_shop/features/shop/models/category_model.dart';
import 'package:app_t_shop/routers/routers.dart';
import 'package:app_t_shop/utils/constants/image_strings.dart';

class DummyData {
  static final List<BannerModel> banners = [
    BannerModel(
        imageUrl: TImages.banner1, targetScreen: TRoutes.order, active: false),
    BannerModel(
        imageUrl: TImages.banner2, targetScreen: TRoutes.order, active: false),
    BannerModel(
        imageUrl: TImages.banner3, targetScreen: TRoutes.order, active: false),
    BannerModel(
        imageUrl: TImages.banner4, targetScreen: TRoutes.order, active: false),
    BannerModel(
        imageUrl: TImages.banner5, targetScreen: TRoutes.order, active: false),
    BannerModel(
        imageUrl: TImages.banner6, targetScreen: TRoutes.order, active: false),
  ];

  static final List<CategoryModel> categories = [
    // Danh mục cha
    CategoryModel(id: "1", name: "Thể thao", image: TImages.sportIcon, isFeatured: true),
    CategoryModel(id: "2", name: "Nội thất", image: TImages.furnitureIcon, isFeatured: true),
    CategoryModel(id: "3", name: "Điện tử", image: TImages.electronicsIcon, isFeatured: true),
    CategoryModel(id: "4", name: "Quần áo", image: TImages.clothIcon, isFeatured: true),
    CategoryModel(id: "5", name: "Thú cưng", image: TImages.animalIcon, isFeatured: true),
    CategoryModel(id: "6", name: "Giày dép", image: TImages.shoeIcon, isFeatured: true),
    CategoryModel(id: "7", name: "Mỹ phẩm", image: TImages.cosmeticsIcon, isFeatured: true),

    // Danh mục con của "Thể thao" (id = 1)
    CategoryModel(id: "8", name: "Giày thể thao", image: TImages.sportIcon, isFeatured: false, parentId: "1"),
    CategoryModel(id: "9", name: "Đồ thể thao", image: TImages.sportIcon, isFeatured: false, parentId: "1"),
    CategoryModel(id: "10", name: "Dụng cụ thể thao", image: TImages.sportIcon, isFeatured: false, parentId: "1"),

    // Danh mục con của "Nội thất" (id = 2)
    CategoryModel(id: "11", name: "Nội thất phòng ngủ", image: TImages.furnitureIcon, isFeatured: false, parentId: "2"),
    CategoryModel(id: "12", name: "Nội thất bếp", image: TImages.furnitureIcon, isFeatured: false, parentId: "2"),
    CategoryModel(id: "13", name: "Nội thất văn phòng", image: TImages.furnitureIcon, isFeatured: false, parentId: "2"),

    // Danh mục con của "Điện tử" (id = 3)
    CategoryModel(id: "14", name: "Laptop", image: TImages.electronicsIcon, isFeatured: false, parentId: "3"),
    CategoryModel(id: "15", name: "Điện thoại", image: TImages.electronicsIcon, isFeatured: false, parentId: "3"),

    // Danh mục con của "Quần áo" (id = 4)
    CategoryModel(id: "16", name: "Áo sơ mi", image: TImages.clothIcon, isFeatured: false, parentId: "4"),
  ];


  static final List<BrandModel> brands = [
    BrandModel(id: "1", image: TImages.nikeLogo, name: "Nike", isFeatured: true, productsCount: 256),
    BrandModel(id: "2", image: TImages.adidasLogo, name: "Adidas", isFeatured: true, productsCount: 256),
    BrandModel(id: "3", image: TImages.pumaLogo, name: "Puma", isFeatured: true, productsCount: 256),
    BrandModel(id: "4", image: TImages.nikeLogo, name: "Apple", isFeatured: true, productsCount: 256),
    BrandModel(id: "5", image: TImages.nikeLogo, name: "Acer", isFeatured: true, productsCount: 256),
    BrandModel(id: "6", image: TImages.nikeLogo, name: "Herman-miller", isFeatured: true, productsCount: 256),
    BrandModel(id: "7", image: TImages.nikeLogo, name: "Kenwood", isFeatured: true, productsCount: 256),
    BrandModel(id: "8", image: TImages.nikeLogo, name: "Zara", isFeatured: true, productsCount: 256),
    BrandModel(id: "9", image: TImages.nikeLogo, name: "Jordan", isFeatured: true, productsCount: 256),
    BrandModel(id: "10", image: TImages.nikeLogo, name: "Ikea", isFeatured: true, productsCount: 256),
  ];

}
