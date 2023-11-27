set :stages, %w(staging testing ltesting qa manualqa shipx_test shipx_test_m8 production jusda delex bsh shadowfax vtrans_staging vtrans_uat)
set :default_stage, "testing"
require 'capistrano/ext/multistage'
require 'bundler/capistrano'
require 'rvm/capistrano'
require 'capistrano-slack-notify'
set :bundle_without,  [:development]

set :repository,  "git@bitbucket.org:shipx/shipx.git"
set :scm, :git
set :branch, "master"
set :rvm_ruby_string, "ruby-1.9.3-p547"

desc <<-DESC
  Symlinks database.yml, mailer.yml file from shared directory into the latest release
DESC
task :symlink_shared, :roles => [:app, :db] do
  run "mkdir -p #{latest_release}/misc/"
  run "mkdir -p #{latest_release}/public/flash"
  run "ln -s #{shared_path}/database.yml #{latest_release}/config/database.yml"
  run "ln -s #{shared_path}/mailer.yml #{latest_release}/config/mailer.yml"
  run "ln -s #{shared_path}/sms.yml #{latest_release}/config/sms.yml"
  run "ln -s #{shared_path}/cache.yml #{latest_release}/config/cache.yml"
  run "ln -s #{shared_path}/sms_params.yml #{latest_release}/config/sms_params.yml"
  run "ln -s #{shared_path}/gps_params.yml #{latest_release}/config/gps_params.yml"
  run "ln -s #{shared_path}/ptl_gps_params.yml #{latest_release}/config/ptl_gps_params.yml"
  run "ln -s #{shared_path}/e_invoice_params.yml #{latest_release}/config/e_invoice_params.yml"
  run "ln -s #{shared_path}/eway_bill_gsp.yml #{latest_release}/config/eway_bill_gsp.yml"
  run "ln -s #{shared_path}/call_params.yml #{latest_release}/config/call_params.yml"
  run "ln -s #{shared_path}/auto_track_params.yml #{latest_release}/config/auto_track_params.yml"
  run "ln -s #{shared_path}/route_planning_params.yml #{latest_release}/config/route_planning_params.yml"
  run "ln -s #{shared_path}/company_google_api_key.yml #{latest_release}/config/company_google_api_key.yml"
  run "ln -s #{shared_path}/extensions.yml #{latest_release}/config/extensions.yml"
  run "ln -s #{shared_path}/theme_extensions.yml #{latest_release}/config/theme_extensions.yml"
  run "ln -s #{shared_path}/custom_menu.yaml #{latest_release}/config/custom_menu.yaml"
  #run "ln -s #{shared_path}/system #{latest_release}/public/system"
  #run "ln -s #{shared_path}/logos #{latest_release}/public/logos"
  run "ln -s #{shared_path}/documents #{latest_release}/public/documents"
  run "ln -s #{shared_path}/barcodes #{latest_release}/public/barcodes"
  run "ln -s #{shared_path}/shipx_documents #{latest_release}/public/shipx_documents"
  run "ln -s #{shared_path}/blog #{latest_release}/public/blog"
  #run "ln -s #{shared_path}/about #{latest_release}/public/about"
  #run "ln -s #{shared_path}/robots.txt #{latest_release}/public/robots.txt"
  # for file uploads
  run "ln -s #{shared_path}/file_uploaded #{latest_release}/misc/file_uploaded"
  run "ln -s #{shared_path}/file_upload_error #{latest_release}/public/file_upload_error"
  run "ln -s #{shared_path}/report_attachments #{latest_release}/public/report_attachments"
  # for demos
  run "ln -s #{shared_path}/demo #{latest_release}/public/flash/demo"
  # for apks
  run "ln -s #{shared_path}/apks #{latest_release}/public/apks"
  # for theme
  run "ln -s #{shared_path}/theme #{latest_release}/public/theme"
  # for custom templates
  run "ln -s #{shared_path}/custom_templates #{latest_release}/app/custom_templates"
  run "ln -s #{shared_path}/custom_template_views #{latest_release}/app/views/custom_template_views"
  run "ln -s #{shared_path}/custom_extensions #{latest_release}/app/custom_extensions"
  run "ln -sf #{shared_path}/geokit_keys.rb #{latest_release}/config/initializers/geokit_keys.rb"

  # for custom configs
  run "ln -s #{shared_path}/shipx_config #{latest_release}/config/shipx_config"
  run "ln -s #{shared_path}/extended #{latest_release}/config/extended"
  run "ln -s #{shared_path}/.ruby-version #{latest_release}/.ruby-version"

  #for digital signature configs
  run "ln -s #{shared_path}/digital_signature.yml #{latest_release}/config/digital_signature.yml"

  #for monkey patches
  run "ln -s #{shared_path}/patches #{latest_release}/patches"

end

before 'bundle:install', :symlink_shared
after 'bundle:install', 'deploy:update_crontab'

namespace :delayed_job do
  desc "Start delayed_job process"
  task :start, :roles => :app do
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job start"
  end

  desc "Stop delayed_job process"
  task :stop, :roles => :app do
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job stop"
  end

  desc "Restart delayed_job process"
  task :restart, :roles => :app do
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job stop"
    run "sleep 5"
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job start"
  end
end

after "deploy:start", "delayed_job:start"
after "deploy:restart", "delayed_job:restart"
after "deploy:stop", "delayed_job:stop"

namespace :deploy do
  desc "Restart Application"
  task :restart, :roles => :app do
    run "touch #{current_path}/tmp/restart.txt"
  end

  [:start, :stop].each do |t|
    desc "#{t} task is a no-op with mod_rails"
    task t, :roles => :app do ; end
  end

  desc "Update the crontab file"
  task :update_crontab, :roles => :app do
    rails_env = fetch(:rails_env, "development")
    run "cd #{latest_release} && bundle exec whenever --update-crontab #{application} --set environment=#{rails_env}"
  end
end

set :slack_webhook_url,   "https://hooks.slack.com/services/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"
set :slack_room,     '#deployment' # defaults to #platform
# set :slack_username, 'my-company-bot' # defaults to 'capistrano'
# set :slack_emoji,    ':ghost:' # defaults to :rocket:
#set :deployer,       ENV['USER'].capitalize # defaults to ENV['USER']
set :deployer,       `git config user.name`.chomp != ""  ? `git config user.name`.chomp : ENV['USER'].to_s.capitalize
set :slack_app_name, 'shipx' # defaults to :application
#set :slack_color,    false # defaults to true

before 'deploy:migrations', 'slack:starting'
after  'deploy:migrations', 'slack:finished'
before 'deploy:migrations:rollback', 'slack:failed'
after 'deploy:migrations:rollback', 'slack:rolled_back'
before 'deploy', 'slack:starting'
after  'deploy', 'slack:finished'
before 'deploy:rollback', 'slack:failed'
after 'deploy:rollback', 'slack:rolled_back'
