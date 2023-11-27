set :branch, $1 if `git branch` =~ /\* (\S+)\s/m
set :domain, "testing.shipx.co.in"

set :application, "shipx"
set :deploy_to, "/home/shipx/app2"

set :user, "shipx"
set :use_sudo, false
set :rvm_type, :system
set :rvm_ruby_string, "ruby-2.3.7"

set :rails_env, "testing"
role :app, "testing.shipx.co.in"
role :web, "testing.shipx.co.in"
role :db,  "testing.shipx.co.in", :primary => true
