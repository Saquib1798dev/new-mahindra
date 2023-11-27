#set :branch, $1 if `git branch` =~ /\* (\S+)\s/m
set :branch, "ruby2-prod"
set :domain, "staging.shipx.co.in"

set :application, "shipx"
set :deploy_to, "/home/shipx/app"

set :user, "shipx"
set :use_sudo, false
set :rvm_type, :system
set :rvm_ruby_string, "ruby-2.3.7"

set :rails_env, "staging"
role :app, "staging.shipx.co.in"
role :web, "staging.shipx.co.in"
role :db,  "staging.shipx.co.in", :primary => true
set :slack_destination, fetch(:stage, 'staging')

namespace :delayed_job do
  desc "Start delayed_job process"
  task :start, :roles => :app do
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job --pool=default:1  --pool=master,default:1 --pool=*:1 start"
  end
  
  desc "Stop delayed_job process"
  task :stop, :roles => :app do
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job -n 22 stop"
  end

  desc "Restart delayed_job process"
  task :restart, :roles => :app do
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job -n 22 stop"
    run "sleep 5"
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job --pool=default:1 --pool=master,default:1 --pool=*:1 start"
  end
end
