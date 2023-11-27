class CategoryCodeChanges < ActiveRecord::Migration
  def up
    add_column :category_codes, :company_id, :integer unless column_exists?(:category_codes, :company_id)
    add_column :category_codes, :description, :string, :limit=> 255  unless column_exists?(:category_codes, :description)
    add_column :category_codes, :reference_1, :string, :limit => 255  unless column_exists?(:category_codes, :reference_1)
    add_column :category_codes, :reference_2, :string, :limit => 255  unless column_exists?(:category_codes, :reference_2)
    add_column :category_codes, :reference_3, :string, :limit => 255  unless column_exists?(:category_codes, :reference_3)
    add_column :category_codes, :reference_4, :string, :limit => 255  unless column_exists?(:category_codes, :reference_4)
    add_column :category_codes, :reference_5, :string, :limit => 255  unless column_exists?(:category_codes, :reference_5)
    add_index :category_codes, [:category, :company_id, :name], :unique= => true unless index_exists?(:category_codes, [:category, :company_id, :name])
    CategoryCode.all.map {|cc| cc.update_attribute(:description, cc.name.titleize)}
    unless table_exists?(:category_code_types)
      create_table :category_code_types do |t|
        t.string :category, limit: 50
        t.string :reference_1_desc, limit: 50
        t.string :reference_2_desc, limit: 50
        t.string :reference_3_desc, limit: 50
        t.string :reference_4_desc, limit: 50
        t.string :reference_5_desc, limit: 50
        t.boolean :managed_by_shipx_customer
        t.userstamps
        t.timestamps
      end
      add_index :category_code_types, :category
    end
    CategoryCodeType.create(:category=>"AdjustmentReasonCode", :managed_by_shipx_customer => true)
    CategoryCodeType.create(:category=>"CheckDigitAlgorithm", :managed_by_shipx_customer => false )
    CategoryCodeType.create(:category=>"DeliveryExceptionCode", :managed_by_shipx_customer => true )
    CategoryCodeType.create(:category=>"ExternalReasonForDelay", :managed_by_shipx_customer => true )
    CategoryCodeType.create(:category=>"Facility", :managed_by_shipx_customer => false )
    CategoryCodeType.create(:category=>"FuelLocation", :managed_by_shipx_customer => true )
    CategoryCodeType.create(:category=>"Hold", :managed_by_shipx_customer => false )
    CategoryCodeType.create(:category=>"PrivilegeClassification", :managed_by_shipx_customer => false )
    CategoryCodeType.create(:category=>"Product", :managed_by_shipx_customer => true )
    CategoryCodeType.create(:category=>"ReasonForDelay", :managed_by_shipx_customer => true )
    CategoryCodeType.create(:category=>"ReasonForPickupAttempt", :managed_by_shipx_customer => true )
    CategoryCodeType.create(:category=>"ResponseRejectReasonCode", :managed_by_shipx_customer => true )
    CategoryCodeType.create(:category=>"ShipxMessageTypeList", :managed_by_shipx_customer => false)
    CategoryCodeType.create(:category=>"StorageCode", :managed_by_shipx_customer => true )
    CategoryCodeType.create(:category=>"Task", :managed_by_shipx_customer => false )
    CategoryCodeType.create(:category=>"UserAllowedShipxMessageTypeList", :managed_by_shipx_customer => false)
    CategoryCodeType.create(:category=>"VehicleBlacklist", :managed_by_shipx_customer => true )

  end

  def down
    remove_index :category_codes,  [:category, :company_id, :name] if index_exists?(:category_codes, [:category, :company_id, :name])
    remove_column :category_codes, :company_id  if column_exists?(:category_codes, :company_id)
    remove_column :category_codes, :description if column_exists?(:category_codes, :description)
    remove_column :category_codes, :reference_1 if column_exists?(:category_codes, :reference_1)
    remove_column :category_codes, :reference_2 if column_exists?(:category_codes, :reference_2)
    remove_column :category_codes, :reference_3 if column_exists?(:category_codes, :reference_3)
    remove_column :category_codes, :reference_4 if column_exists?(:category_codes, :reference_4)
    remove_column :category_codes, :reference_5 if column_exists?(:category_codes, :reference_5)
    drop_table :category_code_types if table_exists?(:category_code_types)
  end
end

