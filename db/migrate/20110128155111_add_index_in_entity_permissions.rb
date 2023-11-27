class AddIndexInEntityPermissions < ActiveRecord::Migration
  def self.up
    add_index :entity_permissions, [:permissioned_entity_type, :permissioned_entity_id], :name => "permissioned_entity"
  end

  def self.down
    remove_index :entity_permissions, :name => "permissioned_entity"
  end
end
