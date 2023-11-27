class AddPermissionBitsToEntityPermissions < ActiveRecord::Migration
  def self.up
    add_column :entity_permissions , :permission_bits, :integer 
  end

  def self.down
    remove_column :entity_permissions , :permission_bits
  end
end
