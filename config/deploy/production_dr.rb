#set :branch, $1 if `git branch` =~ /\* (\S+)\s/m
set :branch, "cloud_deploy"
set :domain, "139.162.126.254"

set :application, "shipx"
set :deploy_to, "/home/shipx/app2"

set :user, "shipx"
set :use_sudo, false
set :rvm_type, :system
set :rvm_ruby_string, "ruby-2.3.7"

set :rails_env, "production"
role :app, "139.162.126.254"
role :web, "139.162.126.254"
role :db,  "139.162.126.254", :primary => true
set :slack_destination, fetch(:stage, 'production')

namespace :delayed_job do
  desc "Start delayed_job process"
  task :start, :roles => :app do
  #  run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job --pool=default:2 --pool=*:4 start"
  end
  
  desc "Stop delayed_job process"
  task :stop, :roles => :app do
  #  run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job --pool=default:2 --pool=*:4 stop"
  end

  desc "Restart delayed_job process"
  task :restart, :roles => :app do
  #  run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job --pool=default:2 --pool=*:4 stop"
    run "sleep 5"
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job --pool=default:2 --pool=*:4 start"
  end
end
