import 'package:cwt_ecommerce_admin_panel/data/abstract/base_repository.dart';
import '../../../features/dashboard/models/retailer_stats_model.dart';

/// ⚠️ **KULLANILMIYOR (Faz 24'te doğrulandı).**
///
/// Ne bir uygulaması (`ApiRetailerOrderStatsRepository` gibi) var, ne
/// `main.dart`'ta kaydı, ne de tek bir çağıran. Gövdesi boş olduğu için
/// genişletilecek bir imza da yok — bu yüzden Faz 24'ün şirket filtresi
/// buraya **eklenmedi**; dashboard'un okuduğu tek yer
/// `OrderStatsRepository`'dir.
///
/// Aynı şekilde [RetailerStatsModel] de kullanılmıyor (`fromJson`'ında
/// Firestore'dan kalma bir `.toDate()` çağrısı duruyor).
///
/// Silinmedi: "bayi/şirket başına istatistik" bir gün ayrı bir ekran olarak
/// istenirse başlangıç noktası burasıdır. **Şirket kırılımı bugün** bunun
/// yerine `OrderStatsRepository.fetchStatsBySource()` ile
/// (`GET /api/order-stats/by-source`) alınıyor.
abstract class RetailerOrderStatsRepository implements TBaseRepositoryController<RetailerStatsModel> {

}
