/// `/company/{iin}` (e-gov sicil sorgusu) ucundan dönen şirket kaydı.
///
/// Web (`assets/js/auth/01-register.js`) ve mobil (`CompanyModel`) ile **aynı
/// sözleşme**: alan adları `nameRu`, `director`, `address`. Sunucu bazı
/// uçlarda PascalCase döndürdüğü için iki yazım da okunuyor.
class CompanyModel {
  final String iin;
  final String nameRu;
  final String director;
  final String address;

  const CompanyModel({
    this.iin = '',
    this.nameRu = '',
    this.director = '',
    this.address = '',
  });

  /// Sicilde karşılığı olmayan kayıt: ad da müdür de boşsa şirket "bulunamadı"
  /// sayılır ve çağıran IP (elle giriş) akışına düşer — web'deki davranış.
  bool get isEmpty => nameRu.isEmpty && director.isEmpty;

  factory CompanyModel.fromJson(Map<String, dynamic> json) {
    return CompanyModel(
      iin: (json['iin'] ?? json['Iin'] ?? json['IIN'] ?? '').toString(),
      nameRu: (json['nameRu'] ?? json['NameRu'] ?? json['name'] ?? json['Name'] ?? '').toString(),
      director: (json['director'] ?? json['Director'] ?? '').toString(),
      address: (json['address'] ?? json['Address'] ?? '').toString(),
    );
  }
}
