import 'package:lifehub/features/profile/profile_screen.dart'
    show currencyProvider;

class AppConstants {
  // Task Priorities
  static const List<String> taskPriorities = ['Low', 'Medium', 'High'];

  // Finance Categories
  static const List<String> expenseCategories = [
    'Food & Dining',
    'Transportation',
    'Shopping',
    'Entertainment',
    'Healthcare',
    'Education',
    'Utilities',
    'Housing',
    'Other',
  ];

  static const List<String> incomeCategories = [
    'Salary',
    'Freelance',
    'Investment',
    'Business',
    'Other',
  ];

  // Journal Tags
  static const List<String> journalTags = [
    'Work',
    'Personal',
    'Gratitude',
    'Goals',
    'Reflection',
    'Health',
    'Relationships',
    'Learning',
  ];

  // Mood Emojis
  static const List<String> moodEmojis = ['😄', '😐', '😢', '😡', '😴'];

  // Hive Box Names
  static const String tasksBoxName = 'tasks';
  static const String habitsBoxName = 'habits';
  static const String journalBoxName = 'journal';
  static const String financeBoxName = 'finance';
  static const String settingsBoxName = 'settings';

  // Notification IDs
  static const int habitReminderId = 1;
  static const int taskReminderId = 2;

  // Default Settings
  static const String defaultReminderTime = '09:00';
  static const bool defaultNotificationsEnabled = true;
  static const bool defaultDarkMode = false;

  // Currency List
  static const List<String> currencyList = [
    'AED',
    'ALL',
    'AMD',
    'ANG',
    'AOA',
    'ARS',
    'AUD',
    'AWG',
    'AZN',
    'BAM',
    'BBD',
    'BDT',
    'BGN',
    'BHD',
    'BIF',
    'BMD',
    'BND',
    'BOB',
    'BRL',
    'BSD',
    'BWP',
    'BYN',
    'BZD',
    'CAD',
    'CHF',
    'CLP',
    'CNY',
    'COP',
    'CRC',
    'CZK',
    'DKK',
    'DOP',
    'DZD',
    'EGP',
    'EUR',
    'FJD',
    'GBP',
    'GEL',
    'GHS',
    'GMD',
    'GNF',
    'GTQ',
    'GYD',
    'HKD',
    'HRK',
    'HUF',
    'IDR',
    'ILS',
    'INR',
    'IQD',
    'IRR',
    'ISK',
    'JMD',
    'JOD',
    'JPY',
    'KES',
    'KGS',
    'KHR',
    'KMF',
    'KRW',
    'KWD',
    'KYD',
    'KZT',
    'LAK',
    'LBP',
    'LKR',
    'LRD',
    'LSL',
    'LYD',
    'MAD',
    'MDL',
    'MGA',
    'MKD',
    'MMK',
    'MNT',
    'MOP',
    'MRU',
    'MUR',
    'MVR',
    'MWK',
    'MXN',
    'MYR',
    'MZN',
    'NAD',
    'NGN',
    'NIO',
    'NOK',
    'NPR',
    'NZD',
    'OMR',
    'PEN',
    'PGK',
    'PHP',
    'PKR',
    'PLN',
    'PYG',
    'QAR',
    'RON',
    'RSD',
    'RUB',
    'RWF',
    'SAR',
    'SCR',
    'SEK',
    'SGD',
    'SLL',
    'SOS',
    'SRD',
    'SSP',
    'STN',
    'SYP',
    'SZL',
    'THB',
    'TJS',
    'TMT',
    'TND',
    'TOP',
    'TRY',
    'TTD',
    'TWD',
    'TZS',
    'UAH',
    'UGX',
    'USD',
    'UYU',
    'UZS',
    'VND',
    'VUV',
    'WST',
    'XAF',
    'XCD',
    'XOF',
    'XPF',
    'YER',
    'ZAR',
    'ZMW',
    'ZWL',
  ];

  // Currency Symbol Helper
  static String getCurrencySymbol(String code) {
    switch (code) {
      case 'INR':
        return '₹';
      case 'NPR':
        return 'रु';
      case 'USD':
        return ' 24';
      case 'EUR':
        return '€';
      case 'GBP':
        return '£';
      case 'JPY':
        return '¥';
      case 'CNY':
        return '¥';
      case 'CAD':
        return 'C 24';
      case 'AUD':
        return 'A 24';
      case 'SGD':
        return 'S 24';
      case 'ZAR':
        return 'R';
      case 'BRL':
        return 'R 24';
      case 'RUB':
        return '₽';
      case 'KRW':
        return '₩';
      default:
        return code;
    }
  }
}
