# Redmine Tag Timesheet

Administration page **Time by tag**: a pivot table of time entries per user and per
additional_tags tag, for one month and a list of tag prefixes, with CSV export
(semicolon separated, UTF-8 with BOM, decimal comma, ready for Excel).

- Days = hours / 8.
- Only time entries on issues are counted.
- A prefix matches every tag whose name starts with it (case insensitive).
- Without prefixes, every tag with time in the month is listed. Archived tags
  (`archived` column of redmine_tag_archive) are suffixed "(archived)", which shows
  whether they are still used.
- Users can be shown in rows (default) or in columns; the CSV export follows that choice.
- Users are sorted by login, or by group first when a group order is set in the
  plugin settings (Administration > Plugins).
- Access: administrators only (version 0.1.0).

## Requirements

- Redmine 5.0 or later
- additional_tags 4.7.0 or later

## Installation

    cd /path/to/redmine
    git clone https://github.com/fredericramanda/redmine_tag_timesheet.git plugins/redmine_tag_timesheet

Restart Redmine. No migration.

## License

GNU GPL v2, as additional_tags.
