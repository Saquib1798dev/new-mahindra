class IncreaseDesignationLengthInUsers < ActiveRecord::Migration
  def self.up
    execute "ALTER TABLE users MODIFY designation VARCHAR(25);"
  end

  def self.down
    execute "ALTER TABLE users MODIFY designation VARCHAR(10);"
  end
end
