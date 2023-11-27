class CreatePods < ActiveRecord::Migration
  def self.up
    create_table :pods do |t|
      t.integer :lr_id
  	  t.boolean :clean_pod
      t.string  :status
  	  t.integer :expected_branch_id
      t.integer :pod_branch_id
      t.integer :customer_id
      t.userstamps
  	  t.timestamps
    end
  end

  def self.down
    drop_table :pods
  end
end
