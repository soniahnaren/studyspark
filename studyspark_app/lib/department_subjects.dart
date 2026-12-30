/// Standard core B.Tech subjects per department (Anna University-style curriculum).
/// Seeded once per new user account based on their selected Course / Department.
class DepartmentSubjects {
  static const Map<String, List<Map<String, dynamic>>> catalog = {
    'BTECH COMPUTER SCIENCE': [
      {'name': 'Data Structures & Algorithms', 'code': 'CS3301', 'credits': 4, 'color': '#4F8FF7', 'professor': 'Faculty TBA'},
      {'name': 'Database Management Systems', 'code': 'CS3492', 'credits': 4, 'color': '#38BDF8', 'professor': 'Faculty TBA'},
      {'name': 'Operating Systems', 'code': 'CS3451', 'credits': 4, 'color': '#34D399', 'professor': 'Faculty TBA'},
      {'name': 'Computer Networks', 'code': 'CS3591', 'credits': 4, 'color': '#818CF8', 'professor': 'Faculty TBA'},
      {'name': 'Software Engineering', 'code': 'CS3551', 'credits': 3, 'color': '#FBBF24', 'professor': 'Faculty TBA'},
      {'name': 'Artificial Intelligence', 'code': 'CS3491', 'credits': 3, 'color': '#F472B6', 'professor': 'Faculty TBA'},
    ],
    'BTECH INFORMATION TECHNOLOGY': [
      {'name': 'Data Structures & Algorithms', 'code': 'IT3301', 'credits': 4, 'color': '#4F8FF7', 'professor': 'Faculty TBA'},
      {'name': 'Web Technologies', 'code': 'IT3401', 'credits': 4, 'color': '#38BDF8', 'professor': 'Faculty TBA'},
      {'name': 'Database Management Systems', 'code': 'IT3402', 'credits': 4, 'color': '#34D399', 'professor': 'Faculty TBA'},
      {'name': 'Computer Networks', 'code': 'IT3501', 'credits': 4, 'color': '#818CF8', 'professor': 'Faculty TBA'},
      {'name': 'Full Stack Web Development', 'code': 'IT3601', 'credits': 3, 'color': '#FBBF24', 'professor': 'Faculty TBA'},
      {'name': 'Cloud Computing', 'code': 'IT3602', 'credits': 3, 'color': '#2DD4BF', 'professor': 'Faculty TBA'},
    ],
    'BTECH CYBERSECURITY': [
      {'name': 'Cryptography & Network Security', 'code': 'CB3491', 'credits': 4, 'color': '#4F8FF7', 'professor': 'Faculty TBA'},
      {'name': 'Ethical Hacking', 'code': 'CB3501', 'credits': 4, 'color': '#F472B6', 'professor': 'Faculty TBA'},
      {'name': 'Digital Forensics', 'code': 'CB3591', 'credits': 4, 'color': '#38BDF8', 'professor': 'Faculty TBA'},
      {'name': 'Operating Systems Security', 'code': 'CB3401', 'credits': 3, 'color': '#34D399', 'professor': 'Faculty TBA'},
      {'name': 'Web Application Security', 'code': 'CB3601', 'credits': 3, 'color': '#FBBF24', 'professor': 'Faculty TBA'},
      {'name': 'Malware Analysis', 'code': 'CB3602', 'credits': 3, 'color': '#818CF8', 'professor': 'Faculty TBA'},
    ],
    'BTECH ECE': [
      {'name': 'Signals & Systems', 'code': 'EC3354', 'credits': 4, 'color': '#4F8FF7', 'professor': 'Faculty TBA'},
      {'name': 'Digital Electronics', 'code': 'EC3352', 'credits': 4, 'color': '#38BDF8', 'professor': 'Faculty TBA'},
      {'name': 'Electronic Circuits', 'code': 'EC3351', 'credits': 4, 'color': '#34D399', 'professor': 'Faculty TBA'},
      {'name': 'Communication Systems', 'code': 'EC3492', 'credits': 4, 'color': '#818CF8', 'professor': 'Faculty TBA'},
      {'name': 'Microprocessors & Microcontrollers', 'code': 'EC3491', 'credits': 3, 'color': '#FBBF24', 'professor': 'Faculty TBA'},
      {'name': 'VLSI Design', 'code': 'EC3552', 'credits': 3, 'color': '#F472B6', 'professor': 'Faculty TBA'},
    ],
    'BTECH EEE': [
      {'name': 'Electrical Circuit Analysis', 'code': 'EE3251', 'credits': 4, 'color': '#4F8FF7', 'professor': 'Faculty TBA'},
      {'name': 'Electrical Machines', 'code': 'EE3303', 'credits': 4, 'color': '#38BDF8', 'professor': 'Faculty TBA'},
      {'name': 'Power Systems Analysis', 'code': 'EE3501', 'credits': 4, 'color': '#34D399', 'professor': 'Faculty TBA'},
      {'name': 'Control Systems', 'code': 'EE3302', 'credits': 4, 'color': '#818CF8', 'professor': 'Faculty TBA'},
      {'name': 'Power Electronics', 'code': 'EE3591', 'credits': 3, 'color': '#FBBF24', 'professor': 'Faculty TBA'},
      {'name': 'Digital Logic Circuits', 'code': 'EE3301', 'credits': 3, 'color': '#2DD4BF', 'professor': 'Faculty TBA'},
    ],
    'BTECH BIOTECHNOLOGY': [
      {'name': 'Biochemistry', 'code': 'BT3301', 'credits': 4, 'color': '#34D399', 'professor': 'Faculty TBA'},
      {'name': 'Cell Biology', 'code': 'BT3351', 'credits': 4, 'color': '#4F8FF7', 'professor': 'Faculty TBA'},
      {'name': 'Microbiology', 'code': 'BT3302', 'credits': 4, 'color': '#38BDF8', 'professor': 'Faculty TBA'},
      {'name': 'Molecular Biology', 'code': 'BT3401', 'credits': 4, 'color': '#818CF8', 'professor': 'Faculty TBA'},
      {'name': 'Genetic Engineering', 'code': 'BT3501', 'credits': 3, 'color': '#F472B6', 'professor': 'Faculty TBA'},
      {'name': 'Bioprocess Engineering', 'code': 'BT3491', 'credits': 3, 'color': '#FBBF24', 'professor': 'Faculty TBA'},
    ],
    'BTECH BIOMEDICAL': [
      {'name': 'Human Anatomy & Physiology', 'code': 'BM3351', 'credits': 4, 'color': '#F472B6', 'professor': 'Faculty TBA'},
      {'name': 'Biomedical Instrumentation', 'code': 'BM3491', 'credits': 4, 'color': '#4F8FF7', 'professor': 'Faculty TBA'},
      {'name': 'Biomedical Signal Processing', 'code': 'BM3551', 'credits': 4, 'color': '#38BDF8', 'professor': 'Faculty TBA'},
      {'name': 'Medical Imaging Systems', 'code': 'BM3601', 'credits': 4, 'color': '#818CF8', 'professor': 'Faculty TBA'},
      {'name': 'Biomechanics', 'code': 'BM3401', 'credits': 3, 'color': '#34D399', 'professor': 'Faculty TBA'},
      {'name': 'Biomaterials & Artificial Organs', 'code': 'BM3501', 'credits': 3, 'color': '#FBBF24', 'professor': 'Faculty TBA'},
    ],
    'BTECH BIOINFORMATICS': [
      {'name': 'Computational Biology', 'code': 'BI3301', 'credits': 4, 'color': '#4F8FF7', 'professor': 'Faculty TBA'},
      {'name': 'Genomics & Proteomics', 'code': 'BI3401', 'credits': 4, 'color': '#34D399', 'professor': 'Faculty TBA'},
      {'name': 'Biological Databases', 'code': 'BI3302', 'credits': 4, 'color': '#38BDF8', 'professor': 'Faculty TBA'},
      {'name': 'Sequence Analysis & Alignment', 'code': 'BI3491', 'credits': 4, 'color': '#818CF8', 'professor': 'Faculty TBA'},
      {'name': 'Structural Bioinformatics', 'code': 'BI3501', 'credits': 3, 'color': '#F472B6', 'professor': 'Faculty TBA'},
      {'name': 'Machine Learning for Biology', 'code': 'BI3601', 'credits': 3, 'color': '#FBBF24', 'professor': 'Faculty TBA'},
    ],
    'BTECH MECHANICAL ENGINEERING': [
      {'name': 'Engineering Thermodynamics', 'code': 'ME3391', 'credits': 4, 'color': '#FBBF24', 'professor': 'Faculty TBA'},
      {'name': 'Fluid Mechanics & Machinery', 'code': 'ME3351', 'credits': 4, 'color': '#38BDF8', 'professor': 'Faculty TBA'},
      {'name': 'Strength of Materials', 'code': 'ME3392', 'credits': 4, 'color': '#4F8FF7', 'professor': 'Faculty TBA'},
      {'name': 'Manufacturing Technology', 'code': 'ME3393', 'credits': 3, 'color': '#34D399', 'professor': 'Faculty TBA'},
      {'name': 'Theory of Machines', 'code': 'ME3493', 'credits': 4, 'color': '#818CF8', 'professor': 'Faculty TBA'},
      {'name': 'Heat & Mass Transfer', 'code': 'ME3591', 'credits': 4, 'color': '#FB7185', 'professor': 'Faculty TBA'},
    ],
    'BTECH AUTOMOBILE ENGINEERING': [
      {'name': 'Automotive Engines', 'code': 'AU3301', 'credits': 4, 'color': '#FBBF24', 'professor': 'Faculty TBA'},
      {'name': 'Automotive Chassis', 'code': 'AU3401', 'credits': 4, 'color': '#4F8FF7', 'professor': 'Faculty TBA'},
      {'name': 'Vehicle Dynamics', 'code': 'AU3501', 'credits': 4, 'color': '#38BDF8', 'professor': 'Faculty TBA'},
      {'name': 'Automotive Electrical & Electronics', 'code': 'AU3491', 'credits': 3, 'color': '#818CF8', 'professor': 'Faculty TBA'},
      {'name': 'Powertrain & Transmission Systems', 'code': 'AU3591', 'credits': 4, 'color': '#34D399', 'professor': 'Faculty TBA'},
      {'name': 'Electric & Hybrid Vehicles', 'code': 'AU3601', 'credits': 3, 'color': '#2DD4BF', 'professor': 'Faculty TBA'},
    ],
  };

  static List<Map<String, dynamic>> forDepartment(String? course) {
    if (course == null || course.trim().isEmpty) return [];
    final normalized = course.trim().toUpperCase();
    final exact = catalog[normalized];
    if (exact != null) return exact;
    // Partial match fallback for legacy free-text courses
    for (final entry in catalog.entries) {
      if (normalized.contains('COMPUTER') && entry.key.contains('COMPUTER')) return entry.value;
      if (normalized.contains('INFORMATION') && entry.key.contains('INFORMATION')) return entry.value;
      if (normalized.contains('CYBER') && entry.key.contains('CYBER')) return entry.value;
      if (normalized.contains('ECE') && entry.key.contains('ECE')) return entry.value;
      if (normalized.contains('EEE') && entry.key.contains('EEE')) return entry.value;
      if (normalized.contains('BIOTECH') && entry.key.contains('BIOTECH')) return entry.value;
      if (normalized.contains('BIOMED') && entry.key.contains('BIOMED')) return entry.value;
      if (normalized.contains('BIOINFO') && entry.key.contains('BIOINFO')) return entry.value;
      if (normalized.contains('MECHANIC') && entry.key.contains('MECHANIC')) return entry.value;
      if (normalized.contains('AUTO') && entry.key.contains('AUTO')) return entry.value;
    }
    return [];
  }
}
