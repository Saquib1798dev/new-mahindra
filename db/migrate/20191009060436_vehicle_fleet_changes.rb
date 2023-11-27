class VehicleFleetChanges < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "manage_fleet",description: "Can manage Fleet", privilege_classification: "Vehicles") unless CompanyPrivilege.find_by_name("manange_fleet").present?
    change_table :vehicles do |t|
      t.integer :managed_by_company_id unless column_exists?(:vehicles, :managed_by_company_id)
      t.integer :owned_by_company_id unless column_exists?(:vehicles, :owned_by_company_id)
      t.datetime :insurance_expiring_at unless column_exists?(:vehicles, :insurance_expiring_at)
      t.datetime :fc_expiring_at unless column_exists?(:vehicles, :fc_expiring_at)
      t.integer :manufactured_year unless column_exists?(:vehicles, :manufactured_year)
    end
  end
  def down
    CompanyPrivilege.find_all_by_name("manage_fleet" ).map(&:destroy)
    change_table :vehicles do |t|
      t.remove :managed_by_company_id if column_exists?(:vehicles, :managed_by_company_id)
      t.remove :owned_by_company_id if column_exists?(:vehicles, :owned_by_company_id)
      t.remove :insurance_expiring_at if column_exists?(:vehicles, :insurance_expiring_at)
      t.remove :fc_expiring_at if column_exists?(:vehicles, :fc_expiring_at)
      t.remove :manufactured_year if column_exists?(:vehicles, :manufactured_year)
    end
  end
end
