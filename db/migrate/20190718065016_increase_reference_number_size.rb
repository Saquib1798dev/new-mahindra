class IncreaseReferenceNumberSize < ActiveRecord::Migration
  def up
  	change_column :requests, :invoice_number, :string, :limit => 256
  end

  def down
  end
end
