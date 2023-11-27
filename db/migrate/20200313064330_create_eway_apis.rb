class CreateEwayApis < ActiveRecord::Migration
  def change
    create_table :eway_apis do |t|
      t.integer :lr_id
      t.string  :invoice_number
      t.string  :eway_bill_number
      t.string  :api_state, default: 'unprocessed'
      t.string  :status
      t.string  :response
      t.string  :lr_status

      t.userstamps
      t.timestamps
    end
  end
end
