set :branch, $1 if `git branch` =~ /\* (\S+)\s/m
set :domain, "manualqa.shipx.co.in"
set :conditionally_migrate, true
set :application, "shipx"
set :deploy_to, "/home/shipx/app"

set :user, "shipx"
set :use_sudo, false
set :rvm_type, :system
set :rvm_ruby_string, "ruby-2.3.7"

set :rails_env, "testing"
set :rails_env1, "testing1"
set :rails_env2, "testing2"
set :rails_env3, "testing3"
set :rails_env4, "testing4"
set :rails_env5, "testing5"
role :app, "manualqa.shipx.co.in"
role :web, "manualqa.shipx.co.in"
role :db,  "manualqa.shipx.co.in", :primary => true
set :slack_destination, fetch(:stage, 'manualqa')

namespace :deploy do
  namespace :assets do
    task :precompile, :roles => :app, :except => { :no_release => true } do
      from = source.next_revision(current_revision)
      if capture("cd #{latest_release} && #{source.local.log(from)} app/assets/ app/views/*/*js.erb app/views/*/*/*js.erb app/views/*/*/*/*js.erb | wc -l").to_i > 0
        run %Q{cd #{latest_release} && #{rake} RAILS_ENV=#{rails_env} #{asset_env} assets:precompile}
      else
        logger.info "Skipping asset pre-compilation because there were no asset changes"
      end
    end
  end
  task :SyncDB, roles: :app do
    run "cd #{latest_release}; bundle exec rake RAILS_ENV=#{rails_env1} db:migrate"
    run "cd #{latest_release}; bundle exec rake RAILS_ENV=#{rails_env2} db:migrate"
    run "cd #{latest_release}; bundle exec rake RAILS_ENV=#{rails_env3} db:migrate"
    run "cd #{latest_release}; bundle exec rake RAILS_ENV=#{rails_env4} db:migrate"
    run "cd #{latest_release}; bundle exec rake RAILS_ENV=#{rails_env5} db:migrate"
  end

  task :SyncCronTab, roles: :app do
    run "cd #{latest_release} && bundle exec whenever --update-crontab #{rails_env1} --set environment=#{rails_env1}"
    run "cd #{latest_release} && bundle exec whenever --update-crontab #{rails_env2} --set environment=#{rails_env2}"
    run "cd #{latest_release} && bundle exec whenever --update-crontab #{rails_env3} --set environment=#{rails_env3}"
    #run "cd #{latest_release} && bundle exec whenever --update-crontab #{rails_env4} --set environment=#{rails_env4}"
     run "cd #{latest_release} && bundle exec whenever --update-crontab #{rails_env5} --set environment=#{rails_env5}"
  end
end

after "deploy:migrate", "deploy:SyncDB"
after "deploy:update_crontab", "deploy:SyncCronTab"

namespace :delayed_job do
  desc "Start delayed_job process"
  task :start, :roles => :app do
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job start -i PORT"
    run "cd #{current_path}; RAILS_ENV=#{rails_env1} bundle exec script/delayed_job start -i PORT1"
    run "cd #{current_path}; RAILS_ENV=#{rails_env2} bundle exec script/delayed_job start -i PORT2"
    run "cd #{current_path}; RAILS_ENV=#{rails_env3} bundle exec script/delayed_job start -i PORT3"
     run "cd #{current_path}; RAILS_ENV=#{rails_env4} bundle exec script/delayed_job start -i PORT4"
    run "cd #{current_path}; RAILS_ENV=#{rails_env5} bundle exec script/delayed_job start -i PORT5"
  end
  
  desc "Stop delayed_job process"
  task :stop, :roles => :app do
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job stop -i PORT"
    run "cd #{current_path}; RAILS_ENV=#{rails_env1} bundle exec script/delayed_job stop -i PORT1"
    run "cd #{current_path}; RAILS_ENV=#{rails_env2} bundle exec script/delayed_job stop -i PORT2"
    run "cd #{current_path}; RAILS_ENV=#{rails_env3} bundle exec script/delayed_job stop -i PORT3"
     run "cd #{current_path}; RAILS_ENV=#{rails_env4} bundle exec script/delayed_job stop -i PORT4"
    run "cd #{current_path}; RAILS_ENV=#{rails_env5} bundle exec script/delayed_job stop -i PORT5"
  end

  desc "Restart delayed_job process"
  task :restart, :roles => :app do
    run "cd #{current_path}; RAILS_ENV=#{rails_env} bundle exec script/delayed_job restart -i PORT"
    run "cd #{current_path}; RAILS_ENV=#{rails_env1} bundle exec script/delayed_job restart -i PORT1"
    run "cd #{current_path}; RAILS_ENV=#{rails_env2} bundle exec script/delayed_job restart -i PORT2"
    run "cd #{current_path}; RAILS_ENV=#{rails_env3} bundle exec script/delayed_job restart -i PORT3"
    run "cd #{current_path}; RAILS_ENV=#{rails_env4} bundle exec script/delayed_job restart -i PORT4"
    run "cd #{current_path}; RAILS_ENV=#{rails_env5} bundle exec script/delayed_job restart -i PORT5"
  end
end

