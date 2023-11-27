class CreateReconciliations < ActiveRecord::Migration
  def self.up
    create_table :reconciliations do |t|
    	t.integer  :file_upload_id
      t.integer  :customer_id
      t.integer  :vendor_id
      t.string   :status,             :limit => 15
      t.string   :invoice_type,       :limit => 15
      t.string   :reference_number,   :limit => 50
      t.string   :date_type,   				:limit => 50
      t.datetime :start_date
      t.datetime :end_date
      t.integer  :uploaded_row_size
      t.userstamps
      t.timestamps
    end

    create_table :reconcile_details do |t|
    	t.integer  :reconcile_id
      t.integer  :reconcilable_id
      t.string   :reconcilable_number
      t.string   :reconcilable_type,   			:limit => 25
      t.string   :state,               			:limit => 30
      t.boolean  :is_closed,					 			:default => true
      t.boolean  :add_on,                   :default => false
      t.boolean  :is_resolved,				 			:default => false
      t.decimal  :total_charge,        			:precision => 12, :scale => 3
      t.decimal  :weight,     							:precision => 12, :scale => 3
      t.decimal  :billable_weight,     			:precision => 12, :scale => 3
      t.string   :weight_measure, 					:limit => 15
      t.string   :billable_weight_measure, 	:limit => 25
      t.string   :invoice_number,           :limit => 35
      t.string   :vehicle_number,      			:limit => 15
      t.string   :vehicle_type
      t.string   :product_category
      t.integer  :truck_category_id
      t.integer  :no_of_units
      t.text     :charge_attrs
      t.string   :reconcilable_ref1
      t.string   :reconcilable_ref2
      t.string   :reconcilable_ref3
      t.string   :charge_ref1
      t.string   :charge_ref2
      t.string   :charge_ref3
      t.string   :reason
      t.string   :remark
      t.string   :notes
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :reconciliations
    drop_table :reconcile_details
  end
end
