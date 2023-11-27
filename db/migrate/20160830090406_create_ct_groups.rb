class CreateCtGroups < ActiveRecord::Migration
  def change
    create_table :ct_groups do |t|
      t.integer :company_id
      t.string :name
      t.string :customers_list, default: [].to_yaml
      t.string :vendors_list, default: [].to_yaml

      t.timestamps
    end
  end
end
