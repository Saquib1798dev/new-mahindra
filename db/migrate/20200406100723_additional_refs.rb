class AdditionalRefs < ActiveRecord::Migration
  def up
    unless table_exists?(:additional_refs)
      create_table :additional_refs do |t|
        t.references :additional_referenceable, polymorphic: true
        t.text   :data, limit: 1.megabyte - 1
        t.userstamps
        t.timestamps
      end
    end
    unless table_exists?(:additional_ref_configs)
      create_table :additional_ref_configs do |t|
        t.string :name, limit: 20
        t.string :entity, limit: 50
        t.text :additional_attributes, limit: 65535
        t.references :company
        t.integer :shipx_customer_id
        t.userstamps
        t.timestamps
      end
    end
    add_index :additional_refs, [:additional_referenceable_type, :additional_referenceable_id,],  name: "idx_referenceable_id_type" unless index_exists? :additional_refs, [:additional_referenceable_type, :additional_referenceable_id,], name: "idx_referenceable_id_type"
    add_index :additional_ref_configs, [:company_id, :entity] unless index_exists? :additional_ref_configs, [:company_id, :entity]
    add_index :additional_ref_configs, [:shipx_customer_id] unless index_exists? :additional_ref_configs, [:shipx_customer_id]
    CompanyPrivilege.create(description: 'Can Manage Additional Reference Config' , name: 'manage_additional_reference_config', privilege_classification: 'Settings')
  end

  def down
    drop_table :additional_refs if table_exists?(:additional_refs)
    drop_table :additional_ref_configs if table_exists?(:additional_ref_configs)
    CompanyPrivilege.where(description: 'Can Manage Additional Reference Config' , name: 'manage_additional_reference_config', privilege_classification: 'Settings').map(&:destroy)
  end
end
