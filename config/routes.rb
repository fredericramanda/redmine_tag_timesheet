RedmineApp::Application.routes.draw do
  get 'tag_timesheet', to: 'tag_timesheet#index', as: 'tag_timesheet'
  get 'tag_timesheet/export', to: 'tag_timesheet#export', as: 'tag_timesheet_export'
end
