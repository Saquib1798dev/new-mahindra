require_relative '../shipx/common_rake_functions'

namespace :rsync do
  desc "synchronize release folders"
  task :release do
#      Rake::Task[:environment].invoke
    if Rails.application.config.shipx_stand_by_server.present?
      log_start_time "synchronizing release folder to #{Rails.application.config.shipx_stand_by_server}"
      system "cd #{Rails.root.to_s} && rsync -avz -e ssh --delete ../../ rails@#{Rails.application.config.shipx_stand_by_server}:apps/transtechindia_shipx_production/ --exclude=shared/* --exclude=tmp/restart.txt"
      log_end_time "synchronizing release folder to #{Rails.application.config.shipx_stand_by_server}"
    end
  end

# dont need environment. Only need Rails.application.config.shipx_stand_by_server. getting it from constants
#  task :update_xapian_index => :environment do 
  desc "synchronize shared folder (except xapian)"
  task :shared_without_xapian do |t|
    single_thread t.name do 
#      Rake::Task[:environment].invoke
      log_start_time "synchronizing shared folder (without xapian) to #{Rails.application.config.shipx_stand_by_server}"
      system "cd #{Rails.root.to_s} && rsync -avz -e ssh ../../shared rails@#{Rails.application.config.shipx_stand_by_server}:apps/transtechindia_shipx_production/ --exclude=log/* --exclude=pids/* --exclude=database.yml --exclude=xapian/*" if Rails.application.config.shipx_stand_by_server.present?
      log_end_time "synchronizing shared folder (without xapian) to #{Rails.application.config.shipx_stand_by_server}"
    end
  end

  desc "synchronize xapian folder"
  task :xapian do
#      Rake::Task[:environment].invoke
    if Rails.application.config.shipx_stand_by_server.present?
      log_start_time "synchronizing xapian folder to #{Rails.application.config.shipx_stand_by_server}"
      system "cd #{Rails.root.to_s} && rsync -avz -e ssh --delete ../../shared/xapian rails@#{Rails.application.config.shipx_stand_by_server}:apps/transtechindia_shipx_production/shared"
      log_end_time "synchronizing xapian folder to #{Rails.application.config.shipx_stand_by_server}"
    end
  end
end

namespace :whenever do
  desc "add active_prod tasks to crontab"
  task :add_active_prod => :environment do
    if Rails.application.config.shipx_stand_by_server.present?
      log_time "adding active prod to crontab"
      system "cd #{Rails.root.to_s} && whenever --update-crontab active_prod -f config/schedule_active_prod.rb --set environment=#{Rails.env}"
    end
  end

  desc "clear active_prod tasks from crontab"
  task :clear_active_prod => :environment do
    log_time "clearing active prod from crontab"
    system "cd #{Rails.root.to_s} && whenever --clear-crontab active_prod -f config/schedule_active_prod.rb"
  end
end

namespace :notify do
  desc "send sms on starting prod instance on new server"
  task :send_sms_on_start => :environment do
    send_sms_to_all_notification_numbers("production starting on #{`hostname`.strip}")
  end

  desc "send sms on stopping prod instance on new server"
  task :send_sms_on_stop => :environment do
    send_sms_to_all_notification_numbers("production stopping on #{`hostname`.strip}")
  end
end
