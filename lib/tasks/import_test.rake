namespace :import do
  namespace :test do
    desc "Load test seed data (from test_data) into the current environment's database." 
    task :seed => :environment do
      require 'active_record/fixtures'
      Dir.glob(Rails.root.to_s + '/test_data/*.yml').each do |file|
        Fixtures.create_fixtures('test_data', File.basename(file, '.*'))
        puts "  loaded #{File.basename(file, '.*')}"
      end
    end

    task :table => :environment do
      require 'active_record/fixtures'
      if ENV['file']
        file = ENV['file']
        Fixtures.create_fixtures('test_data', File.basename(file, '.*'))
        puts "  loaded #{File.basename(file, '.*')}"
      else
        puts "Usage: rake import:test:table file=<tablename.yml>"
      end
    end
  end
end

