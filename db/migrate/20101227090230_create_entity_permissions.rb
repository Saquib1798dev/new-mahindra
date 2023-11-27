class CreateEntityPermissions < ActiveRecord::Migration
  def self.up
    create_table :entity_permissions do |t|
      t.string  :permissioned_entity_type , :limit =>50
      t.integer :permissioned_entity_id
      t.integer :company_id
      t.integer :facility_id
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :entity_permissions
  end
end
