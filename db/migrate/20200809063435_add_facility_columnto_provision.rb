class AddFacilityColumntoProvision < ActiveRecord::Migration
  def up
    unless column_exists?(:provision_details, :facility_id)
      add_column :provision_details, :facility_id, :integer
    end
    unless column_exists?(:provision_details, :internal_order_id)
      add_column :provision_details, :internal_order_id, :integer
    end
    unless column_exists?(:provision_details, :is_active)
      add_column :provision_details, :is_active, :boolean, default: true
    end
  end

  def down
    if column_exists?(:provision_details, :facility_id)
      remove_column :provision_details, :facility_id, :integer
    end
    if column_exists?(:provision_details, :internal_order_id)
      remove_column :provision_details, :internal_order_id, :integer
    end
    if column_exists?(:provision_details, :is_active)
      remove_column :provision_details, :is_active, :boolean, default: true
    end
  end
end
