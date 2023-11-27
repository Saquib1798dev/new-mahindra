namespace :db do
  namespace :fixtures do
    desc 'Create YAML test fixtures from data in an existing database.
    Defaults to development database.  Set Rails.env to override.'
    task :dump => :environment do
      sql  = "SELECT * FROM %s"
      skip_tables = ["schema_info", "acts_as_xapian_jobs", "delayed_jobs", "simple_captcha_data", "schema_migrations"]
      ActiveRecord::Base.establish_connection(Rails.env)
      scenario_name=ENV['SCENARIO']
      tables=ENV['TABLES'].split(',') if ENV['TABLES']
      if scenario_name
        tables ||= (ActiveRecord::Base.connection.tables - skip_tables)
        tables.each do |table_name|
          i = "000"
          File.open("#{Rails.root.to_s}/test/fixtures/scenarios/#{scenario_name}/#{table_name}.yml", 'w') do |file|
            data = ActiveRecord::Base.connection.select_all(sql % table_name)
            file.write data.inject({}) { |hash, record|
              hash["#{table_name}_#{i.succ!}"] = record
              hash
            }.to_yaml
          end
        end
      else
        puts "Usage: rake db:fixtures:dump SCENARIO=<scenario_name> TABLES=<table_names>"
      end
    end
  end
end
