import 'package:flutter/material.dart';

class BrowserProfileIcons {
  BrowserProfileIcons._();

  static const Map<String, Map<String, IconData>> _actions = {
    'strasse': {
      'close': Icons.close_rounded,
      'back': Icons.chevron_left_rounded, 'forward': Icons.chevron_right_rounded, 'reload': Icons.refresh_rounded,
      'home': Icons.home_outlined, 'tabs': Icons.tab_outlined, 'menu': Icons.more_horiz_rounded, 'newTab': Icons.add_rounded,
      'secret': Icons.visibility_off_outlined, 'bookmarks': Icons.bookmark_border_rounded, 'history': Icons.history_rounded,
      'downloads': Icons.download_outlined, 'settings': Icons.tune_rounded, 'share': Icons.ios_share_rounded,
      'shield': Icons.shield_outlined, 'extensions': Icons.extension_outlined, 'profiles': Icons.person_outline_rounded,
      'find': Icons.search_rounded, 'collections': Icons.collections_bookmark_outlined, 'reader': Icons.chrome_reader_mode_outlined,
      'translate': Icons.translate_rounded, 'qr': Icons.qr_code_2_rounded, 'print': Icons.print_outlined,
      'passwords': Icons.key_outlined, 'notes': Icons.sticky_note_2_outlined, 'sync': Icons.sync_rounded,
      'about': Icons.info_outline_rounded,
    },
    'oneui': {
      'close': Icons.close_rounded,
      'back': Icons.arrow_back_rounded, 'forward': Icons.arrow_forward_rounded, 'reload': Icons.sync_rounded,
      'home': Icons.home_rounded, 'tabs': Icons.tab_rounded, 'menu': Icons.more_vert_rounded, 'newTab': Icons.add_box_outlined,
      'secret': Icons.visibility_off_rounded, 'bookmarks': Icons.star_border_rounded, 'history': Icons.history_toggle_off_rounded,
      'downloads': Icons.file_download_outlined, 'settings': Icons.settings_rounded, 'share': Icons.share_rounded,
      'shield': Icons.security_rounded, 'extensions': Icons.extension_rounded, 'profiles': Icons.account_circle_outlined,
      'find': Icons.search_rounded, 'collections': Icons.collections_bookmark_rounded, 'reader': Icons.chrome_reader_mode_rounded,
      'translate': Icons.g_translate_rounded, 'qr': Icons.qr_code_scanner_rounded, 'print': Icons.print_rounded,
      'passwords': Icons.password_rounded, 'notes': Icons.note_alt_outlined, 'sync': Icons.cloud_sync_rounded,
      'about': Icons.info_rounded,
    },
    'ios': {
      'close': Icons.close,
      'back': Icons.arrow_back_ios_new_rounded, 'forward': Icons.arrow_forward_ios_rounded, 'reload': Icons.refresh_rounded,
      'home': Icons.home_outlined, 'tabs': Icons.tab_outlined, 'menu': Icons.more_horiz, 'newTab': Icons.add,
      'secret': Icons.visibility_off_outlined, 'bookmarks': Icons.bookmarks_outlined, 'history': Icons.history,
      'downloads': Icons.download_outlined, 'settings': Icons.settings_outlined, 'share': Icons.ios_share,
      'shield': Icons.lock_outline, 'extensions': Icons.extension_outlined, 'profiles': Icons.person_outline,
      'find': Icons.search, 'collections': Icons.folder_outlined, 'reader': Icons.chrome_reader_mode_outlined,
      'translate': Icons.translate, 'qr': Icons.qr_code_scanner, 'print': Icons.print_outlined,
      'passwords': Icons.key_outlined, 'notes': Icons.note_alt_outlined, 'sync': Icons.cloud_outlined,
      'about': Icons.info_outline,
    },
    'material': {
      'close': Icons.close_rounded,
      'back': Icons.arrow_back_rounded, 'forward': Icons.arrow_forward_rounded, 'reload': Icons.refresh,
      'home': Icons.home_filled, 'tabs': Icons.tab_unselected, 'menu': Icons.more_vert, 'newTab': Icons.add_circle_outline_rounded,
      'secret': Icons.visibility_off_rounded, 'bookmarks': Icons.bookmarks_rounded, 'history': Icons.history_rounded,
      'downloads': Icons.download_rounded, 'settings': Icons.settings_rounded, 'share': Icons.ios_share_rounded,
      'shield': Icons.gpp_good_outlined, 'extensions': Icons.extension_rounded, 'profiles': Icons.account_circle_rounded,
      'find': Icons.search_rounded, 'collections': Icons.collections_bookmark_rounded, 'reader': Icons.chrome_reader_mode_rounded,
      'translate': Icons.g_translate_rounded, 'qr': Icons.qr_code_scanner_rounded, 'print': Icons.print_rounded,
      'passwords': Icons.password_rounded, 'notes': Icons.sticky_note_2_rounded, 'sync': Icons.sync_rounded,
      'about': Icons.help_outline_rounded,
    },
    'fluent': {
      'close': Icons.dismiss,
      'back': Icons.arrow_back, 'forward': Icons.arrow_forward, 'reload': Icons.refresh, 'home': Icons.home_outlined,
      'tabs': Icons.tab_outlined, 'menu': Icons.more_horiz, 'newTab': Icons.add_box_outlined, 'secret': Icons.visibility_off_outlined,
      'bookmarks': Icons.star_border, 'history': Icons.history, 'downloads': Icons.download_outlined, 'settings': Icons.settings,
      'share': Icons.share_outlined, 'shield': Icons.shield_outlined, 'extensions': Icons.extension_outlined,
      'profiles': Icons.people_outline, 'find': Icons.search, 'collections': Icons.collections_bookmark_outlined,
      'reader': Icons.chrome_reader_mode_outlined, 'translate': Icons.translate, 'qr': Icons.qr_code_2_outlined,
      'print': Icons.print_outlined, 'passwords': Icons.key_outlined, 'notes': Icons.note_alt_outlined,
      'sync': Icons.sync, 'about': Icons.info_outline,
    },
    'retro': {
      'close': Icons.close,
      'back': Icons.arrow_back, 'forward': Icons.arrow_forward, 'reload': Icons.refresh, 'home': Icons.home_outlined,
      'tabs': Icons.web_asset_outlined, 'menu': Icons.menu, 'newTab': Icons.add_box_outlined, 'secret': Icons.visibility_off_outlined,
      'bookmarks': Icons.star_border, 'history': Icons.history, 'downloads': Icons.file_download_outlined, 'settings': Icons.settings_outlined,
      'share': Icons.share_outlined, 'shield': Icons.security_outlined, 'extensions': Icons.extension_outlined,
      'profiles': Icons.account_box_outlined, 'find': Icons.find_in_page_outlined, 'collections': Icons.folder_open_outlined,
      'reader': Icons.chrome_reader_mode_outlined, 'translate': Icons.translate, 'qr': Icons.qr_code, 'print': Icons.print_outlined,
      'passwords': Icons.vpn_key_outlined, 'notes': Icons.note_outlined, 'sync': Icons.sync, 'about': Icons.info_outline,
    },
  };

  static const Map<String, Map<String, IconData>> _categories = {
    'strasse': {
      'general': Icons.tune_rounded, 'privacy': Icons.shield_outlined, 'privacyVault': Icons.lock_outline_rounded,
      'privacyPasswords': Icons.key_outlined, 'appearance': Icons.display_settings_rounded, 'themes': Icons.palette_outlined,
      'pages': Icons.dashboard_customize_outlined, 'language': Icons.translate_rounded, 'languageTranslation': Icons.g_translate_rounded,
      'tabs': Icons.tab_outlined, 'advanced': Icons.play_circle_outline_rounded, 'advancedSites': Icons.language_outlined,
      'sync': Icons.cloud_sync_rounded, 'addons': Icons.extension_outlined, 'update': Icons.system_update_alt_rounded,
      'advancedDev': Icons.code_rounded, 'about': Icons.info_outline_rounded,
    },
    'oneui': {
      'general': Icons.settings_rounded, 'privacy': Icons.security_rounded, 'privacyVault': Icons.lock_rounded,
      'privacyPasswords': Icons.password_rounded, 'appearance': Icons.wallpaper_rounded, 'themes': Icons.palette_rounded,
      'pages': Icons.dashboard_customize_rounded, 'language': Icons.translate_rounded, 'languageTranslation': Icons.g_translate_rounded,
      'tabs': Icons.tab_rounded, 'advanced': Icons.play_circle_rounded, 'advancedSites': Icons.language_rounded,
      'sync': Icons.cloud_sync_rounded, 'addons': Icons.extension_rounded, 'update': Icons.system_update_alt_rounded,
      'advancedDev': Icons.code_rounded, 'about': Icons.info_rounded,
    },
    'ios': {
      'general': Icons.settings_outlined, 'privacy': Icons.privacy_tip_outlined, 'privacyVault': Icons.lock_outline,
      'privacyPasswords': Icons.key_outlined, 'appearance': Icons.display_settings_rounded, 'themes': Icons.palette_outlined,
      'pages': Icons.grid_view_rounded, 'language': Icons.language_outlined, 'languageTranslation': Icons.translate,
      'tabs': Icons.tab_outlined, 'advanced': Icons.tune, 'advancedSites': Icons.public_outlined, 'sync': Icons.cloud_outlined,
      'addons': Icons.extension_outlined, 'update': Icons.system_update_alt_outlined, 'advancedDev': Icons.code, 'about': Icons.info_outline,
    },
    'material': {
      'general': Icons.tune_rounded, 'privacy': Icons.shield_rounded, 'privacyVault': Icons.lock_rounded,
      'privacyPasswords': Icons.password_rounded, 'appearance': Icons.palette_rounded, 'themes': Icons.color_lens_rounded,
      'pages': Icons.grid_view_rounded, 'language': Icons.translate_rounded, 'languageTranslation': Icons.g_translate_rounded,
      'tabs': Icons.tab_rounded, 'advanced': Icons.play_circle_rounded, 'advancedSites': Icons.language_rounded,
      'sync': Icons.sync_rounded, 'addons': Icons.extension_rounded, 'update': Icons.system_update_alt_rounded,
      'advancedDev': Icons.code_rounded, 'about': Icons.help_outline_rounded,
    },
    'fluent': {
      'general': Icons.settings, 'privacy': Icons.shield_outlined, 'privacyVault': Icons.lock_outline,
      'privacyPasswords': Icons.key_outlined, 'appearance': Icons.display_settings_outlined, 'themes': Icons.color_lens_outlined,
      'pages': Icons.view_agenda_outlined, 'language': Icons.language_outlined, 'languageTranslation': Icons.translate,
      'tabs': Icons.tab_outlined, 'advanced': Icons.play_circle_outline, 'advancedSites': Icons.public_outlined,
      'sync': Icons.sync_outlined, 'addons': Icons.extension_outlined, 'update': Icons.system_update_alt_outlined,
      'advancedDev': Icons.code, 'about': Icons.info_outline,
    },
    'retro': {
      'general': Icons.settings, 'privacy': Icons.security, 'privacyVault': Icons.lock, 'privacyPasswords': Icons.vpn_key,
      'appearance': Icons.desktop_windows, 'themes': Icons.color_lens, 'pages': Icons.web, 'language': Icons.language,
      'languageTranslation': Icons.translate, 'tabs': Icons.web_asset, 'advanced': Icons.play_circle, 'advancedSites': Icons.public,
      'sync': Icons.cloud, 'addons': Icons.extension, 'update': Icons.system_update_alt, 'advancedDev': Icons.code, 'about': Icons.info,
    },
  };

  static IconData action(String profileId, String id, {IconData? fallback}) =>
      _actions[profileId]?[id] ?? _actions['strasse']?[id] ?? fallback ?? Icons.circle_outlined;

  static IconData category(String profileId, String id, {IconData? fallback}) =>
      _categories[profileId]?[id] ?? _categories['strasse']?[id] ?? fallback ?? Icons.circle_outlined;
}
