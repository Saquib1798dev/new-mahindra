class AddPasswordExpirationIntervalToCompany < ActiveRecord::Migration
  def self.up
    add_column :companies, :password_expiration_interval, :integer, default: nil
  end

  def self.down
    remove_column :companies, :password_expiration_interval
  end
end
