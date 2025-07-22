source 'https://rubygems.org'

#this code is commented as it was causing an issue during deployment

# git_source(:github) do |repo_name|
#   repo_name = "#{repo_name}/#{repo_name}" unless repo_name.include?("/")
#   "https://github.com/#{repo_name}.git"
# end

# Bundle edge Rails instead: gem 'rails', github: 'rails/rails'
gem 'rails', '~> 5.0.7'
# Use mysql as the database for Active Record
gem 'mysql2', '~> 0.4'
# Use Puma as the app server
#commited puma here
#gem 'puma', '~> 3.0'
# Use SCSS for stylesheets
gem 'sass-rails', '~> 5.0'
# Use Uglifier as compressor for JavaScript assets
gem 'uglifier', '>= 1.3.0'
# Use CoffeeScript for .coffee assets and views
gem 'coffee-rails', '~> 4.2'
# See https://github.com/rails/execjs#readme for more supported runtimes
# gem 'therubyracer', platforms: :ruby

# Use jquery as the JavaScript library
gem 'jquery-rails'
# Turbolinks makes navigating your web application faster. Read more: https://github.com/turbolinks/turbolinks
gem 'turbolinks', '~> 5'
# Build JSON APIs with ease. Read more: https://github.com/rails/jbuilder
gem 'jbuilder', '~> 2.5'
# Use Redis adapter to run Action Cable in production
# gem 'redis', '~> 3.0'
# Use ActiveModel has_secure_password
# gem 'bcrypt', '~> 3.1.7'

# Use Capistrano for deployment
# gem 'capistrano-rails', group: :development

group :development, :test do
  # Call 'byebug' anywhere in the code to stop execution and get a debugger console
  gem 'byebug', platform: :mri
  #gem 'rails-dev-boost', :git => 'git://github.com/thedarkone/rails-dev-boost.git'
  gem 'annotate'
  gem 'ruby_parser'
  gem "rails-erd"
  gem "thin"
end

group :development do
  # Access an IRB console on exception pages or by using <%= console %> anywhere in the code.
  gem 'web-console', '>= 3.3.0'
  gem 'listen', '~> 3.0.5'
  # Spring speeds up development by keeping your application running in the background. Read more: https://github.com/rails/spring
  gem 'spring'
  gem 'spring-watcher-listen', '~> 2.0.0'
end

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
#
gem 'tzinfo-data', platforms: [:mingw, :mswin, :x64_mingw, :jruby]
gem 'nokogiri', '~> 1.8.5'
gem 'loofah', '~>2.19.1'
#gem 'sqlite3' #no use 

#new gems
gem 'andand'
gem 'rmagick'
#name changed to sqlite
gem 'sqlite3-ruby', :require => 'sqlite3'
gem 'will_paginate'
gem 'phonelib'
gem 'calendar_date_select'
gem 'aasm'
gem 'daemons'
gem 'httpclient'
gem 'webrat'
gem 'geokit'
gem 'roo'
gem 'roo-xls'
gem 'rake'
gem 'rspec'
#gem 'aws-s3' replaced to gem 'aws-sdk', '< 2.0'
gem 'rubyzip'
gem 'whenever'
gem 'erubis'
gem 'rack-test'
#added gem 
# gem 'activerecord', '~> 5.0.7.2', path: 'gems/activerecord-5.0.7.2'
#this gem causing issue 
#this gem is causing issue here during bundle 
#gem 'audited-activerecord' #replaced to audited
#added this gem to solve audited gem issues 
gem "audited", '~> 5.4.3'
#gem 'audited-activerecord', '~> 4.2', '>= 4.2.2'
#facing the issue here with the error method 
#this gem is commented
# gem 'declarative_authorization', '~> 0.5.7'
#commented code in gem directory on server 
gem "declarative_authorization", path: 'gems/declarative_authorization' #replaced authoreyes we will use current user method 
#this is the new source code added in the project
#gem 'declarative_authorization', git: 'https://github.com/xymist/declarative_authorization.git', branch: 'allow_rails_5'
gem 'delayed_job_active_record'
#gem 'authoreyes' #this caused another issue
gem 'aws-sdk', '< 2.0'
#made changes in these two gems
#---------------------------------
gem "acts_as_xapian", path: 'gems/acts_as_xapian-0.1.3'
#/home/dell/.rvm/gems/ruby-2.4.10@mahindra-final-rails5/gems/acts_as_xapian-0.1.3/lib/acts_as_xapian/search.rb:8:in `<class:Search>': uninitialized constant ActsAsXapian::Search::Xapian (NameError)
#then this gem was added
gem 'xapian-ruby'
#------------------------------------
gem 'exception_notification' 
gem "googlecharts"
gem "paperclip"
gem "fog-aws"
gem "fog-local"
gem "azure-storage-blob"
gem "tiny_tds"
#commanted this cause we are using mysql
#gem "pg"
gem "rack-bug"
#upgraded captcha
gem 'simple_captcha2', '~> 0.4.0'
gem 'galetahub-simple_captcha', '~> 0.1.5'
#gem "galetahub-simple_captcha", :require => "simple_captcha" may need to find a replacement
gem 'to_xls'
#older gem
# gem 'userstamp', :git => 'git://github.com/delynn/userstamp'
gem 'userstamp', path: 'gems/userstamp'
gem 'jquery-datatables-rails'
gem 'rails3-jquery-autocomplete'
gem 'therubyracer'
gem 'spreadsheet'
gem 'barby'
gem 'barby-chunky_png'
gem 'chunky_png'
gem 'rqrcode'
gem 'barby-pdf417'
gem 'pdf417'
gem 'rvm-capistrano'
gem 'capistrano'
gem 'capistrano-ext'
gem 'capistrano-slack-notify'
gem 'pry'
gem 'pry-doc'
gem 'pry-coolline'
gem 'acts_as_list' , :path=> 'gems/acts_as_list'
#gem 'acts_as_list'  # a path give in the project as source in gems folder
gem 'active_form', :path => 'gems/active_form'  # path give in the project as source in gems folder
gem 'custom_error_message', :path => 'gems/custom_error_message' #path give in the project as source in gems folder
gem 'dynamic_form', :path => 'gems/dynamic_form' #path give in the project as source in gems folder
#gem 'iconv' #it caused the parse date issue it was installed for active_form

#gem 'facebox-render', '~> 0.9.9' #path should be given
#gem 'in_place_editing' #path should be given
#commented code in gem directory
#gem 'memory_logger' #path should be given
#gem 'pending_test' #it may be a custom gem 
#-------------------------------------------
#gem 'facebox_render' , :path => 'gems/facebox_render'
#gem 'in_place_editing' , :path => 'gems/in_place_editing'
gem 'memory_logger' , :path => 'gems/memory_logger'
#gem 'pending_test' , :path => 'gems/pending_test'
#----------------------------------------------

#gem 'rails3-restful-authentication' , :path => 'gems/rails3-restful-authentication'
#gem 'rails3-restful-authentication'
gem 'facebox_render' , '~> 0.9.9' ,:path => 'gems/facebox_render'
gem 'in_place_editing' , :path => 'gems/in_place_editing'
#gem 'memory_logger' , '~> 0.0.3' ,:path => 'gems/memory_logger'
gem 'pending_test' , :path => 'gems/pending_test'
#----------------------------------------------bar
gem 'rails3-restful-authentication' , :path => 'gems/rails3-restful-authentication'
#gem 'rails3-restful-authentication'
gem 'widgets' , :path => 'gems/widgets' #worked
#gem 'widgets', '~> 0.2.0'  #need to find the replacement
gem 'ym4r_gm' , :path => 'gems/ym4r_gm'
#gem 'ym4r_gm'
gem 'mimemagic' , :path => 'gems/mimemagic-0.3.0'
#wrote the gem path for the gem
#gem 'mimemagic'
gem 'savon'
gem 'jwt'
gem 'zbar'
gem 'wkhtmltopdf-binary'
gem 'wicked_pdf'
gem 'combine_pdf'
gem 'react-rails'
gem 'memcache-client'
gem 'origami'
#---------------------------
gem 'ruby-saml'
gem "naturally" #Sorting number and string in order
gem 'fcm'
gem "delayed_job_web"
gem 'bcrypt_pbkdf'
gem 'write_xlsx'
group :test do
  gem 'ruby-prof'
  gem 'test-unit'
  # bundler requires these gems while running tests
  # gem 'rspec'
  # gem 'faker'
end

#new gem added to solve observer error
gem 'rails-observers'
#added this gem to solve memoizable issue
gem 'memoist'
#installed dalli for server
# gem 'dalli',  :path => 'gems/dalli'  # or a more recent version if available
gem 'dalli', '~> 2.7.10'
gem "activemodel-serializers-xml"
gem 'httparty'
gem 'sidekiq'
gem 'sidekiq-statistic'
#gem 'httparty'


# gem 'prometheus_exporter', '< 1.0.0'
gem 'prometheus_exporter', path: 'gems/prometheus_exporter'

# gem 'prometheus_exporter', '>= 1.0.0'
gem 'prometheus-client', '~> 2.0.0'
gem 'delayed_job_metrics'
gem 'dotenv-rails'
gem 'get_process_mem'
