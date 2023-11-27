set :branch, $1 if `git branch` =~ /\* (\S+)\s/m
set :domain, "ltesting.shipx.co.in"

set :application, "shipx"
set :deploy_to, "/home/shipx/app"

set :user, "shipx"
set :use_sudo, false
set :rvm_type, :system
set :rvm_ruby_string, "ruby-2.3.7"

set :rails_env, "testing"
role :app, "ltesting.shipx.co.in"
role :web, "ltesting.shipx.co.in"
role :db,  "ltesting.shipx.co.in", :primary => true
