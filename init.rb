Redmine::Plugin.register :redmine_tag_timesheet do
  name 'Redmine Tag Timesheet'
  author 'fredericramanda'
  author_url 'https://github.com/fredericramanda'
  description 'Pivot table of time entries by user and additional_tags tag, for a month and tag prefixes, with CSV export.'
  version '0.1.0'
  url 'https://github.com/fredericramanda/redmine_tag_timesheet'
  requires_redmine version_or_higher: '5.0.0'
  requires_redmine_plugin :additional_tags, version_or_higher: '4.7.0'
  settings default: { 'group_order' => '' }, partial: 'settings/tag_timesheet'
  menu :admin_menu, :tag_timesheet, { controller: 'tag_timesheet', action: 'index' }, caption: :tag_timesheet_menu
end
