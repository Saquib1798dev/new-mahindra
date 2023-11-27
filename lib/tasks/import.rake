namespace :import do
  desc "Load states into the current environment's database."
  task :states => :environment do
    require 'active_record/fixtures'
    Fixtures.create_fixtures('db/fixtures', 'states')
  end

  desc "Load cities into the current environment's database."
  task :cities => :environment do
    require 'active_record/fixtures'
    Fixtures.create_fixtures('db/fixtures', 'cities')
  end

  desc "Load pincodes into the current environment's database."
  task :pincodes => :environment do
    require 'active_record/fixtures'
    # Fixtures.create_fixtures('db/fixtures', 'pin_codes')
    system("ruby #{Rails.root.to_s}/lib/import/import_pincode.rb db/fixtures/pin_codes.psv")
    puts "  Loaded pincodes"
  end

  task :company_privileges => :environment do
    require 'active_record/fixtures'
    Fixtures.create_fixtures('db/fixtures', 'company_privileges')
  end

  task :event_master => :environment do
    require 'active_record/fixtures'
    Fixtures.create_fixtures('db/fixtures', 'notification_master_records')
    Fixtures.create_fixtures('db/fixtures', 'event_master_records')
  end

  desc "Load states, cities, pincodes into the current environment's database."
  task :all => [:states, :cities, :pincodes, :company_privileges, :event_master]

end

