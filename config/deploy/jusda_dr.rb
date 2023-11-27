#set :branch, $1 if `git branch` =~ /\* (\S+)\s/m
set :branch, "jusda_deploy"
set :domain, "172.105.225.20"

set :application, "shipx"
set :deploy_to, "/home/shipx/app2"

set :user, "shipx"
set :use_sudo, false
set :rvm_type, :system
set :rvm_ruby_string, "ruby-2.3.7"

set :rails_env, "production"
role :app, "172.105.225.20"
role :web, "172.105.225.20"
role :db,  "172.105.225.20", :primary => true
set :slack_destination, fetch(:stage, 'jusda')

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

