# Use this file to easily define all of your cron jobs.
#
# It's helpful, but not entirely necessary to understand cron before proceeding.
# http://en.wikipedia.org/wiki/Cron

# Example:
#
# set :cron_log, "/path/to/my/cron_log.log"
#
# every 2.hours do
#   command "/usr/bin/some_great_command"
#   runner "MyModel.some_method"
#   rake "some:great:rake:task"
# end
#
# every 4.days do
#   runner "AnotherModel.prune_old_records"
# end

# Learn more: http://github.com/javan/whenever

set :cron_log, "log/cron_log.log"

every 1.day, :at => '4:35 am' do
  rake "cron:archive_messages"
end

every '13,34,52 0-7 * * *'  do
  rake "cron:archive_ct_tasks"
end

## Comment code  as confirm with Rakesh sir and Varghese
# every 1.day, :at => '4:55 am' do
#   rake "cron:delete_old_audits"
# end

every 1.day, :at => '5:45am' do
  rake "cron:expire_old_vehicle_availabilities"
end

every 1.day, :at => '1:00am' do
  rake "cron:saved_reports_daily"
end

every :sunday, :at => '5:30pm' do
  rake "cron:saved_reports_weekly"
end

every 1.day, :at => ['6:00 am', '6:00 pm'] do
  rake "cron:record_fuel_price"
end

every 1.day, :at => ['6:30 am', '6:30 pm'] do
  rake "cron:record_multi_loc_fuel_price"
end

every 1.day, :at => '7.00am' do
  rake "cron:auto_expiry_market_vehicle"
end

every 1.day, :at => '1:09am' do
  rake "cron:purge_analytics_jobs[5,1000]"
end

#every :monday, :at => '3:30 am' do
#  rake 'cron:create_or_destroy_cost_revenue'
#end

if environment == 'production'
  # incremental build is part of active prod

#  every :sunday, :at => '3:30 am' do
#    rake "cron:rebuild_xapian_index", :environment => 'production'
#  end

#  every 1.day, :at => '2:30am' do
#    rake "db:backup MAX=5", :environment => 'production'
#  end

  every 1.day, :at => '5:00am' do
    rake "cron:generate_avos", :environment => 'production'
  end

#  every 1.day, :at => '5:30am' do
#    rake "cron:generate_invoices", :environment => 'production'
#  end

  every 3.minutes, :at => 0 do
    rake "cron:update_xapian_index", :environment => 'production'
  end

  every 10.minutes, :at => 3 do
    rake 'cron:autotrack_consignments', environment: 'production'
  end

  every 30.minutes, :at => 5 do
    rake 'cron:automatic_trip_creation', environment: 'production'
  end
end

if environment == 'staging'
  every 5.minutes, :at => 0 do
    rake "cron:update_xapian_index", :environment => 'staging'
  end

  every 1.day, :at => '3:30am' do
    rake "purge:consignment[1000,7]", :environment => 'staging'
  end

  every 1.day, :at => '5:30am' do
    rake "cron:generate_invoices", :environment => 'staging'
  end

#  every 1.day, :at => '11:30pm' do
#    rake "db:backup MAX=3", :environment => 'staging'
#  end
end

if environment == 'testing'
  every '0,12,24,36,48 * * * *' do
    rake "cron:update_xapian_index", :environment => 'testing'
  end

  every 1.day, :at => '3:30am' do
    rake "purge:consignment[1000,7]", :environment => 'testing'
  end

#  every 1.day, :at => '10:30pm' do
#    rake "db:backup MAX=2", :environment => 'testing'
#  end

  every '1,11,21,31,41,51 * * * *' do
    rake 'cron:autotrack_consignments', environment: 'testing'
  end

  every '13,49 * * * *' do
    rake 'cron:automatic_trip_creation', environment: 'testing'
  end
end

if environment == 'testing1'
  every '2,14,26,38,50 * * * *' do
    rake "cron:update_xapian_index", :environment => 'testing1'
  end

  every 1.day, :at => '3:32am' do
    rake "purge:consignment[1000,7]", :environment => 'testing1'
  end

#  every 1.day, :at => '10:30pm' do
#    rake "db:backup MAX=2", :environment => 'testing1'
#  end

  every '3,27,51 * * * *' do
    rake 'cron:autotrack_consignments', environment: 'testing1'
  end

  every '15,39 * * * *' do
    rake 'cron:automatic_trip_creation', environment: 'testing1'
  end
end

if environment == 'testing2'
  every '4,16,28,40,52 * * * *' do
    rake "cron:update_xapian_index", :environment => 'testing2'
  end

  every 1.day, :at => '3:34am' do
    rake "purge:consignment[1000,7]", :environment => 'testing2'
  end

#  every 1.day, :at => '10:30pm' do
#    rake "db:backup MAX=2", :environment => 'testing2'
#  end

  every '5,29,53 * * * *' do
    rake 'cron:autotrack_consignments', environment: 'testing2'
  end

  every '17,41 * * * *' do
    rake 'cron:automatic_trip_creation', environment: 'testing2'
  end
end

if environment == 'testing3'
  every '6,18,30,42,54 * * * *' do
    rake "cron:update_xapian_index", :environment => 'testing3'
  end

  every 1.day, :at => '3:36am' do
    rake "purge:consignment[1000,7]", :environment => 'testing3'
  end

#  every 1.day, :at => '10:30pm' do
#    rake "db:backup MAX=2", :environment => 'testing2'
#  end

  every '7,31,55 * * * *' do
    rake 'cron:autotrack_consignments', environment: 'testing3'
  end

  every '19,43 * * * *' do
    rake 'cron:automatic_trip_creation', environment: 'testing3'
  end
end

if environment == 'testing4'
  every '8,20,32,44,56 * * * *' do
    rake "cron:update_xapian_index", :environment => 'testing4'
  end

  every 1.day, :at => '3:38am' do
    rake "purge:consignment[1000,7]", :environment => 'testing4'
  end

#  every 1.day, :at => '10:30pm' do
#    rake "db:backup MAX=2", :environment => 'testing2'
#  end

  every '9,33,57 * * * *' do
    rake 'cron:autotrack_consignments', environment: 'testing4'
  end

  every '21,45 * * * *' do
    rake 'cron:automatic_trip_creation', environment: 'testing4'
  end
end

if environment == 'testing5'
  every '10,22,34,46,58 * * * *' do
    rake "cron:update_xapian_index", :environment => 'testing5'
  end

  every 1.day, :at => '3:40am' do
    rake "purge:consignment[1000,7]", :environment => 'testing5'
  end

#  every 1.day, :at => '10:30pm' do
#    rake "db:backup MAX=2", :environment => 'testing2'
#  end

  every '11,35,59 * * * *' do
    rake 'cron:autotrack_consignments', environment: 'testing5'
  end

  every '23,47 * * * *' do
    rake 'cron:automatic_trip_creation', environment: 'testing5'
  end
end
