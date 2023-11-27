class IncreaseCompanyNameLength < ActiveRecord::Migration
  def self.up
     execute "ALTER TABLE companies MODIFY name VARCHAR(60);"
  end

  def self.down
     execute "ALTER TABLE companies MODIFY name VARCHAR(40);"
  end
end
