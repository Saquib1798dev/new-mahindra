set :branch, $1 if `git branch` =~ /\* (\S+)\s/m
set :domain, "qa.shipx.co.in"

set :application, "shipx"
set :deploy_to, "/home/shipx/app"

set :user, "shipx"
set :use_sudo, false
set :rvm_type, :system
set :rvm_ruby_string, "ruby-2.3.7"

set :rails_env, "testing"
role :app, "qa.shipx.co.in"
role :web, "qa.shipx.co.in"
role :db,  "qa.shipx.co.in", :primary => true
set :slack_destination, fetch(:stage, 'qa')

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
end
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

