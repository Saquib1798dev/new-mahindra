class AddReasonCodeIdForConsignmentHold < ActiveRecord::Migration
 def self.up
  	add_column :consignment_holds, :reason_code_id, :integer
  end

  def self.down
  	remove_column :consignment_holds, :reason_code_id
  end
end
