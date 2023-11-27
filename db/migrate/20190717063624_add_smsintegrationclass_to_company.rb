class AddSmsintegrationclassToCompany < ActiveRecord::Migration
  def self.up
    add_column   :companies, :sms_integration_class , :string
  end

  def self.down
    remove_column :companies, :sms_integration_class
  end
end
