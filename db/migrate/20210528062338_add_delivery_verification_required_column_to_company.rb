class AddDeliveryVerificationRequiredColumnToCompany < ActiveRecord::Migration
  def up
  	add_column :companies, :delivery_verification_required, :boolean unless column_exists?(:companies, :delivery_verification_required)
  end

  def down
  	remove_column :companies, :delivery_verification_required if column_exists?(:companies, :delivery_verification_required)
  end
end
