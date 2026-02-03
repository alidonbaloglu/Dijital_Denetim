import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import '../models/checklist.dart';

/// Service for reading checklists from Excel files
class ExcelService {
  /// Load built-in ISG checklist from assets
  Future<Checklist> loadBuiltInChecklist() async {
    // ISG Denetim Checklist with predefined questions
    final questions = [
      Question(
        orderNo: 1,
        text:
            'İş merkezinde yapılan işe/projeye uygun SOT ve/veya İSG TALİMATI mevcut mu?',
        category: 'Genel',
      ),
      Question(
        orderNo: 2,
        text:
            'SOT\'ta tanımlı olmayan bir işlem yapılıyor mu? Çapak alma? kimyasal kullanımı?',
        category: 'Genel',
      ),
      Question(
        orderNo: 3,
        text:
            'Operatör Standart operasyon talimatında belirtilen kişisel koruyucu donanımları kullanıyor mu? (doğru eldiven tipi, gözlük, kulak tıkacı...)',
        category: 'KKD',
      ),
      Question(
        orderNo: 4,
        text:
            'Çalışan herhangi bir takı kullanıyor mu? (Kolye, küpe, yüzük, bileklik, saat vb.)',
        category: 'KKD',
      ),
      Question(
        orderNo: 5,
        text:
            'Dolanmaya sebebiyet verecek bir risk mevcut mu? (Saçlar toplu mu, başörtüsü sarkıyor mu vb.)',
        category: 'KKD',
      ),
      Question(
        orderNo: 6,
        text:
            'İşe başlama kontrol formu doldurulmuş mu? Güvenlik donanımları kontrol edilmiş mi? [Formda çift el, ışın bariyeri, kapak switchleri, acil stop butonu kontrolleri belirtilmiş olmalı]',
        category: 'Kontrol',
      ),
      Question(
        orderNo: 7,
        text:
            'Makine switchleri aktif mi? Acil stop, çift el butonu, ışın bariyeri, kapak switchleri çalışıyor mu? (Alanla ilgili teknik personellerin emniyet sistemini test etmesi beklenir)',
        category: 'Makine',
      ),
      Question(
        orderNo: 8,
        text:
            'İş merkezinde/Çalışma alanında zeminde veya ekipman yüzeyinde kirlilik/risk oluşturan yağ, kimyasal su sızıntısı/dökülmesi mevcut mu?',
        category: 'Temizlik',
      ),
      Question(
        orderNo: 9,
        text:
            'İş merkezinde gerekli uyarı işaretleri mevcut mu? Sıkışma / elektrik / sıcak yüzey vb?',
        category: 'İşaretler',
      ),
      Question(
        orderNo: 10,
        text:
            'Alan aydınlatması çalışıyor mu? Çalışma sırasında açık mı? Uygun şekilde sabitlenmiş mi?',
        category: 'Elektrik',
      ),
      Question(
        orderNo: 11,
        text: 'Elektrik pano kapakları kilitli ve kapak konumda mı?',
        category: 'Elektrik',
      ),
      Question(
        orderNo: 12,
        text: 'Elektrik anahtar, priz ve buatları sağlam mı?',
        category: 'Elektrik',
      ),
      Question(
        orderNo: 13,
        text:
            'Tüm kablolar bağlantıları uygun ve düzgün şekilde kanallar içinde mi? Kablolar sağlam mı? Kablolar ekli olmamalı. Yalıtkan kısmı yıpranmış bakırı açığa çıkmış olmamalı.',
        category: 'Elektrik',
      ),
      Question(
        orderNo: 14,
        text:
            'Hava hortumları sağlam mı? Herhangi bir noktada bantlama vb mevcut mu? Eklemeler bağlantı noktalarında uygun bağlantı elemanları ile yapılmış olmalıdır.',
        category: 'Pnömatik',
      ),
      Question(
        orderNo: 15,
        text:
            'Çalışma alanında tanımsız kimyasal var mı? Kimyasal dolabı dışında depolama yapılıyor mu?',
        category: 'Kimyasal',
      ),
      Question(
        orderNo: 16,
        text:
            'Forklift/yaya yolu sınırlandırılmış mı? Yaya yolu üzerinde geçişi engelleyen malzemeler var mı?',
        category: 'Trafik',
      ),
      Question(
        orderNo: 17,
        text:
            'Kasa/istif yüksekliğine ilişkin tanımlamalar mevcut mu? (Lütfen değerlendirmenizin üretim alanı mı yoksa lojistik alanı için mi olduğunu belirtiniz)',
        category: 'Depolama',
      ),
      Question(
        orderNo: 18,
        text:
            'Ambarda/Stok alanlarında malzemeler uygun istiflenmiş mi? İstif yüksekliği tanımlamalara uygun mu? (devrilme riski ve aynı tip malzemelerin üst üste olması göz önüne alınacak)',
        category: 'Depolama',
      ),
    ];

    return Checklist(
      id: 'isg_denetim',
      title: 'ISG Denetimi',
      description: 'İş Sağlığı ve Güvenliği genel denetim formu',
      questions: questions,
    );
  }

  /// Import checklist from Excel file
  Future<Checklist?> importFromExcel() async {
    try {
      // Pick Excel file
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
      );

      if (result == null || result.files.isEmpty) return null;

      final file = File(result.files.single.path!);
      final bytes = await file.readAsBytes();
      final excel = Excel.decodeBytes(bytes);

      // Get first sheet
      final sheetName = excel.tables.keys.first;
      final sheet = excel.tables[sheetName];
      if (sheet == null) return null;

      // Parse questions (skip header row)
      final questions = <Question>[];
      for (int i = 1; i < sheet.maxRows; i++) {
        final row = sheet.rows[i];
        if (row.isEmpty || row[0]?.value == null) continue;

        questions.add(
          Question(
            orderNo: int.tryParse(row[0]?.value?.toString() ?? '0') ?? (i),
            text: row[1]?.value?.toString() ?? '',
            category: row.length > 2
                ? (row[2]?.value?.toString() ?? 'Genel')
                : 'Genel',
          ),
        );
      }

      // Get filename without extension as title
      final fileName = result.files.single.name.replaceAll(
        RegExp(r'\.(xlsx|xls)$'),
        '',
      );

      return Checklist(
        id: fileName.toLowerCase().replaceAll(' ', '_'),
        title: fileName,
        description: 'İçe aktarılan checklist',
        questions: questions,
      );
    } catch (e) {
      debugPrint('Excel import error: $e');
      return null;
    }
  }

  /// Load LPA (Layered Process Audit) checklist
  Future<Checklist> loadLPAChecklist() async {
    final questions = [
      Question(
        orderNo: 1,
        text: 'Operatör iş talimatına uygun çalışıyor mu?',
        category: 'Süreç',
      ),
      Question(
        orderNo: 2,
        text: 'Üretim parametreleri belirlenen değerlerde mi?',
        category: 'Süreç',
      ),
      Question(
        orderNo: 3,
        text: 'Kalite kontrol kayıtları güncel mi?',
        category: 'Kalite',
      ),
      Question(
        orderNo: 4,
        text: 'Hatalı ürünler ayrıştırılıyor mu?',
        category: 'Kalite',
      ),
      Question(
        orderNo: 5,
        text: 'Ölçüm aletleri kalibrasyonlu mu?',
        category: 'Kalite',
      ),
      Question(
        orderNo: 6,
        text: 'İş istasyonu temiz ve düzenli mi?',
        category: '5S',
      ),
      Question(
        orderNo: 7,
        text: 'Malzemeler tanımlı yerlerinde mi?',
        category: '5S',
      ),
      Question(
        orderNo: 8,
        text: 'Günlük bakım kontrolleri yapılıyor mu?',
        category: 'Bakım',
      ),
      Question(
        orderNo: 9,
        text: 'Makine arıza kayıtları tutuluyor mu?',
        category: 'Bakım',
      ),
      Question(
        orderNo: 10,
        text: 'Vardiya devir teslim formu doldurulmuş mu?',
        category: 'Dokümantasyon',
      ),
    ];

    return Checklist(
      id: 'lpa_denetim',
      title: 'LPA Denetimi',
      description: 'Katmanlı Süreç Denetimi (Layered Process Audit)',
      questions: questions,
    );
  }

  /// Load 5S Audit checklist
  Future<Checklist> load5SChecklist() async {
    final questions = [
      Question(
        orderNo: 1,
        text: 'Gereksiz malzemeler ayrıştırılmış mı? (Seiri - Ayıklama)',
        category: 'Seiri',
      ),
      Question(
        orderNo: 2,
        text: 'Kullanılmayan aletler ve ekipmanlar kaldırılmış mı?',
        category: 'Seiri',
      ),
      Question(
        orderNo: 3,
        text: 'Her malzemenin tanımlı bir yeri var mı? (Seiton - Düzenleme)',
        category: 'Seiton',
      ),
      Question(
        orderNo: 4,
        text: 'Malzemeler kolayca ulaşılabilir konumda mı?',
        category: 'Seiton',
      ),
      Question(
        orderNo: 5,
        text: 'Etiketleme ve görsel yönetim uygulanıyor mu?',
        category: 'Seiton',
      ),
      Question(
        orderNo: 6,
        text: 'Çalışma alanı temiz mi? (Seiso - Temizlik)',
        category: 'Seiso',
      ),
      Question(
        orderNo: 7,
        text: 'Temizlik malzemeleri mevcut ve erişilebilir mi?',
        category: 'Seiso',
      ),
      Question(
        orderNo: 8,
        text: 'Temizlik planı ve sorumlulukları belirlenmiş mi?',
        category: 'Seiso',
      ),
      Question(
        orderNo: 9,
        text:
            '5S standartları görsel olarak tanımlanmış mı? (Seiketsu - Standartlaştırma)',
        category: 'Seiketsu',
      ),
      Question(
        orderNo: 10,
        text: 'Standart çalışma prosedürleri uygulanıyor mu?',
        category: 'Seiketsu',
      ),
      Question(
        orderNo: 11,
        text: 'Düzenli 5S denetimleri yapılıyor mu? (Shitsuke - Disiplin)',
        category: 'Shitsuke',
      ),
      Question(
        orderNo: 12,
        text: 'Çalışanlar 5S konusunda eğitimli mi?',
        category: 'Shitsuke',
      ),
    ];

    return Checklist(
      id: '5s_denetim',
      title: '5S Denetimi',
      description: '5S Metodolojisi Denetim Formu',
      questions: questions,
    );
  }

  /// Load Genel İş Güvenliği checklist
  Future<Checklist> loadGenelIsGuvenligiChecklist() async {
    final questions = [
      Question(
        orderNo: 1,
        text: 'Acil çıkış yolları açık ve işaretli mi?',
        category: 'Acil Durum',
      ),
      Question(
        orderNo: 2,
        text: 'Yangın söndürücüler kontrol edilmiş ve erişilebilir mi?',
        category: 'Acil Durum',
      ),
      Question(
        orderNo: 3,
        text: 'İlk yardım malzemeleri mevcut ve eksiksiz mi?',
        category: 'Acil Durum',
      ),
      Question(
        orderNo: 4,
        text: 'Çalışma alanında kayma/düşme riski var mı?',
        category: 'Fiziksel Risk',
      ),
      Question(
        orderNo: 5,
        text: 'Yüksekte çalışma güvenlik önlemleri alınmış mı?',
        category: 'Fiziksel Risk',
      ),
      Question(
        orderNo: 6,
        text: 'Ağır yük taşıma ekipmanları uygun kullanılıyor mu?',
        category: 'Ergonomi',
      ),
      Question(
        orderNo: 7,
        text: 'Gürültü seviyesi kabul edilebilir düzeyde mi?',
        category: 'Çevresel',
      ),
      Question(
        orderNo: 8,
        text: 'Havalandırma sistemi yeterli mi?',
        category: 'Çevresel',
      ),
    ];

    return Checklist(
      id: 'genel_is_guvenligi',
      title: 'Genel İş Güvenliği Denetimi',
      description: 'Genel İş Güvenliği Kontrol Listesi',
      questions: questions,
    );
  }

  /// Get all available checklists
  Future<List<Checklist>> getAllChecklists() async {
    final checklists = <Checklist>[];

    // Add all built-in checklists
    checklists.add(await loadBuiltInChecklist()); // ISG Denetimi
    checklists.add(await loadLPAChecklist()); // LPA Denetimi
    checklists.add(await load5SChecklist()); // 5S Denetimi
    checklists.add(await loadGenelIsGuvenligiChecklist()); // Genel İş Güvenliği

    return checklists;
  }
}
