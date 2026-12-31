import '../state/app_state.dart';

/// Lightweight in-app localization supporting English, Bahasa Melayu,
/// Chinese (Simplified), and Tamil driven by [AppState.language].
///
/// When [AppState.language] is `'English'` (default), returns [key] unchanged
/// so all English labels and existing tests remain identical.
String tr(String key) {
  final lang = app.language;
  if (lang == 'English') return key;
  final map = _translations[lang];
  if (map == null) return key;
  return map[key] ?? key;
}

/// Translates [key] and substitutes `{name}` placeholders from [args].
String trArgs(String key, Map<String, String> args) {
  var out = tr(key);
  args.forEach((k, v) {
    out = out.replaceAll('{$k}', v);
  });
  return out;
}

const Map<String, Map<String, String>> _translations = {
  'Bahasa Melayu': {
    // Login & roles
    '"Smart Attendance, Smarter Management."':
        '"Kehadiran Pintar, Pengurusan Lebih Bijak."',
    'Teacher': 'Guru',
    'Admin': 'Pentadbir',
    'Support staff': 'Staf Sokongan',
    'Support staff (AKP)': 'Staf Sokongan (AKP)',
    'Support staff (AKP): IT support': 'Staf Sokongan (AKP): Sokongan IT',
    'AKP: school support staff such as IT, office and other staff.':
        'AKP: anggota kumpulan pelaksana seperti staf IT, pejabat dan lain-lain.',
    'DELIMa ID': 'ID DELIMa',
    'DELIMa ID (main)': 'ID DELIMa (utama)',
    'Personal email': 'E-mel peribadi',
    'Personal email works after your admin links it to your account.':
        'E-mel peribadi berfungsi selepas pentadbir memautkannya ke akaun anda.',
    'Password': 'Kata laluan',
    'Show password': 'Tunjuk kata laluan',
    'Hide password': 'Sembunyi kata laluan',
    'Use 8+ characters with A-Z, a-z, a number and a symbol.':
        'Gunakan 8+ aksara dengan A-Z, a-z, nombor dan simbol.',
    'Forgot password?': 'Lupa kata laluan?',
    'Sign in': 'Log masuk',
    'Signing in...': 'Sedang log masuk...',
    'New here? Ask your admin to add you.':
        'Pengguna baharu? Minta pentadbir menambah akaun anda.',
    'Back to desktop admin view': 'Kembali ke paparan pentadbir desktop',
    'Open QR station display': 'Buka paparan stesen QR',
    'By Nexus Devs': 'Oleh Nexus Devs',
    'Please enter your personal email': 'Sila masukkan e-mel peribadi anda',
    'Please enter your DELIMa ID email': 'Sila masukkan e-mel ID DELIMa anda',
    'Enter a valid email (e.g. name@gmail.com)':
        'Masukkan e-mel sah (cth. nama@gmail.com)',
    'Enter a valid email (e.g. name@moe-dl.edu.my)':
        'Masukkan e-mel sah (cth. nama@moe-dl.edu.my)',
    'Please enter your password': 'Sila masukkan kata laluan anda',
    'Password must be at least 8 characters':
        'Kata laluan mestilah sekurang-kurangnya 8 aksara',
    'Invalid email or password. Please try again.':
        'E-mel atau kata laluan tidak sah. Sila cuba lagi.',

    // Language & Account
    'Language': 'Bahasa',
    'Choose the language for menus, buttons and messages.':
        'Pilih bahasa untuk menu, butang dan mesej.',
    'Apply language': 'Gunakan bahasa',
    'Language set to {lang}': 'Bahasa ditetapkan ke {lang}',
    'Your choice is saved to your account and works on every device.':
        'Pilihan anda disimpan pada akaun anda dan berfungsi di semua peranti.',
    'Account': 'Akaun',
    'Sign out': 'Log keluar',
    'Email accounts': 'Akaun e-mel',
    'Verified': 'Disahkan',
    'Pending': 'Menunggu',
    'You can sign in with either email. If you cannot use DELIMa, ask your admin to verify your personal email.':
        'Anda boleh log masuk dengan mana-mana e-mel. Jika tidak dapat menggunakan DELIMa, minta pentadbir sahkan e-mel peribadi anda.',
    'Change password': 'Tukar kata laluan',
    'Create password': 'Cipta kata laluan',
    'Save password': 'Simpan kata laluan',
    'Password saved': 'Kata laluan disimpan',
    'Pick a strong password. It protects your attendance record.':
        'Pilih kata laluan yang kukuh untuk melindungi rekod kehadiran anda.',
    'New password': 'Kata laluan baharu',
    'Enter new password': 'Masukkan kata laluan baharu',
    'Confirm password': 'Sahkan kata laluan',
    'Re-enter password': 'Masukkan semula kata laluan',
    'Password strength': 'Kekuatan kata laluan',
    'Strong': 'Kukuh',
    'Weak': 'Lemah',
    'At least 8 characters': 'Sekurang-kurangnya 8 aksara',
    'A-Z (a capital letter)': 'A-Z (huruf besar)',
    'a-z (a small letter)': 'a-z (huruf kecil)',
    '0-9 (a number)': '0-9 (nombor)',
    'A special character, for example ! @ # \$ %':
        'Aksara khas, contohnya ! @ # \$ %',
    'This password meets all rules.': 'Kata laluan ini memenuhi semua syarat.',
    'This password is too weak. Add the missing items to continue.':
        'Kata laluan ini terlalu lemah. Lengkapkan syarat yang belum dipenuhi.',
    'Appearance': 'Paparan',
    'Demo controls': 'Kawalan demo',
    'Reset to mockup state': 'Tetap semula ke keadaan contoh',
    'Start a new day (not checked in)':
        'Mulakan hari baharu (belum daftar masuk)',

    // Staff / Teacher screens
    'Home': 'Utama',
    'History': 'Sejarah',
    'Profile': 'Profil',
    'Good morning, {name}': 'Selamat pagi, {name}',
    'Today': 'Hari ini',
    'Work hours': 'Waktu kerja',
    'Check in': 'Daftar masuk',
    'Check out': 'Daftar keluar',
    'Not yet': 'Belum lagi',
    'Pending sync': 'Menunggu segerak',
    'Late': 'Lewat',
    'On time': 'Tepat masa',
    'Left early': 'Pulang awal',
    'Scan to check in': 'Imbas untuk daftar masuk',
    'Scan to check out': 'Imbas untuk daftar keluar',
    'All done for today': 'Selesai untuk hari ini',
    "Reminder at {time} if you haven't scanned":
        'Peringatan pada {time} jika anda belum mengimbas',
    'Work hours {start} to {end}': 'Waktu kerja {start} hingga {end}',
    'Scan QR code': 'Imbas kod QR',
    'Point your camera at the school QR display station.':
        'Halakan kamera anda ke paparan stesen QR sekolah.',
    'Tap the scan frame to scan the station QR code.':
        'Ketik bingkai imbasan untuk mengimbas kod QR stesen.',
    "No signal? Your scan is saved on this phone and syncs when you're back online.":
        'Tiada isyarat? Imbasan anda disimpan dalam telefon ini dan disegerakkan apabila kembali dalam talian.',
    'QR code is valid': 'Kod QR sah',
    'Location verified (within 50 m)': 'Lokasi disahkan (dalam 50 m)',
    'Checked out at {time}': 'Daftar keluar pada {time}',
    'My attendance': 'Kehadiran saya',
    'Late this month': 'Lewat bulan ini',
    'View monthly record': 'Lihat rekod bulanan',
    'Red means late or left early': 'Merah bermaksud lewat atau pulang awal',
    'My record': 'Rekod saya',
    'Days present': 'Hari hadir',
    'Flagged days': 'Hari bertanda',
    'Export PDF': 'Eksport PDF',
    'Print': 'Cetak',
    'Export this record as a PDF to show an auditor or print it.':
        'Eksport rekod ini sebagai PDF untuk ditunjukkan kepada juruaudit atau dicetak.',

    // Results screens
    'Done': 'Selesai',
    'Checked in': 'Berjaya daftar masuk',
    'Checked in late': 'Daftar masuk lewat',
    'Late: after {time}': 'Lewat: selepas {time}',
    'Your administrator will see this entry in red. Late arrivals are detected automatically.':
        'Pentadbir akan melihat rekod ini berwarna merah. Kehadiran lewat dikesan secara automatik.',
    'Location verified. Your check-in is saved and visible to your administrator.':
        'Lokasi disahkan. Daftar masuk anda disimpan dan dipaparkan kepada pentadbir.',
    'This QR code has expired': 'Kod QR ini telah tamat tempoh',
    'The code at the station refreshes regularly so it cannot be shared. Scan the code that is showing now.':
        'Kod di stesen diperbaharui secara berkala supaya tidak boleh dikongsi. Imbas kod yang sedang dipaparkan.',
    'Scan again': 'Imbas semula',
    'Already recorded today': 'Sudah direkodkan hari ini',
    'You can check in once and check out once each day. Your first time is kept.':
        'Anda boleh daftar masuk sekali dan daftar keluar sekali setiap hari. Rekod pertama anda dikekalkan.',
    'Back to home': 'Kembali ke utama',
    'You are too far from the school': 'Anda terlalu jauh dari sekolah',
    'Move closer to the attendance station and try again. Location is checked to stop attendance being recorded for someone else.':
        'Dekati stesen kehadiran dan cuba lagi. Lokasi disemak untuk mengelakkan kehadiran direkod bagi pihak orang lain.',
    'Try again': 'Cuba lagi',
    'Saved on this phone': 'Disimpan dalam telefon ini',
    'No signal. Your scan will sync automatically when you are back online.':
        'Tiada isyarat. Imbasan anda akan disegerakkan secara automatik apabila kembali dalam talian.',
    'Reminder': 'Peringatan',
    "You haven't scanned out yet": 'Anda belum mengimbas daftar keluar',
    'Scan the QR code at the attendance station before you leave.':
        'Imbas kod QR di stesen kehadiran sebelum anda pulang.',
    'Tap the notification to open the scanner':
        'Ketik pemberitahuan untuk membuka pengimbas',

    // Admin screens
    'School administrator': 'Pentadbir sekolah',
    'Present': 'Hadir',
    'Absent': 'Tidak hadir',
    'Early': 'Awal',
    'Approved Leave/Out': 'Cuti / Keluar Diluluskan',
    "Today's attendance": 'Kehadiran hari ini',
    'Attendance dashboard': 'Papan pemuka kehadiran',
    'Live today: present, late, absent':
        'Langsung hari ini: hadir, lewat, tidak hadir',
    'Reports and print': 'Laporan dan cetak',
    'Export, print and view PDF': 'Eksport, cetak dan lihat PDF',
    // Desktop admin
    'EduSync admin': 'Pentadbir EduSync',
    'Sign in to monitor teacher attendance':
        'Log masuk untuk memantau kehadiran guru',
    'Only authorised school staff can sign in.':
        'Hanya staf sekolah yang dibenarkan boleh log masuk.',
    'Teacher? Open the phone view': 'Guru? Buka paparan telefon',
    'Please enter your school email': 'Sila masukkan e-mel sekolah anda',
    'Enter a valid email format (e.g. name@school.edu.my)':
        'Masukkan format e-mel sah (cth. nama@school.edu.my)',
    'Invalid administrator credentials': 'Maklumat pentadbir tidak sah',
    'Administrator account required for desktop dashboard':
        'Akaun pentadbir diperlukan untuk papan pemuka desktop',
    'Dashboard': 'Papan pemuka',
    'Reports': 'Laporan',
    'AI summary': 'Ringkasan AI',
    'Teachers': 'Guru',
    'Attendance rules': 'Peraturan kehadiran',
    'QR station display': 'Paparan stesen QR',
  },
  '中文': {
    '"Smart Attendance, Smarter Management."': '"智能考勤，更智慧的管理。"',
    'Teacher': '教师',
    'Admin': '管理员',
    'Support staff': '后勤人员',
    'Support staff (AKP)': '后勤人员 (AKP)',
    'Support staff (AKP): IT support': '后勤人员 (AKP): IT 支持',
    'AKP: school support staff such as IT, office and other staff.':
        'AKP：学校后勤支持人员，如 IT、办公室及其他职员。',
    'DELIMa ID': 'DELIMa 账号',
    'DELIMa ID (main)': 'DELIMa 账号（主）',
    'Personal email': '个人邮箱',
    'Personal email works after your admin links it to your account.':
        '管理员将个人邮箱关联到您的账号后即可使用。',
    'Password': '密码',
    'Show password': '显示密码',
    'Hide password': '隐藏密码',
    'Use 8+ characters with A-Z, a-z, a number and a symbol.':
        '请使用至少 8 个字符，包含大写、小写字母、数字和符号。',
    'Forgot password?': '忘记密码？',
    'Sign in': '登录',
    'Signing in...': '正在登录...',
    'New here? Ask your admin to add you.': '新用户？请联系管理员为您添加账号。',
    'Back to desktop admin view': '返回桌面管理视图',
    'Open QR station display': '打开二维码签到屏',
    'By Nexus Devs': '由 Nexus Devs 开发',
    'Please enter your personal email': '请输入您的个人邮箱',
    'Please enter your DELIMa ID email': '请输入您的 DELIMa 邮箱',
    'Enter a valid email (e.g. name@gmail.com)': '请输入有效邮箱（例如 name@gmail.com）',
    'Enter a valid email (e.g. name@moe-dl.edu.my)':
        '请输入有效邮箱（例如 name@moe-dl.edu.my）',
    'Please enter your password': '请输入密码',
    'Password must be at least 8 characters': '密码长度至少为 8 位',
    'Invalid email or password. Please try again.': '邮箱或密码无效，请重试。',
    'Language': '语言',
    'Choose the language for menus, buttons and messages.':
        '选择菜单、按钮和提示信息的显示语言。',
    'Apply language': '应用语言',
    'Language set to {lang}': '语言已设为 {lang}',
    'Your choice is saved to your account and works on every device.':
        '您的选择会保存到账号中，并在所有设备上生效。',
    'Account': '账户',
    'Sign out': '退出登录',
    'Email accounts': '邮箱账户',
    'Verified': '已验证',
    'Pending': '待验证',
    'Change password': '修改密码',
    'Create password': '创建密码',
    'Save password': '保存密码',
    'Appearance': '外观',
    'Home': '首页',
    'History': '记录',
    'Profile': '我的',
    'Good morning, {name}': '早上好，{name}',
    'Today': '今天',
    'Work hours': '工作时间',
    'Check in': '签到',
    'Check out': '签退',
    'Not yet': '尚未打卡',
    'Pending sync': '待同步',
    'Late': '迟到',
    'On time': '准时',
    'Left early': '早退',
    'Scan to check in': '扫码签到',
    'Scan to check out': '扫码签退',
    'All done for today': '今日已完成打卡',
    "Reminder at {time} if you haven't scanned": '若未扫码，将于 {time} 提醒',
    'Work hours {start} to {end}': '工作时间 {start} 至 {end}',
    'Scan QR code': '扫描二维码',
    'Point your camera at the school QR display station.': '请将相机对准学校二维码签到屏幕。',
    "No signal? Your scan is saved on this phone and syncs when you're back online.":
        '无网络信号？打卡记录将保存在本机，恢复网络后自动同步。',
    'My attendance': '我的考勤',
    'Late this month': '本月迟到',
    'View monthly record': '查看月度记录',
    'Red means late or left early': '红色表示迟到或早退',
    'My record': '我的记录',
    'Days present': '出勤天数',
    'Flagged days': '异常日期',
    'Export PDF': '导出 PDF',
    'Print': '打印',
    'Done': '完成',
    'Checked in': '已签到',
    'Checked in late': '迟到签到',
    'Late: after {time}': '迟到：晚于 {time}',
    'This QR code has expired': '二维码已过期',
    'Scan again': '重新扫描',
    'Already recorded today': '今日已记录',
    'Back to home': '返回首页',
    'You are too far from the school': '距离学校过远',
    'Try again': '重试',
    'Saved on this phone': '已保存在本机',
    'No signal. Your scan will sync automatically when you are back online.':
        '无网络信号。恢复联网后将自动同步您的打卡记录。',
    'School administrator': '学校管理员',
    'Present': '出勤',
    'Absent': '缺勤',
    'Early': '早退',
    'Approved Leave/Out': '已批请假/外出',
    "Today's attendance": '今日考勤',
    'Attendance dashboard': '考勤仪表板',
    'Reports and print': '报表与打印',
    'EduSync admin': 'EduSync 管理端',
    'Sign in to monitor teacher attendance': '登录以监控教师考勤',
    'Only authorised school staff can sign in.': '仅限授权学校教职工登录。',
    'Teacher? Open the phone view': '教师？打开手机视图',
    'Please enter your school email': '请输入您的学校邮箱',
    'Enter a valid email format (e.g. name@school.edu.my)':
        '请输入有效邮箱格式（例如 name@school.edu.my）',
    'Invalid administrator credentials': '管理员凭据无效',
    'Administrator account required for desktop dashboard': '桌面仪表板需要管理员账号',
    'Dashboard': '仪表板',
    'Reports': '报表',
    'AI summary': 'AI 摘要',
    'Teachers': '教师',
    'Attendance rules': '考勤规则',
    'QR station display': '二维码签到屏',
  },
  'தமிழ்': {
    '"Smart Attendance, Smarter Management."':
        '"புத்திசாலித்தனமான வருகை, சிறந்த மேலாண்மை."',
    'Teacher': 'ஆசிரியர்',
    'Admin': 'நிர்வாகி',
    'Support staff': 'உதவிப் பணியாளர்',
    'Support staff (AKP)': 'உதவிப் பணியாளர் (AKP)',
    'Support staff (AKP): IT support': 'உதவிப் பணியாளர் (AKP): IT உதவி',
    'DELIMa ID': 'DELIMa ஐடி',
    'DELIMa ID (main)': 'DELIMa ஐடி (முதன்மை)',
    'Personal email': 'தனிப்பட்ட மின்னஞ்சல்',
    'Password': 'கடவுச்சொல்',
    'Show password': 'கடவுச்சொல்லைக் காட்டு',
    'Hide password': 'கடவுச்சொல்லை மறை',
    'Forgot password?': 'கடவுச்சொல் மறந்துவிட்டதா?',
    'Sign in': 'உள்நுழைக',
    'Signing in...': 'உள்நுழைகிறது...',
    'Open QR station display': 'QR நிலைய திரையைத் திற',
    'By Nexus Devs': 'Nexus Devs வழங்கியது',
    'Language': 'மொழி',
    'Choose the language for menus, buttons and messages.':
        'மெனுக்கள், பொத்தான்கள் மற்றும் செய்திகளுக்கான மொழியைத் தேர்ந்தெடுக்கவும்.',
    'Apply language': 'மொழியைப் பயன்படுத்து',
    'Language set to {lang}': 'மொழி {lang} ஆக அமைக்கப்பட்டது',
    'Account': 'கணக்கு',
    'Sign out': 'வெளியேறு',
    'Email accounts': 'மின்னஞ்சல் கணக்குகள்',
    'Verified': 'சரிபார்க்கப்பட்டது',
    'Pending': 'நிலுவையில்',
    'Change password': 'கடவுச்சொல்லை மாற்று',
    'Appearance': 'தோற்றம்',
    'Home': 'முகப்பு',
    'History': 'வரலாறு',
    'Profile': 'சுயவிவரம்',
    'Good morning, {name}': 'காலை வணக்கம், {name}',
    'Today': 'இன்று',
    'Work hours': 'வேலை நேரம்',
    'Check in': 'உள்வருகை',
    'Check out': 'வெளியேறுதல்',
    'Not yet': 'இன்னும் இல்லை',
    'Pending sync': 'ஒத்திசைவு நிலுவையில்',
    'Late': 'தாமதம்',
    'On time': 'நேரத்திற்கு',
    'Left early': 'முன்கூட்டியே சென்றார்',
    'Scan to check in': 'உள்வருகைக்கு ஸ்கேன் செய்க',
    'Scan to check out': 'வெளியேற ஸ்கேன் செய்க',
    'All done for today': 'இன்றைய வருகை முடிந்தது',
    'Scan QR code': 'QR குறியீட்டை ஸ்கேன் செய்க',
    'My attendance': 'எனது வருகை',
    'Late this month': 'இந்த மாதம் தாமதம்',
    'View monthly record': 'மாதாந்திர பதிவைக் காண்க',
    'Export PDF': 'PDF ஏற்றுமதி',
    'Print': 'அச்சிடு',
    'Done': 'முடிந்தது',
    'Checked in': 'உள்வருகை பதிவானது',
    'Checked in late': 'தாமதமாக உள்வருகை',
    'Saved on this phone': 'இந்தத் தொலைபேசியில் சேமிக்கப்பட்டது',
    'No signal. Your scan will sync automatically when you are back online.':
        'சிக்னல் இல்லை. இணையம் திரும்பியதும் உங்கள் பதிவு தானாக ஒத்திசைக்கப்படும்.',
    'School administrator': 'பள்ளி நிர்வாகி',
    'Present': 'வந்தவர்',
    'Absent': 'வராதவர்',
    'Early': 'முன்கூட்டியே',
    "Today's attendance": 'இன்றைய வருகை',
    'EduSync admin': 'EduSync நிர்வாகம்',
    'Sign in to monitor teacher attendance':
        'ஆசிரியர் வருகையைக் கண்காணிக்க உள்நுழைக',
    'Only authorised school staff can sign in.':
        'அங்கீகரிக்கப்பட்ட பள்ளிப் பணியாளர்கள் மட்டுமே உள்நுழையலாம்.',
    'Teacher? Open the phone view': 'ஆசிரியரா? தொலைபேசி பார்வையைத் திறக்கவும்',
    'Please enter your school email': 'உங்கள் பள்ளி மின்னஞ்சலை உள்ளிடவும்',
    'Invalid administrator credentials': 'தவறான நிர்வாகி விவரங்கள்',
    'Dashboard': 'முகப்புப் பலகை',
    'Reports': 'அறிக்கைகள்',
    'AI summary': 'AI சுருக்கம்',
    'Teachers': 'ஆசிரியர்கள்',
    'Attendance rules': 'வருகை விதிகள்',
    'QR station display': 'QR நிலைய திரை',
  },
};
