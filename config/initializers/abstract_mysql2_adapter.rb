# Mysql2::Error: All parts of a PRIMARY KEY must be NOT NULL; if you need NULL in a key, use UNIQUE instead:
# overriding primary_key default null to not null
# http://stackoverflow.com/questions/21075515/creating-tables-and-problems-with-primary-key-in-rails
class ActiveRecord::ConnectionAdapters::Mysql2Adapter
  NATIVE_DATABASE_TYPES[:primary_key] = "int(11) auto_increment PRIMARY KEY"
end