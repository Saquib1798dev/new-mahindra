class CreateInternalConsignmentPods < ActiveRecord::Migration
  def change
    create_table :internal_consignment_pods do |t|
      t.integer :lr_id
      t.string  :status
  	  t.integer :pod_id
      t.userstamps
  	  t.timestamps
    end
  end
end
