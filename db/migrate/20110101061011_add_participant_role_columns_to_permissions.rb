class AddParticipantRoleColumnsToPermissions < ActiveRecord::Migration
  def self.up
    add_column :entity_permissions , :company_role_bits, :integer
    add_column :entity_permissions , :facility_role_bits, :integer
  end

  def self.down
    remove_column :entity_permissions , :company_role_bits
    remove_column :entity_permissions , :facility_role_bits
  end
end
