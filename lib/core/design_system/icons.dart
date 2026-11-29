import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Semantic icon slots — business code never imports the icon package directly,
/// so the whole family can be swapped in one place.
///
/// Material Symbols (outlined, 24px grid, 2px strokes) reads as a single
/// coherent line family, unlike Material Icons' mix of filled and outlined
/// glyphs. Selection is never expressed by the icon alone: callers add a
/// surface tint and a label weight change as well.
abstract final class AppIcons {
  static const IconData menu = Symbols.menu;
  static const IconData back = Symbols.chevron_left;
  static const IconData previous = Symbols.chevron_left;
  static const IconData next = Symbols.chevron_right;
  static const IconData more = Symbols.more_horiz;
  static const IconData moreVertical = Symbols.more_vert;
  static const IconData add = Symbols.add;
  static const IconData remove = Symbols.remove;
  static const IconData close = Symbols.close;
  static const IconData check = Symbols.check;
  static const IconData checkCircle = Symbols.check_circle;
  static const IconData alert = Symbols.error;

  // Navigation
  static const IconData home = Symbols.home;
  static const IconData calendar = Symbols.calendar_month;
  static const IconData search = Symbols.search;
  static const IconData profile = Symbols.person;
  static const IconData archive = Symbols.archive;
  static const IconData trash = Symbols.delete;
  static const IconData backup = Symbols.settings_backup_restore;
  static const IconData settings = Symbols.settings;

  // Editor toolbar
  static const IconData bold = Symbols.format_bold;
  static const IconData italic = Symbols.format_italic;
  static const IconData underline = Symbols.format_underlined;
  static const IconData heading1 = Symbols.format_h1;
  static const IconData heading2 = Symbols.format_h2;
  static const IconData heading3 = Symbols.format_h3;
  static const IconData divider = Symbols.horizontal_rule;
  static const IconData checklist = Symbols.checklist;
  static const IconData link = Symbols.link;
  static const IconData list = Symbols.format_list_bulleted;
  static const IconData listOrdered = Symbols.format_list_numbered;
  static const IconData quote = Symbols.format_quote;
  static const IconData image = Symbols.image;
  static const IconData imageMissing = Symbols.hide_image;
  static const IconData undo = Symbols.undo;
  static const IconData redo = Symbols.redo;

  // Files & data
  static const IconData share = Symbols.share;
  static const IconData folder = Symbols.folder_open;
  static const IconData fileJson = Symbols.data_object;
  static const IconData fileText = Symbols.description;
  static const IconData storage = Symbols.hard_drive;
  static const IconData privacy = Symbols.shield;
  static const IconData info = Symbols.info;
  static const IconData copy = Symbols.content_copy;
  static const IconData pin = Symbols.push_pin;
  static const IconData unpin = Symbols.push_pin;
  static const IconData showcase = Symbols.widgets;
  static const IconData export = Symbols.upload;
  static const IconData import = Symbols.download;
  static const IconData comment = Symbols.chat_bubble_outline;
  static const IconData send = Symbols.send;
  static const IconData star = Symbols.star_border;
  static const IconData starFilled = Symbols.star;
  static const IconData tag = Symbols.tag;
  static const IconData properties = Symbols.tune;
  static const IconData fileCopy = Symbols.file_copy;
  static const IconData edit = Symbols.edit;
  static const IconData arrowUp = Symbols.arrow_upward;
  static const IconData arrowDown = Symbols.arrow_downward;
  static const IconData zoom = Symbols.zoom_in;
}
