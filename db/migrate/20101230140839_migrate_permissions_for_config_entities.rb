class MigratePermissionsForConfigEntities < ActiveRecord::Migration
  def self.up
    puts " These were moved to later migration files to avoid multiple migrations" 
  end

  def self.down
    puts " These were moved to later migration files" 
  end
end
