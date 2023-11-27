set :branch, $1 if `git branch` =~ /\* (\S+)\s/m
set :domain, "88.198.180.218"

set :application, "shipx"
set :deploy_to, "/home/shipx/apps/shipx"

set :user, "shipx"
set :use_sudo, false
set :rvm_type, :user
set :rvm_ruby_string, "ruby-2.3.7"

set :rails_env, "testing"
role :app, "88.198.180.218"
role :web, "88.198.180.218"
role :db,  "88.198.180.218", :primary => true
#set :slack_destination, fetch(:stage, 'qa')

namespace :delayed_job do
  desc "Start delayed_job process"
  task :start, :roles => :app do
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job -n 2 start"
  end
  
  desc "Stop delayed_job process"
  task :stop, :roles => :app do
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job -n 2 stop"
  end

  desc "Restart delayed_job process"
  task :restart, :roles => :app do
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job -n 2 stop"
    run "sleep 5"
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job -n 2 start"
  end
end
