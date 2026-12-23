class CompatibilityInfo {
  final String bloodType;
  final String role;
  final String description;
  final List<String> canGiveTo;
  final List<String> canReceiveFrom;

  const CompatibilityInfo({
    required this.bloodType,
    required this.role,
    required this.description,
    required this.canGiveTo,
    required this.canReceiveFrom,
  });
}

class CompatibilityData {
  static const Map<String, CompatibilityInfo> bloodCompatibility = {
    'O-': CompatibilityInfo(
      bloodType: 'O-',
      role: 'المتبرع العام الشامل',
      description: 'أثمن فصيلة في غرف الطوارئ وعمليات الحوادث بأسوان.',
      canGiveTo: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'],
      canReceiveFrom: ['O-'],
    ),
    'O+': CompatibilityInfo(
      bloodType: 'O+',
      role: 'الفصيلة الأكثر انتشاراً',
      description: 'تغذي الغالبية العظمى من المرضى حاملي عامل ريسوس الموجب.',
      canGiveTo: ['O+', 'A+', 'B+', 'AB+'],
      canReceiveFrom: ['O+', 'O-'],
    ),
    'A-': CompatibilityInfo(
      bloodType: 'A-',
      role: 'فصيلة نادرة وعالية الأهمية',
      description: 'مطلوبة بانتظام في أقسام الأورام وجراحات القلب.',
      canGiveTo: ['A+', 'A-', 'AB+', 'AB-'],
      canReceiveFrom: ['A-', 'O-'],
    ),
    'A+': CompatibilityInfo(
      bloodType: 'A+',
      role: 'فصيلة شائعة ومؤثرة',
      description: 'تغطي حاجة نسبة كبيرة من مرضى الجراحة والباطنة.',
      canGiveTo: ['A+', 'AB+'],
      canReceiveFrom: ['A+', 'A-', 'O+', 'O-'],
    ),
    'B-': CompatibilityInfo(
      bloodType: 'B-',
      role: 'فصيلة عاجلة ونادرة',
      description: 'تحتاج لمتابعة مستمرة بمخزون بنوك الدم بأسوان.',
      canGiveTo: ['B+', 'B-', 'AB+', 'AB-'],
      canReceiveFrom: ['B-', 'O-'],
    ),
    'B+': CompatibilityInfo(
      bloodType: 'B+',
      role: 'فصيلة هامة للجراحات',
      description: 'تُستخدم بكثرة في عمليات الطوارئ والباطنة.',
      canGiveTo: ['B+', 'AB+'],
      canReceiveFrom: ['B+', 'B-', 'O+', 'O-'],
    ),
    'AB-': CompatibilityInfo(
      bloodType: 'AB-',
      role: 'أندر فصيلة دم',
      description: 'من أندر الفصائل ويتم التنسيق الفوري لمسجليها عند الطلب.',
      canGiveTo: ['AB+', 'AB-'],
      canReceiveFrom: ['AB-', 'A-', 'B-', 'O-'],
    ),
    'AB+': CompatibilityInfo(
      bloodType: 'AB+',
      role: 'المستقبل العام الشامل',
      description: 'يمكن لصاحب هذه الفصيلة استقبال الدم من جميع الفصائل الأخرى.',
      canGiveTo: ['AB+'],
      canReceiveFrom: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'],
    ),
  };

  static bool canDonate(String donor, String recipient) {
    final info = bloodCompatibility[donor];
    if (info == null) return false;
    return info.canGiveTo.contains(recipient);
  }
}
